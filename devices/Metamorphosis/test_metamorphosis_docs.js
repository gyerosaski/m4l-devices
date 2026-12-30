#!/usr/bin/env node
/*
 * Test zgodności modelu dokumentacji (docs/model.js) z prawdziwym silnikiem
 * Metamorphosis (metamorphosis.js, uruchamianym w vm jak w test_metamorphosis.js).
 *
 * Usage: node test_metamorphosis_docs.js
 */
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert');
const M = require('./docs/model.js');

let passed = 0;
const failures = [];
function test(name, fn) {
  try { fn(); passed++; console.log('PASS ' + name); }
  catch (e) { failures.push(name + ': ' + e.message); console.log('FAIL ' + name + ' — ' + e.message); }
}

function loadEngine(song) {
  song = song || { bpm: 120, num: 4, den: 4 };
  let clockNow = 0;
  const midi = [];
  const display = [];
  const sandbox = {
    outlet: function () {
      const a = Array.prototype.slice.call(arguments);
      if (a[0] === 0) midi.push({ time: clockNow, bytes: a.slice(1) });
      if (a[0] === 1) display.push(a.slice(1));
    },
    post: function () {},
    Task: function () { this.interval = 0; this.repeat = function () {}; },
    LiveAPI: function () {
      this.get = function (prop) {
        if (prop === 'tempo') return [String(song.bpm)];
        if (prop === 'signature_numerator') return [String(song.num)];
        if (prop === 'signature_denominator') return [String(song.den)];
        return ['0'];
      };
    },
  };
  const ctx = vm.createContext(sandbox);
  const code = fs.readFileSync(path.join(__dirname, 'metamorphosis.js'), 'utf8');
  new vm.Script(code, { filename: 'metamorphosis.js' }).runInContext(ctx);
  sandbox.nowMs = function () { return clockNow; };
  return {
    sb: sandbox, midi, display,
    setNow: function (t) { clockNow = t; },
    setSong: function (s) { song = s; }
  };
}

function setRealParams(sb, params) {
  for (const k of Object.keys(params)) {
    assert.strictEqual(typeof sb[k], 'function', 'missing engine setter ' + k);
    sb[k](params[k]);
  }
}

function modelParams(extra) {
  const p = M.cloneDefaults();
  for (const k of Object.keys(extra || {})) p[k] = extra[k];
  return p;
}

// ---------------------------------------------------------------- metadata
test('metadata: 22 params in Live order + defaults match device', () => {
  const shorts = M.PARAMS.map(p => p.shortname);
  assert.deepStrictEqual(shorts, [
    'Octaves', 'Start', 'Target', 'Evolve', 'Drift Bars', 'Drift Steps',
    'A On', 'A Rate', 'A Rate Mode', 'A Shape', 'A Phase', 'A Gate', 'A Octave',
    'B On', 'B Rate', 'B Rate Mode', 'B Shape', 'B Phase', 'B Gate', 'B Octave',
    'Velocity', 'Accent'
  ]);
  assert.strictEqual(M.PARAMS.length, 22);
  for (const p of M.PARAMS) {
    assert.strictEqual(M.DEFAULTS[p.key], p.def, 'default mismatch for ' + p.key);
    assert.ok(p.annotation && p.annotation.length >= 40, 'annotation for ' + p.key);
  }
  const byKey = {};
  for (const p of M.PARAMS) byKey[p.key] = p;
  assert.deepStrictEqual(byKey.arate.options, ['1/32', '1/16', '1/8', '1/4', '1/2']);
  assert.deepStrictEqual(byKey.brate.options, ['1/32', '1/16', '1/8', '1/4', '1/2']);
  assert.strictEqual(byKey.aratemode.kind, 'segmented');
  assert.deepStrictEqual(byKey.aratemode.options, ['Straight', 'Triplet', 'Dotted']);
  assert.deepStrictEqual(byKey.bratemode.options, ['Straight', 'Triplet', 'Dotted']);
  assert.strictEqual(byKey.aratemode.def, 0);
  assert.strictEqual(byKey.bratemode.def, 0);
  const shapes = ['Up', 'Down', 'UpDown', 'DownUp', 'OutIn', 'InOut', 'Trill', 'Wave', 'Rock', 'Pedal', 'Fifth', 'Block'];
  assert.deepStrictEqual(M.SHAPE_LABELS, shapes);
  assert.strictEqual(M.SHAPE_MAX, 11);
  assert.deepStrictEqual(byKey.ashape.options, shapes);
  assert.deepStrictEqual(byKey.bshape.options, shapes);
  assert.strictEqual(byKey.ashape.max, 11);
  assert.strictEqual(byKey.bshape.max, 11);
  assert.strictEqual(byKey.ashape.def, 0);
  assert.strictEqual(byKey.bshape.def, 2);
});

test('rate labels and stepMs: all 5 base rates x 3 modes match engine', () => {
  const engine = loadEngine();
  const labels = [];
  for (let base = 0; base <= 4; base++) {
    for (let mode = 0; mode <= 2; mode++) {
      const voice = (base + mode) % 2 ? 'A' : 'B';
      engine.sb[voice === 'A' ? 'arate' : 'brate'](base);
      engine.sb[voice === 'A' ? 'aratemode' : 'bratemode'](mode);
      const info = engine.sb.stepInfo(voice, 0); // no chord -> null, labels via helpers
      assert.strictEqual(M.rateLabel(base, mode), engine.sb.rateLabel(base, mode));
      assert.strictEqual(M.rateBeats(base, mode), engine.sb.rateBeats(base, mode));
      assert.strictEqual(M.stepMs(base, mode, 120), engine.sb.stepMs(base, mode));
      labels.push(M.rateLabel(base, mode));
    }
  }
  assert.deepStrictEqual(labels, [
    '1/32', '1/32T', '1/32.', '1/16', '1/16T', '1/16.', '1/8', '1/8T', '1/8.',
    '1/4', '1/4T', '1/4.', '1/2', '1/2T', '1/2.'
  ]);
  assert(Math.abs(M.stepMs(2, 1, 120) - 1000 / 6) < 1e-9, '1/8T at 120 BPM = 166.667 ms');
  assert.strictEqual(M.stepMs(2, 2, 120), 375, '1/8. at 120 BPM = 375 ms');
  assert.strictEqual(M.stepMs(2, 0, 120), 250, '1/8 at 120 BPM = 250 ms');
});

// ---------------------------------------------------------------- pure rules
test('activeCountAtBar: all start/target/evolve combos', () => {
  const engine = loadEngine();
  const bars = [0, 1, 2, 3, 4, 5, 7, 8, 11, 15, 16, 17, 31, 32, 48, 64, 100, 176];
  for (let s = 1; s <= 12; s++) {
    for (let t = 1; t <= 12; t++) {
      for (let e = 1; e <= 16; e++) {
        const P = modelParams({ startnotes: s, targetnotes: t, evolvebars: e });
        engine.sb.startnotes(s); engine.sb.targetnotes(t); engine.sb.evolvebars(e);
        for (const b of bars) {
          assert.strictEqual(M.activeCountAtBar(P, b), engine.sb.activeCountAtBar(b),
            `bar ${b}, ${s}->${t} every ${e}`);
        }
      }
    }
  }
});

test('driftAtBar: all drift bars/steps combos', () => {
  const engine = loadEngine();
  const bars = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 15, 16, 17, 31, 32, 48, 64, 100];
  for (let db = 0; db <= 16; db++) {
    for (let ds = 1; ds <= 8; ds++) {
      const P = modelParams({ driftbars: db, driftsteps: ds });
      engine.sb.driftbars(db); engine.sb.driftsteps(ds);
      for (const b of bars) {
        assert.strictEqual(M.driftAtBar(P, b), engine.sb.driftAtBar(b), `bar ${b}, ${db}/${ds}`);
      }
    }
  }
});

test('contourIndex/contourIndices: all 12 shapes, A=1..12, negative and positive steps', () => {
  const engine = loadEngine();
  for (let shape = 0; shape <= M.SHAPE_MAX; shape++) {
    for (let A = 1; A <= 12; A++) {
      for (let k = -5; k <= 60; k++) {
        assert.strictEqual(M.contourIndex(shape, k, A), engine.sb.contourIndex(shape, k, A),
          `shape ${shape}, A ${A}, k ${k}`);
        assert.deepStrictEqual(M.contourIndices(shape, k, A), Array.from(engine.sb.contourIndices(shape, k, A)),
          `indices shape ${shape}, A ${A}, k ${k}`);
      }
    }
  }
  // Block edge cases: A=1..6 and both parities
  assert.deepStrictEqual([0, 1].map(k => Array.from(M.contourIndices(11, k, 3))), [[0, 1], [2]]);
  assert.deepStrictEqual([0, 1].map(k => Array.from(M.contourIndices(11, k, 4))), [[0, 1], [2, 3]]);
  assert.deepStrictEqual([0, 1].map(k => Array.from(M.contourIndices(11, k, 6))), [[0, 1], [3, 4, 5]]);
  assert.deepStrictEqual([0, 1].map(k => Array.from(M.contourIndices(11, k, 12))), [[0, 1], [9, 10, 11]]);
  assert.deepStrictEqual(Array.from(M.contourIndices(11, 0, 2)), [0]);
  assert.deepStrictEqual(Array.from(M.contourIndices(11, 1, 2)), [1]);
});

test('contourPeriod: sequence repeats after the reported minimal period', () => {
  const eqSeq = (a, b) => assert.strictEqual(JSON.stringify(a), JSON.stringify(b));
  for (let shape = 0; shape <= M.SHAPE_MAX; shape++) {
    for (let A = 1; A <= 12; A++) {
      const period = M.contourPeriod(shape, A);
      for (let k = 0; k < 40; k++) {
        eqSeq(M.contourIndices(shape, k + period, A), M.contourIndices(shape, k, A));
      }
      if (A > 1) {
        // okres jest najmniejszy: wcześniejsze przesunięcie nie może być identycznością
        for (let d = 1; d < period; d++) {
          let same = true;
          for (let k = 0; k < period * 2; k++) {
            if (JSON.stringify(M.contourIndices(shape, k + d, A)) !== JSON.stringify(M.contourIndices(shape, k, A))) { same = false; break; }
          }
          assert.ok(!same, `period ${period} is not minimal for shape ${shape}, A ${A}`);
        }
      }
    }
  }
  assert.strictEqual(M.contourPeriod(9, 7), 1, 'Pedal has period 1');
  assert.strictEqual(M.contourPeriod(11, 6), 2, 'Block has period 2');
  assert.strictEqual(M.contourPeriod(7, 6), 4, 'Wave has period 4');
  assert.strictEqual(M.contourPeriod(8, 6), 4, 'Rock has period 4');
});

test('buildLadder: curated + pseudo-random chords, octaves 1..3', () => {
  const engine = loadEngine();
  const cases = [[53, 57, 60, 65, 69, 72], [60, 64, 60], [60, 64], [], [0, 127], [120, 127], [48, 52, 55, 59, 62, 67]];
  let seed = 1234567;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x80000000; };
  for (let i = 0; i < 60; i++) {
    const n = 1 + Math.floor(rnd() * 8);
    const chord = [];
    for (let j = 0; j < n; j++) chord.push(30 + Math.floor(rnd() * 90));
    cases.push(chord);
  }
  for (const chord of cases) {
    for (let oct = 1; oct <= 3; oct++) {
      assert.deepStrictEqual(M.buildLadder(chord, oct), Array.from(engine.sb.buildLadder(chord, oct)),
        `chord ${chord.join(',')} oct ${oct}`);
    }
  }
});

test('evaluateStep: matches engine fireStep fields for random configs', () => {
  const engine = loadEngine();
  let seed = 7654321;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x80000000; };
  const int = (lo, hi) => lo + Math.floor(rnd() * (hi - lo + 1));
  const shapes = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
  for (let i = 0; i < 250; i++) {
    const P = {
      octaves: int(1, 3), startnotes: int(1, 12), targetnotes: int(1, 12), evolvebars: int(1, 16),
      driftbars: int(0, 16), driftsteps: int(1, 8),
      aon: 1, arate: int(0, 4), aratemode: int(0, 2), ashape: shapes[int(0, 11)], aphase: int(0, 15), agate: int(5, 200), aoct: int(-2, 2),
      bon: 1, brate: int(0, 4), bratemode: int(0, 2), bshape: shapes[int(0, 11)], bphase: int(0, 15), bgate: int(5, 200), boct: int(-2, 2),
      velocity: int(1, 127), accent: int(0, 40)
    };
    setRealParams(engine.sb, P);
    const n = int(1, 6);
    const chord = [];
    for (let j = 0; j < n; j++) chord.push(int(40, 90));
    const bpm = [80, 120, 137.5][int(0, 2)];
    const bpb = [2.5, 3, 3.5, 4, 5][int(0, 4)];
    for (let j = 0; j < 3; j++) {
      const voice = rnd() < 0.5 ? 'A' : 'B';
      const k = int(0, 120);
      // evaluated independently below; real engine values come from its globals (P is copied into engine)
      const isA = voice === 'A';
      const rateIdx = isA ? P.arate : P.brate;
      const modeIdx = isA ? P.aratemode : P.bratemode;
      const shape = isA ? P.ashape : P.bshape;
      const gate = isA ? P.agate : P.bgate;
      const oct = isA ? P.aoct : P.boct;
      const stepBeats = M.rateBeats(rateIdx, modeIdx);
      const beats = k * stepBeats;
      const bar = Math.floor(beats / bpb + 1e-9);
      const ladder = engine.sb.buildLadder(chord.slice().sort((a, b) => a - b), P.octaves);
      let A = Math.min(ladder.length, engine.sb.activeCountAtBar(bar)); if (A < 1) A = 1;
      const phase = isA ? P.aphase : P.bphase + engine.sb.driftAtBar(bar);
      const idxs = Array.from(engine.sb.contourIndices(shape, k + phase, A));
      const dur = Math.max(8, M.stepMs(rateIdx, modeIdx, bpm) * gate / 100);
      const info = M.evaluateStep(P, chord, voice, k, bpm, bpb);
      if (!ladder.length) { assert.strictEqual(info, null); continue; }
      assert.strictEqual(info.notes.length, idxs.length, 'notes count matches contourIndices');
      const expectedNotes = idxs.map(idx => {
        const pitch = ladder[idx] + 12 * oct;
        return {
          idx, ladderIndex: idx, basePitch: ladder[idx], pitch,
          playable: pitch >= 0 && pitch <= 127,
          accentApplied: idx === 0 ? P.accent : 0,
          velocity: Math.max(1, Math.min(127, P.velocity + (idx === 0 ? P.accent : 0)))
        };
      });
      assert.deepStrictEqual(Array.from(info.notes, n => ({
        idx: n.idx, ladderIndex: n.ladderIndex, basePitch: n.basePitch, pitch: n.pitch,
        playable: n.playable, accentApplied: n.accentApplied, velocity: n.velocity
      })), expectedNotes);
      const primary = expectedNotes[0];
      assert.strictEqual(info.idx, primary.idx);
      assert.strictEqual(info.pitch, primary.pitch);
      assert.strictEqual(info.playable, expectedNotes.some(n => n.playable));
      assert.strictEqual(info.A, A);
      assert.strictEqual(info.phase, phase);
      assert.strictEqual(info.velocity, primary.velocity);
      assert.strictEqual(info.durationMs, dur);
    }
  }
});

// ---------------------------------------------------------------- scheduler
const PARAM_KEYS = [
  'octaves', 'startnotes', 'targetnotes', 'evolvebars', 'driftbars', 'driftsteps',
  'arate', 'aratemode', 'ashape', 'aphase', 'agate', 'aoct',
  'brate', 'bratemode', 'bshape', 'bphase', 'bgate', 'boct', 'velocity', 'accent'
];
const RANGES = {};
for (const p of M.PARAMS) if (p.key !== 'aon' && p.key !== 'bon') RANGES[p.key] = [p.min, p.max];

function applyAction(real, model, action, t) {
  switch (action.type) {
    case 'on':
      real.noteOn(action.pitch, action.vel === undefined ? 100 : action.vel, action.ch || 0);
      model.noteOn(action.pitch, action.vel === undefined ? 100 : action.vel, action.ch || 0, t);
      break;
    case 'off':
      real.noteOff(action.pitch);
      model.noteOff(action.pitch, t);
      break;
    case 'param':
      real[action.key](action.value);
      model.setParam(action.key, action.value, t);
      break;
    case 'panic':
      real.panic();
      model.panic(t);
      break;
    default: throw new Error('unknown action ' + action.type);
  }
}

function runScenario(initialParams, initialChord, actions, durationMs, song) {
  song = song || { bpm: 120, num: 4, den: 4 };
  const engine = loadEngine(song);
  const real = engine.sb;
  const P0 = modelParams(initialParams);
  setRealParams(real, P0);
  engine.setNow(0);

  const modelMidi = [];
  const model = new M.Sim({
    params: P0, bpm: song.bpm, beatsPerBar: song.num * 4 / song.den,
    onMidi: function (bytes, meta, time) { modelMidi.push({ time: time, bytes: bytes.slice() }); }
  });

  const list = [];
  let order = 0;
  initialChord.forEach(function (p) { list.push({ t: 0, order: order++, type: 'on', pitch: p }); });
  actions.forEach(function (a) { list.push(Object.assign({ order: order++ }, a)); });
  list.sort(function (a, b) { return a.t - b.t || a.order - b.order; });

  let idx = 0;
  for (let t = 0; t <= durationMs; t += 4) {
    engine.setNow(t);
    while (idx < list.length && list[idx].t <= t) {
      applyAction(real, model, list[idx], t);
      idx++;
    }
    real.tick();
    model.tick(t);
  }

  assert.deepStrictEqual(modelMidi, engine.midi, 'MIDI stream differs from real engine');
  return engine.midi.length;
}

test('scheduler: default params — chord change, grace, idle stop, restart', () => {
  const chord = [53, 57, 60, 65, 69, 72];
  const actions = [
    { t: 3000, type: 'off', pitch: 57 },
    { t: 3400, type: 'on', pitch: 64 },
    { t: 5000, type: 'off', pitch: 53 },
    { t: 5010, type: 'off', pitch: 60 },
    { t: 5020, type: 'off', pitch: 65 },
    { t: 5030, type: 'off', pitch: 69 },
    { t: 5040, type: 'off', pitch: 72 },
    { t: 5050, type: 'off', pitch: 64 },
    { t: 5150, type: 'on', pitch: 48 },  // w tolerancji 220 ms — bez resetu
    { t: 5160, type: 'on', pitch: 55 },
    { t: 8000, type: 'off', pitch: 48 },
    { t: 8050, type: 'off', pitch: 55 }, // po 220 ms proces zgaśnie
    { t: 9000, type: 'on', pitch: 60 },  // nowy proces od taktu 0
    { t: 9000, type: 'on', pitch: 64 },
    { t: 11000, type: 'panic' },
    { t: 11200, type: 'on', pitch: 67 },
    { t: 11200, type: 'on', pitch: 72 }
  ];
  const count = runScenario({}, chord, actions, 15000);
  assert.ok(count > 40, 'expected a long MIDI stream, got ' + count);
});

test('scheduler: 3/4 at 93 BPM, voice toggles, rate/shape/gate/octave changes', () => {
  const randomActions = [
    { t: 500, type: 'param', key: 'arate', value: 1 },
    { t: 600, type: 'param', key: 'aratemode', value: 1 },
    { t: 700, type: 'param', key: 'ashape', value: 4 },
    { t: 800, type: 'param', key: 'bratemode', value: 2 },
    { t: 900, type: 'param', key: 'agate', value: 180 },
    { t: 1100, type: 'param', key: 'aoct', value: -1 },
    { t: 1300, type: 'param', key: 'startnotes', value: 6 },
    { t: 1300, type: 'param', key: 'targetnotes', value: 2 },
    { t: 1300, type: 'param', key: 'evolvebars', value: 1 },
    { t: 1700, type: 'param', key: 'aon', value: 0 },
    { t: 2600, type: 'param', key: 'aon', value: 1 },
    { t: 2900, type: 'param', key: 'driftbars', value: 1 },
    { t: 2900, type: 'param', key: 'driftsteps', value: 3 },
    { t: 3100, type: 'param', key: 'bshape', value: 3 },
    { t: 3300, type: 'param', key: 'bphase', value: 5 },
    { t: 3500, type: 'param', key: 'brate', value: 0 },
    { t: 3700, type: 'param', key: 'bgate', value: 200 },
    { t: 3900, type: 'param', key: 'boct', value: 2 },
    { t: 4100, type: 'param', key: 'bon', value: 0 },
    { t: 4300, type: 'param', key: 'velocity', value: 127 },
    { t: 4300, type: 'param', key: 'accent', value: 40 },
    { t: 4700, type: 'param', key: 'bon', value: 1 },
    { t: 5200, type: 'param', key: 'octaves', value: 1 },
    { t: 5200, type: 'param', key: 'driftbars', value: 0 },
    { t: 5600, type: 'off', pitch: 53 },
    { t: 5900, type: 'on', pitch: 70 },
    { t: 6400, type: 'param', key: 'arate', value: 0 },
    { t: 6400, type: 'param', key: 'aratemode', value: 2 },
    { t: 6400, type: 'param', key: 'brate', value: 2 },
    { t: 6400, type: 'param', key: 'bratemode', value: 1 },
    { t: 7200, type: 'param', key: 'arate', value: 4 },
    { t: 7400, type: 'param', key: 'startnotes', value: 1 },
    { t: 7400, type: 'param', key: 'targetnotes', value: 12 },
    { t: 7400, type: 'param', key: 'evolvebars', value: 16 }
  ];
  const count = runScenario({ aon: 1, bon: 1 }, [53, 57, 60, 65, 69, 72], randomActions, 16000,
    { bpm: 93, num: 3, den: 4 });
  assert.ok(count > 40, 'expected a long MIDI stream, got ' + count);
});

test('scheduler: pseudo-random stress scenarios (8 seeds, mixed meters/tempos)', () => {
  const songs = [
    { bpm: 120, num: 4, den: 4 }, { bpm: 133, num: 6, den: 8 }, { bpm: 87, num: 5, den: 4 },
    { bpm: 150, num: 4, den: 4 }, { bpm: 75, num: 7, den: 8 }, { bpm: 110, num: 3, den: 4 },
    { bpm: 98, num: 4, den: 4 }, { bpm: 128, num: 5, den: 8 }
  ];
  let seed = 20261229;
  const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 0x100000000; };
  const int = (lo, hi) => lo + Math.floor(rnd() * (hi - lo + 1));
  for (let s = 0; s < songs.length; s++) {
    const params = {};
    for (const p of M.PARAMS) {
      if (p.key === 'aon' || p.key === 'bon') params[p.key] = rnd() < 0.8 ? 1 : 0;
      else params[p.key] = int(p.min, p.max);
    }
    const chord = [];
    const n = int(2, 6);
    while (chord.length < n) {
      const p = int(48, 84);
      if (chord.indexOf(p) < 0) chord.push(p);
    }
    const actions = [];
    let t = 0;
    for (let a = 0; a < 26; a++) {
      t += int(80, 1400);
      const r = rnd();
      if (r < 0.28) actions.push({ t: t, type: 'on', pitch: int(48, 84), vel: int(40, 120) });
      else if (r < 0.52) actions.push({ t: t, type: 'off', pitch: int(48, 84) });
      else if (r < 0.93) {
        const key = PARAM_KEYS[int(0, PARAM_KEYS.length - 1)];
        const rg = RANGES[key];
        actions.push({ t: t, type: 'param', key: key, value: int(rg[0], rg[1]) });
      } else {
        actions.push({ t: t, type: 'panic' });
      }
    }
    runScenario(params, chord, actions, t + 3500, songs[s]);
  }
});

// ---------------------------------------------------------------- Pattern: stepInfo + state
test('stepInfo: matches model evaluateStep for random configs', () => {
  const engine = loadEngine();
  const sb = engine.sb;
  const songs = [
    { bpm: 120, num: 4, den: 4 }, { bpm: 93, num: 3, den: 4 }, { bpm: 133, num: 6, den: 8 },
    { bpm: 150, num: 7, den: 8 }, { bpm: 87, num: 5, den: 4 }
  ];
  let seed = 24681357;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x80000000; };
  const int = (lo, hi) => lo + Math.floor(rnd() * (hi - lo + 1));
  const shapes = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
  for (let i = 0; i < 160; i++) {
    const song = songs[int(0, songs.length - 1)];
    engine.setSong(song);
    engine.setNow(0);
    const P = {
      octaves: int(1, 3), startnotes: int(1, 12), targetnotes: int(1, 12), evolvebars: int(1, 16),
      driftbars: int(0, 16), driftsteps: int(1, 8),
      aon: 1, arate: int(0, 4), aratemode: int(0, 2), ashape: shapes[int(0, 11)], aphase: int(0, 15), agate: int(5, 200), aoct: int(-2, 2),
      bon: 1, brate: int(0, 4), bratemode: int(0, 2), bshape: shapes[int(0, 11)], bphase: int(0, 15), bgate: int(5, 200), boct: int(-2, 2),
      velocity: int(1, 127), accent: int(0, 40)
    };
    setRealParams(sb, P);
    const chord = [];
    const n = int(1, 7);
    for (let j = 0; j < n; j++) chord.push(int(30, 100));
    chord.forEach(p => sb.noteOn(p, 100, 0));
    const sorted = Array.from(new Set(chord)).sort((a, b) => a - b);
    const bpb = song.num * 4 / song.den;
    for (let j = 0; j < 4; j++) {
      const voice = rnd() < 0.5 ? 'A' : 'B';
      const k = int(0, 200);
      const info = sb.stepInfo(voice, k);
      const model = M.evaluateStep(P, sorted, voice, k, song.bpm, bpb);
      assert(info && model, `expected non-null step info (i=${i}, ${voice}, k=${k})`);
      for (const f of ['bar', 'A', 'idx', 'pitch', 'playable', 'velocity', 'accentApplied', 'ladderLen', 'nominalA']) {
        assert.strictEqual(info[f], model[f], `field ${f} mismatch (i=${i}, ${voice}, k=${k})`);
      }
      assert.strictEqual(info.notes.length, model.notes.length, `notes length mismatch (i=${i})`);
      for (let ni = 0; ni < info.notes.length; ni++) {
        for (const f of ['idx', 'pitch', 'playable', 'velocity', 'accentApplied']) {
          assert.strictEqual(info.notes[ni][f], model.notes[ni][f], `note ${ni} field ${f} mismatch (i=${i})`);
        }
      }
      assert.ok(Math.abs(info.beats - model.beats) < 1e-9, 'beats mismatch');
      assert.ok(Math.abs(info.phase - model.phase) < 1e-9, 'phase mismatch');
      assert.ok(Math.abs(info.durationMs - model.durationMs) < 1e-6, 'durationMs mismatch');
      assert.ok(Math.abs(info.durationBeats - model.durationBeats) < 1e-9, 'durationBeats mismatch');
    }
    sb.panic(); // clear held + running before next iteration
  }
});

test('state trace/preview match model evaluateStep and simulator stream', () => {
  const song = { bpm: 120, num: 4, den: 4 };
  const engine = loadEngine(song);
  const sb = engine.sb;
  const P0 = modelParams();
  setRealParams(sb, P0);
  const chord = [53, 57, 60, 65, 69, 72];
  engine.setNow(0);
  const modelOns = [];
  const sim = new M.Sim({
    params: P0, bpm: song.bpm, beatsPerBar: 4,
    onMidi: function (bytes, meta) { if (meta.kind === 'on') modelOns.push(meta); }
  });
  chord.forEach(p => { sb.noteOn(p, 100, 0); sim.noteOn(p, 100, 0, 0); });
  const duration = 9500; // exact beat = (9500 - 25) / 500 = 18.95
  for (let t = 0; t <= duration; t += 4) {
    engine.setNow(t);
    sb.tick();
    sim.tick(t);
  }
  sb.agate(P0.agate); // force a state snapshot at the end time
  const st = JSON.parse(engine.display[engine.display.length - 1][1]);
  const round4 = v => Math.round(v * 10000) / 10000;
  const bpb = 4;
  const winStart = st.beat - bpb;
  assert.strictEqual(st.beat, 18.95);
  assert.strictEqual(st.bar, 4);
  assert.deepStrictEqual(st.lad, M.buildLadder(chord, P0.octaves));
  function traceFromModel(voice) {
    const out = [];
    for (const m of modelOns) {
      if (m.voice !== voice) continue;
      if (m.beats > st.beat + 1e-6) continue;
      if (m.beats + m.durationBeats < winStart - 0.001) continue;
      out.push([m.k, round4(m.beats), m.pitch, round4(m.durationBeats), m.velocity, m.idx === 0 ? 1 : 0, m.A, m.ladderLen]);
    }
    return out;
  }
  assert.deepStrictEqual(st.tr.a, traceFromModel('A'), 'trace A vs simulator');
  assert.deepStrictEqual(st.tr.b, traceFromModel('B'), 'trace B vs simulator');
  assert(st.tr.a.length > 4 && st.tr.a.length < 20, 'A trace is a trimmed window, got ' + st.tr.a.length);
  function previewFromModel(voice, nextK) {
    const out = [];
    const stepBeats = M.rateBeats(P0[voice === 'A' ? 'arate' : 'brate'],
      P0[voice === 'A' ? 'aratemode' : 'bratemode']);
    const horizon = (st.bar + 2) * st.beatsPerBar; // preview covers the whole visible window
    for (let k = nextK; k * stepBeats < horizon - 1e-9; k++) {
      const info = M.evaluateStep(P0, chord, voice, k, song.bpm, 4);
      if (info && info.playable) {
        for (const n of info.notes) {
          if (!n.playable) continue;
          out.push([info.k, round4(info.beats), n.pitch, round4(info.durationBeats),
            n.velocity, n.idx === 0 ? 1 : 0, info.A, info.ladderLen]);
        }
      }
    }
    return out;
  }
  assert.strictEqual(st.pv.a[0][0], sb.nextA, 'preview A starts at nextA');
  assert.strictEqual(st.pv.b[0][0], sb.nextB, 'preview B starts at nextB');
  assert.deepStrictEqual(st.pv.a, previewFromModel('A', sb.nextA), 'preview A vs model');
  assert.deepStrictEqual(st.pv.b, previewFromModel('B', sb.nextB), 'preview B vs model');
});

test('Block: engine and documentation model agree on multi-note trace, preview and stream', () => {
  const song = { bpm: 120, num: 4, den: 4 };
  const engine = loadEngine(song);
  const sb = engine.sb;
  const P = modelParams({
    octaves: 1, startnotes: 3, targetnotes: 3, evolvebars: 1, driftbars: 0, driftsteps: 1,
    aon: 1, arate: 2, aratemode: 0, ashape: 11, aphase: 0, agate: 70, aoct: 0,
    bon: 1, brate: 1, bratemode: 0, bshape: 11, bphase: 1, bgate: 50, boct: 0,
    velocity: 96, accent: 12
  });
  setRealParams(sb, P);
  engine.setNow(0);
  const chord = [60, 64, 67];
  const modelOns = [];
  const sim = new M.Sim({
    params: P, bpm: song.bpm, beatsPerBar: 4,
    onMidi: function (bytes, meta) { if (meta.kind === 'on') modelOns.push(meta); }
  });
  chord.forEach(p => { sb.noteOn(p, 100, 0); sim.noteOn(p, 100, 0, 0); });
  for (let t = 0; t <= 3000; t += 4) {
    engine.setNow(t); sb.tick(); sim.tick(t);
  }
  sb.agate(P.agate); // force snapshot
  const st = JSON.parse(engine.display[engine.display.length - 1][1]);
  const round4 = v => Math.round(v * 10000) / 10000;
  const winStart = st.beat - 4;
  function traceFromModel(voice) {
    const out = [];
    for (const m of modelOns) {
      if (m.voice !== voice) continue;
      if (m.beats > st.beat + 1e-6) continue;
      if (m.beats + m.durationBeats < winStart - 0.001) continue;
      out.push([m.k, round4(m.beats), m.pitch, round4(m.durationBeats), m.velocity, m.idx === 0 ? 1 : 0, m.A, m.ladderLen]);
    }
    return out;
  }
  assert.deepStrictEqual(st.tr.a, traceFromModel('A'), 'Block trace A');
  assert.deepStrictEqual(st.tr.b, traceFromModel('B'), 'Block trace B');
  assert(st.tr.a.some((e, i) => i > 0 && e[0] === st.tr.a[i - 1][0]), 'A trace has two notes with the same k');
  assert(st.tr.a.some(e => e[2] === 64 && e[5] === 0), 'upper dyad note is present without accent');
  assert(st.tr.a.some(e => e[2] === 60 && e[5] === 1), 'root note is present with accent flag');

  function previewFromModel(voice, nextK) {
    const out = [];
    const stepBeats = M.rateBeats(P[voice === 'A' ? 'arate' : 'brate'], P[voice === 'A' ? 'aratemode' : 'bratemode']);
    const horizon = (st.bar + 2) * st.beatsPerBar;
    for (let k = nextK; k * stepBeats < horizon - 1e-9; k++) {
      const info = M.evaluateStep(P, chord, voice, k, song.bpm, 4);
      for (const n of info.notes) {
        if (!n.playable) continue;
        out.push([info.k, round4(info.beats), n.pitch, round4(info.durationBeats),
          n.velocity, n.idx === 0 ? 1 : 0, info.A, info.ladderLen]);
      }
    }
    return out;
  }
  assert.deepStrictEqual(st.pv.a, previewFromModel('A', sb.nextA), 'Block preview A');
  assert.deepStrictEqual(st.pv.b, previewFromModel('B', sb.nextB), 'Block preview B');
  // engine MIDI stream Note On sequence equals simulator's
  const engOns = engine.midi.filter(m => (m.bytes[0] & 0xF0) === 0x90 && m.bytes[2] > 0).map(m => [m.bytes[1], m.bytes[2]]);
  const modOns = modelOns.map(m => [m.pitch, m.velocity]);
  assert.deepStrictEqual(engOns, modOns, 'Note On stream with Block matches model');
  assert(engOns.length > sb.nextA + sb.nextB, 'Block fires more notes than steps');
});

test('sequenceCycle: matches model sequenceCycle for random configs and meters', () => {
  const songs = [
    { bpm: 120, num: 4, den: 4 }, { bpm: 93, num: 3, den: 4 }, { bpm: 133, num: 6, den: 8 },
    { bpm: 150, num: 7, den: 8 }, { bpm: 87, num: 5, den: 4 }, { bpm: 110, num: 5, den: 8 }
  ];
  let seed = 192837465;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x80000000; };
  const int = (lo, hi) => lo + Math.floor(rnd() * (hi - lo + 1));
  const shapes = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
  for (let i = 0; i < 120; i++) {
    const song = songs[int(0, songs.length - 1)];
    const engine = loadEngine(song);
    const sb = engine.sb;
    engine.setNow(0);
    const P = {
      octaves: int(1, 3), startnotes: int(1, 12), targetnotes: int(1, 12), evolvebars: int(1, 16),
      driftbars: int(0, 16), driftsteps: int(1, 8),
      aon: rnd() < 0.85 ? 1 : 0, arate: int(0, 4), aratemode: int(0, 2), ashape: shapes[int(0, 11)], aphase: int(0, 15), agate: int(5, 200), aoct: int(-2, 2),
      bon: rnd() < 0.85 ? 1 : 0, brate: int(0, 4), bratemode: int(0, 2), bshape: shapes[int(0, 11)], bphase: int(0, 15), bgate: int(5, 200), boct: int(-2, 2),
      velocity: int(1, 127), accent: int(0, 40)
    };
    setRealParams(sb, P);
    const chord = [];
    const n = int(1, 5);
    while (chord.length < n) {
      const p = int(45, 80);
      if (chord.indexOf(p) < 0) chord.push(p);
    }
    chord.forEach(p => sb.noteOn(p, 100, 0));
    const st = JSON.parse(engine.display[engine.display.length - 1][1]);
    const bpb = song.num * 4 / song.den;
    const expected = M.sequenceCycle(P, st.k, bpb);
    assert.deepStrictEqual(st.cyc, expected, `cyc mismatch i=${i} song=${JSON.stringify(song)} P=${JSON.stringify(P)} K=${st.k}`);
    assert.strictEqual(sb.contourPeriod(P.ashape, Math.min(st.k, P.targetnotes)),
      M.contourPeriod(P.ashape, Math.min(st.k, P.targetnotes)));
    sb.panic();
  }
});

test('sequenceCycle: formula period is minimal for curated scenarios', () => {
  const P0 = M.cloneDefaults();
  const cases = [
    { P: Object.assign({}, P0, { octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 2, driftsteps: 1, arate: 2, ashape: 0, brate: 2, bshape: 2 }), K: 9, bpb: 4, pre: 8, len: 60 },
    { P: Object.assign({}, P0, { octaves: 1, startnotes: 4, targetnotes: 4, evolvebars: 1, driftbars: 1, driftsteps: 1, arate: 1, ashape: 0, brate: 1, bshape: 0 }), K: 4, bpb: 4, pre: 0, len: 4 },
    { P: Object.assign({}, P0, { octaves: 2, startnotes: 6, targetnotes: 2, evolvebars: 1, driftbars: 4, driftsteps: 1, arate: 2, ashape: 1, brate: 1, bshape: 4 }), K: 9, bpb: 4, pre: 4, len: 8 },
    // Triola 1/8T (1/3 beatu): 12 krokow/takt, okres konturu 5 -> 5 taktow.
    { P: Object.assign({}, P0, { octaves: 1, startnotes: 5, targetnotes: 5, evolvebars: 1, driftbars: 0, aon: 1, arate: 2, aratemode: 1, ashape: 0, bon: 0 }), K: 5, bpb: 4, pre: 0, len: 5 },
    // Kropka 1/8. (3/4 beatu): L * 16/3 krokow musi byc podzielne przez 5 -> L = 15 taktow.
    { P: Object.assign({}, P0, { octaves: 1, startnotes: 5, targetnotes: 5, evolvebars: 1, driftbars: 0, aon: 1, arate: 2, aratemode: 2, ashape: 0, bon: 0 }), K: 5, bpb: 4, pre: 0, len: 15 }
  ];
  function holds(P, K, bpb, pre, L) {
    const A = Math.min(K, P.targetnotes);
    const T = L * bpb;
    for (const voice of ['A', 'B']) {
      if (voice === 'A' && !P.aon) continue;
      if (voice === 'B' && !P.bon) continue;
      const rateIdx = voice === 'A' ? P.arate : P.brate;
      const modeIdx = voice === 'A' ? P.aratemode : P.bratemode;
      const shape = voice === 'A' ? P.ashape : P.bshape;
      const r = M.rateBeats(rateIdx, modeIdx);
      const n = T / r;
      if (Math.abs(n - Math.round(n)) > 1e-7) return false;
      const nInt = Math.round(n);
      const k0 = Math.ceil((pre * bpb) / r - 1e-9);
      const db = P.driftbars > 0 ? P.driftbars : 1;
      const barsCover = Math.max(2 * L, db + 2) + 1;
      const kEnd = Math.ceil(((pre + barsCover) * bpb) / r - 1e-9);
      for (let k = k0; k < kEnd; k++) {
        const b1 = Math.floor((k * r) / bpb + 1e-9);
        const b2 = Math.floor(((k + nInt) * r) / bpb + 1e-9);
        if (Math.min(K, M.activeCountAtBar(P, b1)) !== Math.min(K, M.activeCountAtBar(P, b2))) return false;
        const ph1 = voice === 'A' ? P.aphase : P.bphase + M.driftAtBar(P, b1);
        const ph2 = voice === 'A' ? P.aphase : P.bphase + M.driftAtBar(P, b2);
        if (JSON.stringify(M.contourIndices(shape, k + ph1, A)) !== JSON.stringify(M.contourIndices(shape, k + nInt + ph2, A))) return false;
      }
    }
    return true;
  }
  for (const c of cases) {
    assert.deepStrictEqual(M.sequenceCycle(c.P, c.K, c.bpb), { pre: c.pre, len: c.len });
    assert.ok(holds(c.P, c.K, c.bpb, c.pre, c.len), 'reported period must hold');
    for (let L = 1; L < c.len; L++) {
      assert.ok(!holds(c.P, c.K, c.bpb, c.pre, L), `smaller period ${L} should not hold`);
    }
  }
});

console.log('\n' + passed + ' passed, ' + failures.length + ' failed');
if (failures.length) { failures.forEach(f => console.log(' - ' + f)); process.exit(1); }
