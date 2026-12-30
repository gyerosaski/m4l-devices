#!/usr/bin/env node
/*
 * Headless tests for Metamorphosis (Max js engine in metamorphosis.js).
 * Runs the real Max JS source in a Node vm with tiny Task/LiveAPI/outlet stubs.
 * Usage: node test_metamorphosis.js   (or: python tools/test_all.py Metamorphosis)
 */
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert');

let passed = 0;
const failures = [];
function test(name, fn) {
  try { fn(); passed++; console.log('PASS ' + name); }
  catch (e) { failures.push(name + ': ' + e.message); console.log('FAIL ' + name + ' — ' + e.message); }
}
function eq(actual, expected, msg) {
  assert.deepStrictEqual(JSON.parse(JSON.stringify(actual)), expected, msg || 'value mismatch');
}

function loadEngine() {
  const midi = [];
  const display = [];
  const sandbox = {
    outlet: function () {
      const a = Array.prototype.slice.call(arguments);
      if (a[0] === 0) midi.push(a.slice(1));
      if (a[0] === 1) display.push(a.slice(1));
    },
    post: function () {},
    Task: function (fn, ctx) { this.interval = 0; this.repeat = function () {}; },
    LiveAPI: function () {
      this.get = function (prop) {
        if (prop === 'tempo') return ['120'];
        if (prop === 'signature_numerator') return ['4'];
        if (prop === 'signature_denominator') return ['4'];
        return ['0'];
      };
    },
  };
  const ctx = vm.createContext(sandbox);
  const code = fs.readFileSync(path.join(__dirname, 'metamorphosis.js'), 'utf8');
  new vm.Script(code, { filename: 'metamorphosis.js' }).runInContext(ctx);
  return { sb: sandbox, midi, display };
}

function setParams(sb, obj) {
  for (const k of Object.keys(obj)) {
    assert.strictEqual(typeof sb[k], 'function', 'missing setter ' + k);
    sb[k](obj[k]);
  }
}

// --- 1. pure logic: active count, drift, contours, ladder
test('active count: additive 2->6 every 2 bars', () => {
  const { sb } = loadEngine();
  setParams(sb, { startnotes: 2, targetnotes: 6, evolvebars: 2 });
  const got = []; for (let b = 0; b < 10; b++) got.push(sb.activeCountAtBar(b));
  eq(got, [2, 2, 3, 3, 4, 4, 5, 5, 6, 6]);
});
test('active count: subtractive 6->2 every 1 bar, then plateau', () => {
  const { sb } = loadEngine();
  setParams(sb, { startnotes: 6, targetnotes: 2, evolvebars: 1 });
  const got = []; for (let b = 0; b < 7; b++) got.push(sb.activeCountAtBar(b));
  eq(got, [6, 5, 4, 3, 2, 2, 2]);
});
test('active count: static start=target', () => {
  const { sb } = loadEngine();
  setParams(sb, { startnotes: 4, targetnotes: 4, evolvebars: 1 });
  eq([0, 1, 2, 3].map(b => sb.activeCountAtBar(b)), [4, 4, 4, 4]);
});
test('drift: +1 step every 2 bars, off at 0, +2 every bar', () => {
  const { sb } = loadEngine();
  setParams(sb, { driftbars: 2, driftsteps: 1 });
  eq([0, 1, 2, 3, 4, 5, 6, 7].map(b => sb.driftAtBar(b)), [0, 0, 1, 1, 2, 2, 3, 3]);
  setParams(sb, { driftbars: 0, driftsteps: 2 });
  eq([0, 1, 2, 3].map(b => sb.driftAtBar(b)), [0, 0, 0, 0]);
  setParams(sb, { driftbars: 1, driftsteps: 2 });
  eq([0, 1, 2, 3].map(b => sb.driftAtBar(b)), [0, 2, 4, 6]);
});
test('contours: Up, Down, UpDown, DownUp, OutIn, InOut', () => {
  const { sb } = loadEngine();
  const C = (shape, A, n) => { const out = []; for (let k = 0; k < n; k++) out.push(sb.contourIndex(shape, k, A)); return out; };
  eq(C(0, 4, 6), [0, 1, 2, 3, 0, 1]);
  eq(C(1, 4, 6), [3, 2, 1, 0, 3, 2]);
  eq(C(2, 4, 8), [0, 1, 2, 3, 2, 1, 0, 1]);
  eq(C(3, 4, 8), [3, 2, 1, 0, 1, 2, 3, 2]);
  eq(C(4, 5, 6), [0, 4, 1, 3, 2, 0]);
  eq(C(5, 5, 6), [2, 3, 1, 4, 0, 2]);
  for (let s = 0; s < 12; s++) eq(C(s, 1, 3), [0, 0, 0]);
});
test('contours: Trill, Wave, Rock, Pedal, Fifth + Block edge cases', () => {
  const { sb } = loadEngine();
  const C = (shape, A, n) => { const out = []; for (let k = 0; k < n; k++) out.push(sb.contourIndex(shape, k, A)); return out; };
  eq(C(6, 4, 6), [1, 2, 1, 2, 1, 2]); // Trill: middle pair
  eq(C(6, 6, 4), [2, 3, 2, 3]);
  eq(C(6, 2, 4), [0, 1, 0, 1]);
  eq(C(7, 4, 8), [1, 2, 3, 2, 1, 2, 3, 2]); // Wave: c=2
  eq(C(7, 6, 8), [2, 3, 4, 3, 2, 3, 4, 3]); // Wave: c=3
  eq(C(7, 2, 4), [0, 1, 0, 1]);
  eq(C(8, 4, 8), [0, 1, 2, 1, 0, 1, 2, 1]); // Rock: anchor 0 + trill (c=1)
  eq(C(8, 6, 8), [0, 2, 3, 2, 0, 2, 3, 2]); // Rock: anchor 0 + trill (c=2)
  eq(C(8, 2, 4), [0, 1, 0, 1]);
  eq(C(9, 6, 5), [0, 0, 0, 0, 0]); // Pedal
  eq(C(10, 6, 6), [0, 2, 0, 2, 0, 2]); // Fifth
  eq(C(10, 2, 4), [0, 1, 0, 1]);
  eq(C(10, 1, 3), [0, 0, 0]);
  // Block: period 2, multi-note lists
  eq(sb.contourIndices(11, 0, 1), [0]);
  eq(sb.contourIndices(11, 0, 2), [0]);
  eq(sb.contourIndices(11, 1, 2), [1]);
  eq(sb.contourIndices(11, 0, 3), [0, 1]);
  eq(sb.contourIndices(11, 1, 3), [2]);
  eq(sb.contourIndices(11, 0, 4), [0, 1]);
  eq(sb.contourIndices(11, 1, 4), [2, 3]);
  eq(sb.contourIndices(11, 0, 5), [0, 1]);
  eq(sb.contourIndices(11, 1, 5), [2, 3, 4]);
  eq(sb.contourIndices(11, 0, 6), [0, 1]);
  eq(sb.contourIndices(11, 1, 6), [3, 4, 5]);
  eq(sb.contourIndices(11, 1, 12), [9, 10, 11]);
  eq(sb.contourIndices(11, 7, 6), [3, 4, 5], 'odd step repeats upper block');
  eq(sb.contourIndices(11, -1, 6), [3, 4, 5], 'negative odd step');
  eq(sb.contourIndices(0, 3, 4), [3], 'single-note shapes wrap in a list');
  sb.ashape(99); eq(sb.P.ashape, 11, 'shape setter clamps to last option');
  sb.bshape(-3); eq(sb.P.bshape, 0, 'shape setter clamps low');
});
test('pitch ladder: octaves + sorted dedup', () => {
  const { sb } = loadEngine();
  eq(sb.buildLadder([53, 57, 60, 65, 69, 72], 2), [53, 57, 60, 65, 69, 72, 77, 81, 84]);
  eq(sb.buildLadder([60, 64, 60], 1), [60, 64]);
  eq(sb.buildLadder([60, 64], 2), [60, 64, 72, 76]);
});
test('rate modes: 5 base values x Straight/Triplet/Dotted (labels, beats, clamping)', () => {
  const { sb } = loadEngine();
  const labels = [];
  for (let base = 0; base <= 4; base++) {
    for (let mode = 0; mode <= 2; mode++) {
      const mult = [1, 2 / 3, 3 / 2][mode];
      eq(sb.rateBeats(base, mode), [0.125, 0.25, 0.5, 1, 2][base] * mult);
      assert(Math.abs(sb.stepMs(base, mode) - [0.125, 0.25, 0.5, 1, 2][base] * mult * 500) < 1e-9);
      labels.push(sb.rateLabel(base, mode));
    }
  }
  eq(labels, [
    '1/32', '1/32T', '1/32.', '1/16', '1/16T', '1/16.', '1/8', '1/8T', '1/8.',
    '1/4', '1/4T', '1/4.', '1/2', '1/2T', '1/2.'
  ]);
  sb.arate(99); sb.aratemode(99); sb.brate(-5); sb.bratemode(-1);
  eq([sb.P.arate, sb.P.aratemode, sb.P.brate, sb.P.bratemode], [4, 2, 0, 0], 'setters clamp indices');
  sb.aratemode('1'); eq(sb.P.aratemode, 1);
});

// --- 2. scheduler: real tick() over 6 bars, voice A only, 1/8 Up, 2->4 every 2 bars
test('scheduler: voice A grows 2 -> 3 -> 4 notes and accents root', () => {
  const { sb, midi, display } = loadEngine();
  setParams(sb, {
    octaves: 2, startnotes: 2, targetnotes: 4, evolvebars: 2, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 50, aoct: 0,
    bon: 0, brate: 1, bshape: 0, bphase: 0, bgate: 50, boct: 0, velocity: 96, accent: 12,
  });
  let fakeNow = 0;
  sb.nowMs = function () { return fakeNow; };
  sb.noteOn(60, 100, 0);
  sb.noteOn(64, 100, 0);
  const STEP_MS = 250; // 1/8 note at 120 BPM
  const START_MS = 25;
  const totalSteps = 48; // 6 bars * 8 steps
  const endMs = START_MS + totalSteps * STEP_MS + 1;
  for (fakeNow = 0; fakeNow <= endMs; fakeNow += 4) sb.tick();
  fakeNow = endMs + 200; sb.tick(); // flush note-offs

  const ons = midi.filter(m => m.length === 3 && (m[0] & 0xF0) === 0x90 && m[2] > 0)
    .map(m => ({ pitch: m[1], vel: m[2] }));
  eq(ons.length, totalSteps, 'one voice A note per 1/8 step');
  const pitches = ons.map(n => n.pitch);
  // Note: contour index continues with global step k, so at bar 2 (k=16) a 3-note Up ladder starts at index 1.
  eq(pitches.slice(16, 19), [64, 72, 60]);
  eq(pitches.slice(0, 16), [60, 64, 60, 64, 60, 64, 60, 64, 60, 64, 60, 64, 60, 64, 60, 64]);
  eq(Array.from(new Set(pitches.slice(16, 32))).sort((a, b) => a - b), [60, 64, 72]);
  eq(Array.from(new Set(pitches.slice(32, 48))).sort((a, b) => a - b), [60, 64, 72, 76]);
  eq(pitches.slice(32, 36), [60, 64, 72, 76]);
  // accent (+12) only on ladder index 0 (pitch 60); other pitches get base velocity
  eq(ons.filter(n => n.pitch === 60).every(n => n.vel === 108), true, 'root velocity 96+12');
  eq(ons.filter(n => n.pitch !== 60).every(n => n.vel === 96), true, 'other velocity 96');
  // state sent to jsui carries live values for all dials
  const last = JSON.parse(display[display.length - 1][1]);
  eq([last.start, last.target, last.octaves, last.velocity, last.accent, last.agate, last.bOn, last.running],
     [2, 4, 2, 96, 12, 50, 0, 1]);
  eq(last.k, 4, 'held chord [60,64] x 2 octaves -> ladder 4');
  eq(last.effA, 4, 'bar 5 -> all 4 active');
});
test('panic releases notes and clears state', () => {
  const { sb, midi, display } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 2, targetnotes: 2, evolvebars: 1, aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 50, bon: 0 });
  let fakeNow = 0; sb.nowMs = function () { return fakeNow; };
  sb.noteOn(60, 100, 0); sb.noteOn(67, 100, 0);
  for (fakeNow = 0; fakeNow < 400; fakeNow += 4) sb.tick();
  assert(midi.some(m => (m[0] & 0xF0) === 0x90), 'expected note on before panic');
  midi.length = 0;
  sb.panic();
  assert(midi.length >= 1 && midi.every(m => (m[0] & 0xF0) === 0x80), 'panic sends note offs');
  const last = JSON.parse(display[display.length - 1][1]);
  eq([last.running, last.k], [0, 0]);
});

// --- 3. Pattern: stepInfo, trace (historia), preview (podglad)
function round4(v) { return Math.round(v * 10000) / 10000; }
function lastState(display) { return JSON.parse(display[display.length - 1][1]); }
function compactOf(info) {
  return [info.k, round4(info.beats), info.pitch, round4(info.durationBeats),
    info.velocity, info.idx === 0 ? 1 : 0, info.A, info.ladderLen];
}
function runTicks(sb, from, to) {
  let t = from;
  sb.nowMs = function () { return t; };
  for (t = from; t <= to; t += 4) sb.tick();
}
test('stepInfo: pure step evaluation (A/B, contour, process, gate, accent, drift)', () => {
  const { sb } = loadEngine();
  setParams(sb, { octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 4, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 70, aoct: 0,
    bon: 1, brate: 1, bshape: 2, bphase: 0, bgate: 55, boct: 0, velocity: 96, accent: 12 });
  let fakeNow = 0; sb.nowMs = function () { return fakeNow; };
  eq(sb.stepInfo('A', 0), null, 'no chord -> null');
  sb.noteOn(60, 100, 0); sb.noteOn(64, 100, 0); // ladder [60,64,72,76], Start 2 -> Target 6
  const a0 = sb.stepInfo('A', 0);
  eq([a0.idx, a0.pitch, a0.velocity, a0.accentApplied, a0.A, a0.ladderLen, a0.bar, a0.beats],
    [0, 60, 108, 12, 2, 4, 0, 0]);
  eq([a0.durationMs, Math.round(a0.durationBeats * 1000) / 1000], [175, 0.35]);
  const a1 = sb.stepInfo('A', 1);
  eq([a1.idx, a1.pitch, a1.velocity, a1.accentApplied], [1, 64, 96, 0]);
  // global k continues contour; bar 2 -> A grows to 3, idx = 16 mod 3 = 1 -> 64
  const a16 = sb.stepInfo('A', 16);
  eq([a16.bar, a16.A, a16.idx, a16.pitch], [2, 3, 1, 64]);
  // voice B: 1/16 UpDown, drift +1 after 4 bars (phase 1 -> step 65, A=4 -> UpDown idx 1)
  const b0 = sb.stepInfo('B', 0);
  eq([b0.stepBeats, b0.idx, b0.pitch, b0.A], [0.25, 0, 60, 2]);
  eq([sb.stepInfo('B', 1).idx, sb.stepInfo('B', 2).idx, sb.stepInfo('B', 3).idx], [1, 0, 1]);
  const b64 = sb.stepInfo('B', 64); // beat 16 -> bar 4
  eq([b64.bar, b64.A, b64.phase, b64.idx], [4, 4, 1, sb.contourIndex(2, 65, 4)]);
});
test('Block: stepInfo notes, accents, Pattern trace and preview carry every pitch', () => {
  const { sb, display } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 6, targetnotes: 6, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 0, ashape: 11, aphase: 0, agate: 50, aoct: 0,
    bon: 0, brate: 1, bratemode: 0, bshape: 0, bphase: 0, bgate: 50, boct: 0, velocity: 96, accent: 12 });
  let fakeNow = 0; sb.nowMs = function () { return fakeNow; };
  [60, 64, 67, 72, 76, 79].forEach(p => sb.noteOn(p, 100, 0));
  const k0 = sb.stepInfo('A', 0);
  eq(k0.notes.map(n => [n.idx, n.pitch, n.velocity, n.accentApplied, n.playable]),
    [[0, 60, 108, 12, true], [1, 64, 96, 0, true]]);
  eq([k0.idx, k0.pitch, k0.velocity, k0.accentApplied, k0.playable], [0, 60, 108, 12, true], 'primary note fields');
  const k1 = sb.stepInfo('A', 1);
  eq(k1.notes.map(n => [n.idx, n.pitch, n.velocity, n.accentApplied]),
    [[3, 72, 96, 0], [4, 76, 96, 0], [5, 79, 96, 0]]);
  eq(k1.notes.length, 3, 'A=6 upper block is a triad');

  runTicks(sb, 0, 300); // k=0 at 25 ms, k=1 at 275 ms
  let st = lastState(display);
  eq(st.tr.a, [
    [0, 0, 60, 0.25, 108, 1, 6, 6],
    [0, 0, 64, 0.25, 96, 0, 6, 6],
    [1, 0.5, 72, 0.25, 96, 0, 6, 6],
    [1, 0.5, 76, 0.25, 96, 0, 6, 6],
    [1, 0.5, 79, 0.25, 96, 0, 6, 6]
  ]);
  eq([st.aLast, st.aNote], [3, 72], 'ladder marker follows the first playable note of the step');
  eq(st.pv.a.slice(0, 5).map(e => [e[0], e[2]]),
    [[2, 60], [2, 64], [3, 72], [3, 76], [3, 79]], 'preview starts with the next full Block cycle');
  // A=4: low dyad ↔ upper dyad; odd steps/phase hit the upper block
  sb.ashape(11); sb.targetnotes(4); sb.startnotes(4); sb.aphase(1);
  const k4 = sb.stepInfo('A', 0); // k+phase = 1 -> odd -> upper [2,3]
  eq(k4.notes.map(n => n.idx), [2, 3]);
  eq(k4.notes.map(n => n.pitch), [67, 72]);
  sb.aphase(0);
  eq(sb.stepInfo('A', 0).notes.map(n => n.idx), [0, 1]);
  // Block A=3 is the literal opening of Metamorphosis Three / Four: [0,1] ↔ [2]
  sb.ashape(11); sb.startnotes(3); sb.targetnotes(3);
  eq([0, 1, 2, 3].map(k => sb.stepInfo('A', k).notes.map(n => n.idx)), [[0, 1], [2], [0, 1], [2]]);
});
test('scheduler: Block emits simultaneous dyads/singles and skips only unplayable notes', () => {
  const { sb, midi, display } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 3, targetnotes: 3, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 0, ashape: 11, aphase: 0, agate: 50, aoct: 0,
    bon: 0, brate: 1, bratemode: 0, bshape: 0, bphase: 0, bgate: 50, boct: 0, velocity: 96, accent: 12 });
  let fakeNow = 0; sb.nowMs = function () { return fakeNow; };
  [60, 64, 67].forEach(p => sb.noteOn(p, 100, 0));
  runTicks(sb, 0, 1950); // 8 steps k=0..7 (1/8 at 120 BPM = 250 ms); k=8 starts at 2025 ms
  const ons = midi.filter(m => (m[0] & 0xF0) === 0x90 && m[2] > 0).map(m => [m[1], m[2]]);
  const offs = midi.filter(m => (m[0] & 0xF0) === 0x80).map(m => m[1]);
  eq(ons, [[60, 108], [64, 96], [67, 96], [60, 108], [64, 96], [67, 96],
    [60, 108], [64, 96], [67, 96], [60, 108], [64, 96], [67, 96]], '4 dyads + 4 singles in one bar');
  eq(offs.length, 12, 'every Block note gets a Note Off, including both dyad notes');
  const st = lastState(display);
  eq(st.tr.a.length > 0, true);
  eq([st.running, st.k], [1, 3]);

  // out-of-range notes are skipped individually; an all-unplayable step emits nothing
  const e2 = loadEngine();
  setParams(e2.sb, { octaves: 1, startnotes: 3, targetnotes: 3, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 0, ashape: 11, aphase: 0, agate: 50, aoct: 1,
    bon: 0, brate: 1, bratemode: 0, bshape: 0, bphase: 0, bgate: 50, boct: 0, velocity: 96, accent: 12 });
  let now2 = 0; e2.sb.nowMs = function () { return now2; };
  [110, 115, 118].forEach(p => e2.sb.noteOn(p, 100, 0));
  const s0 = e2.sb.stepInfo('A', 0);
  const s1 = e2.sb.stepInfo('A', 1);
  eq(s0.notes.map(n => [n.pitch, n.playable]), [[122, true], [127, true]]);
  eq([s0.playable, s0.pitch], [true, 122]);
  eq(s1.notes.map(n => [n.pitch, n.playable]), [[130, false]]);
  eq([s1.playable, s1.pitch], [false, 130], 'step playable is false when no note is in MIDI range');
  for (now2 = 0; now2 <= 1050; now2 += 4) e2.sb.tick(); // k=0,1,2,3,4
  eq(e2.midi.filter(m => (m[0] & 0xF0) === 0x90 && m[2] > 0).map(m => m[1]),
    [122, 127, 122, 127, 122, 127], 'unplayable odd steps are skipped, even steps still fire');
});

test('Pattern state: trace = actually fired steps, trimmed to the window; preview = upcoming steps', () => {
  const { sb, midi, display } = loadEngine();
  setParams(sb, { octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 2, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 70, aoct: 0,
    bon: 1, brate: 2, bshape: 2, bphase: 0, bgate: 55, boct: 0, velocity: 96, accent: 12 });
  sb.nowMs = function () { return 0; };
  [53, 57, 60, 65, 69, 72].forEach(p => sb.noteOn(p, 100, 0));
  runTicks(sb, 0, 20000); // 10 bars at 120 BPM (4/4)
  const st = lastState(display);
  eq([st.running, st.bar, st.beatsPerBar, st.k], [1, 9, 4, 9]);
  eq(st.lad, [53, 57, 60, 65, 69, 72, 77, 81, 84]);
  eq([sb.nextA, sb.nextB], [80, 80]);
  // total notes fired = nextA + nextB (all playable)
  const ons = midi.filter(m => m.length === 3 && (m[0] & 0xF0) === 0x90 && m[2] > 0).length;
  eq(ons, sb.nextA + sb.nextB);
  // trace: exactly events inside the window [beat - beatsPerBar, ...], same fields as stepInfo
  const winStart = st.beat - st.beatsPerBar;
  function expectedTrace(voice, nextK) {
    const out = [];
    for (let k = 0; k < nextK; k++) {
      const info = sb.stepInfo(voice, k);
      if (info && info.playable && info.beats + info.durationBeats >= winStart - 0.001) out.push(compactOf(info));
    }
    return out;
  }
  const exA = expectedTrace('A', sb.nextA), exB = expectedTrace('B', sb.nextB);
  assert(exA.length >= 6 && exA.length < 16, 'A trace is trimmed history, got ' + exA.length);
  eq(st.tr.a, exA, 'A trace mismatch');
  eq(st.tr.b, exB, 'B trace mismatch');
  // preview: starts at the next scheduler step and runs to the end of the next bar
  function expectedPreview(voice, nextK) {
    const out = [];
    const first = sb.stepInfo(voice, nextK);
    if (!first) return out;
    const horizon = (st.bar + 2) * st.beatsPerBar;
    for (let k = nextK; k * first.stepBeats < horizon - 1e-9; k++) {
      const info = sb.stepInfo(voice, k);
      if (info && info.playable) out.push(compactOf(info));
    }
    return out;
  }
  eq(st.pv.a, expectedPreview('A', sb.nextA), 'A preview mismatch');
  eq(st.pv.b, expectedPreview('B', sb.nextB), 'B preview mismatch');
  eq([st.pv.a[0][0], st.pv.b[0][0]], [sb.nextA, sb.nextB], 'preview starts at next k (no duplicate ghost)');
  assert(st.pv.a.length > 0 && st.pv.b.length > 0);
});
test('Pattern state: panic clears trace/preview; voice off hides its steps; param change refreshes preview', () => {
  const { sb, display } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 2, targetnotes: 2, evolvebars: 1,
    aon: 0, arate: 2, ashape: 0, agate: 70,
    bon: 1, brate: 1, bshape: 2, bphase: 0, bgate: 55, velocity: 96, accent: 12 });
  sb.nowMs = function () { return 0; };
  sb.noteOn(60, 100, 0); sb.noteOn(67, 100, 0); // ladder [60,67]
  runTicks(sb, 0, 800);
  let st = lastState(display);
  eq([st.running, st.tr.a.length, st.pv.a.length], [1, 0, 0], 'voice A off -> no A history/preview');
  assert(st.pv.b.length > 0 && st.tr.b.length > 0, 'voice B active');
  const before = st.pv.b[0][2];
  sb.bshape(1); // Down: at k=7, A=2 -> idx 0 (60); UpDown before was idx 1 (67)
  st = lastState(display);
  eq([before, st.pv.b.length > 0 ? st.pv.b[0][2] : -1], [67, 60], 'param change rebuilds preview immediately');
  sb.aon(1);
  st = lastState(display);
  assert(st.pv.a.length > 0, 'enabling voice A restores its preview');
  sb.panic();
  st = lastState(display);
  eq([st.running, st.tr.a.length, st.tr.b.length, st.pv.a.length, st.pv.b.length, st.k],
     [0, 0, 0, 0, 0, 0]);
});
test('Pattern idle preview: deterministic 2 bars from held chord when not running', () => {
  const { sb, display } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 2, targetnotes: 2, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 70, aoct: 0,
    bon: 1, brate: 1, bshape: 2, bphase: 0, bgate: 55, boct: 0, velocity: 96, accent: 12 });
  sb.held[60] = true; sb.held[64] = true;
  sb.ashape(0); // setter marks preview dirty and forces state while still not running
  const st = lastState(display);
  eq([st.running, st.k, st.bar], [0, 2, 0]);
  eq(st.tr.a.length + st.tr.b.length, 0, 'idle has no history');
  eq(st.pv.a.length, 16, 'A 1/8 over 2 bars -> 16 steps');
  eq(st.pv.a.slice(0, 4).map(e => e[2]), [60, 64, 60, 64]);
  eq([st.pv.b.length, st.pv.b[0][2], st.pv.b[1][2], st.pv.b[0][0], st.pv.b[st.pv.b.length - 1][0]],
     [32, 60, 64, 0, 31], 'B 1/16 over 2 bars -> 32 steps, horizon excludes beat 8');
});
test('Pattern idle preview: Triplet and Dotted rates shorten/extend steps and Gate', () => {
  const { sb, display } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 1, targetnotes: 1, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 1, ashape: 0, aphase: 0, agate: 100, aoct: 0,
    bon: 1, brate: 2, bratemode: 2, bshape: 0, bphase: 0, bgate: 50, boct: 0, velocity: 96, accent: 12 });
  sb.held[60] = true; sb.held[64] = true;
  sb.ashape(0);
  const st = lastState(display);
  eq([st.aRate, st.bRate, st.aRateMode, st.bRateMode], ['1/8T', '1/8.', 'Triplet', 'Dotted']);
  eq(st.pv.a.length, 24, 'A 1/8T (1/3 beat) over 8 beats -> 24 steps');
  eq(st.pv.b.length, 11, 'B 1/8. (3/4 beat) over 8 beats -> 11 steps');
  eq([st.pv.a[0][1], round4(st.pv.a[0][3]), st.pv.b[0][1], round4(st.pv.b[0][3])],
     [0, 0.3333, 0, 0.375], 'beats/durations follow effective rate; Gate 50% on dotted B');
  eq([st.pv.a[st.pv.a.length - 1][0], round4(st.pv.a[st.pv.a.length - 1][1])], [23, 7.6667]);
  eq([st.pv.b[st.pv.b.length - 1][0], round4(st.pv.b[st.pv.b.length - 1][1])], [10, 7.5]);
});
test('scheduler: Triplet A + Dotted B run independently with exact effective step lengths', () => {
  const { sb, midi } = loadEngine();
  setParams(sb, { octaves: 1, startnotes: 1, targetnotes: 1, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 1, aratemode: 1, ashape: 0, aphase: 0, agate: 100, aoct: 0,   // 1/16T = 1/6 beat = 83.33 ms
    bon: 1, brate: 2, bratemode: 2, bshape: 0, bphase: 0, bgate: 100, boct: 1,   // 1/8.  = 3/4 beat = 375 ms
    velocity: 96, accent: 0 });
  let fakeNow = 0; sb.nowMs = function () { return fakeNow; };
  sb.noteOn(60, 100, 0); sb.noteOn(64, 100, 0);
  const START_MS = 25, END = START_MS + 8 * 500 - 1;
  for (fakeNow = 0; fakeNow <= END; fakeNow += 4) sb.tick();
  const ons = midi.filter(m => m.length === 3 && (m[0] & 0xF0) === 0x90 && m[2] > 0);
  const a = ons.filter(m => m[1] === 60), b = ons.filter(m => m[1] === 72);
  eq(a.length, 48, 'A 1/16T over 8 beats -> 48 steps');
  eq(b.length, 11, 'B 1/8. over 8 beats -> 11 steps');
  // Bar boundary: 24 steps of 1/16T (4 beats) -> step 24 starts bar 1, not bar 0.
  eq([sb.stepInfo('A', 23).bar, sb.stepInfo('A', 24).bar], [0, 1]);
  eq([round4(sb.stepInfo('A', 0).durationBeats), round4(sb.stepInfo('B', 0).durationBeats)], [0.1667, 0.75]);
});

// --- 4. cykl powtarzania calej sekwencji
function cycleOf(params, chord, bpb) {
  const { sb } = loadEngine();
  setParams(sb, params);
  sb.nowMs = function () { return 0; };
  chord.forEach(p => sb.noteOn(p, 100, 0));
  if (bpb != null) sb.beatsPerBar = bpb;
  return sb.sequenceCycle();
}
test('sequenceCycle: curated scenarios (prelude + cycle bars)', () => {
  // Additive + phase: K=9, A*=6, pA=6, pB=10, drift 2/1, 4/4 -> 8 intro + 60 bars
  eq(cycleOf({ octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 2, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, bon: 1, brate: 2, bshape: 2 },
    [53, 57, 60, 65, 69, 72]), { pre: 8, len: 60 });
  // Canon: K=4, A*=4, 1/16 Up, drift 1/1 -> cycle 4 bars from bar 0
  eq(cycleOf({ octaves: 1, startnotes: 4, targetnotes: 4, evolvebars: 1, driftbars: 1, driftsteps: 1,
    aon: 1, arate: 1, ashape: 0, bon: 1, brate: 1, bshape: 0 },
    [53, 57, 60, 65]), { pre: 0, len: 4 });
  // Subtractive: K=9, A*=2, 6->2 every bar, drift 4/1 -> 4 intro + 8 bars
  eq(cycleOf({ octaves: 2, startnotes: 6, targetnotes: 2, evolvebars: 1, driftbars: 4, driftsteps: 1,
    aon: 1, arate: 2, ashape: 1, bon: 1, brate: 1, bshape: 4 },
    [53, 57, 60, 65, 69, 72]), { pre: 4, len: 8 });
  // K < Target: effective A reaches 4 at bar 4 (not 8); A only, Up4, 1/8 -> 1 bar cycle
  eq(cycleOf({ octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, bon: 0, brate: 1, bshape: 0 },
    [60, 64]), { pre: 4, len: 1 });
  // A only: drift params must not affect the period
  eq(cycleOf({ octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 1, driftsteps: 3,
    aon: 1, arate: 2, ashape: 0, bon: 0, brate: 1, bshape: 2 },
    [53, 57, 60, 65, 69, 72]), { pre: 8, len: 3 });
  // B only: UpDown2, 1/16, drift off -> 1 bar cycle
  eq(cycleOf({ octaves: 1, startnotes: 2, targetnotes: 2, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 0, arate: 2, ashape: 0, bon: 1, brate: 1, bshape: 2 },
    [60, 64]), { pre: 0, len: 1 });
  // DriftSteps divisible by pB: drift has no effect mod pB -> canon cycle 1 bar
  eq(cycleOf({ octaves: 1, startnotes: 4, targetnotes: 4, evolvebars: 1, driftbars: 1, driftsteps: 4,
    aon: 1, arate: 1, ashape: 0, bon: 1, brate: 1, bshape: 0 },
    [53, 57, 60, 65]), { pre: 0, len: 1 });
  // Both voices off / no chord -> null
  eq(cycleOf({ aon: 0, bon: 0 }, [60, 64]), null);
  const { sb } = loadEngine();
  eq(sb.sequenceCycle(), null, 'no chord -> null');
  // Meter changes the bar grid: 6/8 (bpb=3) for A only Up6, 1/8: 3L/0.5 divisible by 6 -> L=1
  eq(cycleOf({ octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2,
    aon: 1, arate: 2, ashape: 0, bon: 0 }, [53, 57, 60, 65, 69, 72], 3), { pre: 8, len: 1 });
  // 7/8 (bpb=3.5): w jednostkach SCALE=49152 D=172032, rA*pA=24576*6=147456, gcd=24576 -> L=6
  eq(cycleOf({ octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2,
    aon: 1, arate: 2, ashape: 0, bon: 0 }, [53, 57, 60, 65, 69, 72], 3.5), { pre: 8, len: 6 });
  // Exact triplet/dotted grid: Up5, 1/8T (1/3 beat) -> 12 steps/bar aligned with period 5 -> 5 bars.
  eq(cycleOf({ octaves: 1, startnotes: 5, targetnotes: 5, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 1, ashape: 0, bon: 0 }, [60, 62, 64, 65, 67]), { pre: 0, len: 5 });
  // Up5, 1/8. (3/4 beat): L*16/3 steps must be divisible by 5 -> first L = 15 bars.
  eq(cycleOf({ octaves: 1, startnotes: 5, targetnotes: 5, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 2, ashape: 0, bon: 0 }, [60, 62, 64, 65, 67]), { pre: 0, len: 15 });
  // A only 1/16T (1/6 beat) Up4 -> 24 steps/bar aligned with period 4 -> 1 bar.
  eq(cycleOf({ octaves: 1, startnotes: 4, targetnotes: 4, evolvebars: 1,
    aon: 1, arate: 1, aratemode: 1, ashape: 0, bon: 0 }, [60, 62, 64, 65]), { pre: 0, len: 1 });
  // Mode change changes the cycle: the same Up5 with Straight 1/8 (8 steps/bar) -> 5 bars, not 15.
  eq(cycleOf({ octaves: 1, startnotes: 5, targetnotes: 5, evolvebars: 1,
    aon: 1, arate: 2, aratemode: 0, ashape: 0, bon: 0 }, [60, 62, 64, 65, 67]), { pre: 0, len: 5 });
});
test('contourPeriod: matches contourIndices periodicity for all shapes and A', () => {
  const { sb } = loadEngine();
  for (let shape = 0; shape < 12; shape++) {
    for (let A = 1; A <= 12; A++) {
      const period = sb.contourPeriod(shape, A);
      for (let k = 0; k < 40; k++) {
        eq(sb.contourIndices(shape, k + period, A),
          JSON.parse(JSON.stringify(sb.contourIndices(shape, k, A))),
          `shape ${shape} A ${A} k ${k}`);
      }
      for (let d = 1; d < period; d++) {
        let same = true;
        for (let k = 0; k < period * 2; k++) {
          if (JSON.stringify(sb.contourIndices(shape, k + d, A)) !== JSON.stringify(sb.contourIndices(shape, k, A))) { same = false; break; }
        }
        assert(!same, `period ${period} not minimal for shape ${shape} A ${A} (d=${d})`);
      }
    }
  }
});
test('state carries cyc and recalculates on param/voice/chord changes', () => {
  const { sb, display } = loadEngine();
  setParams(sb, { octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 2, driftsteps: 1,
    aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 70, aoct: 0,
    bon: 1, brate: 2, bshape: 2, bphase: 0, bgate: 55, boct: 0, velocity: 96, accent: 12 });
  sb.nowMs = function () { return 0; };
  [53, 57, 60, 65, 69, 72].forEach(p => sb.noteOn(p, 100, 0));
  let st = lastState(display);
  eq(st.cyc, { pre: 8, len: 60 });
  sb.evolvebars(1);
  st = lastState(display);
  eq(st.cyc, { pre: 4, len: 60 }, 'prelude shortens, cycle keeps lcm(3, 20)');
  sb.aon(0);
  st = lastState(display);
  eq(st.cyc, { pre: 4, len: 20 }, 'B only');
  sb.bon(0);
  st = lastState(display);
  eq(st.cyc, null, 'both voices off -> no cycle');
  sb.bon(1); sb.aon(1);
  sb.panic();
  st = lastState(display);
  eq(st.cyc, null, 'panic clears chord -> no cycle');
});
test('sequenceCycle: random configs match brute-force minimality', () => {
  const { sb } = loadEngine();
  sb.nowMs = function () { return 0; };
  let seed = 424242;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x80000000; };
  const int = (lo, hi) => lo + Math.floor(rnd() * (hi - lo + 1));
  const meters = [2.5, 3, 3.5, 4];
  let checked = 0;
  for (let i = 0; i < 80; i++) {
    const P = {
      octaves: int(1, 3), startnotes: int(1, 8), targetnotes: int(1, 8), evolvebars: int(1, 3),
      driftbars: int(0, 3), driftsteps: int(1, 4),
      aon: rnd() < 0.8 ? 1 : 0, arate: int(0, 2), aratemode: int(0, 2), ashape: int(0, 11), aphase: int(0, 5),
      bon: rnd() < 0.8 ? 1 : 0, brate: int(0, 2), bratemode: int(0, 2), bshape: int(0, 11), bphase: int(0, 5)
    };
    if (!P.aon && !P.bon) continue;
    const chord = [int(55, 60), int(62, 67), int(68, 72)];
    const bpb = meters[int(0, meters.length - 1)];
    const chordK = sb.buildLadder(chord, P.octaves).length;
    // Set params; chord via held mutation (no need to start process) -> read sequenceCycle directly.
    setParams(sb, P);
    sb.held = {};
    chord.forEach(p => { sb.held[p] = true; });
    sb.beatsPerBar = bpb;
    const cyc = sb.sequenceCycle();
    assert(cyc, 'expected cycle');
    const A = Math.min(chordK, P.targetnotes);
    // Verify formula at L: compare contour indices at k and k+n for every active voice over >= 4 cycles.
    for (const voice of ['A', 'B']) {
      if (voice === 'A' && !P.aon) continue;
      if (voice === 'B' && !P.bon) continue;
      const rateIdx = voice === 'A' ? P.arate : P.brate;
      const modeIdx = voice === 'A' ? P.aratemode : P.bratemode;
      const shape = voice === 'A' ? P.ashape : P.bshape;
      const r = sb.rateBeats(rateIdx, modeIdx);
      const T = cyc.len * bpb;
      const n = Math.round(T / r);
      assert(Math.abs(T / r - n) < 1e-7, 'period must align with step grid');
      const k0 = Math.ceil((cyc.pre * bpb) / r - 1e-9);
      const span = 4 * n + 4 * sb.contourPeriod(shape, A) + 8;
      for (let k = k0; k < k0 + span; k++) {
        const b1 = Math.floor((k * r) / bpb + 1e-9);
        const b2 = Math.floor(((k + n) * r) / bpb + 1e-9);
        assert.strictEqual(Math.min(chordK, sb.activeCountAtBar(b1)), Math.min(chordK, sb.activeCountAtBar(b2)),
          'effective active count must repeat');
        const ph1 = voice === 'A' ? P.aphase : P.bphase + sb.driftAtBar(b1);
        const ph2 = voice === 'A' ? P.aphase : P.bphase + sb.driftAtBar(b2);
        assert.deepStrictEqual(sb.contourIndices(shape, k + ph1, A), sb.contourIndices(shape, k + n + ph2, A),
          `contour not periodic at k=${k}, voice ${voice}`);
      }
    }
    checked++;
  }
  assert(checked >= 60, 'enough random configs, got ' + checked);
  sb.panic();
});

console.log('\n' + passed + ' passed, ' + failures.length + ' failed');
if (failures.length) { failures.forEach(f => console.log(' - ' + f)); process.exit(1); }
