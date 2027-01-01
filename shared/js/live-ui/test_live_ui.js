/* Testy jednostkowe współdzielonego pakietu Live UI (bez DOM i bez przeglądarki). */
'use strict';
const assert = require('assert');
const theme = require('./live-ui-theme.js');
const draw = require('./live-ui-draw.js');
const display = require('./live-ui-display.js');
const device = require('./live-ui-device.js');

let passed = 0;
const failures = [];
function test(name, fn) {
  try { fn(); passed++; console.log('  ok  ' + name); }
  catch (e) { failures.push({ name, error: e }); console.log('FAIL  ' + name + '\n      ' + (e && e.message)); }
}

function mockCtx() {
  const log = { arcs: [], fillRects: [], texts: [], lines: [], paths: [], fills: [], strokes: [], strokeRects: [], lineWidths: [], style: [] };
  const state = { font: '', fillStyle: '', strokeStyle: '', lineWidth: 1, lineCap: 'butt', textAlign: 'left', textBaseline: 'alphabetic', letterSpacing: '0px' };
  let lastMove = null;
  const ctx = new Proxy(state, {
    get(t, prop) {
      if (prop in t) return t[prop];
      if (prop === 'measureText') return s => ({ width: String(s).length * 5 + (t.letterSpacing ? parseFloat(t.letterSpacing) * String(s).length : 0) });
      if (prop === 'beginPath') return () => { log.paths.push('begin'); lastMove = null; };
      if (prop === 'moveTo') return (x, y) => { lastMove = [x, y]; };
      if (prop === 'lineTo') return (x, y) => { if (lastMove) log.lines.push([lastMove[0], lastMove[1], x, y]); lastMove = [x, y]; };
      if (prop === 'arc') return (cx, cy, r, a0, a1) => { log.arcs.push({ cx, cy, r, a0, a1, lw: t.lineWidth, color: t.strokeStyle, cap: t.lineCap }); };
      if (prop === 'fillRect') return (x, y, w, h) => { log.fillRects.push({ x, y, w, h, color: t.fillStyle }); };
      if (prop === 'fillText') return (s, x, y) => { log.texts.push({ s: String(s), x, y, color: t.fillStyle, font: t.font, align: t.textAlign }); };
      if (prop === 'strokeRect') return (x, y, w, h) => { log.strokeRects.push({ x, y, w, h, lw: t.lineWidth, color: t.strokeStyle }); };
      if (prop === 'fill') return () => { log.fills.push(t.fillStyle); };
      if (prop === 'stroke') return () => { log.strokes.push({ color: t.strokeStyle, lw: t.lineWidth, cap: t.lineCap }); };
      return () => {};
    },
    set(t, prop, val) { t[prop] = val; return true; }
  });
  return { ctx, log, state };
}

console.log('\nLive UI — theme i draw');

test('theme: paleta i accentColor', () => {
  assert.deepStrictEqual(theme.COLORS.bg, [52, 52, 52]);
  assert.deepStrictEqual(theme.COLORS.accentA, [255, 173, 86]);
  assert.deepStrictEqual(theme.COLORS.accentB, [3, 195, 213]);
  assert.deepStrictEqual(theme.COLORS.accentN, [131, 131, 131]);
  assert.deepStrictEqual(theme.COLORS.sep, [40, 40, 40]);
  assert.deepStrictEqual(theme.LCD_COLORS.bg, [15, 15, 15]);
  assert.deepStrictEqual(theme.LCD_COLORS.frame, [64, 64, 64]);
  assert.deepStrictEqual(theme.LCD_COLORS.title, [216, 216, 216]);
  assert.deepStrictEqual(theme.accentColor('A'), [255, 173, 86]);
  assert.deepStrictEqual(theme.accentColor('B'), [3, 195, 213]);
  assert.deepStrictEqual(theme.accentColor('N'), [131, 131, 131]);
  assert.deepStrictEqual(draw.formatInt(12.4), '12');
  assert.strictEqual(draw.formatPercent(90), '90 %');
});

test('drawDial: tor 121°..417°, łuk wypełnienia, igła, etykieta i wartość', () => {
  const { ctx, log } = mockCtx();
  const spec = { rect: [10, 10, 50, 47], label: 'Octaves', accent: 'N', min: 1, max: 3, format: draw.formatInt };
  draw.drawDial(ctx, spec, 2);
  assert.deepStrictEqual(log.texts.map(t => t.s), ['Octaves', '2']);
  const track = log.arcs[0], fill = log.arcs[1];
  const r0 = 121 * Math.PI / 180, sweep = 296 * Math.PI / 180;
  assert(Math.abs(track.a0 - r0) < 1e-9 && Math.abs(track.a1 - (r0 + sweep)) < 1e-9, 'kąty toru');
  assert(Math.abs(track.cx - 35) < 1e-9 && Math.abs(track.cy - 35.5) < 1e-9);
  const strokes = log.strokes;
  assert(strokes[0].lw === 2.0 && strokes[0].color === 'rgb(9,9,9)', 'tor: szerokość 2.0, kolor #090909');
  assert(strokes[1].lw === 2.5 && strokes[1].color === 'rgb(131,131,131)', 'wypełnienie: 2.5, kolor neutralny');
  assert(strokes[2].lw === 2.5 && strokes[2].color === 'rgb(15,15,15)' && strokes[2].cap === 'round', 'igła');
  assert(Math.abs(fill.a1 - (r0 + sweep * 0.5)) < 1e-9, 'wypełnienie do 50%');
  assert.strictEqual(log.fills[log.fills.length - 1] === undefined, true); // igła to stroke, nie fill
  const needle = log.lines[log.lines.length - 1];
  assert(needle && Math.abs(needle[0] - 35) < 1e-9, 'igła startuje w środku x');
  // bipolar: wartość 0 → brak łuku wypełnienia
  const b = mockCtx();
  draw.drawDial(b.ctx, { rect: [0, 0, 48, 47], label: 'Octave', accent: 'A', min: -2, max: 2 }, 0);
  assert.strictEqual(b.log.arcs.length, 1, 'bipolar 0: tylko tor');
  const b2 = mockCtx();
  draw.drawDial(b2.ctx, { rect: [0, 0, 48, 47], label: 'Octave', accent: 'A', min: -2, max: 2 }, 1);
  assert.strictEqual(b2.log.arcs.length, 2, 'bipolar 1: łuk od środka');
  assert(Math.abs(b2.log.arcs[1].a0 - (r0 + sweep * 0.5)) < 1e-9, 'bipolar start w środku');
  // format wartości
  const g = mockCtx();
  draw.drawDial(g.ctx, { rect: [0, 0, 48, 47], label: 'Gate', accent: 'A', min: 5, max: 200, format: draw.formatPercent }, 90);
  assert.strictEqual(g.log.texts[1].s, '90 %');
});

test('drawMenu, drawTab, drawToggle, drawComment, drawSeparator, drawVoiceBar', () => {
  const m = mockCtx();
  draw.drawMenu(m.ctx, [310, 77, 52, 20], { text: '1/8', accent: 'A' });
  const fr = m.log.fillRects;
  assert.deepStrictEqual([fr[0].x, fr[0].y, fr[0].w, fr[0].h], [311, 78, 50, 13], 'obwódka menu');
  assert.deepStrictEqual([fr[1].x, fr[1].y, fr[1].w, fr[1].h], [312, 79, 48, 11], 'tło menu');
  assert.strictEqual(fr[0].color, 'rgb(9,9,9)');
  assert.strictEqual(fr[1].color, 'rgb(29,29,29)');
  assert.strictEqual(m.log.texts[0].s, '1/8');
  assert.strictEqual(m.log.fills[m.log.fills.length - 1], 'rgb(255,173,86)', 'akcentowy trójkąt');

  const t = mockCtx();
  draw.drawTab(t.ctx, [377, 77, 108, 20], { options: ['Straight', 'Triplet', 'Dotted'], index: 1, accent: 'A' });
  assert.deepStrictEqual(t.log.texts.map(x => x.s), ['Straight', 'Triplet', 'Dotted']);
  assert.strictEqual(t.log.texts[1].color, '#0f0f0f');
  // aktywny segment 2: pełny akcent 32×16 na pozycji 36 px
  assert(t.log.fillRects.some(r => r.color === 'rgb(255,173,86)' && r.x === 415 && r.y === 79 && r.w === 32 && r.h === 16), 'aktywne tło segmentu');
  // taby o innej liczbie segmentów i szerokości
  const t2 = mockCtx();
  draw.drawTab(t2.ctx, [0, 0, 90, 20], { options: ['A', 'B'], index: 0, accent: 'B' });
  assert(t2.log.fillRects.some(r => r.color === 'rgb(3,195,213)' && r.w === 41 && r.x === 2), 'generyczna szerokość segmentu');

  const g = mockCtx();
  draw.drawToggle(g.ctx, [273, 76, 22, 22], true, 'A');
  assert.deepStrictEqual(g.log.fillRects.map(r => [r.x, r.y, r.w, r.h, r.color]), [
    [274, 77, 20, 20, 'rgb(9,9,9)'],
    [275, 78, 18, 18, 'rgb(255,173,86)']
  ]);
  const g2 = mockCtx();
  draw.drawToggle(g2.ctx, [273, 76, 22, 22], false, 'B');
  assert.strictEqual(g2.log.fillRects[1].color, 'rgb(22,22,22)');

  const c = mockCtx();
  draw.drawComment(c.ctx, [310, 61, 52, 14], 'Rate', { size: 9.5, weight: 400, pad: 4.5, baseline: 11 });
  assert.strictEqual(c.log.texts[0].s, 'Rate');
  assert.strictEqual(c.log.texts[0].x, 314.5);
  assert.strictEqual(c.log.texts[0].y, 72);

  const s = mockCtx();
  draw.drawSeparator(s.ctx, [248, 58, 505, 2]);
  assert.deepStrictEqual([s.log.fillRects[0].x, s.log.fillRects[0].y, s.log.fillRects[0].w, s.log.fillRects[0].h, s.log.fillRects[0].color],
    [248, 58, 505, 2, 'rgb(40,40,40)']);

  const b = mockCtx();
  draw.drawVoiceBar(b.ctx, { full: [243, 61, 1, 45], half: [[242, 61, 1, 45], [244, 61, 1, 45]], color: [255, 173, 86], halfColor: [152, 111, 68] });
  assert.strictEqual(b.log.fillRects.length, 3);
  assert.strictEqual(b.log.fillRects[2].color, 'rgb(255,173,86)');
  assert.strictEqual(b.log.fillRects[0].color, 'rgb(152,111,68)');
});

console.log('\nLive UI — display');

test('display: paleta LCD, well, siatka, nuty, playhead, stopka', () => {
  const C = display.lcdPalette();
  assert.deepStrictEqual(C.bg, [15, 15, 15]);
  assert.strictEqual(C.gridBeat, 'rgba(210,210,210,0.42)');
  assert.strictEqual(C.gridBar, 'rgba(210,210,210,0.95)');
  assert.strictEqual(C.block, 'rgba(64,64,64,0.55)');
  assert.strictEqual(display.lcdPalette(theme.LCD_COLORS).muted, 'rgba(170,170,170,0.72)');

  const w = mockCtx();
  display.drawWell(w.ctx, 228, 152, C);
  assert.strictEqual(w.log.fills.includes('rgb(15,15,15)'), true);
  assert(w.log.strokeRects.length === 0);
  assert(w.log.strokes.some(s => s.color === 'rgb(64,64,64)' && s.lw === 1));

  const f = mockCtx();
  display.drawTabFrame(f.ctx, { x: 8, y: 6, w: 56, h: 18 }, C);
  assert.deepStrictEqual(f.log.strokeRects[0], { x: 8.25, y: 6.25, w: 55.5, h: 17.5, lw: 1.5, color: 'rgb(64,64,64)' });

  // siatka: 1 takt 4/4 → 5 pionowych linii co 52 px w oknie [0,4]
  const g = mockCtx();
  const xOf = b => 10 + (b / 4) * 208;
  display.drawBeatGrid(g.ctx, 10, 218, 35, 124, xOf, 0, 4, 4, C.gridBar, C.gridBeat);
  const xs = g.log.lines.filter(l => l[1] === 35 && l[3] === 124).map(l => l[0]);
  assert.deepStrictEqual(xs, [10, 62, 114, 166, 218]);
  const hp = mockCtx();
  display.drawPitchGrid(hp.ctx, 10, 218, () => 50, 60, 72, C.gridBeat);
  assert.strictEqual(hp.log.lines.length, 2, '2 linie C w zakresie 60..72');

  const note = mockCtx();
  const evs = display.collectEvents([[0, 1.0, 60, 0.5, 96, 1, 4, 4], [1, 0.5, 62, 0.5, 80, 0, 4, 4], [2, 9, 64, 1, 90, 0, 4, 4]], 0, 2);
  assert.deepStrictEqual(evs.map(e => e[2]), [62, 60], 'filtrowanie okna i sortowanie po beat');
  display.drawNoteBlocks(note.ctx, evs, C.fg, false, 0, 2, b => 10 + b * 50, p => 100 - p, 4, 10, 110);
  assert.strictEqual(note.log.fills.length, 3, '2 nuty + 1 akcent');

  const ph = mockCtx();
  display.drawPlayhead(ph.ctx, 2, 0, 4, xOf, 35, 124, C.title);
  assert(ph.log.lines.some(l => Math.abs(l[0] - 114) < 1e-9 && l[1] === 33.5 && l[3] === 125.5), 'linia playheada');
  assert(ph.log.fills.includes('rgb(216,216,216)'), 'trójkąt playheada');

  const ft = mockCtx();
  display.drawLcdFooter(ft.ctx, {
    width: 228, ruleY: 131.5,
    dot: { x: 13, y: 140.5, r: 2.6, color: 'rgb(216,216,216)' },
    items: [{ text: 'Run', x: 20, y: 142.5, color: 'rgb(216,216,216)', size: 9.2, weight: 500 }],
    right: { text: 'bar 1/1', x: 218, y: 142.5, color: 'rgb(216,216,216)', size: 9.2, weight: 600, letterSpacing: '0.8px', maxWidth: 118, shrinkSize: 8.4 }
  }, C);
  assert(ft.log.lines.some(l => l[1] === 131.5 && l[0] === 10 && l[2] === 218), 'linia stopki');
  assert(ft.log.texts.some(txt => txt.s === 'Run' && txt.weight === undefined), 'tekst Run');
  assert(ft.log.texts.some(txt => txt.s === 'bar 1/1'), 'licznik bar');
  assert.strictEqual(ft.log.fills.includes('rgb(216,216,216)'), true);
});

test('display: cycleBarLabel i komunikaty', () => {
  assert.strictEqual(display.cycleBarLabel(null, 3), 'bar 3');
  assert.strictEqual(display.cycleBarLabel({ pre: 0, len: 4 }, 0), 'bar 1/4');
  assert.strictEqual(display.cycleBarLabel({ pre: 0, len: 4 }, 5), 'bar 2/4');
  assert.strictEqual(display.cycleBarLabel({ pre: 8, len: 60 }, 3), 'intro 4/8');
  assert.strictEqual(display.fmtCycleNum(12345), '12.3k');
  const e = mockCtx();
  display.drawEmptyMessage(e.ctx, 228, 84, 'Hold a chord', 'rgba(170,170,170,0.72)');
  assert.strictEqual(e.log.texts[0].s, 'Hold a chord');
  assert.strictEqual(e.log.texts[0].x, 114);
  assert.strictEqual(e.log.texts[0].align, 'center');
});

test('device: eksport Device i Tooltip (moduł ładowalny w Node)', () => {
  assert.strictEqual(typeof device.Device, 'function');
  assert.strictEqual(typeof device.Tooltip, 'function');
  assert.strictEqual(typeof display.lcdPalette().zombie, 'object');
});

console.log('\n' + passed + ' passed, ' + failures.length + ' failed');
if (failures.length) {
  failures.forEach(f => console.error('\n' + f.name + '\n' + (f.error && f.error.stack || f.error)));
  process.exit(1);
}
