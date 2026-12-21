/*
 * Headless tests for cuesampler.js (pure logic, no Max needed).
 * Run:  node devices/CueSampler/test_cuesampler.js   (or: python tools/test_all.py)
 */
const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const cp = require(path.join(__dirname, 'cuesampler.js'));

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'cuesampler_test_'));

// ---- computePlayback ----
let c = { startMs: 1000, endMs: 2000, pitch: 0, reverse: false, warpBeats: 0 };
let pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.absRate, 1); assert.strictEqual(pb.dirSign, 1); assert.strictEqual(pb.playDurMs, 1000);
c.pitch = 12; pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.absRate, 2); assert.strictEqual(pb.playDurMs, 500);
c.pitch = -12; pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.absRate, 0.5); assert.strictEqual(pb.playDurMs, 2000);
c.pitch = 0.5; pb = cp.computePlayback(c, 120);
assert(Math.abs(pb.pitchFactor - Math.pow(2, 0.5 / 12)) < 1e-12);
c.pitch = 0; c.reverse = true; pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.dirSign, -1); assert.strictEqual(pb.playDurMs, 1000);
c.reverse = false; c.warpBeats = 4; pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.warpRate, 0.5); assert.strictEqual(pb.playDurMs, 2000);
c.warpBeats = 1; c.startMs = 0; c.endMs = 5000; pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.warpRate, 4); assert.strictEqual(pb.playDurMs, 1250);
pb = cp.computePlayback(c, null); assert.strictEqual(pb.warpRate, 1);
c.pitch = 48; c.warpBeats = 0; pb = cp.computePlayback(c, 120);
assert.strictEqual(pb.absRate, 8);

// ---- pitchshift~ mode: pitch independent of duration; warp stays Re-Pitch rate ----
assert.strictEqual(cp.parsePitchMode(0), 0);
assert.strictEqual(cp.parsePitchMode(1), 1);
assert.strictEqual(cp.parsePitchMode('pitchshift'), 1);
assert.strictEqual(cp.parsePitchMode('pitchshift~'), 1);
assert.strictEqual(cp.parsePitchMode('varispeed'), 0);
assert.strictEqual(cp.parsePitchMode('var'), 0);
assert.strictEqual(cp.parsePitchMode(undefined), null);
assert.strictEqual(cp.parsePitchMode('bogus'), null);
assert.strictEqual(cp.pitchModeName(1), 'pitchshift');
assert.strictEqual(cp.pitchModeName(0), 'varispeed');
assert.strictEqual(cp.parsePitchQuality(0), 0);
assert.strictEqual(cp.parsePitchQuality(3), 3);
assert.strictEqual(cp.parsePitchQuality('basic'), 0);
assert.strictEqual(cp.parsePitchQuality('GOOD'), 1);
assert.strictEqual(cp.parsePitchQuality('better'), 2);
assert.strictEqual(cp.parsePitchQuality('best'), 3);
assert.strictEqual(cp.parsePitchQuality('2'), 2);
assert.strictEqual(cp.parsePitchQuality(99), 3);
assert.strictEqual(cp.parsePitchQuality(-5), 0);
assert.strictEqual(cp.parsePitchQuality(undefined), null);
assert.strictEqual(cp.parsePitchQuality('bogus'), null);
assert.strictEqual(cp.pitchQualityName(2), 'better');
assert.strictEqual(cp.pitchQualityName('best'), 'best');
assert.strictEqual(cp.pitchQualityName(null), 'basic');

let psCue = { startMs: 1000, endMs: 2000, pitch: 12, reverse: false, warpBeats: 0 };
let psPb = cp.computePlayback(psCue, 120, 1);
assert.strictEqual(psPb.pitchMode, 1);
assert.strictEqual(psPb.absRate, 1);
assert.strictEqual(psPb.grooveRate, 1);
assert.strictEqual(psPb.pitchShiftFactor, 2);
assert.strictEqual(psPb.playDurMs, 1000);
psCue.pitch = -12; psPb = cp.computePlayback(psCue, 120, 1);
assert.strictEqual(psPb.absRate, 1);
assert.strictEqual(psPb.pitchShiftFactor, 0.5);
assert.strictEqual(psPb.playDurMs, 1000);
psCue.pitch = 12; psCue.reverse = true; psPb = cp.computePlayback(psCue, 120, 1);
assert.strictEqual(psPb.dirSign, -1);
assert.strictEqual(psPb.absRate, 1);
assert.strictEqual(psPb.pitchShiftFactor, 2);
assert.strictEqual(psPb.playDurMs, 1000);
psCue.reverse = false; psCue.warpBeats = 4; psCue.startMs = 0; psCue.endMs = 1000;
psPb = cp.computePlayback(psCue, 120, 1);
assert.strictEqual(psPb.warpRate, 0.5);
assert.strictEqual(psPb.absRate, 0.5);
assert.strictEqual(psPb.pitchShiftFactor, 2);
assert.strictEqual(psPb.playDurMs, 2000);
let vsPb = cp.computePlayback(psCue, 120, 0);
assert.strictEqual(vsPb.warpRate, 0.5);
assert.strictEqual(vsPb.absRate, 1);
assert.strictEqual(vsPb.pitchShiftFactor, 1);
assert.strictEqual(vsPb.playDurMs, 1000);
psCue.warpBeats = 0; psCue.pitch = 48; psPb = cp.computePlayback(psCue, 120, 1);
assert.strictEqual(psPb.pitchShiftFactor, 8);
psCue.pitch = -48; psPb = cp.computePlayback(psCue, 120, 1);
assert.strictEqual(psPb.pitchShiftFactor, 0.125);
psCue.pitch = 0; psPb = cp.computePlayback(psCue, 120, 'pitchshift');
assert.strictEqual(psPb.absRate, 1);
assert.strictEqual(psPb.pitchShiftFactor, 1);
assert.strictEqual(psPb.playDurMs, 1000);
assert.strictEqual(cp.computePlayback(psCue, 120, 'varispeed').pitchMode, 0);

// ---- buildEnvelope ----
let e = cp.buildEnvelope(0.5, 1000, 10, 100);
assert.deepStrictEqual(e, [0.5, 10, 0.5, 890, 0, 100]);
e = cp.buildEnvelope(1, 1000, 800, 800);
assert.deepStrictEqual(e, [1, 500, 0, 500]);
e = cp.buildEnvelope(0.8, 500, 0, 0);
assert.deepStrictEqual(e, [0.8, 0, 0.8, 500, 0, 0]);
e = cp.buildEnvelope(0.8, 500, 0, 100);
assert.deepStrictEqual(e, [0.8, 0, 0.8, 400, 0, 100]);
e = cp.buildEnvelope(1, 100, 0, 500);
assert.deepStrictEqual(e, [1, 0, 0, 100]);
function total(env) { let t = 0; for (let i = 1; i < env.length; i += 2) t += env[i]; return t; }
assert(Math.abs(total(cp.buildEnvelope(0.7, 1234.5, 20, 300)) - 1234.5) < 1e-6);
assert(Math.abs(total(cp.buildEnvelope(0.7, 75, 50, 50)) - 75) < 1e-6);

// ---- sanitizeAttrs ----
let a = cp.sanitizeAttrs({ mode: 'gate', reverse: 1, pitch_semitones: 3.456, fade_in_ms: 9000, fade_out_ms: -5, warp_beats: 100 });
assert.deepStrictEqual(a, { mode: 'gate', reverse: true, pitch: 3.46, fadeIn: 5000, fadeOut: 0, warpBeats: 64 });
assert.deepStrictEqual(cp.sanitizeAttrs(null), { mode: 'trigger', reverse: false, pitch: 0, fadeIn: 0, fadeOut: 0, warpBeats: 0 });

// ---- WAV cue write/parse roundtrip ----
const wav = path.join(tmp, 'test.wav');
const sr = 48000, frames = sr * 2;
const data = Buffer.alloc(frames * 4);
for (let i = 0; i < frames; i++) { const v = Math.round(Math.sin(i / 20) * 8000); data.writeInt16LE(v, i * 4); data.writeInt16LE(v, i * 4 + 2); }
const hdr = Buffer.alloc(44);
hdr.write('RIFF', 0, 'ascii'); hdr.writeUInt32LE(36 + data.length, 4); hdr.write('WAVE', 8, 'ascii');
hdr.write('fmt ', 12, 'ascii'); hdr.writeUInt32LE(16, 16); hdr.writeUInt16LE(1, 20); hdr.writeUInt16LE(2, 22);
hdr.writeUInt32LE(sr, 24); hdr.writeUInt32LE(sr * 4, 28); hdr.writeUInt16LE(4, 32); hdr.writeUInt16LE(16, 34);
hdr.write('data', 36, 'ascii'); hdr.writeUInt32LE(data.length, 40);
fs.writeFileSync(wav, Buffer.concat([hdr, data]));

const cueList = [
    { label: 'kick', startSample: 0, endSample: 24000 },
    { label: 'snare 2 + fx', startSample: 24000, endSample: 48000 },
    { label: 'hat / żółć', startSample: 60000, endSample: 96000 },
];
cp.writeWavCues(wav, cueList);
let res = cp.parseWavCues(wav);
assert.strictEqual(res.cues.length, 3);
assert.strictEqual(res.cues[1].label, 'snare 2 + fx');
assert.strictEqual(res.cues[2].label, 'hat / żółć');
assert.strictEqual(Math.round(res.cues[1].startMs), 500);
assert.strictEqual(Math.round(res.cues[2].endMs), 2000);

// ---- project state: build -> encode -> decode -> apply ----
res.cues.forEach(x => Object.assign(x, cp.defaultCueAttrs()));
res.cues[1].mode = 'gate'; res.cues[1].reverse = true; res.cues[1].pitch = -5.5;
res.cues[1].fadeIn = 12; res.cues[1].fadeOut = 80; res.cues[1].warpBeats = 2;
const st = cp.buildProjectState(wav, res.cues);
assert.strictEqual(st.v, 1);
assert.strictEqual(st.source, 'test.wav');
assert.strictEqual(st.pitch_mode, 'varispeed');
assert.strictEqual(st.pitch_quality, 'basic');
assert.strictEqual(st.cues.length, 3);
assert.strictEqual(st.cues[1].mode, 'gate');
assert.strictEqual(st.cues[1].reverse, true);
assert.strictEqual(st.cues[1].pitch, -5.5);
assert.strictEqual(st.cues[1].fade_in_ms, 12);
assert.strictEqual(st.cues[1].fade_out_ms, 80);
assert.strictEqual(st.cues[1].warp_beats, 2);
assert.strictEqual(st.cues[0].mode, 'trigger');
assert.strictEqual(st.cues[2].label, 'hat / żółć');

const encoded = cp.encodeProjectState(st);
assert(!/\s/.test(encoded), 'encoded state must be a single Max symbol (no whitespace)');
assert(/^[A-Za-z0-9%._!~*'()\-]+$/.test(encoded));
const decoded = cp.decodeProjectState(encoded);
assert.deepStrictEqual(decoded, JSON.parse(JSON.stringify(st)));
assert.strictEqual(cp.decodeProjectState('not-valid'), null);
assert.strictEqual(cp.decodeProjectState(encoded + '%'), null);

// fresh parse + apply same layout (by index)
let res2 = cp.parseWavCues(wav);
res2.cues.forEach(x => Object.assign(x, cp.defaultCueAttrs()));
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, decoded), 3);
assert.strictEqual(res2.cues[1].mode, 'gate');
assert.strictEqual(res2.cues[1].reverse, true);
assert.strictEqual(res2.cues[1].pitch, -5.5);
assert.strictEqual(res2.cues[1].fadeOut, 80);
assert.strictEqual(res2.cues[1].warpBeats, 2);
assert.strictEqual(res2.cues[0].fadeIn, 0);

// same basename from another folder -> applies
assert.strictEqual(cp.applyProjectStateToCues('D:/other/dir/TEST.WAV', res2.cues, decoded), 3);

// different file -> state must NOT be applied
res2.cues.forEach(x => Object.assign(x, cp.defaultCueAttrs()));
const otherSt = JSON.parse(JSON.stringify(decoded)); otherSt.source = 'other.wav';
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, otherSt), 0);
assert.strictEqual(res2.cues[1].mode, 'trigger');
assert.strictEqual(res2.cues[1].pitch, 0);

// global pitch mode/quality in state (including empty-cue state before any WAV is loaded)
const psState = cp.buildProjectState(wav, res.cues, { pitchMode: 1, pitchQuality: 2 });
assert.strictEqual(psState.pitch_mode, 'pitchshift');
assert.strictEqual(psState.pitch_quality, 'better');
const psDecoded = cp.decodeProjectState(cp.encodeProjectState(psState));
assert.strictEqual(psDecoded.pitch_mode, 'pitchshift');
assert.strictEqual(psDecoded.pitch_quality, 'better');
const emptyPsState = { v: 1, source: '', pitch_mode: 'pitchshift', pitch_quality: 'best', cues: [] };
const emptyDecoded = cp.decodeProjectState(cp.encodeProjectState(emptyPsState));
assert.strictEqual(emptyDecoded.pitch_mode, 'pitchshift');
assert.strictEqual(emptyDecoded.pitch_quality, 'best');
assert.strictEqual(emptyDecoded.cues.length, 0);
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, emptyDecoded), 0);

// null state / malformed
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, null), 0);
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, { v: 1 }), 0);

// different layout (fewer entries): match by label
res2.cues.forEach(x => Object.assign(x, cp.defaultCueAttrs()));
const st2 = { v: 1, source: 'test.wav', cues: [
    { label: 'hat / żółć', mode: 'gate', pitch: 7 },
    { label: 'kick', reverse: true },
] };
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, st2), 2);
assert.strictEqual(res2.cues[2].mode, 'gate');
assert.strictEqual(res2.cues[2].pitch, 7);
assert.strictEqual(res2.cues[0].reverse, true);
assert.strictEqual(res2.cues[1].mode, 'trigger');

// different layout: match by start_ms (±50 ms tolerance)
res2.cues.forEach(x => Object.assign(x, cp.defaultCueAttrs()));
const st3 = { v: 1, source: 'test.wav', cues: [
    { label: 'renamed', start_ms: 520, fade_out_ms: 33 },
    { label: 'x', start_ms: 1270, warp_beats: 4 },
] };
assert.strictEqual(cp.applyProjectStateToCues(wav, res2.cues, st3), 2);
assert.strictEqual(res2.cues[1].fadeOut, 33);
assert.strictEqual(res2.cues[2].warpBeats, 4);

// ---- region structural edits: add/split, merge boundary, remove ----
const SR2 = 48000;

// split inside a region: left keeps label + attrs, right gets defaults + unique label
let editCues = cp.parseWavCues(wav).cues;
editCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
editCues[1].mode = 'gate'; editCues[1].reverse = true; editCues[1].pitch = 7;
editCues[1].fadeIn = 20; editCues[1].fadeOut = 30; editCues[1].warpBeats = 2;
let addRes = cp.addRegionAt(editCues, 750, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 });
assert.strictEqual(addRes.ok, true);
assert.strictEqual(addRes.kind, 'split');
assert.strictEqual(addRes.index, 2);
assert.strictEqual(addRes.label, 'snare 2 + fx 2');
assert.strictEqual(editCues.length, 4);
assert.strictEqual(editCues[1].label, 'snare 2 + fx');
assert.strictEqual(editCues[1].startSample, 24000);
assert.strictEqual(editCues[1].endSample, 36000);
assert.strictEqual(Math.round(editCues[1].endMs), 750);
assert.strictEqual(editCues[1].mode, 'gate');
assert.strictEqual(editCues[1].reverse, true);
assert.strictEqual(editCues[1].pitch, 7);
assert.strictEqual(editCues[1].fadeIn, 20);
assert.strictEqual(editCues[1].warpBeats, 2);
assert.strictEqual(editCues[2].startSample, 36000);
assert.strictEqual(editCues[2].endSample, 48000);
assert.strictEqual(editCues[2].mode, 'trigger');
assert.strictEqual(editCues[2].reverse, false);
assert.strictEqual(editCues[2].pitch, 0);
assert.strictEqual(editCues[2].fadeIn, 0);
assert.strictEqual(editCues[2].warpBeats, 0);
assert.deepStrictEqual(editCues.map((x) => x.note), [60, 61, 62, 63]);
assert.deepStrictEqual(editCues.map((x) => x.index), [1, 2, 3, 4]);
assert.strictEqual(editCues[3].label, 'hat / żółć');

// split too close to an edge is rejected and leaves cues unchanged
let beforeCues = JSON.stringify(editCues);
let shortRes = cp.addRegionAt(editCues, 40, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 });
assert.strictEqual(shortRes.ok, false);
assert.strictEqual(shortRes.reason, 'too short');
assert.strictEqual(JSON.stringify(editCues), beforeCues);
shortRes = cp.addRegionAt(editCues, 940, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 }); // 5 ms before cue3 end at 1000? inside cue at 500-750 now
assert.strictEqual(shortRes.ok, false);

// new region in a gap: [t, next region start], default attrs, unique 'cue N' label
let gapCues = cp.parseWavCues(wav).cues; // kick 0-500, snare 500-1000, hat 1250-2000 (gap 1000-1250)
gapCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
let gapRes = cp.addRegionAt(gapCues, 1050, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 });
assert.strictEqual(gapRes.ok, true);
assert.strictEqual(gapRes.kind, 'new');
assert.strictEqual(gapRes.label, 'cue 1');
assert.strictEqual(gapRes.startMs, 1050);
assert.strictEqual(gapRes.endMs, 1250);
assert.strictEqual(gapCues.length, 4);
assert.strictEqual(gapCues[gapRes.index].mode, 'trigger');
assert.deepStrictEqual(gapCues.map((x) => x.note), [60, 61, 62, 63]);

// gap too short (to next region / EOF) is rejected
let gapShortCues = cp.parseWavCues(wav).cues;
let gapShort = cp.addRegionAt(gapShortCues, 1180, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 });
assert.strictEqual(gapShort.ok, false);
assert.strictEqual(gapShort.reason, 'too short');
assert.strictEqual(gapShortCues.length, 3);

// gap after the last region extends to EOF
let eofCues = [cp.makeCue('first', 0, 48000, SR2), cp.makeCue('second', 72000, 84000, SR2)];
let eofRes = cp.addRegionAt(eofCues, 1800, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 });
assert.strictEqual(eofRes.ok, true);
assert.strictEqual(eofRes.startMs, 1800);
assert.strictEqual(eofRes.endMs, 2000);
assert.strictEqual(eofCues.length, 3);

// max region cap (64 total, like Simpler) can be exercised with a custom limit
assert.strictEqual(cp.MAX_CUES, 64);
let capped = cp.parseWavCues(wav).cues;
let capRes = cp.addRegionAt(capped, 750, { sampleRate: SR2, totalFrames: SR2 * 2, maxCues: 3 });
assert.strictEqual(capRes.ok, false);
assert.strictEqual(capRes.reason, 'max');
assert.strictEqual(capped.length, 3);

// remove region leaves a gap, reindexes and reassigns notes
let delCues = cp.parseWavCues(wav).cues;
delCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
let delRes = cp.removeRegionAt(delCues, 1, { baseNote: 60 });
assert.strictEqual(delRes.ok, true);
assert.strictEqual(delRes.removed.label, 'snare 2 + fx');
assert.strictEqual(delCues.length, 2);
assert.strictEqual(delCues[0].label, 'kick');
assert.strictEqual(delCues[1].label, 'hat / żółć');
assert.strictEqual(delCues[0].endSample, 24000);
assert.strictEqual(delCues[1].startSample, 60000);
assert.deepStrictEqual(delCues.map((x) => x.note), [60, 61]);
assert.strictEqual(cp.removeRegionAt(delCues, 5).ok, false);
const oneCue = [cp.makeCue('only', 0, 48000, SR2)];
let lastRes = cp.removeRegionAt(oneCue, 0, { baseNote: 60 });
assert.strictEqual(lastRes.ok, false);
assert.strictEqual(lastRes.reason, 'last');
assert.strictEqual(oneCue.length, 1);

// merge at a shared boundary: right region is absorbed by left (label + attrs kept)
let mergeCues = cp.parseWavCues(wav).cues;
mergeCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
mergeCues[0].mode = 'gate'; mergeCues[0].pitch = -3;
mergeCues[1].reverse = true;
let mergeRes = cp.mergeBoundaryAt(mergeCues, 500, { baseNote: 60 });
assert.strictEqual(mergeRes.ok, true);
assert.strictEqual(mergeRes.kind, 'merge');
assert.strictEqual(mergeRes.index, 0);
assert.strictEqual(mergeRes.removedIndex, 1);
assert.strictEqual(mergeCues.length, 2);
assert.strictEqual(mergeCues[0].label, 'kick');
assert.strictEqual(mergeCues[0].startSample, 0);
assert.strictEqual(mergeCues[0].endSample, 48000);
assert.strictEqual(Math.round(mergeCues[0].endMs), 1000);
assert.strictEqual(mergeCues[0].mode, 'gate');
assert.strictEqual(mergeCues[0].pitch, -3);
assert.strictEqual(mergeCues[0].reverse, false); // right region's attrs are not inherited
assert.strictEqual(mergeCues[1].label, 'hat / żółć');
assert.deepStrictEqual(mergeCues.map((x) => x.note), [60, 61]);

// merge tolerates a sub-0.5 ms difference from pixel->ms but rejects an unshared edge
let mergeCues2 = cp.parseWavCues(wav).cues;
assert.strictEqual(cp.mergeBoundaryAt(mergeCues2, 500.4, { baseNote: 60 }).ok, true);
let mergeCues3 = cp.parseWavCues(wav).cues;
let noMerge = cp.mergeBoundaryAt(mergeCues3, 1000, { baseNote: 60 }); // cue2 end, next cue starts at 1250
assert.strictEqual(noMerge.ok, false);
assert.strictEqual(noMerge.reason, 'no shared boundary');
assert.strictEqual(mergeCues3.length, 3);

// uniqueLabel helper
assert.strictEqual(cp.uniqueLabel([{ label: 'a' }, { label: 'a 2' }], 'a', 2), 'a 3');
assert.strictEqual(cp.uniqueLabel([{ label: 'cue 1' }], 'cue', 1), 'cue 2');

// WAV roundtrip after edits: new labels / lengths / gap are written and parsed back
const editedWav = path.join(tmp, 'edited.wav');
fs.copyFileSync(wav, editedWav);
let writeCues = cp.parseWavCues(editedWav).cues;
writeCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
const splitWrite = cp.addRegionAt(writeCues, 750, { sampleRate: SR2, totalFrames: SR2 * 2, baseNote: 60 });
assert.strictEqual(splitWrite.ok, true);
writeCues[2].pitch = 4; writeCues[2].fadeOut = 55;
assert.strictEqual(cp.removeRegionAt(writeCues, 3, { baseNote: 60 }).ok, true); // drop 'hat'
cp.writeWavCues(editedWav, writeCues);
let reparsed = cp.parseWavCues(editedWav);
assert.strictEqual(reparsed.cues.length, 3);
assert.deepStrictEqual(reparsed.cues.map((x) => x.label), ['kick', 'snare 2 + fx', 'snare 2 + fx 2']);
assert.strictEqual(reparsed.cues[1].endSample, 36000);
assert.strictEqual(reparsed.cues[2].startSample, 36000);
assert.strictEqual(reparsed.cues[2].endSample, 48000);

// project state roundtrip after split/remove: attributes follow the edited layout
const editedState = cp.encodeProjectState(cp.buildProjectState(editedWav, writeCues));
reparsed.cues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
assert.strictEqual(cp.applyProjectStateToCues(editedWav, reparsed.cues, cp.decodeProjectState(editedState)), 3);
assert.strictEqual(reparsed.cues[2].pitch, 4);
assert.strictEqual(reparsed.cues[2].fadeOut, 55);
assert.strictEqual(reparsed.cues[0].pitch, 0);

// ---- cue label normalization and rename ----
assert.deepStrictEqual(cp.normalizeCueLabel(['Jan', 'Paweł']), { ok: true, label: 'Jan Paweł' });
assert.deepStrictEqual(cp.normalizeCueLabel('  Jan \t\n Paweł\u0000 '), { ok: true, label: 'Jan Paweł' });
assert.strictEqual(cp.normalizeCueLabel('   \t\n').reason, 'empty');
assert.strictEqual(cp.normalizeCueLabel('Cafe\u0301').label, 'Caf\u00e9');
const maxLabel = 'a'.repeat(cp.MAX_LABEL_LEN);
assert.strictEqual(cp.normalizeCueLabel(maxLabel).ok, true);
assert.strictEqual(cp.normalizeCueLabel(maxLabel + 'b').reason, 'too long');
assert.strictEqual(cp.normalizeCueLabel('Refren — żółć').label, 'Refren — żółć');

let labelCues = cp.parseWavCues(wav).cues;
labelCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
labelCues[0].mode = 'gate'; labelCues[0].pitch = 3; labelCues[0].fadeIn = 10;
const origGeometry = JSON.stringify(labelCues.map((x) => [x.startSample, x.endSample, x.note, x.noteName]));
let renRes = cp.renameRegion(labelCues, 0, '  Intro   główne  ');
assert.strictEqual(renRes.ok, true);
assert.strictEqual(renRes.changed, true);
assert.strictEqual(labelCues[0].label, 'Intro główne');
assert.strictEqual(labelCues[0].mode, 'gate');
assert.strictEqual(labelCues[0].pitch, 3);
assert.strictEqual(labelCues[0].fadeIn, 10);
assert.strictEqual(JSON.stringify(labelCues.map((x) => [x.startSample, x.endSample, x.note, x.noteName])), origGeometry);
let sameRen = cp.renameRegion(labelCues, 0, 'Intro główne');
assert.strictEqual(sameRen.ok, true);
assert.strictEqual(sameRen.changed, false);
let dupRen = cp.renameRegion(labelCues, 1, 'intro GŁÓWNE'); // case-insensitive duplicate
assert.strictEqual(dupRen.ok, false);
assert.strictEqual(dupRen.reason, 'duplicate');
assert.strictEqual(labelCues[1].label, 'snare 2 + fx');
assert.strictEqual(cp.renameRegion(labelCues, 1, '   ').reason, 'empty');
assert.strictEqual(labelCues[1].label, 'snare 2 + fx');
assert.strictEqual(cp.renameRegion(labelCues, 1, 'x'.repeat(cp.MAX_LABEL_LEN + 1)).reason, 'too long');
assert.strictEqual(labelCues[1].label, 'snare 2 + fx');
assert.strictEqual(cp.renameRegion(labelCues, 99, 'x').reason, 'bad index');

// WAV + project state roundtrip after rename (spaces, Polish diacritics, attrs kept)
const renamedWav = path.join(tmp, 'renamed.wav');
fs.copyFileSync(wav, renamedWav);
let rnCues = cp.parseWavCues(renamedWav).cues;
rnCues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
assert.strictEqual(cp.renameRegion(rnCues, 1, 'Refren — żółć').ok, true);
rnCues[1].reverse = true; rnCues[1].pitch = -2;
cp.writeWavCues(renamedWav, rnCues);
let rnParsed = cp.parseWavCues(renamedWav);
assert.strictEqual(rnParsed.cues.length, 3);
assert.strictEqual(rnParsed.cues[1].label, 'Refren — żółć');
assert.strictEqual(rnParsed.cues[1].startSample, 24000);
assert.strictEqual(rnParsed.cues[1].endSample, 48000);
const rnState = cp.buildProjectState(renamedWav, rnCues);
assert.strictEqual(rnState.cues[1].label, 'Refren — żółć');
let rnFresh = cp.parseWavCues(renamedWav);
rnFresh.cues.forEach((x) => Object.assign(x, cp.defaultCueAttrs()));
assert.strictEqual(cp.applyProjectStateToCues(renamedWav, rnFresh.cues,
    cp.decodeProjectState(cp.encodeProjectState(rnState))), 3);
assert.strictEqual(rnFresh.cues[1].reverse, true);
assert.strictEqual(rnFresh.cues[1].pitch, -2);

// no sidecar files are produced by the module logic under test
assert(!fs.existsSync(path.join(tmp, 'test.cues.json')), 'no .cues.json may exist');

fs.rmSync(tmp, { recursive: true, force: true });
console.log('ALL TESTS PASSED');
