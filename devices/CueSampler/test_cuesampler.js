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

// no sidecar files are produced by the module logic under test
assert(!fs.existsSync(path.join(tmp, 'test.cues.json')), 'no .cues.json may exist');

fs.rmSync(tmp, { recursive: true, force: true });
console.log('ALL TESTS PASSED');
