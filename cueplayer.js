/*
 * cueplayer.js - Node for Max script for the CuePlayer Max for Live device.
 *
 * Reads standard WAV cue chunks (`cue ` + `LIST(adtl)` labl/ltxt) and drives
 * a stereo `play~` + `buffer~ cueaudio 2` pair in the patcher.
 *
 * Messages from Max (inlet):
 *   parse <path>      - parse cue markers from WAV, load it into buffer~, refresh display
 *   note <pitch> <vel>- MIDI note: trigger the cue mapped to pitch (base + index)
 *   base <midi>       - set MIDI note of first cue (default 60 = C3 in Ableton)
 *   stop              - stop playback
 *
 * Messages to Max (outlet, routed by [route to_ui to_play to_buf]):
 *   to_buf  read <path>
 *   to_play stop | start <start_ms> <end_ms>
 *   to_ui   clear | append <line>
 */

const fs = require('fs');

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
// Max integration
// ---------------------------------------------------------------------------

let cues = [];
let baseNote = 60;
let currentPath = null;

let playTimer = null;
let playing = false;
let playLabel = '';
let playStartMs = 0;
let playEndMs = 0;
let playStartWall = 0;

function assignNotes() {
    cues.forEach((c, i) => {
        c.note = baseNote + i;
        c.noteName = noteName(c.note);
    });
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
        const line = c.noteName.padEnd(4) + ' ' + c.label.padEnd(18) + ' ' + fmtTime(c.startMs) + ' - ' + fmtTime(c.endMs);
        maxAPI.outlet('to_ui', 'append', line);
    });
}

function sendStatus(text) {
    if (maxAPI) maxAPI.outlet('to_status', 'set', text);
}

function clearTimer() {
    if (playTimer) {
        clearInterval(playTimer);
        playTimer = null;
    }
}

function stopPlayback(statusText) {
    clearTimer();
    if (maxAPI) {
        // Only send stop if something is actually playing: play~ can drop a `start`
        // that arrives within ~20 ms after a `stop` (known Max quirk).
        if (playing) maxAPI.outlet('to_play', 'stop');
        maxAPI.outlet('to_wave', 'playhead', -1);
        if (statusText !== undefined) sendStatus(statusText);
    }
    playing = false;
}

function playTick() {
    if (!maxAPI) {
        clearTimer();
        return;
    }
    const pos = playStartMs + (Date.now() - playStartWall);
    if (pos >= playEndMs) {
        // play~ stops by itself at the end time passed to `start` - do NOT send `stop` here,
        // so a quick next trigger is never swallowed by the stop/start race.
        clearTimer();
        playing = false;
        maxAPI.outlet('to_wave', 'playhead', -1);
        sendStatus('ready');
        return;
    }
    maxAPI.outlet('to_wave', 'playhead', pos);
    sendStatus('> ' + fmtTime(pos) + '  ' + playLabel);
}

function triggerCue(idx) {
    const i = Number(idx);
    const c = cues[i];
    if (!c || !maxAPI) return;
    clearTimer();
    // No `stop` before `start`: play~ may lose a `start` sent right after `stop`.
    // `start <ms> <endMs>` repositions and starts playback in one message.
    playing = true;
    maxAPI.outlet('to_wave', 'active', i);
    playStartMs = c.startMs;
    playEndMs = c.endMs;
    playLabel = c.label;
    playStartWall = Date.now();
    maxAPI.outlet('to_play', 'start', c.startMs, c.endMs);
    maxAPI.outlet('to_wave', 'playhead', c.startMs);
    sendStatus('> ' + fmtTime(c.startMs) + '  ' + c.label);
    playTimer = setInterval(playTick, 40);
}

// ---------------------------------------------------------------------------
// WAV writing (cue + LIST/adtl) and sidecar update - used when markers are dragged
// ---------------------------------------------------------------------------

let loadedInfo = null;   // { sampleRate, totalFrames, duration }
let pendingSave = null;
let lastSaveError = null;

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

function writeSidecar(filePath, cueList) {
    if (!loadedInfo) return;
    const sr = loadedInfo.sampleRate;
    const payload = {
        source: filePath.split(/[\\/]/).pop(),
        generated: new Date().toISOString().slice(0, 19),
        sample_rate: sr,
        frames: loadedInfo.totalFrames,
        duration: loadedInfo.duration,
        base_note: baseNote,
        cues: cueList.map((c, i) => ({
            index: i + 1,
            note: c.note !== undefined && c.note !== 0 ? c.note : baseNote + i,
            note_name: noteName(c.note !== undefined && c.note !== 0 ? c.note : baseNote + i),
            label: c.label,
            start: Number((c.startSample / sr).toFixed(4)),
            end: Number((c.endSample / sr).toFixed(4)),
            start_sample: c.startSample,
            end_sample: c.endSample,
        })),
    };
    const sp = filePath.replace(/\.wav$/i, '.cues.json');
    if (sp !== filePath) fs.writeFileSync(sp, JSON.stringify(payload, null, 2), 'utf8');
}

function scheduleSave() {
    if (pendingSave) clearTimeout(pendingSave);
    pendingSave = setTimeout(() => {
        pendingSave = null;
        if (!currentPath || !cues.length) return;
        try {
            writeWavCues(currentPath, cues);
            writeSidecar(currentPath, cues);
            lastSaveError = null;
            sendDisplay();
            sendStatus('saved');
            if (maxAPI && maxAPI.post) maxAPI.post('CuePlayer: cues saved to ' + currentPath);
        } catch (err) {
            lastSaveError = err.message;
            if (maxAPI && maxAPI.post) maxAPI.post('CuePlayer: SAVE ERROR ' + err.message);
            sendStatus('save error: ' + err.message);
        }
    }, 80);
}

if (maxAPI) {
    maxAPI.addHandler('parse', (filePath) => {
        try {
            stopPlayback();
            if (pendingSave) { clearTimeout(pendingSave); pendingSave = null; }
            const res = parseWavCues(String(filePath));
            cues = res.cues;
            currentPath = String(filePath);
            loadedInfo = {
                sampleRate: res.sampleRate,
                totalFrames: res.totalFrames,
                duration: res.totalFrames > 0 ? res.totalFrames / res.sampleRate : (cues.length ? cues[cues.length - 1].endMs / 1000 : 0),
            };
            assignNotes();
            maxAPI.outlet('to_wave', 'clear');
            maxAPI.outlet('to_buf', 'read', currentPath);
            maxAPI.outlet('to_wave', 'bufferchanged');
            cues.forEach((c, i) => {
                maxAPI.outlet('to_wave', 'addcue', i, c.startMs, c.endMs, encodeURIComponent(c.label));
            });
            maxAPI.outlet('to_wave', 'active', -1);
            maxAPI.outlet('to_wave', 'playhead', -1);
            sendDisplay();
            sendStatus('ready - ' + cues.length + ' cues');
        } catch (err) {
            cues = [];
            currentPath = null;
            loadedInfo = null;
            stopPlayback();
            maxAPI.outlet('to_wave', 'clear');
            maxAPI.outlet('to_ui', 'clear');
            maxAPI.outlet('to_ui', 'append', 'ERROR: ' + err.message);
            sendStatus('error: ' + err.message);
        }
    });

    // marker dragged on the waveform: update cue times and save the WAV (+ sidecar)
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

    maxAPI.addHandler('note', (pitch, velocity) => {
        const vel = Number(velocity);
        if (!vel) return; // ignore note-off: a cue plays its whole section
        const c = cues.find((x) => x.note === Number(pitch));
        if (!c) return;
        triggerCue(cues.indexOf(c));
    });

    // click on a region in the jsui waveform view
    maxAPI.addHandler('click', (idx) => {
        const i = Number(idx);
        if (Number.isFinite(i) && i >= 0 && i < cues.length) triggerCue(i);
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

    // Live transport state from [plugsync~] -> [change] -> "transport <0|1>"
    // 0 = host transport stopped/paused -> stop cue playback
    maxAPI.addHandler('transport', (state) => {
        if (maxAPI.post) maxAPI.post('CuePlayer: transport ' + state);
        if (Number(state) === 0) {
            if (playing) stopPlayback('ready');
        }
    });

    // Live sends CC123 (All Notes Off) when Stop is pressed - also when the transport
    // was already stopped (no 1->0 transport change then), so this is a second trigger.
    maxAPI.addHandler('cc123', () => {
        if (maxAPI.post) maxAPI.post('CuePlayer: CC123 (All Notes Off)');
        if (playing) stopPlayback('ready');
    });
}

module.exports = { parseWavCues, noteName, writeWavCues };
