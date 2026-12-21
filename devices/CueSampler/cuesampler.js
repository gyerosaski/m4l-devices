/*
 * cuesampler.js - Node for Max script for the CueSampler Max for Live device.
 *
 * Reads standard WAV cue chunks (`cue ` + `LIST(adtl)` labl/ltxt) and drives
 * a stereo `groove~ cueaudio 2` voice whose output is shaped by a `line~`
 * amplitude envelope and a smoothed master gain stage in the patcher.
 *
 * Messages from Max (inlet):
 *   parse <path>            - parse cue markers from WAV, load it into buffer~, refresh display
 *   note <pitch> <velocity> - MIDI note: velocity 0 = note-off (Gate release), >0 triggers cue
 *   base <midi>             - set MIDI note of first cue (default 60 = C3 in Ableton)
 *   stop                    - stop playback
 *   select <index>          - select cue for the inspector
 *   moved <i> <start> <end> - cue boundary dragged on the waveform (ms)
 *   click <index>           - click on a region in the waveform view
 *   addregion <ms>          - double-click on waveform: split region at ms or create in gap
 *   delboundary <ms>        - double-click on shared edge: merge adjacent regions
 *   delregion <index>       - Alt+double-click on region: remove whole region
 *   delselected             - DEL button: remove currently selected region
 *   setcue <param> <value>  - inspector edit for the selected cue:
 *                             mode gate|trigger, reverse 0/1, pitch <st>,
 *                             fadein <ms>, fadeout <ms>, warp 0/1, warpbeats <beats>
 *   rename <label>          - inspector name field for the selected cue (spaces allowed)
 *   transport <0|1>         - Live transport state (0 = stop -> stop playback)
 *   cc123                   - All Notes Off from Live Stop
 *   samplesperbeat <float>  - Live host samples per beat (plugsync~ 6th outlet)
 *   samplerate <float>      - Live host sample rate (samplerate~ -> snapshot~)
 *
 * Per-cue attributes (stored ONLY in the Live project / device presets, via
 * pattrstorage + pattr in the patcher - no sidecar files are read or written):
 *   mode      'trigger' (play whole region, note-off ignored) | 'gate' (play while held)
 *   reverse   play the region backwards
 *   pitch     semitones (float, -48..+48)
 *   fadeIn    fade-in time in ms (wall clock)
 *   fadeOut   fade-out time in ms; in Gate mode also the release time on note-off
 *   warpBeats 0 = off; >0 = region is played so it lasts warpBeats quarter notes at Live tempo
 *
 * Messages to Max (outlet, split by [route to_ui to_play to_rate to_env to_buf to_wave to_status to_insp to_state]):
 *   to_buf     read <path>
 *   to_play    stop | <positionMs>                     (groove~ left inlet)
 *   to_rate    <float>                                 (sig~ -> groove~ rate)
 *   to_dsp     pitch <factor> | dry <gain> <ms> | wet <gain> <ms> | quality <name>
 *              (pitchshift~ factor + dry/wet crossfade + quality)
 *   to_env     <target> <ms> <target> <ms> ...         (line~ envelope)
 *   to_wave    clear | attrsClear | clearcues | bufferchanged | addcue ... | cueattrs ...
 *              | select <i> | active <i> | playhead <ms>
 *   to_ui      clear | append <line>
 *   to_status  set <text>
 *   to_insp    title <text> | nameclear 1 | name <text> | pitchmode <0|1> | pitchquality <0..3>
 *              | mode|reverse|pitch|fadein|fadeout|warp|warpbeats <value> | info <text>
 *   to_state   <url-encoded JSON>                      (pattr attrs_json -> pattrstorage store 1)
 *
 * Message from Max (inlet):
 *   state <url-encoded JSON> - attributes restored from pattrstorage (project/preset state)
 */

const fs = require('fs');
const os = require('os');
const path = require('path');
const dgram = require('dgram');

let maxAPI = null;
try {
    maxAPI = require('max-api');
} catch (e) {
    // running outside Max (plain node) for tests
}

const NOTE_NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];

function noteName(midi) {
    const n = ((midi % 12) + 12) % 12;
    return NOTE_NAMES[n] + (Math.floor(midi / 12) - 2); // 60 = C3 (Ableton convention)
}

function fmtTime(ms) {
    const s = Math.max(0, ms / 1000);
    const m = Math.floor(s / 60);
    const r = s - m * 60;
    return m + ':' + r.toFixed(2).padStart(5, '0');
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function round2(v) {
    return Math.round(v * 100) / 100;
}

function parseWavCues(filePath) {
    const buf = fs.readFileSync(filePath);
    if (buf.length < 12 || buf.toString('ascii', 0, 4) !== 'RIFF' || buf.toString('ascii', 8, 12) !== 'WAVE') {
        throw new Error('Not a RIFF/WAVE file (RF64 not supported)');
    }
    let pos = 12;
    let fmt = null;
    let dataBytes = null;
    const raw = [];
    const labels = {};
    const regions = {};

    while (pos + 8 <= buf.length) {
        const id = buf.toString('ascii', pos, pos + 4);
        const size = buf.readUInt32LE(pos + 4);
        const start = pos + 8;
        const end = Math.min(buf.length, start + size);

        if (id === 'fmt ' && size >= 16) {
            fmt = {
                format: buf.readUInt16LE(start),
                channels: buf.readUInt16LE(start + 2),
                sampleRate: buf.readUInt32LE(start + 4),
                blockAlign: buf.readUInt16LE(start + 12),
                bits: buf.readUInt16LE(start + 14),
            };
        } else if (id === 'data') {
            dataBytes = size;
        } else if (id === 'cue ' && size >= 4) {
            const count = buf.readUInt32LE(start);
            for (let i = 0; i < count; i++) {
                const o = start + 4 + i * 24;
                if (o + 24 > end) break;
                const dwName = buf.readUInt32LE(o);
                const dwPosition = buf.readUInt32LE(o + 4);
                const fcc = buf.toString('ascii', o + 8, o + 12);
                const chunkStart = buf.readUInt32LE(o + 12);
                const blockStart = buf.readUInt32LE(o + 16);
                const sampleOffset = buf.readUInt32LE(o + 20);
                let sample;
                if (fcc === 'data' && chunkStart === 0 && blockStart === 0) {
                    sample = (sampleOffset || !dwPosition) ? sampleOffset : dwPosition;
                } else {
                    sample = dwPosition;
                }
                raw.push({ id: dwName, sample: sample });
            }
        } else if (id === 'LIST' && size >= 4 && buf.toString('ascii', start, start + 4) === 'adtl') {
            let q = start + 4;
            while (q + 8 <= end) {
                const sid = buf.toString('ascii', q, q + 4);
                const ssize = buf.readUInt32LE(q + 4);
                const sstart = q + 8;
                const send = Math.min(end, sstart + ssize);
                if (sid === 'labl' && ssize >= 4) {
                    const nm = buf.readUInt32LE(sstart);
                    labels[nm] = buf.toString('utf8', sstart + 4, send).replace(/\0+$/g, '').trim();
                } else if (sid === 'ltxt' && ssize >= 20) {
                    const nm = buf.readUInt32LE(sstart);
                    regions[nm] = buf.readUInt32LE(sstart + 4);
                }
                q = sstart + ssize + (ssize & 1);
            }
        }
        pos = start + size + (size & 1);
    }

    if (!fmt || !fmt.sampleRate) throw new Error('WAV has no fmt chunk');
    const sr = fmt.sampleRate;
    const totalFrames = (dataBytes !== null && fmt.blockAlign) ? Math.floor(dataBytes / fmt.blockAlign) : 0;
    raw.sort((a, b) => a.sample - b.sample);

    const cues = raw.map((c, i) => {
        const startSample = Math.max(0, totalFrames ? Math.min(totalFrames, c.sample) : c.sample);
        let endSample;
        if (regions[c.id] !== undefined) {
            endSample = startSample + regions[c.id];
        } else if (i + 1 < raw.length) {
            endSample = raw[i + 1].sample;
        } else {
            endSample = totalFrames || startSample;
        }
        if (totalFrames) endSample = Math.min(totalFrames, endSample);
        return {
            index: i + 1,
            id: c.id,
            label: labels[c.id] || ('cue ' + (i + 1)),
            startSample: startSample,
            endSample: Math.max(startSample, endSample),
            startMs: startSample / sr * 1000,
            endMs: Math.max(startSample, endSample) / sr * 1000,
            note: 0,
            noteName: '',
        };
    });
    if (cues.length === 0) throw new Error('No cue markers found (cue + LIST/adtl) in this WAV');
    return { sampleRate: sr, channels: fmt.channels, totalFrames: totalFrames, cues: cues };
}

// ---------------------------------------------------------------------------
// Per-cue playback attributes (stored only in Live project / device presets)
// ---------------------------------------------------------------------------

function defaultCueAttrs() {
    return { mode: 'trigger', reverse: false, pitch: 0, fadeIn: 0, fadeOut: 0, warpBeats: 0 };
}

function sanitizeAttrs(src) {
    const d = defaultCueAttrs();
    if (!src || typeof src !== 'object') return d;
    d.mode = (src.mode === 'gate') ? 'gate' : 'trigger';
    d.reverse = !!src.reverse;
    const p = Number(src.pitch_semitones);
    if (Number.isFinite(p)) d.pitch = round2(clamp(p, -48, 48));
    const fi = Number(src.fade_in_ms);
    if (Number.isFinite(fi)) d.fadeIn = Math.round(clamp(fi, 0, 5000));
    const fo = Number(src.fade_out_ms);
    if (Number.isFinite(fo)) d.fadeOut = Math.round(clamp(fo, 0, 5000));
    const wb = Number(src.warp_beats);
    if (Number.isFinite(wb)) d.warpBeats = round2(clamp(wb, 0, 64));
    return d;
}

function baseName(filePath) {
    return String(filePath).split(/[\\/]/).pop();
}

// Global pitch algorithm: 0 = varispeed (rate changes pitch + duration),
// 1 = pitchshift~ (rate only changes duration; pitch comes from pitchshift~).
// Stored as pitch_mode in the project state JSON.
function parsePitchMode(raw) {
    if (raw === undefined || raw === null || raw === '') return null;
    if (typeof raw === 'string') {
        const s = raw.trim().toLowerCase();
        if (s === '1' || s === 'pitchshift' || s === 'pitchshift~' || s === 'ps') return 1;
        if (s === '0' || s === 'varispeed' || s === 'var' || s === 're-pitch' || s === 'repitch') return 0;
        return null;
    }
    const n = Number(raw);
    return Number.isFinite(n) ? (n ? 1 : 0) : null;
}

function pitchModeName(mode) {
    return parsePitchMode(mode) === 1 ? 'pitchshift' : 'varispeed';
}

const PITCH_QUALITIES = ['basic', 'good', 'better', 'best'];

// 0..3 or name ('basic'/'good'/'better'/'best') -> index, otherwise null.
function parsePitchQuality(raw) {
    if (raw === undefined || raw === null || raw === '') return null;
    if (typeof raw === 'string') {
        const s = raw.trim().toLowerCase();
        const idx = PITCH_QUALITIES.indexOf(s);
        if (idx >= 0) return idx;
        const n = Number(s);
        if (!Number.isFinite(n)) return null;
        return clamp(Math.round(n), 0, PITCH_QUALITIES.length - 1);
    }
    const n = Number(raw);
    if (!Number.isFinite(n)) return null;
    return clamp(Math.round(n), 0, PITCH_QUALITIES.length - 1);
}

function pitchQualityName(q) {
    const idx = parsePitchQuality(q);
    return PITCH_QUALITIES[idx === null ? 0 : idx];
}

// Snapshot of the attributes for pattrstorage (stored as one symbol in the Live set).
function buildProjectState(filePath, cueList, opts) {
    opts = opts || {};
    return {
        v: 1,
        source: baseName(filePath),
        pitch_mode: pitchModeName(opts.pitchMode),
        pitch_quality: pitchQualityName(opts.pitchQuality),
        cues: cueList.map((c, i) => ({
            i: i + 1,
            label: c.label,
            start_ms: round2(c.startMs),
            end_ms: round2(c.endMs),
            mode: c.mode === 'gate' ? 'gate' : 'trigger',
            reverse: !!c.reverse,
            pitch: Number(c.pitch) || 0,
            fade_in_ms: Math.max(0, Number(c.fadeIn) || 0),
            fade_out_ms: Math.max(0, Number(c.fadeOut) || 0),
            warp_beats: Math.max(0, Number(c.warpBeats) || 0),
        })),
    };
}

// JSON -> single URL-encoded Max symbol (no spaces, safe for pattr).
function encodeProjectState(state) {
    return encodeURIComponent(JSON.stringify(state));
}

function decodeProjectState(symbol) {
    try {
        const s = JSON.parse(decodeURIComponent(String(symbol)));
        if (s && s.v === 1 && Array.isArray(s.cues)) return s;
    } catch (e) {}
    return null;
}

// Merge project state attributes into cueList. Only applies when the state was saved
// for a file with the same basename. Returns number of cues that got attributes applied.
function applyProjectStateToCues(filePath, cueList, state) {
    if (!state || !Array.isArray(state.cues)) return 0;
    if (state.source && String(state.source).toLowerCase() !== baseName(filePath).toLowerCase()) return 0;
    const entries = state.cues;
    const sameLayout = entries.length === cueList.length;
    let applied = 0;
    cueList.forEach((c, i) => {
        let m = null;
        if (sameLayout && entries[i]) {
            m = entries[i];
        } else {
            m = entries.find((x) => x && (
                (x.label !== undefined && String(x.label) === String(c.label)) ||
                (Number.isFinite(Number(x.start_ms)) && Math.abs(Number(x.start_ms) - c.startMs) <= 50)
            )) || null;
        }
        if (m) {
            Object.assign(c, sanitizeAttrs({
                mode: m.mode,
                reverse: m.reverse,
                pitch_semitones: m.pitch,
                fade_in_ms: m.fade_in_ms,
                fade_out_ms: m.fade_out_ms,
                warp_beats: m.warp_beats,
            }));
            applied++;
        }
    });
    return applied;
}

// ---------------------------------------------------------------------------
// Region structural edits (add/split, merge, delete) - pure, unit-testable.
// Times stored on cues are snapped to samples so the rewritten WAV stays exact.
// ---------------------------------------------------------------------------

const MIN_REGION_MS = 100;
const MAX_CUES = 64;
const MAX_LABEL_LEN = 64;

// Normalize a typed cue label: join Max word lists, strip NUL/control chars,
// collapse whitespace, NFC-normalize Unicode and enforce a non-empty 64-char limit.
function normalizeCueLabel(raw) {
    let s;
    if (Array.isArray(raw)) s = raw.map((x) => String(x)).join(' ');
    else s = (raw === undefined || raw === null) ? '' : String(raw);
    s = s.replace(/[\u0000-\u001F\u007F]+/g, ' ');
    if (typeof s.normalize === 'function') s = s.normalize('NFC');
    s = s.replace(/\s+/g, ' ').trim();
    if (!s) return { ok: false, reason: 'empty' };
    if (Array.from(s).length > MAX_LABEL_LEN) return { ok: false, reason: 'too long' };
    return { ok: true, label: s };
}

// Rename one cue in place. Labels must be non-empty and unique (case-insensitive);
// nothing else on the cue (attributes, times, note) is touched.
function renameRegion(cueList, index, rawLabel) {
    const i = Number(index);
    if (!Number.isInteger(i) || i < 0 || i >= cueList.length) return { ok: false, reason: 'bad index' };
    const n = normalizeCueLabel(rawLabel);
    if (!n.ok) return { ok: false, reason: n.reason };
    const label = n.label;
    const key = label.toLowerCase();
    for (let j = 0; j < cueList.length; j++) {
        if (j === i) continue;
        const ex = normalizeCueLabel(cueList[j].label);
        const exLabel = ex.ok ? ex.label : String(cueList[j].label || '').trim();
        if (exLabel.toLowerCase() === key) return { ok: false, reason: 'duplicate' };
    }
    const oldLabel = cueList[i].label;
    if (String(oldLabel) === label) return { ok: true, changed: false, index: i, label: label, oldLabel: oldLabel };
    cueList[i].label = label;
    return { ok: true, changed: true, index: i, label: label, oldLabel: oldLabel };
}

function makeCue(label, startSample, endSample, sr) {
    const c = {
        index: 0,
        id: 0,
        label: String(label),
        startSample: startSample,
        endSample: endSample,
        startMs: startSample / sr * 1000,
        endMs: Math.max(startSample, endSample) / sr * 1000,
        note: 0,
        noteName: '',
    };
    return Object.assign(c, defaultCueAttrs());
}

function setCueRange(c, startSample, endSample, sr) {
    c.startSample = startSample;
    c.endSample = endSample;
    c.startMs = startSample / sr * 1000;
    c.endMs = endSample / sr * 1000;
}

function assignNotesList(cueList, base) {
    cueList.forEach((c, i) => {
        c.note = base + i;
        c.noteName = noteName(base + i);
    });
}

// Sort by start time, renumber cues/ids and reassign MIDI notes (C3 + index).
function reindexCues(cueList, baseNoteValue) {
    cueList.sort((a, b) => (a.startSample - b.startSample) || (a.endSample - b.endSample));
    const b = Number(baseNoteValue);
    const base = Number.isFinite(b) ? Math.round(b) : 60;
    cueList.forEach((c, i) => {
        c.index = i + 1;
        c.id = i + 1;
    });
    assignNotesList(cueList, base);
    return cueList;
}

function uniqueLabel(cueList, base, startAt) {
    const used = {};
    for (let i = 0; i < cueList.length; i++) used[String(cueList[i].label)] = true;
    const b = String(base || 'cue').replace(/\s+$/, '') || 'cue';
    let n = Math.max(1, Math.round(Number(startAt) || 1));
    while (used[b + ' ' + n]) n++;
    return b + ' ' + n;
}

// Double-click on waveform:
//   - inside a region at timeMs -> split into [start, t] (keeps label + attrs) and
//     [t, end] (new cue, default attrs, unique label);
//   - in a gap -> new region [t, next region start or EOF] with default attrs.
// Returns { ok, kind, index, label, startMs, endMs } or { ok:false, reason }.
function addRegionAt(cueList, timeMs, opts) {
    opts = opts || {};
    const sr = Number(opts.sampleRate);
    const t = Number(timeMs);
    const b = Number(opts.baseNote);
    const base = Number.isFinite(b) ? Math.round(b) : 60;
    const maxCues = Number.isFinite(Number(opts.maxCues)) ? Number(opts.maxCues) : MAX_CUES;
    const minMs = Number.isFinite(Number(opts.minDurationMs)) ? Number(opts.minDurationMs) : MIN_REGION_MS;
    if (!(sr > 0) || !Number.isFinite(t)) return { ok: false, reason: 'bad input' };
    if (cueList.length >= maxCues) return { ok: false, reason: 'max' };

    let totalFrames = Number(opts.totalFrames);
    if (!Number.isFinite(totalFrames) || totalFrames <= 0) {
        totalFrames = 0;
        cueList.forEach((c) => { if (c.endSample > totalFrames) totalFrames = c.endSample; });
    }
    if (totalFrames <= 0) return { ok: false, reason: 'empty' };

    const minSamples = Math.round(minMs / 1000 * sr);
    let tSample = Math.round(t / 1000 * sr);
    if (tSample < 0) tSample = 0;
    if (tSample > totalFrames) tSample = totalFrames;

    let host = null;
    for (let i = 0; i < cueList.length; i++) {
        const c = cueList[i];
        if (tSample >= c.startSample && tSample < c.endSample) { host = c; break; }
    }

    if (host) {
        if (tSample - host.startSample < minSamples || host.endSample - tSample < minSamples) {
            return { ok: false, reason: 'too short' };
        }
        const oldEnd = host.endSample;
        const newLabel = uniqueLabel(cueList, host.label, 2);
        const right = makeCue(newLabel, tSample, oldEnd, sr);
        setCueRange(host, host.startSample, tSample, sr);
        const at = cueList.indexOf(host);
        cueList.splice(at + 1, 0, right);
        reindexCues(cueList, base);
        return {
            ok: true, kind: 'split', index: cueList.indexOf(right), label: newLabel,
            startMs: right.startMs, endMs: right.endMs,
        };
    }

    let nextStart = totalFrames;
    for (let i = 0; i < cueList.length; i++) {
        const s = cueList[i].startSample;
        if (s > tSample && s < nextStart) nextStart = s;
    }
    if (nextStart - tSample < minSamples) return { ok: false, reason: 'too short' };

    const label = uniqueLabel(cueList, 'cue', 1);
    const created = makeCue(label, tSample, nextStart, sr);
    cueList.push(created);
    reindexCues(cueList, base);
    return {
        ok: true, kind: 'new', index: cueList.indexOf(created), label: label,
        startMs: created.startMs, endMs: created.endMs,
    };
}

// Remove a whole region (leaves a gap; the last region cannot be removed because
// parseWavCues requires at least one cue marker).
function removeRegionAt(cueList, index, opts) {
    opts = opts || {};
    const b = Number(opts.baseNote);
    const base = Number.isFinite(b) ? Math.round(b) : 60;
    const i = Number(index);
    if (!Number.isInteger(i) || i < 0 || i >= cueList.length) return { ok: false, reason: 'bad index' };
    if (cueList.length <= 1) return { ok: false, reason: 'last' };
    const removed = cueList.splice(i, 1)[0];
    reindexCues(cueList, base);
    return { ok: true, removed: removed, index: Math.min(i, cueList.length - 1) };
}

// Double-click on a shared boundary: merge right region into left (left keeps its
// label and attributes, end becomes right.end), like deleting a slice marker in Simpler.
function mergeBoundaryAt(cueList, timeMs, opts) {
    opts = opts || {};
    const b = Number(opts.baseNote);
    const base = Number.isFinite(b) ? Math.round(b) : 60;
    const t = Number(timeMs);
    const tol = Number.isFinite(Number(opts.toleranceMs)) ? Number(opts.toleranceMs) : 0.5;
    if (!Number.isFinite(t)) return { ok: false, reason: 'bad input' };

    let leftIdx = -1;
    let rightIdx = -1;
    let bestL = tol + 1e-9;
    let bestR = tol + 1e-9;
    for (let i = 0; i < cueList.length; i++) {
        const c = cueList[i];
        const dl = Math.abs(c.endMs - t);
        if (dl <= tol && dl < bestL) { bestL = dl; leftIdx = i; }
        const dr = Math.abs(c.startMs - t);
        if (dr <= tol && dr < bestR) { bestR = dr; rightIdx = i; }
    }
    if (leftIdx < 0 || rightIdx < 0 || leftIdx === rightIdx) return { ok: false, reason: 'no shared boundary' };
    const left = cueList[leftIdx];
    const right = cueList[rightIdx];
    if (Math.abs(left.endMs - right.startMs) > tol) return { ok: false, reason: 'no shared boundary' };
    if (rightIdx < leftIdx) return { ok: false, reason: 'no shared boundary' };

    left.endSample = right.endSample;
    left.endMs = right.endMs;
    cueList.splice(rightIdx, 1);
    reindexCues(cueList, base);
    return {
        ok: true, kind: 'merge', index: cueList.indexOf(left), removedIndex: rightIdx,
        label: left.label, endMs: left.endMs,
    };
}

// ---------------------------------------------------------------------------
// Playback math (pure helpers - unit-testable outside Max)
// ---------------------------------------------------------------------------

// Rate / direction / real-time duration for a cue given host tempo (BPM, may be null).
// pitchMode: 0/undefined = varispeed, 1 = pitchshift~.
//   varispeed : groove~ rate = warpRate * pitchFactor (pitch changes duration too)
//   pitchshift: groove~ rate = warpRate (timing / Re-Pitch warp only);
//               pitchshift~ factor = pitchFactor (pitch no longer changes duration)
function computePlayback(c, bpm, pitchMode) {
    const sourceDurMs = Math.max(1, c.endMs - c.startMs);
    const pitch = Number(c.pitch) || 0;
    const pitchFactor = Math.pow(2, pitch / 12);
    let warpRate = 1;
    const wb = Number(c.warpBeats) || 0;
    const bpmN = Number(bpm);
    if (wb > 0 && Number.isFinite(bpmN) && bpmN > 0) {
        const targetMs = wb * 60000 / bpmN;
        // varispeed (Re-Pitch style): region fills wb beats at Live tempo; clamp 0.25..4x
        warpRate = clamp(sourceDurMs / targetMs, 0.25, 4);
    }
    const psMode = parsePitchMode(pitchMode) === 1;
    let absRate;
    let pitchShiftFactor;
    if (psMode) {
        absRate = clamp(warpRate, 0.125, 8);
        pitchShiftFactor = clamp(pitchFactor, 0.125, 8);
    } else {
        absRate = clamp(warpRate * pitchFactor, 0.125, 8);
        pitchShiftFactor = 1;
    }
    const dirSign = c.reverse ? -1 : 1;
    const playDurMs = sourceDurMs / absRate;
    return {
        sourceDurMs: sourceDurMs, pitchFactor: pitchFactor, warpRate: warpRate,
        absRate: absRate, grooveRate: absRate, pitchShiftFactor: pitchShiftFactor,
        pitchMode: psMode ? 1 : 0, dirSign: dirSign, playDurMs: playDurMs,
    };
}

// Envelope breakpoints for line~: flat list [target, ms, target, ms, ...].
// Starts from current value (0 after stop): ramp to level over fadeIn, hold, ramp to 0 over fadeOut
// so the envelope reaches 0 exactly at the region end (playDurMs).
function buildEnvelope(level, playDurMs, fadeInMs, fadeOutMs) {
    const lvl = Math.max(0, Number(level) || 0);
    const dur = Math.max(0, Number(playDurMs) || 0);
    let fin = Math.max(0, Number(fadeInMs) || 0);
    let fout = Math.max(0, Number(fadeOutMs) || 0);
    if (fin + fout > dur && fin + fout > 0) {
        const s = dur / (fin + fout);
        fin *= s;
        fout *= s;
    }
    const hold = Math.max(0, dur - fin - fout);
    const out = [];
    out.push(lvl, Math.round(fin * 1000) / 1000);
    if (hold > 0) out.push(lvl, Math.round(hold * 1000) / 1000);
    out.push(0, Math.round(fout * 1000) / 1000);
    return out;
}

// ---------------------------------------------------------------------------
// Max integration
// ---------------------------------------------------------------------------

let cues = [];
let baseNote = 60;
let currentPath = null;
let selectedIdx = -1;
let pitchMode = 0; // 0 = varispeed, 1 = pitchshift~ (global, all regions)
let pitchQuality = 0; // 0 basic, 1 good, 2 better, 3 best (pitchshift~ quality)

let tempoBpm = null;
let liveSampleRate = null;
let liveSamplesPerBeat = null;

let playTimer = null;
let playGeneration = 0;
const voice = {
    playing: false,
    cueIdx: -1,
    label: '',
    dirSign: 1,
    absRate: 1,
    pitchShiftFactor: 1,
    playDurMs: 0,
    wallStart: 0,
    startMs: 0,
    endMs: 0,
    releasing: false,
    releaseWall: 0,
    releaseMs: 0,
    gateHeld: false,
    notePitch: null,
    sourceStopped: true,
};

function assignNotes() {
    assignNotesList(cues, baseNote);
}

function cueFlags(c) {
    const f = [];
    if (c.mode === 'gate') f.push('GATE');
    if (c.reverse) f.push('REV');
    if (c.pitch) f.push((c.pitch > 0 ? '+' : '') + c.pitch + 'st');
    if (c.warpBeats > 0) f.push('W' + c.warpBeats + 'b');
    return f.length ? '  [' + f.join(' ') + ']' : '';
}

function sendDisplay() {
    if (!maxAPI) return;
    maxAPI.outlet('to_ui', 'clear');
    if (!cues.length) {
        maxAPI.outlet('to_ui', 'append', 'Drop a WAV file with cue markers here');
        return;
    }
    const name = currentPath ? currentPath.split(/[\\/]/).pop() : '';
    maxAPI.outlet('to_ui', 'append', name + '  (' + cues.length + ' cues)');
    cues.forEach((c) => {
        const line = c.noteName.padEnd(4) + ' ' + c.label.padEnd(18) + ' ' + fmtTime(c.startMs) + ' - ' + fmtTime(c.endMs) + cueFlags(c);
        maxAPI.outlet('to_ui', 'append', line);
    });
}

// ---------------------------------------------------------------------------
// Dev-build test hook (ADR-0002 of ableton-live-test-harness, Windows variant).
// Enabled only when the dev patcher sends `testmode 1` at load. Reports go out as OSC
// /hook/<topic> -1 -1 <payload> to 127.0.0.1:11002 (Node dgram, no v8 needed).
// ---------------------------------------------------------------------------

const DEV_FIXTURES = { 1: 'tones.wav', 2: 'two-tones.wav', 3: 'ramp.wav' };
const FIXTURES_DIR = path.join(__dirname, 'tests', 'live', 'fixtures');
const FIXTURES_TMP = path.join(os.tmpdir(), 'cuesampler-dev-fixtures');
let devMode = false;
let hookSocket = null;

function oscStr(s) {
    const b = Buffer.from(String(s), 'utf8');
    // OSC string: bytes + NUL, padded to a multiple of 4 (total includes the NUL).
    const out = Buffer.alloc(Math.ceil((b.length + 1) / 4) * 4);
    b.copy(out, 0);
    return out;
}

function oscInt(n) {
    const b = Buffer.alloc(4);
    b.writeInt32BE(n | 0, 0);
    return b;
}

function hookReport(topic, ...args) {
    if (!devMode || !hookSocket) return;
    let tags = ',ii';
    const parts = [oscInt(-1), oscInt(-1)];
    for (const a of args) {
        if (typeof a === 'number' && Number.isInteger(a)) {
            tags += 'i';
            parts.push(oscInt(a));
        } else if (typeof a === 'number') {
            tags += 'f';
            const b = Buffer.alloc(4);
            b.writeFloatBE(a, 0);
            parts.push(b);
        } else {
            tags += 's';
            parts.push(oscStr(a));
        }
    }
    const packet = Buffer.concat([oscStr('/hook/' + topic), oscStr(tags), ...parts]);
    try {
        hookSocket.send(packet, 11002, '127.0.0.1', () => {});
    } catch (e) {}
}

function enableDevMode() {
    if (devMode) return;
    devMode = true;
    try {
        hookSocket = dgram.createSocket('udp4');
        if (hookSocket.unref) hookSocket.unref();
    } catch (e) {
        hookSocket = null;
    }
    hookReport('status', 'dev mode');
}

function sendStatus(text) {
    if (maxAPI) maxAPI.outlet('to_status', 'set', text);
    if (devMode && String(text).indexOf('> ') !== 0) hookReport('status', text);
}

function sendCueAttrs(i) {
    const c = cues[i];
    if (!c || !maxAPI) return;
    maxAPI.outlet('to_wave', 'cueattrs', i, c.mode, c.reverse ? 1 : 0, c.pitch, c.warpBeats, c.fadeIn, c.fadeOut);
}

// Full waveform refresh after structural cue edits: rebuild all regions in both
// views (docked + pop-up) while cueview keeps its current zoom / peak cache.
function sendAllCuesToWave() {
    if (!maxAPI) return;
    maxAPI.outlet('to_wave', 'clearcues');
    cues.forEach((c, i) => {
        maxAPI.outlet('to_wave', 'addcue', i, c.startMs, c.endMs, encodeURIComponent(c.label));
        sendCueAttrs(i);
    });
    maxAPI.outlet('to_wave', 'active', -1);
    maxAPI.outlet('to_wave', 'playhead', -1);
}

function sendInspector() {
    if (!maxAPI) return;
    const c = (selectedIdx >= 0 && cues[selectedIdx]) ? cues[selectedIdx] : null;
    if (!c) {
        maxAPI.outlet('to_insp', 'title', 'No cue selected');
        maxAPI.outlet('to_insp', 'nameclear', 1);
        maxAPI.outlet('to_insp', 'pitchmode', pitchMode);
        maxAPI.outlet('to_insp', 'pitchquality', pitchQuality);
        maxAPI.outlet('to_insp', 'info', '');
        maxAPI.outlet('to_insp', 'mode', 0);
        maxAPI.outlet('to_insp', 'reverse', 0);
        maxAPI.outlet('to_insp', 'pitch', 0);
        maxAPI.outlet('to_insp', 'fadein', 0);
        maxAPI.outlet('to_insp', 'fadeout', 0);
        maxAPI.outlet('to_insp', 'warp', 0);
        maxAPI.outlet('to_insp', 'warpbeats', 0);
        return;
    }
    const pb = computePlayback(c, tempoBpm, pitchMode);
    const info = 'x' + pb.absRate.toFixed(2) + (c.reverse ? ' rev' : '') + '  ' + (pb.playDurMs / 1000).toFixed(2) + ' s'
        + (tempoBpm ? '' : '  (no tempo)');
    maxAPI.outlet('to_insp', 'title', 'CUE ' + (selectedIdx + 1));
    maxAPI.outlet('to_insp', 'name', c.label);
    maxAPI.outlet('to_insp', 'pitchmode', pitchMode);
    maxAPI.outlet('to_insp', 'pitchquality', pitchQuality);
    maxAPI.outlet('to_insp', 'info', info);
    maxAPI.outlet('to_insp', 'mode', c.mode === 'gate' ? 1 : 0);
    maxAPI.outlet('to_insp', 'reverse', c.reverse ? 1 : 0);
    maxAPI.outlet('to_insp', 'pitch', c.pitch);
    maxAPI.outlet('to_insp', 'fadein', c.fadeIn);
    maxAPI.outlet('to_insp', 'fadeout', c.fadeOut);
    maxAPI.outlet('to_insp', 'warp', c.warpBeats > 0 ? 1 : 0);
    maxAPI.outlet('to_insp', 'warpbeats', c.warpBeats);
}

// Idle status line: shows the selected cue and its effective rate/duration, so the
// compact docked device (169 px) still tells you which cue the inspector edits.
function idleStatus() {
    const c = (selectedIdx >= 0 && cues[selectedIdx]) ? cues[selectedIdx] : null;
    if (!c) return cues.length ? ('ready - ' + cues.length + ' cues') : 'ready';
    const pb = computePlayback(c, tempoBpm, pitchMode);
    return 'cue ' + (selectedIdx + 1) + '/' + cues.length + '  ' + c.label
        + '  x' + pb.absRate.toFixed(2) + (c.reverse ? ' rev' : '')
        + '  ' + (pb.playDurMs / 1000).toFixed(2) + 's'
        + (tempoBpm ? '' : ' (no tempo)');
}

function selectCue(idx) {
    const i = Number(idx);
    selectedIdx = (Number.isFinite(i) && i >= 0 && i < cues.length) ? i : -1;
    if (maxAPI) maxAPI.outlet('to_wave', 'select', selectedIdx);
    sendInspector();
    if (!voice.playing) sendStatus(idleStatus());
}

function clearTimer() {
    if (playTimer) {
        clearInterval(playTimer);
        playTimer = null;
    }
}

function resetVoiceFlags() {
    voice.playing = false;
    voice.releasing = false;
    voice.gateHeld = false;
    voice.sourceStopped = true;
}

// Stop playback, optionally with a short anti-click fade on the envelope.
function stopPlayback(statusText) {
    clearTimer();
    playGeneration++;
    const wasPlaying = voice.playing;
    if (maxAPI) {
        if (wasPlaying) {
            maxAPI.outlet('to_env', 0, 3);
            const gen = playGeneration;
            setTimeout(() => {
                if (gen === playGeneration && !voice.playing && maxAPI) maxAPI.outlet('to_play', 'stop');
            }, 12);
        }
        maxAPI.outlet('to_wave', 'playhead', -1);
        if (statusText !== undefined) sendStatus(statusText);
    }
    resetVoiceFlags();
}

function finishPlayback() {
    clearTimer();
    if (maxAPI) {
        if (voice.playing && !voice.sourceStopped) maxAPI.outlet('to_play', 'stop');
        maxAPI.outlet('to_wave', 'playhead', -1);
        sendStatus(idleStatus());
    }
    resetVoiceFlags();
}

function playTick() {
    if (!maxAPI) {
        clearTimer();
        return;
    }
    if (!voice.playing) {
        clearTimer();
        return;
    }
    const now = Date.now();
    const elapsed = now - voice.wallStart;
    if (!voice.sourceStopped) {
        if (elapsed >= voice.playDurMs) {
            // The envelope reached 0 exactly at the region end (line~); the reader
            // may still be running silently, so stop it now (up to one tick late).
            maxAPI.outlet('to_play', 'stop');
            voice.sourceStopped = true;
            maxAPI.outlet('to_wave', 'playhead', -1);
            if (!voice.releasing) {
                finishPlayback();
                return;
            }
        } else {
            const raw = voice.dirSign > 0
                ? voice.startMs + voice.absRate * elapsed
                : voice.endMs - voice.absRate * elapsed;
            const pos = clamp(raw, voice.startMs, voice.endMs);
            maxAPI.outlet('to_wave', 'playhead', pos);
            if (!voice.releasing) {
                sendStatus('> ' + fmtTime(pos) + '  ' + voice.label + (voice.gateHeld ? ' [GATE]' : ''));
            }
        }
    }
    if (voice.releasing) {
        if (now >= voice.releaseWall + voice.releaseMs) finishPlayback();
    }
}

function triggerCue(idx, velocity, opts) {
    const i = Number(idx);
    const c = cues[i];
    if (!c || !maxAPI) return;
    opts = opts || {};
    const vel = clamp(Number(velocity) || 0, 0, 127);
    const pb = computePlayback(c, tempoBpm, pitchMode);
    const level = opts.fromNote ? Math.max(0.02, vel / 127) : 1;
    const fill = c.reverse ? c.endMs : c.startMs;

    clearTimer();
    playGeneration++;
    selectCue(i);

    voice.playing = true;
    voice.cueIdx = i;
    voice.label = c.label;
    voice.dirSign = pb.dirSign;
    voice.absRate = pb.absRate;
    voice.pitchShiftFactor = pb.pitchShiftFactor;
    voice.playDurMs = pb.playDurMs;
    voice.wallStart = Date.now();
    voice.startMs = c.startMs;
    voice.endMs = c.endMs;
    voice.releasing = false;
    voice.releaseMs = 0;
    voice.releaseWall = 0;
    voice.sourceStopped = false;
    voice.gateHeld = !!(c.mode === 'gate' && opts.fromNote);
    voice.notePitch = opts.fromNote ? Number(opts.notePitch) : null;

    maxAPI.outlet('to_wave', 'active', i);
    maxAPI.outlet('to_wave', 'playhead', fill);
    maxAPI.outlet('to_rate', pb.dirSign * pb.absRate);
    // Global pitch algorithm: crossfade dry (varispeed) / wet (pitchshift~) at the
    // trigger, so toggling the mode never glitches an already playing voice.
    maxAPI.outlet('to_dsp', 'pitch', pb.pitchShiftFactor);
    maxAPI.outlet('to_dsp', 'dry', pb.pitchMode ? 0 : 1, 5);
    maxAPI.outlet('to_dsp', 'wet', pb.pitchMode ? 1 : 0, 5);
    maxAPI.outlet('to_env', ...buildEnvelope(level, pb.playDurMs, c.fadeIn, c.fadeOut));
    maxAPI.outlet('to_play', fill);
    sendStatus('> ' + fmtTime(fill) + '  ' + c.label + (voice.gateHeld ? ' [GATE]' : ''));
    playTimer = setInterval(playTick, 40);
}

// MIDI note-off: in Gate mode start the release fade (fadeOut time), silence after release.
function noteOff(pitch) {
    const p = Number(pitch);
    if (!voice.playing || voice.releasing) return;
    if (!voice.gateHeld || voice.notePitch !== p) return;
    const c = cues[voice.cueIdx];
    const rel = c ? Math.max(0, Number(c.fadeOut) || 0) : 0;
    voice.gateHeld = false;
    if (!maxAPI) return;
    if (rel <= 0) {
        finishPlayback();
        return;
    }
    maxAPI.outlet('to_env', 0, rel);
    voice.releasing = true;
    voice.releaseWall = Date.now();
    voice.releaseMs = rel;
    sendStatus('> ' + voice.label + '  release ' + rel + ' ms');
}

// ---------------------------------------------------------------------------
// WAV writing (cue + LIST/adtl) - used when markers are dragged
// ---------------------------------------------------------------------------

let loadedInfo = null;   // { sampleRate, totalFrames, duration }
let pendingSave = null;
let pendingStateSave = null;
let lastSaveError = null;
let projectState = null; // last state restored from pattrstorage (Live project / preset)

function chunkBuf(id, payload) {
    const pad = (payload.length & 1) ? Buffer.from([0]) : Buffer.alloc(0);
    const head = Buffer.alloc(8);
    head.write(id, 0, 4, 'ascii');
    head.writeUInt32LE(payload.length, 4);
    return Buffer.concat([head, payload, pad]);
}

function writeWavCues(filePath, cueList) {
    const buf = fs.readFileSync(filePath);
    if (buf.length < 12 || buf.toString('ascii', 0, 4) !== 'RIFF' || buf.toString('ascii', 8, 12) !== 'WAVE') {
        throw new Error('Not a RIFF/WAVE file');
    }
    // cue chunk payload
    const cueData = Buffer.alloc(4 + cueList.length * 24);
    cueData.writeUInt32LE(cueList.length, 0);
    const adtlParts = [Buffer.from('adtl', 'ascii')];
    cueList.forEach((c, i) => {
        const nameId = i + 1;
        const start = Math.max(0, Math.round(c.startSample));
        const end = Math.max(start, Math.round(c.endSample));
        const o = 4 + i * 24;
        cueData.writeUInt32LE(nameId, o);
        cueData.writeUInt32LE(start, o + 4);
        cueData.write('data', o + 8, 4, 'ascii');
        cueData.writeUInt32LE(0, o + 12);
        cueData.writeUInt32LE(0, o + 16);
        cueData.writeUInt32LE(start, o + 20);

        const label = String(c.label || ('cue ' + nameId)).replace(/\0/g, ' ').trim() || ('cue ' + nameId);
        const labelBuf = Buffer.from(label + '\0', 'utf8');

        const lablId = Buffer.alloc(4);
        lablId.writeUInt32LE(nameId, 0);
        adtlParts.push(chunkBuf('labl', Buffer.concat([lablId, labelBuf])));

        const ltxt = Buffer.alloc(20);
        ltxt.writeUInt32LE(nameId, 0);
        ltxt.writeUInt32LE(Math.max(0, end - start), 4);
        ltxt.writeUInt32LE(0, 8);   // purpose (4 bytes, 0)
        ltxt.writeUInt16LE(0, 12);  // country
        ltxt.writeUInt16LE(0, 14);  // language
        ltxt.writeUInt16LE(0, 16);  // dialect
        ltxt.writeUInt16LE(0, 18);  // codepage
        adtlParts.push(chunkBuf('ltxt', Buffer.concat([ltxt, labelBuf])));
    });
    const cueChunk = chunkBuf('cue ', cueData);
    const adtlChunk = chunkBuf('LIST', Buffer.concat(adtlParts));

    // rebuild file: keep all chunks, drop old cue/plst/adtl, insert new after data
    const kept = [];
    let pos = 12;
    let inserted = false;
    while (pos + 8 <= buf.length) {
        const id = buf.toString('ascii', pos, pos + 4);
        const size = buf.readUInt32LE(pos + 4);
        const start = pos + 8;
        const end = start + size;
        if (end > buf.length) throw new Error('truncated WAV chunk ' + id);
        const next = end + (size & 1);
        const payload = buf.subarray(start, end);
        const isAdtl = (id === 'LIST' && size >= 4 && payload.toString('ascii', 0, 4) === 'adtl');
        if (id !== 'cue ' && id !== 'plst' && !isAdtl) {
            kept.push(chunkBuf(id, payload));
            if (id === 'data' && !inserted) {
                kept.push(cueChunk);
                kept.push(adtlChunk);
                inserted = true;
            }
        }
        pos = next;
    }
    if (!inserted) {
        kept.push(cueChunk);
        kept.push(adtlChunk);
    }
    const body = Buffer.concat(kept);
    const out = Buffer.alloc(12 + body.length);
    out.write('RIFF', 0, 4, 'ascii');
    out.writeUInt32LE(8 + body.length, 4);
    out.write('WAVE', 8, 4, 'ascii');
    body.copy(out, 12);

    // atomic replace via temp file in the same folder (no .orig backup files)
    const tmp = filePath + '.tmp';
    fs.writeFileSync(tmp, out);
    try {
        fs.renameSync(tmp, filePath);
    } catch (e) {
        try { fs.unlinkSync(tmp); } catch (e2) {}
        throw e;
    }
    return out.length;
}

// Push the current attributes to Max: route to_state -> pattr attrs_json -> pattrstorage store 1.
// pattrstorage is in Parameter Mode, so Live stores its state inside the .als / device presets.
// Also persists the global pitch_mode even when no WAV is loaded (preserving previously
// restored cue entries instead of overwriting them with an empty list).
function sendState() {
    if (!maxAPI) return;
    let state;
    if (currentPath && cues.length) {
        state = buildProjectState(currentPath, cues, {
            pitchMode: pitchMode, pitchQuality: pitchQuality,
        });
    } else {
        state = {
            v: 1,
            source: (projectState && projectState.source) || '',
            pitch_mode: pitchModeName(pitchMode),
            pitch_quality: pitchQualityName(pitchQuality),
            cues: (projectState && Array.isArray(projectState.cues)) ? projectState.cues : [],
        };
    }
    maxAPI.outlet('to_state', encodeProjectState(state));
}

function scheduleStateSave(delayMs) {
    if (pendingStateSave) clearTimeout(pendingStateSave);
    const delay = Number.isFinite(Number(delayMs)) ? Math.max(0, Number(delayMs)) : 80;
    pendingStateSave = setTimeout(() => {
        pendingStateSave = null;
        sendState();
    }, delay);
}

function scheduleSave() {
    if (pendingSave) clearTimeout(pendingSave);
    pendingSave = setTimeout(() => {
        pendingSave = null;
        if (!currentPath || !cues.length) return;
        try {
            writeWavCues(currentPath, cues);
            lastSaveError = null;
            sendState();
            sendDisplay();
            sendStatus('saved');
            if (maxAPI && maxAPI.post) maxAPI.post('CueSampler: cues saved to ' + currentPath);
        } catch (err) {
            lastSaveError = err.message;
            if (maxAPI && maxAPI.post) maxAPI.post('CueSampler: SAVE ERROR ' + err.message);
            sendStatus('save error: ' + err.message);
        }
    }, 80);
}

if (maxAPI) {
    function loadWavFile(filePath) {
        try {
            stopPlayback();
            if (pendingSave) { clearTimeout(pendingSave); pendingSave = null; }
            if (pendingStateSave) { clearTimeout(pendingStateSave); pendingStateSave = null; }
            const res = parseWavCues(String(filePath));
            cues = res.cues;
            cues.forEach((c) => Object.assign(c, defaultCueAttrs()));
            // attributes from the Live project / device preset (pattrstorage -> pattr -> state)
            const restored = applyProjectStateToCues(String(filePath), cues, projectState);
            currentPath = String(filePath);
            loadedInfo = {
                sampleRate: res.sampleRate,
                totalFrames: res.totalFrames,
                duration: res.totalFrames > 0 ? res.totalFrames / res.sampleRate : (cues.length ? cues[cues.length - 1].endMs / 1000 : 0),
            };
            assignNotes();
            selectedIdx = -1;
            maxAPI.outlet('to_wave', 'clear');
            maxAPI.outlet('to_buf', 'read', currentPath);
            maxAPI.outlet('to_wave', 'bufferchanged');
            cues.forEach((c, i) => {
                maxAPI.outlet('to_wave', 'addcue', i, c.startMs, c.endMs, encodeURIComponent(c.label));
                sendCueAttrs(i);
            });
            maxAPI.outlet('to_wave', 'active', -1);
            maxAPI.outlet('to_wave', 'playhead', -1);
            maxAPI.outlet('to_wave', 'select', -1);
            sendDisplay();
            sendInspector();
            sendState();
            sendStatus(idleStatus() + (restored > 0 ? ' (' + restored + ' attrs from project)' : ''));
        } catch (err) {
            cues = [];
            currentPath = null;
            loadedInfo = null;
            selectedIdx = -1;
            stopPlayback();
            maxAPI.outlet('to_wave', 'clear');
            maxAPI.outlet('to_wave', 'attrsClear');
            maxAPI.outlet('to_ui', 'clear');
            maxAPI.outlet('to_ui', 'append', 'ERROR: ' + err.message);
            sendInspector();
            sendStatus('error: ' + err.message);
        }
    }

    maxAPI.addHandler('parse', (filePath) => loadWavFile(String(filePath)));

    // dev-only test commands (never triggered by release builds - no testmode message there)
    maxAPI.addHandler('testmode', (v) => {
        if (Number(v)) enableDevMode();
    });

    maxAPI.addHandler('testfixture', (v) => {
        // dev builds only have the Test Fixture parameter; receiving this message enables
        // hook reporting (no startup-order dependency on the patcher's testmode message)
        enableDevMode();
        const n = Math.round(Number(v));
        const name = DEV_FIXTURES[n];
        if (!name) { hookReport('status', 'fixture: none'); return; }
        let file = path.join(FIXTURES_DIR, name);
        // Dev builds work on a temp copy so region edit tests never modify the repo fixtures.
        try {
            fs.mkdirSync(FIXTURES_TMP, { recursive: true });
            const copy = path.join(FIXTURES_TMP, name);
            fs.copyFileSync(file, copy);
            file = copy;
        } catch (e) {
            if (maxAPI.post) maxAPI.post('CueSampler dev: fixture copy failed, using original: ' + e.message);
        }
        if (maxAPI.post) maxAPI.post('CueSampler dev: loading fixture ' + file);
        loadWavFile(file);
    });

    maxAPI.addHandler('testselect', (v) => {
        enableDevMode();
        const n = Math.round(Number(v));
        if (n <= 0) { selectCue(-1); return; }
        if (n > cues.length) { hookReport('status', 'testselect: out of range ' + n); return; }
        selectCue(n - 1);
    });

    // marker dragged on the waveform: update cue times and save the WAV
    // args: <index> <startMs> <endMs>
    maxAPI.addHandler('moved', (idx, startMs, endMs) => {
        const i = Number(idx);
        if (!cues[i] || !loadedInfo) return;
        const sr = loadedInfo.sampleRate;
        const tf = loadedInfo.totalFrames;
        let ss = Math.round(Number(startMs) / 1000 * sr);
        let es = Math.round(Number(endMs) / 1000 * sr);
        if (!Number.isFinite(ss) || !Number.isFinite(es)) return;
        if (tf > 0) {
            ss = Math.max(0, Math.min(tf, ss));
            es = Math.max(0, Math.min(tf, es));
        } else {
            ss = Math.max(0, ss);
            es = Math.max(ss, es);
        }
        if (es < ss) es = ss;
        cues[i].startSample = ss;
        cues[i].endSample = es;
        cues[i].startMs = ss / sr * 1000;
        cues[i].endMs = es / sr * 1000;
        scheduleSave();
    });

    // --- region structural edits: add/split, merge boundary, delete region ---
    function regionEditStatus(reason) {
        let msg = 'edit ignored';
        if (reason === 'too short') msg += ': region too short (min ' + MIN_REGION_MS + ' ms)';
        else if (reason === 'max') msg += ': max ' + MAX_CUES + ' regions';
        else if (reason === 'last') msg += ': cannot delete the last region';
        else if (reason === 'no shared boundary') msg += ': no shared boundary (adjacent regions only)';
        else if (reason === 'no selection') msg += ': no region selected';
        else if (reason) msg += ': ' + reason;
        sendStatus(msg);
    }

    function finishRegionEdit() {
        sendAllCuesToWave();
        selectCue(selectedIdx);
        sendDisplay();
        scheduleSave();
    }

    // double-click on waveform: split region at timeMs or create a new region in a gap
    function addRegionAndRefresh(timeMs) {
        if (!currentPath || !cues.length || !loadedInfo) return false;
        const r = addRegionAt(cues, Number(timeMs), {
            sampleRate: loadedInfo.sampleRate,
            totalFrames: loadedInfo.totalFrames,
            baseNote: baseNote,
        });
        if (!r.ok) { regionEditStatus(r.reason); return false; }
        stopPlayback();
        selectedIdx = r.index;
        finishRegionEdit();
        return true;
    }
    maxAPI.addHandler('addregion', (timeMs) => addRegionAndRefresh(timeMs));

    // double-click on shared edge: merge the two adjacent regions (left keeps label/attrs)
    function mergeBoundaryAndRefresh(timeMs) {
        if (!currentPath || !cues.length || !loadedInfo) return false;
        const r = mergeBoundaryAt(cues, Number(timeMs), { baseNote: baseNote });
        if (!r.ok) { regionEditStatus(r.reason); return false; }
        stopPlayback();
        if (selectedIdx === r.removedIndex) selectedIdx = r.index;
        else if (selectedIdx > r.removedIndex) selectedIdx--;
        if (selectedIdx >= cues.length) selectedIdx = cues.length - 1;
        finishRegionEdit();
        return true;
    }
    maxAPI.addHandler('delboundary', (timeMs) => mergeBoundaryAndRefresh(timeMs));

    function deleteRegionAndRefresh(idx) {
        if (!currentPath || !cues.length || !loadedInfo) return false;
        const r = removeRegionAt(cues, idx, { baseNote: baseNote });
        if (!r.ok) { regionEditStatus(r.reason); return false; }
        stopPlayback();
        if (selectedIdx === Number(idx)) selectedIdx = Math.min(Number(idx), cues.length - 1);
        else if (selectedIdx > Number(idx)) selectedIdx--;
        if (selectedIdx >= cues.length) selectedIdx = cues.length - 1;
        if (selectedIdx < 0) selectedIdx = -1;
        finishRegionEdit();
        return true;
    }

    // Alt+double-click on a region: remove the whole region (leaves a gap)
    maxAPI.addHandler('delregion', (idx) => {
        const i = Number(idx);
        if (!Number.isInteger(i) || i < 0 || i >= cues.length) return;
        deleteRegionAndRefresh(i);
    });

    // DEL button: remove the selected region
    maxAPI.addHandler('delselected', () => {
        if (selectedIdx < 0 || !cues[selectedIdx]) { regionEditStatus('no selection'); return; }
        deleteRegionAndRefresh(selectedIdx);
    });

    // rename the selected region: updates label in both waveform views (without
    // clearing selection/active/zoom or stopping playback), cue list, inspector fields,
    // then rewrites WAV labl/ltxt and project state via scheduleSave().
    function renameCueAndRefresh(idx, rawLabel) {
        if (!currentPath || !cues.length || !loadedInfo) return false;
        const r = renameRegion(cues, Number(idx), rawLabel);
        if (!r.ok) {
            let msg = 'name ignored';
            if (r.reason === 'empty') msg += ': empty name';
            else if (r.reason === 'too long') msg += ': max ' + MAX_LABEL_LEN + ' characters';
            else if (r.reason === 'duplicate') msg += ': name already used';
            else if (r.reason === 'bad index') msg += ': no region selected';
            else msg += ': ' + r.reason;
            sendStatus(msg);
            sendInspector();
            return false;
        }
        const c = cues[r.index];
        if (!r.changed) {
            sendInspector();
            if (!voice.playing) sendStatus(idleStatus());
            return true;
        }
        if (voice.playing && voice.cueIdx === r.index) voice.label = c.label;
        if (maxAPI) maxAPI.outlet('to_wave', 'addcue', r.index, c.startMs, c.endMs, encodeURIComponent(c.label));
        sendDisplay();
        sendInspector();
        if (!voice.playing) sendStatus(idleStatus());
        scheduleSave();
        return true;
    }

    maxAPI.addHandler('rename', (...parts) => {
        if (selectedIdx < 0 || !cues[selectedIdx]) { sendStatus('name ignored: no region selected'); return; }
        renameCueAndRefresh(selectedIdx, parts);
    });

    // dev-only test command (hidden Test Edit parameter, dev build only):
    //   1 = split selected cue at its midpoint
    //   2 = delete selected cue
    //   3 = merge at the boundary after cue 1 (tests only)
    //   4 = rename selected cue (normalization/persistence test: spaces + Polish)
    maxAPI.addHandler('testedit', (v) => {
        enableDevMode();
        const cmd = Math.round(Number(v));
        if (!(cmd > 0)) return;
        if (!currentPath || !cues.length || !loadedInfo) { hookReport('status', 'testedit: no file'); return; }
        if (cmd === 1) {
            const c = cues[selectedIdx >= 0 && selectedIdx < cues.length ? selectedIdx : 0];
            if (c) addRegionAndRefresh((c.startMs + c.endMs) / 2);
        } else if (cmd === 2) {
            if (selectedIdx >= 0 && selectedIdx < cues.length) deleteRegionAndRefresh(selectedIdx);
            else hookReport('status', 'testedit: no selection');
        } else if (cmd === 3) {
            if (cues.length > 1) mergeBoundaryAndRefresh(cues[0].endMs);
            else hookReport('status', 'testedit: no boundary');
        } else if (cmd === 4) {
            if (selectedIdx >= 0 && selectedIdx < cues.length) {
                renameCueAndRefresh(selectedIdx, '  Refren  —  żółć  ');
            } else hookReport('status', 'testedit: no selection');
        }
    });

    maxAPI.addHandler('note', (pitch, velocity) => {
        const p = Number(pitch);
        const vel = Number(velocity);
        if (!vel) { // note-off: Gate release (other modes ignore it)
            noteOff(p);
            return;
        }
        const c = cues.find((x) => x.note === p);
        if (!c) return;
        triggerCue(cues.indexOf(c), vel, { fromNote: true, notePitch: p });
    });

    // click on a region in the jsui waveform view
    maxAPI.addHandler('click', (idx) => {
        const i = Number(idx);
        if (Number.isFinite(i) && i >= 0 && i < cues.length) triggerCue(i, 127, { fromNote: false });
    });

    // selection from the jsui waveform view (no playback)
    maxAPI.addHandler('select', (idx) => {
        selectCue(idx);
    });

    // inspector edits: <param> <value> apply to the selected cue
    maxAPI.addHandler('setcue', (param, value) => {
        const c = cues[selectedIdx];
        if (!c) return;
        const p = String(param);
        const v = Number(value);
        let changed = true;
        switch (p) {
            case 'mode': {
                const s = String(value).toLowerCase();
                c.mode = (v || s === 'gate' || s === 'true') ? 'gate' : 'trigger';
                break;
            }
            case 'reverse':
                c.reverse = !!v;
                break;
            case 'pitch':
                if (!Number.isFinite(v)) return;
                c.pitch = round2(clamp(v, -48, 48));
                break;
            case 'fadein':
                if (!Number.isFinite(v)) return;
                c.fadeIn = Math.round(clamp(v, 0, 5000));
                break;
            case 'fadeout':
                if (!Number.isFinite(v)) return;
                c.fadeOut = Math.round(clamp(v, 0, 5000));
                break;
            case 'warp':
                if (v) {
                    if (!(c.warpBeats > 0)) c.warpBeats = 4;
                } else {
                    c.warpBeats = 0;
                }
                break;
            case 'warpbeats':
                if (!Number.isFinite(v)) return;
                c.warpBeats = round2(clamp(v, 0, 64));
                break;
            default:
                changed = false;
        }
        if (!changed) return;
        sendCueAttrs(selectedIdx);
        sendInspector();
        scheduleStateSave();
    });

    // global pitch algorithm (0 = varispeed, 1 = pitchshift~): remembered in state,
    // applied at the next trigger so a playing voice is not interrupted.
    maxAPI.addHandler('setpitchmode', (v) => {
        const m = parsePitchMode(v);
        if (m === null) return;
        if (m === pitchMode) { sendInspector(); return; }
        pitchMode = m;
        sendInspector();
        if (!voice.playing) sendStatus(idleStatus());
        // 300 ms: let pattrstorage recall at device load deliver the saved project state
        // before writing; otherwise an initial Live parameter event could overwrite it.
        scheduleStateSave(300);
        if (maxAPI.post) maxAPI.post('CueSampler: pitch algorithm ' + pitchModeName(m));
    });

    function sendDspQuality() {
        if (maxAPI) maxAPI.outlet('to_dsp', 'quality', pitchQualityName(pitchQuality));
    }

    // global pitchshift~ quality (0 basic, 1 good, 2 better, 3 best); applies to both
    // pitchshift~ objects immediately and is stored in the project state.
    maxAPI.addHandler('setpitchquality', (v) => {
        const q = parsePitchQuality(v);
        if (q === null) return;
        if (q === pitchQuality) {
            sendDspQuality();
            sendInspector();
            return;
        }
        pitchQuality = q;
        sendDspQuality();
        sendInspector();
        if (!voice.playing) sendStatus(idleStatus());
        scheduleStateSave(300);
        if (maxAPI.post) maxAPI.post('CueSampler: pitch quality ' + pitchQualityName(q));
    });

    // attributes restored from pattrstorage (Live project / device preset): url-encoded JSON
    maxAPI.addHandler('state', (encoded) => {
        const st = decodeProjectState(encoded);
        if (!st) return;
        projectState = st;
        let uiChanged = false;
        const restoredMode = parsePitchMode(st.pitch_mode);
        if (restoredMode !== null && restoredMode !== pitchMode) {
            pitchMode = restoredMode;
            uiChanged = true;
        }
        const restoredQuality = parsePitchQuality(st.pitch_quality);
        if (restoredQuality !== null && restoredQuality !== pitchQuality) {
            pitchQuality = restoredQuality;
            sendDspQuality();
            uiChanged = true;
        }
        if (uiChanged) sendInspector();
        if (currentPath && cues.length) {
            const applied = applyProjectStateToCues(currentPath, cues, projectState);
            if (applied > 0) {
                cues.forEach((c, i) => sendCueAttrs(i));
                sendInspector();
                if (maxAPI.post) maxAPI.post('CueSampler: restored attributes from project state');
            }
        }
    });

    maxAPI.addHandler('base', (n) => {
        const v = Number(n);
        if (Number.isFinite(v)) {
            baseNote = Math.round(v);
            assignNotes();
            sendDisplay();
        }
    });

    maxAPI.addHandler('stop', () => {
        stopPlayback('ready');
    });

    // Live host tempo: plugsync~ 6th outlet = samples per beat; samplerate~ gives Live sample rate.
    maxAPI.addHandler('samplesperbeat', (v) => {
        const n = Number(v);
        if (!Number.isFinite(n) || n <= 0) return;
        liveSamplesPerBeat = n;
        updateTempo();
    });

    maxAPI.addHandler('samplerate', (v) => {
        const n = Number(v);
        if (!Number.isFinite(n) || n <= 0) return;
        liveSampleRate = n;
        updateTempo();
    });

    // Live transport state from [plugsync~] -> [change] -> "transport <0|1>"
    // 0 = host transport stopped/paused -> stop cue playback
    maxAPI.addHandler('transport', (state) => {
        if (maxAPI.post) maxAPI.post('CueSampler: transport ' + state);
        if (Number(state) === 0) {
            if (voice.playing) stopPlayback(idleStatus());
        }
    });

    // Live sends CC123 (All Notes Off) when Stop is pressed - also when the transport
    // was already stopped (no 1->0 transport change then), so this is a second trigger.
    maxAPI.addHandler('cc123', () => {
        if (maxAPI.post) maxAPI.post('CueSampler: CC123 (All Notes Off)');
        if (voice.playing) stopPlayback(idleStatus());
    });
}

function updateTempo() {
    if (liveSampleRate && liveSamplesPerBeat && liveSamplesPerBeat > 0) {
        // Measured on Live 12.4.17 (Win, M4L plugsync~ 6th outlet): the value is already BPM
        // (e.g. 97 at 97 BPM), although the Max reference describes samples per beat. Older /
        // other hosts may send samples per beat (>= ~1000 at real audio rates); detect both.
        if (liveSamplesPerBeat < 1000) {
            tempoBpm = liveSamplesPerBeat;
        } else {
            tempoBpm = 60 * liveSampleRate / liveSamplesPerBeat;
        }
    } else {
        tempoBpm = null;
    }
    if (devMode) {
        hookReport('tempo', Number(liveSampleRate) || 0, Number(liveSamplesPerBeat) || 0,
            tempoBpm ? Number(tempoBpm) : 0);
    }
    if (maxAPI) sendInspector();
}

module.exports = {
    parseWavCues,
    noteName,
    writeWavCues,
    defaultCueAttrs,
    sanitizeAttrs,
    computePlayback,
    buildEnvelope,
    buildProjectState,
    encodeProjectState,
    decodeProjectState,
    applyProjectStateToCues,
    makeCue,
    setCueRange,
    assignNotesList,
    reindexCues,
    uniqueLabel,
    addRegionAt,
    removeRegionAt,
    mergeBoundaryAt,
    normalizeCueLabel,
    renameRegion,
    parsePitchMode,
    pitchModeName,
    parsePitchQuality,
    pitchQualityName,
    PITCH_QUALITIES,
    MIN_REGION_MS,
    MAX_CUES,
    MAX_LABEL_LEN,
};
