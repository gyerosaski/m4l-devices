#!/usr/bin/env node
/*
 * Test natywnych presetow Ableton .adv dla Metamorphosis.
 *
 * Sprawdza presets.json, pliki presets/*.adv (gzip + XML MxDeviceMidiEffect),
 * pelny schemat 22 parametrow, wartości Manual, referencje PatchSlot/LastPresetRef
 * oraz podstawowe wlasnosci muzyczne przez docs/model.js (w tym Block i akcent).
 *
 * Usage: node test_metamorphosis_presets.js
 */
'use strict';
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');
const assert = require('assert');
const M = require('./docs/model.js');

const DIR = __dirname;
const PRESETS_DIR = path.join(DIR, 'presets');
const TEMPLATE = path.join(PRESETS_DIR, '_template.adv.tmpl');
const DEFS_FILE = path.join(DIR, 'presets.json');
const AMXD = path.join(DIR, 'Metamorphosis.amxd');
const REL_PATCH = 'Presets/MIDI Effects/Max MIDI Effect/Metamorphosis/Metamorphosis.amxd';

let passed = 0;
const failures = [];
function test(name, fn) {
  try { fn(); passed++; console.log('PASS ' + name); }
  catch (e) { failures.push(name + ': ' + e.message); console.log('FAIL ' + name + ' - ' + e.message); }
}

const EXPECTED_SHORTNAMES = {
  aphase: 'Phase', bphase: 'Phase',
  agate: 'Gate', bgate: 'Gate',
  aoct: 'Octave', boct: 'Octave'
};

function readAdv(file) {
  const raw = fs.readFileSync(file);
  const xml = zlib.gunzipSync(raw).toString('utf8');
  const params = [];
  const blockRe = /<MxD(?:Int|Enum|Float)Parameter Id="(\d+)">([\s\S]*?)<\/MxD(?:Int|Enum|Float)Parameter>/g;
  let m;
  while ((m = blockRe.exec(xml))) {
    const id = Number(m[1]);
    const block = m[2];
    const idxM = block.match(/<Index Value="(\d+)" \/>/);
    const nameM = block.match(/<Name Value="([^"]*)" \/>/);
    const shortM = block.match(/<ShortName Value="([^"]*)" \/>/);
    const minM = block.match(/<MinValue Value="(-?\d+)" \/>/);
    const maxM = block.match(/<MaxValue Value="(-?\d+)" \/>/);
    const defM = block.match(/<Default Value="(-?\d+)" \/>/);
    const manM = block.match(/<Timeable>[\s\S]*?<Manual Value="(-?\d+)"/);
    const namesM = block.match(/<Names>([\s\S]*?)<\/Names>/);
    const options = namesM ? Array.from(namesM[1].matchAll(/<Name Value="([^"]*)" \/>/g)).map(x => x[1]) : [];
    params.push({
      id, index: idxM ? Number(idxM[1]) : null,
      name: nameM ? nameM[1] : null,
      shortname: shortM ? shortM[1] : null,
      min: minM ? Number(minM[1]) : null,
      max: maxM ? Number(maxM[1]) : null,
      def: defM ? Number(defM[1]) : null,
      manual: manM ? Number(manM[1]) : null,
      options
    });
  }
  const patchBlock = (xml.match(/<PatchSlot>([\s\S]*?)<\/PatchSlot>/) || [])[1] || '';
  const lastRefBlock = (xml.match(/<LastPresetRef>([\s\S]*?)<\/LastPresetRef>/) || [])[1] || '';
  return {
    raw, xml, params,
    isMxDevice: /<MxDeviceMidiEffect>/.test(xml),
    patchRel: (patchBlock.match(/<RelativePath Value="([^"]*)"/) || [])[1] || null,
    patchPath: (patchBlock.match(/<Path Value="([^"]*)"/) || [])[1] || null,
    patchSize: (patchBlock.match(/<OriginalFileSize Value="(\d+)"/) || [])[1] || null,
    lastPresetRel: (lastRefBlock.match(/<RelativePath Value="([^"]*)"/) || [])[1] || null,
    username: (xml.match(/<UserName Value="([^"]*)"/) || [])[1] || null
  };
}

const defs = JSON.parse(fs.readFileSync(DEFS_FILE, 'utf8'));
const presets = defs.presets;
function filenameOf(p) { return p.id + ' ' + p.name + '.adv'; }
function withParams(preset) {
  const out = {};
  for (const k of Object.keys(M.DEFAULTS)) out[k] = preset.params[k];
  return out;
}

// ---------------------------------------------------------------- definitions / files
test('presets.json: 12 presets, ids 01..12, unique ASCII names, 22 params', () => {
  assert.strictEqual(defs.device, 'Metamorphosis');
  assert.strictEqual(presets.length, 12);
  const ids = new Set(), names = new Set();
  presets.forEach((p, i) => {
    assert.strictEqual(p.id, String(i + 1).padStart(2, '0'), 'id order');
    assert.ok(/^[A-Za-z0-9][A-Za-z0-9 .()-]*$/.test(p.name), 'name safe: ' + p.name);
    assert.ok(!ids.has(p.id), 'duplicate id ' + p.id);
    assert.ok(!names.has(p.name.toLowerCase()), 'duplicate name ' + p.name);
    ids.add(p.id); names.add(p.name.toLowerCase());
    assert.strictEqual(typeof p.description, 'string');
    assert.ok(p.description.length > 5, 'description for ' + p.id);
    assert.deepStrictEqual(Object.keys(p.params).sort(), Object.keys(M.DEFAULTS).sort());
    for (const key of Object.keys(M.DEFAULTS)) {
      assert.ok(Number.isInteger(p.params[key]), p.id + ' ' + key + ' integer');
    }
  });
});

test('presets/: template + exactly 12 generated .adv files', () => {
  assert.ok(fs.existsSync(TEMPLATE), '_template.adv.tmpl exists');
  const actual = fs.readdirSync(PRESETS_DIR).filter(f => f.endsWith('.adv')).sort();
  const expected = presets.map(filenameOf).sort();
  assert.deepStrictEqual(actual, expected);
  const template = readAdv(TEMPLATE);
  assert.ok(template.isMxDevice);
  assert.strictEqual(template.params.length, 22);
});

// ---------------------------------------------------------------- each preset
for (const preset of presets) {
  test('adv ' + preset.id + ' ' + preset.name + ': XML, schema and values', () => {
    const file = path.join(PRESETS_DIR, filenameOf(preset));
    const adv = readAdv(file);
    assert.strictEqual(adv.params.length, 22, '22 parameters');
    assert.ok(adv.isMxDevice, 'MxDeviceMidiEffect');
    assert.ok(/^<\?xml/.test(adv.xml));
    assert.strictEqual(adv.patchRel, REL_PATCH, 'PatchSlot relative path');
    assert.ok(adv.patchPath && adv.patchPath.endsWith(REL_PATCH), 'PatchSlot absolute path');
    assert.strictEqual(adv.patchSize, String(fs.statSync(AMXD).size), 'PatchSlot matches repo .amxd size');
    assert.strictEqual(adv.lastPresetRel,
      'Presets/MIDI Effects/Max MIDI Effect/Metamorphosis/' + filenameOf(preset), 'LastPresetRef relative path');
    assert.strictEqual(adv.username, preset.name, 'UserName');

    adv.params.forEach((xmlP, i) => {
      const p = M.PARAMS[i];
      const expectedShort = EXPECTED_SHORTNAMES[p.key] || p.shortname;
      assert.strictEqual(xmlP.id, i, 'block id ' + i);
      assert.strictEqual(xmlP.index, i, 'Index ' + i);
      assert.strictEqual(xmlP.name, p.longname, 'Name ' + i + ' (' + p.key + ')');
      assert.strictEqual(xmlP.shortname, expectedShort, 'ShortName ' + i + ' (' + p.key + ')');
      assert.strictEqual(xmlP.min, p.min, 'MinValue ' + p.key);
      assert.strictEqual(xmlP.max, p.max, 'MaxValue ' + p.key);
      assert.strictEqual(xmlP.def, p.def, 'Default ' + p.key);
      let expectedOptions = [];
      if (p.kind === 'select' || p.kind === 'segmented') expectedOptions = p.options;
      if (p.kind === 'toggle') expectedOptions = ['Off', 'On'];
      assert.deepStrictEqual(xmlP.options, expectedOptions, 'enum ' + p.key);
      const value = preset.params[p.key];
      assert.strictEqual(xmlP.manual, value, 'Manual ' + p.key);
      assert.ok(value >= p.min && value <= p.max, 'range ' + p.key);
      if (expectedOptions.length) assert.ok(value >= 0 && value < expectedOptions.length, 'option ' + p.key);
    });
  });
}

// ---------------------------------------------------------------- bank-level coverage
test('bank covers all 12 shapes, all 3 rate modes and voice B off', () => {
  const shapes = new Set(), modes = new Set();
  let bOff = 0;
  for (const preset of presets) {
    if (preset.params.aon) {
      shapes.add(preset.params.ashape);
      modes.add(preset.params.aratemode);
    }
    if (preset.params.bon) {
      shapes.add(preset.params.bshape);
      modes.add(preset.params.bratemode);
    } else {
      bOff++;
    }
  }
  assert.deepStrictEqual(Array.from(shapes).sort((a, b) => a - b), M.SHAPE_LABELS.map((_, i) => i));
  assert.deepStrictEqual(Array.from(modes).sort((a, b) => a - b), [0, 1, 2]);
  assert.ok(bOff >= 1, 'at least one preset with B off');
});

test('every preset emits playable notes on a held chord, velocities and accent stay valid', () => {
  const chord = [52, 55, 59, 64]; // E G B E
  for (const preset of presets) {
    const P = withParams(preset);
    for (const voice of ['A', 'B']) {
      if ((voice === 'A' ? P.aon : P.bon) === 0) continue;
      const rate = voice === 'A' ? P.arate : P.brate;
      const mode = voice === 'A' ? P.aratemode : P.bratemode;
      const stepBeats = M.rateBeats(rate, mode);
      const steps = Math.ceil(4 / stepBeats) + 1;
      let playableSteps = 0;
      for (let k = 0; k < steps; k++) {
        const info = M.evaluateStep(P, chord, voice, k, 120, 4);
        assert.ok(info && info.notes.length >= 1, preset.id + ' ' + voice + ' k=' + k + ' has notes');
        if (info.notes.some(n => n.playable)) playableSteps++;
        for (const n of info.notes) {
          assert.ok(n.velocity >= 1 && n.velocity <= 127, 'velocity range');
          assert.strictEqual(n.accentApplied, n.idx === 0 ? P.accent : 0, 'accent only on index 0');
          const expectedVel = n.idx === 0 ? Math.min(127, P.velocity + P.accent) : P.velocity;
          assert.strictEqual(n.velocity, expectedVel, 'velocity value');
        }
      }
      assert.ok(playableSteps > 0, preset.id + ' ' + voice + ' playable');
    }
  }
});

test('Block Etude: A=3 alternates [0+1] and [2] with accent only on index 0', () => {
  const p = presets.find(x => x.name === 'Block Etude');
  const P = withParams(p);
  assert.strictEqual(P.ashape, 11);
  assert.strictEqual(P.aon, 1);
  assert.strictEqual(P.bon, 0);
  const s0 = M.evaluateStep(P, [50, 53, 57], 'A', 0, 120, 4); // D F A triad
  const s1 = M.evaluateStep(P, [50, 53, 57], 'A', 1, 120, 4);
  assert.deepStrictEqual(s0.notes.map(n => n.idx), [0, 1]);
  assert.deepStrictEqual(s1.notes.map(n => n.idx), [2]);
  assert.deepStrictEqual(s0.notes.map(n => n.velocity), [108, 96]);
  assert.deepStrictEqual(s1.notes.map(n => n.velocity), [96]);
  assert.deepStrictEqual(s0.notes.map(n => n.accentApplied), [12, 0]);
});

test('Block Chorus: A=6 alternates lower dyad [0+1] and upper triad [3+4+5]', () => {
  const p = presets.find(x => x.name === 'Block Chorus');
  const P = withParams(p);
  assert.strictEqual(P.ashape, 11);
  const chord = [48, 52, 55, 59];
  const s0 = M.evaluateStep(P, chord, 'A', 0, 120, 4);
  const s1 = M.evaluateStep(P, chord, 'A', 1, 120, 4);
  assert.deepStrictEqual(s0.notes.map(n => n.idx), [0, 1]);
  assert.deepStrictEqual(s1.notes.map(n => n.idx), [3, 4, 5]);
  assert.deepStrictEqual(s0.notes.map(n => n.velocity), [106, 92]);
  assert.deepStrictEqual(s1.notes.map(n => n.velocity), [92, 92, 92]);
});

test('process presets: Additive Bloom 2->6 over 8 bars, Subtractive Tide 6->2 over 4 bars', () => {
  const add = withParams(presets.find(x => x.name === 'Additive Bloom'));
  assert.deepStrictEqual([0, 2, 4, 6, 8].map(b => M.activeCountAtBar(add, b)), [2, 3, 4, 5, 6]);
  const sub = withParams(presets.find(x => x.name === 'Subtractive Tide'));
  assert.deepStrictEqual([0, 1, 2, 3, 4].map(b => M.activeCountAtBar(sub, b)), [6, 5, 4, 3, 2]);
  const can = withParams(presets.find(x => x.name === 'Phase Canon'));
  assert.deepStrictEqual([0, 1, 2, 3, 4].map(b => M.driftAtBar(can, b)), [0, 1, 2, 3, 4]);
  // At bar 4 the drift offset is 4, which wraps to unison on a 4-note active ladder.
  const bar4Step = M.evaluateStep(can, [52, 55, 59, 64], 'B', Math.ceil(4 * 4 / M.rateBeats(can.brate, can.bratemode)), 120, 4);
  const bar0Step = M.evaluateStep(can, [52, 55, 59, 64], 'B', 0, 120, 4);
  assert.strictEqual(bar4Step.patternStep % 4, bar0Step.patternStep % 4);
});

console.log('\n' + passed + ' passed, ' + failures.length + ' failed');
if (failures.length) { failures.forEach(f => console.log(' - ' + f)); process.exit(1); }
