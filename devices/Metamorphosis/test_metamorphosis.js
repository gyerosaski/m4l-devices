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
  for (let s = 0; s < 6; s++) eq(C(s, 1, 3), [0, 0, 0]);
});
test('pitch ladder: octaves + sorted dedup', () => {
  const { sb } = loadEngine();
  eq(sb.buildLadder([53, 57, 60, 65, 69, 72], 2), [53, 57, 60, 65, 69, 72, 77, 81, 84]);
  eq(sb.buildLadder([60, 64, 60], 1), [60, 64]);
  eq(sb.buildLadder([60, 64], 2), [60, 64, 72, 76]);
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

console.log('\n' + passed + ' passed, ' + failures.length + ' failed');
if (failures.length) { failures.forEach(f => console.log(' - ' + f)); process.exit(1); }
