// Metamorphosis — read-only v8ui hero (Ladder / Pattern view).
// Draws only the LCD well. Every colour is read from the active Live theme in paint()
// (max.getcolor("live_...")); fixed values below are fallbacks used outside Live.
// Colors (all read via max.getcolor in paint()):
//   Voice A = live_lcd_control_fg (yellow, fallback below)
//   Voice B = live_lcd_control_fg_alt (cyan)
//   LCD chrome/status (footer Run dot, bar counter) = live_lcd_title (neutral grey),
//   so the chrome grey never collides with Voice A yellow.
// Inputs: "state <json>" from the engine, "viewladder"/"viewpattern" from the flat
// view buttons, and a bang from live.colors on theme changes.
autowatch = 0;
inlets = 1;
outlets = 0;

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 1;

var HERO_W = 228;
var HERO_H = 152;

// Active view tab outline: 1 px frame drawn just outside the native live.text
// rects (device [16,14,56,18] / [76,14,56,18] -> local [8,6,56,18] / [68,6,56,18]).
// Buttons are painted above the hero, so the frame sits outside their opaque
// background and is redrawn for S.view on every paint.
var VIEW_TABS = {
  ladder: { x: 8.0, y: 6.0, w: 56.0, h: 18.0 },
  pattern: { x: 68.0, y: 6.0, w: 56.0, h: 18.0 }
};
// Shared empty-state baseline: identical in Ladder and Pattern so the placeholder
// never jumps vertically when switching views.
var EMPTY_BASELINE = 84.0;

var HEADER_RULE_Y = 30.5;

// Ladder geometry (local px): tiles centered between header and footer rules.
// The Ladder view intentionally has no summary text under the tiles — values live
// in the native controls.
var LAD = { x0: 10.0, x1: 218.0, blockY: 66.0, blockH: 30.0 };
// Pattern geometry (local px).
var PAT = { x0: 10.0, x1: 218.0, top: 35.0, bottom: 124.0 };
var RULE_Y = 131.5;
var FOOT_DOT_Y = 140.5;
var FOOT_Y = 143.5;

var S = {
  running: 0, bar: 0, beat: 0, effA: 2, k: 0, nomA: 2,
  start: 2, target: 6, drift: 0, driftSteps: 1, driftBars: 4, evolveBars: 2,
  octaves: 2, agate: 70, bgate: 55, aoct: 0, boct: 0, velocity: 96, accent: 12,
  aOn: 1, bOn: 1, aRate: "1/8", bRate: "1/16", aRateMode: "Straight", bRateMode: "Straight",
  aShape: "Up", bShape: "UpDown", aPhase: 0, bPhase: 0, bPhaseStatic: 0,
  aLast: -1, bLast: -1, aNote: -1, bNote: -1,
  bpm: 120, beatsPerBar: 4,
  view: "ladder", lad: [], cyc: null, tr: { a: [], b: [] }, pv: { a: [], b: [] }
};

// Last non-zero ladder length seen while the process runs: keeps the ladder
// visible if a state frame momentarily lacks k/lad during playback.
var lastLadderK = 0;

// Fallbacks are used only when max.getcolor is unavailable (outside Live).
// Inside Live every token resolves from the active Live theme in paint().
var FALLBACK = {
  lcd_bg: [0.094, 0.094, 0.094, 1.0],
  lcd_frame: [0.243, 0.243, 0.243, 1.0],
  lcd_fg: [1.0, 0.678, 0.337, 1.0],       // Voice A: live_lcd_control_fg (yellow)
  lcd_alt: [0.012, 0.765, 0.835, 1.0],     // Voice B: live_lcd_control_fg_alt
  lcd_title: [0.71, 0.71, 0.71, 1.0],      // neutral chrome/status grey: live_lcd_title
  scale_text: [0.525, 0.525, 0.525, 1.0],
  grid: [0.714, 0.714, 0.714, 0.247]
};

var F_REG = "Ableton Sans Small";
var F_BOLD = "Ableton Sans Small Bold";
var COL = null;

function token(name, key) {
  try {
    if (typeof max !== "undefined" && max && typeof max.getcolor === "function") {
      var c = max.getcolor("live_" + name);
      if (c && c.length >= 3) {
        return [Number(c[0]), Number(c[1]), Number(c[2]), c.length > 3 ? Number(c[3]) : 1.0];
      }
    }
  } catch (e) { /* fall through to fallback */ }
  return FALLBACK[key];
}

function rgba(c, a) {
  return [c[0], c[1], c[2], (a === undefined) ? (c.length > 3 ? c[3] : 1.0) : a];
}

function buildPalette() {
  var bg = token("lcd_bg", "lcd_bg");
  var frame = token("lcd_frame", "lcd_frame");
  var fg = token("lcd_control_fg", "lcd_fg");
  var alt = token("lcd_control_fg_alt", "lcd_alt");
  var title = token("lcd_title", "lcd_title");
  var scale = token("display_scale_text", "scale_text");
  var grid = token("spectrum_grid_lines", "grid");
  return {
    bg: bg,
    frame: frame,
    fg: fg,
    alt: alt,
    title: title,
    scale: scale,
    grid: grid,
    edge: rgba(frame, 0.9),
    active: title,
    block: rgba(frame, 0.55),
    blockEdge: rgba(frame, 1.0),
    slot: rgba(frame, 0.28),
    slotEdge: rgba(frame, 0.75),
    label: scale,
    text: title,
    muted: rgba(scale, 0.72),
    dim: rgba(scale, 0.48),
    gridBar: rgba(grid, 0.95),
    gridBeat: rgba(grid, 0.42),
    bandFill: rgba(title, 0.045),
    bandEdge: rgba(title, 0.20),
    wellFade: rgba(bg, 0.80),
    sheet: rgba(bg, 0.88)
  };
}

// ------------------------------------------------------------------ drawing helpers
function setColor(c) {
  mgraphics.set_source_rgba(c[0], c[1], c[2], c.length > 3 ? c[3] : 1.0);
}

function text(x, y, s, c, size, face, align) {
  face = face || F_REG;
  mgraphics.select_font_face(face);
  mgraphics.set_font_size(size);
  var w = mgraphics.text_measure(s)[0];
  var px = x;
  if (align === "center") px = x - w / 2.0;
  else if (align === "right") px = x - w;
  setColor(c);
  mgraphics.move_to(px, y);
  mgraphics.show_text(s);
  return w;
}

function textWidth(s, size, face) {
  mgraphics.select_font_face(face || F_REG);
  mgraphics.set_font_size(size);
  return mgraphics.text_measure(s)[0];
}

function roundPath(x, y, w, h, r) {
  if (r > w / 2.0) r = w / 2.0;
  if (r > h / 2.0) r = h / 2.0;
  mgraphics.new_path();
  mgraphics.move_to(x + r, y);
  mgraphics.line_to(x + w - r, y);
  mgraphics.arc(x + w - r, y + r, r, -Math.PI / 2.0, 0);
  mgraphics.line_to(x + w, y + h - r);
  mgraphics.arc(x + w - r, y + h - r, r, 0, Math.PI / 2.0);
  mgraphics.line_to(x + r, y + h);
  mgraphics.arc(x + r, y + h - r, r, Math.PI / 2.0, Math.PI);
  mgraphics.line_to(x, y + r);
  mgraphics.arc(x + r, y + r, r, Math.PI, 1.5 * Math.PI);
  mgraphics.close_path();
}

function fillRound(x, y, w, h, r, c) {
  roundPath(x, y, w, h, r);
  setColor(c);
  mgraphics.fill();
}

function strokeRound(x, y, w, h, r, c, lw) {
  roundPath(x, y, w, h, r);
  setColor(c);
  mgraphics.set_line_width(lw || 1.0);
  mgraphics.stroke();
}

function strokeRect(x, y, w, h, c, lw) {
  mgraphics.new_path();
  mgraphics.rectangle(x, y, w, h);
  setColor(c);
  mgraphics.set_line_width(lw || 1.0);
  mgraphics.stroke();
}

function line(x1, y1, x2, y2, c, lw) {
  mgraphics.new_path();
  mgraphics.move_to(x1, y1);
  mgraphics.line_to(x2, y2);
  setColor(c);
  mgraphics.set_line_width(lw || 1.0);
  mgraphics.stroke();
}

function dot(x, y, r, c) {
  mgraphics.new_path();
  mgraphics.arc(x, y, r, 0, 2.0 * Math.PI);
  setColor(c);
  mgraphics.fill();
}

function arrow(x, yMid, c, len) {
  line(x, yMid, x + len, yMid, c, 1.0);
  line(x + len - 3.0, yMid - 2.5, x + len, yMid, c, 1.0);
  line(x + len - 3.0, yMid + 2.5, x + len, yMid, c, 1.0);
}

function signed(v) {
  v = Math.round(Number(v));
  if (isNaN(v)) v = 0;
  return (v > 0 ? "+" : "") + v;
}

function fmtCycleNum(n) {
  n = Math.max(0, Math.round(Number(n) || 0));
  if (n >= 1000000) return (Math.round(n / 100000) / 10) + "M";
  if (n >= 10000) return (Math.round(n / 100) / 10) + "k";
  return String(n);
}

function cycleBarLabel(absBar) {
  var b = Math.round(Number(absBar) || 0);
  var cyc = S.cyc;
  if (!cyc || typeof cyc !== "object") return "bar " + b;
  var pre = Math.max(0, Math.round(Number(cyc.pre) || 0));
  var len = Math.round(Number(cyc.len) || 0);
  if (!(len > 0)) return "bar " + b;
  if (b < pre) return "intro " + fmtCycleNum(b + 1) + "/" + fmtCycleNum(pre);
  var c = (((b - pre) % len) + len) % len + 1;
  return "bar " + fmtCycleNum(c) + "/" + fmtCycleNum(len);
}

// ------------------------------------------------------------------ well + header
function drawWell() {
  fillRound(0, 0, HERO_W, HERO_H, 4, COL.bg);
  strokeRound(0.5, 0.5, HERO_W - 1, HERO_H - 1, 4, COL.frame, 1.0);
}

function drawHeader() {
  // Persistent square 1 px frame around the active view tab, just outside the
  // native button rect. The frame stays outside the opaque live.text background
  // (which paints above the hero), so its corners are never clipped. The native
  // label colour shows the same active state; Live's own focus border is bound
  // to the well background so clicking never adds a second frame.
  var tab = VIEW_TABS[S.view] || VIEW_TABS.ladder;
  strokeRect(tab.x - 0.5, tab.y - 0.5, tab.w + 1.0, tab.h + 1.0, COL.frame, 1.0);
  line(10.0, HEADER_RULE_Y, HERO_W - 10.0, HEADER_RULE_Y, COL.edge, 1.0);
}

function drawEmptyMessage(msg) {
  text(HERO_W / 2.0, EMPTY_BASELINE, msg, COL.muted, 9.2, F_REG, "center");
}

// ------------------------------------------------------------------ Ladder view
function drawLadderBody() {
  var x0 = LAD.x0, x1 = LAD.x1, y = LAD.blockY, bh = LAD.blockH;
  var K = Math.round(Number(S.k)) || 0;
  if (!(K > 0) && S.lad && S.lad.length) K = S.lad.length;
  if (K > 0) lastLadderK = K;
  else if (S.running && lastLadderK > 0) K = lastLadderK;
  // Same empty-state language as Pattern: no chord yet, or both voices off.
  if (!(K > 0)) {
    drawEmptyMessage("Hold a chord");
    return;
  }
  if (!S.aOn && !S.bOn) {
    drawEmptyMessage("Voices off");
    return;
  }
  var slot = (x1 - x0) / K;
  var bw = Math.min(16, Math.max(4, slot - 3));
  var eff = Math.max(0, Math.round(Number(S.effA)) || 0);
  for (var i = 0; i < K; i++) {
    var bx = x0 + i * slot + (slot - bw) / 2.0;
    if (i < eff) {
      fillRound(bx, y, bw, bh, 1.5, COL.active);
    } else {
      fillRound(bx, y, bw, bh, 1.5, COL.block);
      strokeRound(bx + 0.5, y + 0.5, bw - 1, bh - 1, 1.5, COL.blockEdge, 1.0);
    }
    // B: secondary marker above the tile; A: primary marker below it.
    if (S.bOn && i === S.bLast) fillRound(bx, y - 5.0, bw, 3, 1.5, COL.alt);
    if (S.aOn && i === S.aLast) fillRound(bx, y + bh + 2.0, bw, 3, 1.5, COL.fg);
  }
}

// ------------------------------------------------------------------ Pattern view
function collectEvents(list, xStart, xEnd) {
  var out = [];
  if (!list || !list.length) return out;
  for (var i = 0; i < list.length; i++) {
    var e = list[i];
    if (!e || e.length < 8) continue;
    var b = Number(e[1]), d = Number(e[3]);
    if (!isFinite(b) || !isFinite(d)) continue;
    if (b >= xEnd - 1e-6) continue;
    if (b + d < xStart - 1e-6) continue;
    out.push(e);
  }
  out.sort(function (p, q) { return Number(p[1]) - Number(q[1]); });
  return out;
}

function activeCountForBar(bar) {
  var s = Math.round(Number(S.start) || 0), t = Math.round(Number(S.target) || 0);
  var e = Math.round(Number(S.evolveBars) || 0);
  if (s < 1) s = 1;
  if (t < 1) t = 1;
  if (e < 1) e = 1;
  if (s === t) return s;
  var b = Math.max(0, bar);
  if (s < t) return Math.min(t, s + Math.floor(b / e));
  return Math.max(t, s - Math.floor(b / e));
}

function barBandInfo(bn, histA, histB) {
  var all = histA.concat(histB);
  var bpb = Number(S.beatsPerBar) || 4;
  for (var i = 0; i < all.length; i++) {
    var bar = Math.floor(Number(all[i][1]) / bpb + 1e-9);
    if (bar === bn) {
      var a = Math.round(Number(all[i][6])), kk = Math.round(Number(all[i][7]));
      if (a >= 1 && kk >= 1) return { A: a, K: kk };
    }
  }
  var kk2 = S.lad && S.lad.length ? S.lad.length : Math.round(Number(S.k) || 0);
  return { A: activeCountForBar(bn), K: kk2 };
}

function drawPatternNotes(events, color, ghost, xStart, xEnd, xOf, yOf, nh, cx0, cx1) {
  for (var i = 0; i < events.length; i++) {
    var e = events[i];
    var beat = Number(e[1]), pitch = Number(e[2]);
    var dur = Number(e[3]); if (!isFinite(dur)) dur = 0;
    var vel = Number(e[4]) || 0;
    var accent = Number(e[5]) ? 1 : 0;
    var xa = xOf(Math.max(beat, xStart));
    var xb = xOf(Math.min(beat + dur, xEnd));
    if (xa < cx0) xa = cx0;
    if (xb > cx1) xb = cx1;
    if (xb < xa + 1.4) xb = Math.min(cx1, xa + 1.4);
    var nw = Math.max(1.5, xb - xa);
    var ny = yOf(pitch) - nh / 2.0;
    var a = ghost ? (0.20 + 0.22 * (vel / 127.0)) : (0.55 + 0.42 * (vel / 127.0));
    if (a > 0.97) a = 0.97;
    fillRound(xa, ny, nw, nh, Math.min(2.0, nh / 2.0), rgba(color, a));
    if (accent) {
      var aw = Math.min(2.4, nw);
      fillRound(xa, ny, aw, nh, Math.min(1.4, Math.min(aw, nh) / 2.0), rgba(color, ghost ? 0.62 : 1.0));
    }
  }
}

function drawPatternPlayhead(beatNow, xStart, xEnd, xOf, T, B) {
  if (beatNow < xStart - 1e-6 || beatNow > xEnd + 1e-6) return;
  var px = xOf(beatNow);
  line(px, T - 1.5, px, B + 1.5, rgba(COL.title, 0.88), 1.4);
  mgraphics.new_path();
  mgraphics.move_to(px - 3.4, T - 2.8);
  mgraphics.line_to(px + 3.4, T - 2.8);
  mgraphics.line_to(px, T + 1.4);
  mgraphics.close_path();
  setColor(COL.title);
  mgraphics.fill();
}

function drawPatternBody() {
  var x0 = PAT.x0, x1 = PAT.x1, T = PAT.top, B = PAT.bottom;
  var plotW = x1 - x0, plotH = B - T;
  var bpb = Number(S.beatsPerBar);
  if (!(bpb > 0)) bpb = 4;
  var running = !!S.running;
  var beatNow = running ? (Number(S.beat) || 0) : 0;
  var xStart = running ? (beatNow - bpb) : 0;
  var xEnd = running ? (beatNow + bpb) : (2 * bpb);
  var xOf = function (beat) { return x0 + ((beat - xStart) / (xEnd - xStart)) * plotW; };

  var histA = collectEvents(S.tr && S.tr.a, xStart, xEnd);
  var histB = collectEvents(S.tr && S.tr.b, xStart, xEnd);
  var prevA = collectEvents(S.pv && S.pv.a, xStart, xEnd);
  var prevB = collectEvents(S.pv && S.pv.b, xStart, xEnd);
  var allA = histA.concat(prevA);
  var allB = histB.concat(prevB);
  var all = allA.concat(allB);

  if (!all.length) {
    var kNow = Math.round(Number(S.k)) || (S.lad && S.lad.length ? S.lad.length : 0);
    drawEmptyMessage(kNow > 0 ? "Voices off" : "Hold a chord");
    return;
  }

  // Pitch range (same minimum 12 semitones rule as the documentation model).
  var minP = 127, maxP = 0;
  for (var i = 0; i < all.length; i++) {
    var pp = Number(all[i][2]);
    if (pp < minP) minP = pp;
    if (pp > maxP) maxP = pp;
  }
  if (minP > maxP) { minP = 60; maxP = 72; }
  if (maxP - minP < 11) {
    var mid = (minP + maxP) / 2.0;
    minP = Math.floor(mid - 6);
    maxP = Math.ceil(mid + 6);
  } else { minP -= 1; maxP += 1; }
  minP = Math.max(0, minP); maxP = Math.min(127, maxP);
  if (maxP <= minP) { minP = 48; maxP = 84; }
  var range = maxP - minP;
  var yOf = function (p) { return T + ((maxP - p) / range) * plotH; };
  var rowH = plotH / (range + 1);
  var nh = Math.max(2.0, Math.min(7.0, rowH * 0.84));

  // Active-step bands per bar (background).
  var lad = S.lad;
  if (lad && lad.length) {
    var barFirst = Math.max(0, Math.floor(xStart / bpb + 1e-9));
    var barLast = Math.floor((xEnd - 1e-9) / bpb);
    for (var bn = barFirst; bn <= barLast; bn++) {
      var info = barBandInfo(bn, histA, histB);
      var eff = Math.min(info.A, info.K, lad.length);
      if (eff < 1) continue;
      var hiP = Number(lad[eff - 1]), loP = Number(lad[0]);
      if (!isFinite(hiP) || !isFinite(loP)) continue;
      var yHi = Math.max(T, Math.min(B, yOf(hiP)));
      var yLo = Math.max(T, Math.min(B, yOf(loP)));
      var top = Math.min(yHi, yLo), bot = Math.max(yHi, yLo);
      var bx1 = Math.max(x0, xOf(Math.max(bn * bpb, xStart)));
      var bx2 = Math.min(x1, xOf(Math.min((bn + 1) * bpb, xEnd)));
      if (bx2 > bx1 + 0.5 && bot > top + 0.5) {
        mgraphics.new_path();
        mgraphics.rectangle(bx1, top, bx2 - bx1, bot - top);
        setColor(COL.bandFill);
        mgraphics.fill();
        line(bx1, yHi, bx2, yHi, COL.bandEdge, 1.0);
      }
    }
  }

  // Thin C lines.
  var pc0 = Math.ceil(minP / 12) * 12;
  for (var pc = pc0; pc <= maxP; pc += 12) {
    line(x0, yOf(pc), x1, yOf(pc), COL.gridBeat, 1.0);
  }

  // Vertical grid: bars and beats.
  var firstBeat = Math.max(0, Math.ceil(xStart - 1e-9));
  var lastBeat = Math.floor(xEnd + 1e-9);
  for (var eb = firstBeat; eb <= lastBeat; eb++) {
    var gx = xOf(eb);
    if (gx < x0 - 0.5 || gx > x1 + 0.5) continue;
    var barF = eb / bpb;
    var isBar = Math.abs(barF - Math.round(barF)) < 1e-6;
    line(gx, T, gx, B, isBar ? COL.gridBar : COL.gridBeat, 1.0);
  }

  // Notes: preview ghosts underneath, history on top.
  drawPatternNotes(prevA, COL.fg, true, xStart, xEnd, xOf, yOf, nh, x0, x1);
  drawPatternNotes(prevB, COL.alt, true, xStart, xEnd, xOf, yOf, nh, x0, x1);
  drawPatternNotes(histA, COL.fg, false, xStart, xEnd, xOf, yOf, nh, x0, x1);
  drawPatternNotes(histB, COL.alt, false, xStart, xEnd, xOf, yOf, nh, x0, x1);

  // Bar labels above notes (with well background so dense notes do not hide them).
  var maxBarLabel = Math.floor(xEnd / bpb + 1e-9);
  for (var lb = 0; lb <= maxBarLabel; lb++) {
    var lx = xOf(lb * bpb);
    if (lx < x0 - 0.5 || lx > x1 - 4) continue;
    var lab = cycleBarLabel(lb);
    var lw = textWidth(lab, 8.8, F_REG);
    if (lx + lw + 12.0 > x1) continue;
    mgraphics.new_path();
    mgraphics.rectangle(lx + 2.0, T + 1.0, lw + 8.0, 11.0);
    setColor(COL.wellFade);
    mgraphics.fill();
    text(lx + 4.0, T + 9.2, lab, COL.muted, 8.8, F_REG);
  }

  if (running) drawPatternPlayhead(beatNow, xStart, xEnd, xOf, T, B);
}

// ------------------------------------------------------------------ footer
function drawFooter() {
  line(10.0, RULE_Y, HERO_W - 10.0, RULE_Y, COL.edge, 1.0);
  if (S.running) {
    // Chrome/status stays neutral grey so it never collides with Voice A yellow.
    dot(13.0, FOOT_DOT_Y, 2.6, COL.title);
    text(20.0, FOOT_Y, "Run", COL.text, 9.2, F_BOLD);
    text(46.0, FOOT_Y, "·  " + S.bpm + " BPM", COL.label, 9.2, F_REG);
    // Sequence bar counter (intro k/pre or bar c/L) replaces the old beat readout.
    var lab = cycleBarLabel(S.bar);
    var fs = 9.2;
    if (textWidth(lab, fs, F_BOLD) > 118) fs = 8.4;
    text(HERO_W - 10.0, FOOT_Y, lab, COL.title, fs, F_BOLD, "right");
  } else {
    dot(13.0, FOOT_DOT_Y, 2.6, COL.dim);
    text(20.0, FOOT_Y, "Idle", COL.label, 9.2, F_BOLD);
  }
}

function paint() {
  COL = buildPalette();
  drawWell();
  drawHeader();
  if (S.view === "pattern") drawPatternBody();
  else drawLadderBody();
  drawFooter();
}

// ------------------------------------------------------------------ state inputs
function handleState(s) {
  try {
    var o = (typeof s === "string") ? JSON.parse(s) : s;
    if (o && typeof o === "object") {
      for (var k in o) { if (o.hasOwnProperty(k)) S[k] = o[k]; }
    }
    mgraphics.redraw();
  } catch (e) { /* ignore malformed state */ }
}

function state(s) { handleState(s); }
function msg_state(s) { handleState(s); }

function setView(v) {
  S.view = (v === "pattern") ? "pattern" : "ladder";
  mgraphics.redraw();
}
function viewladder() { setView("ladder"); }
function viewpattern() { setView("pattern"); }
function msg_viewladder() { setView("ladder"); }
function msg_viewpattern() { setView("pattern"); }

function bang() { mgraphics.redraw(); }
function loadbang() { mgraphics.redraw(); }
