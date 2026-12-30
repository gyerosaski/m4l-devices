// Metamorphosis — panel jsui (mgraphics), styl natywnych urzadzen Live 12
// Paleta i powierzchnie #0f0f0f / #343434, akcenty #ffad56 / #03c3d5 / #d8d8d8, Ableton Sans Small.
// Odbiera z silnika: "state <json>" i rysuje tlo, moduly, drabine akordu, znaczniki A/B, opisy i wartosci.
autowatch = 1;
inlets = 1;
outlets = 0;

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 1;

var S = {
  running: 0, bar: 0, beat: 0, effA: 2, k: 0, nomA: 2,
  start: 2, target: 6, drift: 0, driftSteps: 1, driftBars: 4, evolveBars: 2,
  octaves: 2, agate: 70, bgate: 55, aoct: 0, boct: 0, velocity: 96, accent: 12,
  aOn: 1, bOn: 1, aRate: "1/8", bRate: "1/16", aRateMode: "Straight", bRateMode: "Straight", aShape: "Up", bShape: "UpDown",
  aPhase: 0, bPhase: 0, bPhaseStatic: 0, aLast: -1, bLast: -1, aNote: -1, bNote: -1,
  bpm: 120, beatsPerBar: 4,
  view: "ladder", lad: [], cyc: null, tr: { a: [], b: [] }, pv: { a: [], b: [] }
};

// --- paleta Live 12 (natywne tokeny) ---
var C_BG       = [0.059, 0.059, 0.059, 1.0];   // #0f0f0f powierzchnia A / tlo
var C_MODULE   = [0.204, 0.204, 0.204, 1.0];   // #343434 powierzchnia B (moduly)
var C_MOD_EDGE = [0.251, 0.251, 0.251, 1.0];   // #404040 krawedz modulu
var C_WELL     = [0.059, 0.059, 0.059, 1.0];   // #0f0f0f panel Ladder
var C_WELL_EDGE = [0.141, 0.141, 0.141, 1.0];  // #242424 ramka panelu
var C_BLOCK    = [0.145, 0.145, 0.145, 1.0];   // #252525 nieaktywny stopien
var C_BLOCK_E  = [0.235, 0.235, 0.235, 1.0];   // #3c3c3c
var C_SLOT     = [0.090, 0.090, 0.090, 1.0];   // #171717 pusty slot
var C_SLOT_E   = [0.190, 0.190, 0.190, 1.0];   // #303030
var C_ACTIVE   = [0.847, 0.847, 0.847, 1.0];   // #d8d8d8 aktywny stopien
var C_HEAD     = [0.847, 0.847, 0.847, 1.0];   // #d8d8d8 naglowki
var C_TEXT     = [0.847, 0.847, 0.847, 1.0];   // #d8d8d8
var C_ROW      = [0.760, 0.760, 0.760, 1.0];   // #c2c2c2 wiersze
var C_LABEL    = [0.667, 0.667, 0.667, 1.0];   // #aaaaaa etykiety
var C_MUTED    = [0.520, 0.520, 0.520, 1.0];   // #858585 legendy
var C_DIM      = [0.439, 0.439, 0.439, 1.0];   // #707070 wylaczone
var C_ORANGE   = [1.000, 0.678, 0.337, 1.0];   // #ffad56
var C_CYAN     = [0.012, 0.765, 0.835, 1.0];   // #03c3d5
var C_SILVER   = [0.847, 0.847, 0.847, 1.0];   // #d8d8d8
var C_GRID_BAR = [0.180, 0.180, 0.180, 1.0];   // #2e2e2e linia taktu w Pattern
var C_GRID_BEAT = [0.105, 0.105, 0.105, 1.0];  // #1b1b1b linia beatu / C w Pattern

var F_REG  = "Ableton Sans Small";
var F_BOLD = "Ableton Sans Small Bold";

// --- geometria wierszy (176 px: gorny padding 6, dolny baseline 165 = 5 px nad modulem) ---
var R1 = { header: 19.0, label: 32.0, cy: 53.0, value: 81.0 };
var R2 = { header: 107.0, label: 119.0, cy: 140.0, value: 165.0 };

// ------------------------------------------------------------------ rysowanie
function setColor(c) {
  mgraphics.set_source_rgba(c[0], c[1], c[2], c[3]);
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
  // mala strzalka wektorowa w prawo (bez zaleznosci od glifow)
  line(x, yMid, x + len, yMid, c, 1.0);
  line(x + len - 3.0, yMid - 2.5, x + len, yMid, c, 1.0);
  line(x + len - 3.0, yMid + 2.5, x + len, yMid, c, 1.0);
}

function signed(v) {
  v = Math.round(Number(v));
  if (isNaN(v)) v = 0;
  return (v > 0 ? "+" : "") + v;
}

// ------------------------------------------------------------------ moduly (charcoal #343434)
function drawModules() {
  // gorny rzad: Process + Voice A (y=6..90)
  fillRound(270, 6, 322, 84, 4, C_MODULE);
  strokeRound(270.5, 6.5, 321, 83, 4, C_MOD_EDGE, 1.0);
  fillRound(596, 6, 453, 84, 4, C_MODULE);
  strokeRound(596.5, 6.5, 452, 83, 4, C_MOD_EDGE, 1.0);
  // dolny rzad: Voice B + Output + Flow (y=95..170)
  fillRound(270, 95, 432, 75, 4, C_MODULE);
  strokeRound(270.5, 95.5, 431, 74, 4, C_MOD_EDGE, 1.0);
  fillRound(706, 95, 126, 75, 4, C_MODULE);
  strokeRound(706.5, 95.5, 125, 74, 4, C_MOD_EDGE, 1.0);
  fillRound(838, 95, 211, 75, 4, C_MODULE);
  strokeRound(838.5, 95.5, 210, 74, 4, C_MOD_EDGE, 1.0);
}

// ------------------------------------------------------------------ lewy panel: naglowek + widoki
function fmtCycleNum(n) {
  n = Math.max(0, Math.round(Number(n) || 0));
  if (n >= 1000000) return (Math.round(n / 100000) / 10) + "M";
  if (n >= 10000) return (Math.round(n / 100) / 10) + "k";
  return String(n);
}

// Etykieta taktu: faza dojscia "intro k/pre", potem pozycja w cyklu "bar c/L".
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

function drawWellHeader() {
  // well #0f0f0f z ramka #242424 (jak natywne wizualizatory), dol wyrownany z modulami (y=170)
  fillRound(8, 8, 258, 162, 4, C_WELL);
  strokeRound(8.5, 8.5, 257, 161, 4, C_WELL_EDGE, 1.0);

  var isPattern = S.view === "pattern";
  // status w naglowku; zakladki Ladder / Pattern to natywne live.text nad jsui
  if (S.running) {
    var lab = cycleBarLabel(S.bar);
    var fs = 10.2;
    if (textWidth(lab, fs, F_BOLD) > 110) fs = 9.0;
    text(254, 24.5, lab, C_ORANGE, fs, F_BOLD, "right");
  }
  else if (isPattern && Number(S.k) > 0) text(254, 24.5, "preview", C_LABEL, 9.6, F_REG, "right");
  else text(254, 24.5, "idle", C_DIM, 9.6, F_REG, "right");

  // podkreslenie aktywnej zakladki (Ladder x 18..74, Pattern x 78..138)
  if (isPattern) fillRound(78, 28.5, 60, 2, 1, C_SILVER);
  else fillRound(18, 28.5, 56, 2, 1, C_SILVER);
}

function drawLadderBody() {
  // drabina akordu
  var x0 = 20, x1 = 254, y = 40, bh = 22;
  var K = Math.round(Number(S.k)) || 0;
  if (K > 0) {
    var slot = (x1 - x0) / K;
    var bw = Math.min(16, Math.max(4, slot - 3));
    var eff = Math.max(0, Math.round(Number(S.effA)) || 0);
    for (var i = 0; i < K; i++) {
      var bx = x0 + i * slot + (slot - bw) / 2.0;
      if (i < eff) {
        fillRound(bx, y, bw, bh, 1.5, C_ACTIVE);
      } else {
        fillRound(bx, y, bw, bh, 1.5, C_BLOCK);
        strokeRound(bx + 0.5, y + 0.5, bw - 1, bh - 1, 1.5, C_BLOCK_E, 1.0);
      }
      // B: cyjanowy znacznik nad blokiem; A: pomaranczowy pod blokiem
      if (S.bOn && i === S.bLast) fillRound(bx, y - 5, bw, 3, 1.5, C_CYAN);
      if (S.aOn && i === S.aLast) fillRound(bx, y + bh + 2, bw, 3, 1.5, C_ORANGE);
    }
  } else {
    var n0 = 9, slot0 = (x1 - x0) / n0, bw0 = 14;
    for (var j = 0; j < n0; j++) {
      var bx0 = x0 + j * slot0 + (slot0 - bw0) / 2.0;
      fillRound(bx0, y, bw0, bh, 1.5, C_SLOT);
      strokeRound(bx0 + 0.5, y + 0.5, bw0 - 1, bh - 1, 1.5, C_SLOT_E, 1.0);
    }
  }

  // proces: Notes 2 -> 6 / 2 bars
  var y1 = 91.0, xx = 20.0;
  xx += text(xx, y1, "Notes", C_MUTED, 9.6, F_REG) + 7.0;
  xx += text(xx, y1, String(S.start), C_ORANGE, 10.2, F_BOLD) + 4.0;
  arrow(xx, y1 - 3.2, C_ORANGE, 8.0);
  xx += 12.0;
  xx += text(xx, y1, String(S.target), C_ORANGE, 10.2, F_BOLD) + 6.0;
  var evN = Math.round(Number(S.evolveBars)) || 1;
  text(xx, y1, "/ " + evN + (evN === 1 ? " bar" : " bars"), C_LABEL, 9.6, F_REG);

  // glos A
  var y2 = 111.0;
  text(20, y2, "A", S.aOn ? C_ORANGE : C_DIM, 10.6, F_BOLD);
  var aTxt = S.aRate + "  ·  " + S.aShape + "  ·  phase " + Math.round(Number(S.aPhase) || 0) + (S.aOn ? "" : "  ·  off");
  text(35, y2, aTxt, S.aOn ? C_ROW : C_DIM, 9.8, F_REG);

  // glos B
  var y3 = 128.0;
  text(20, y3, "B", S.bOn ? C_CYAN : C_DIM, 10.6, F_BOLD);
  var bTxt = S.bRate + "  ·  " + S.bShape + "  ·  phase +" + Math.round(Number(S.bPhase) || 0) + (S.bOn ? "" : "  ·  off");
  text(35, y3, bTxt, S.bOn ? C_ROW : C_DIM, 9.8, F_REG);

  // dryf fazy B
  var y4 = 145.0;
  xx = 20.0;
  xx += text(xx, y4, "Drift", C_MUTED, 9.6, F_REG) + 7.0;
  var db = Math.round(Number(S.driftBars) || 0);
  if (db > 0) {
    var ds = Math.round(Number(S.driftSteps) || 0);
    var dtxt = "B +" + ds + (ds === 1 ? " step" : " steps") + " / " + db + (db === 1 ? " bar" : " bars");
    text(xx, y4, dtxt, C_ROW, 9.8, F_REG);
    text(254, y4, "now +" + Math.round(Number(S.drift) || 0), C_CYAN, 9.8, F_BOLD, "right");
  } else {
    text(xx, y4, "off", C_DIM, 9.8, F_REG);
  }

  line(18, 153.5, 256, 153.5, C_WELL_EDGE, 1.0);
}

function drawLadderFooter() {
  if (S.running) {
    dot(22.0, 162.5, 2.6, C_ORANGE);
    text(29.0, 166.0, "Run", C_TEXT, 9.5, F_BOLD);
    text(55.0, 166.0, "·  " + S.bpm + " BPM", C_LABEL, 9.5, F_REG);
    var beat = Number(S.beat);
    if (isNaN(beat)) beat = 0;
    text(254, 166.0, "beat " + beat.toFixed(2), C_MUTED, 9.5, F_REG, "right");
  } else {
    dot(22.0, 162.5, 2.6, C_DIM);
    text(29.0, 166.0, "Idle", C_LABEL, 9.5, F_BOLD);
    text(55.0, 166.0, "·  hold a chord to start", C_MUTED, 9.5, F_REG);
  }
}

// ------------------------------------------------------------------ panel Pattern: przebieg A/B
function rgba(c, a) { return [c[0], c[1], c[2], a]; }

function collectEvents(list, xStart, xEnd) {
  var out = [];
  if (!list || !list.length) return out;
  for (var i = 0; i < list.length; i++) {
    var e = list[i];
    if (!e || e.length < 8) continue;
    var b = Number(e[1]), p = Number(e[2]), d = Number(e[3]);
    if (!isFinite(b) || !isFinite(p) || !isFinite(d)) continue;
    if (b >= xEnd - 1e-6) continue;
    if (b + d < xStart - 1e-6) continue;
    out.push(e);
  }
  // kolejnosc chronologiczna (k rosnie, wiec wystarczy stabilny sort po beat)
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
  line(px, T - 1.5, px, B + 1.5, rgba(C_SILVER, 0.88), 1.4);
  mgraphics.new_path();
  mgraphics.move_to(px - 3.4, T - 2.8);
  mgraphics.line_to(px + 3.4, T - 2.8);
  mgraphics.line_to(px, T + 1.4);
  mgraphics.close_path();
  setColor(C_SILVER);
  mgraphics.fill();
}

function drawPatternLegend() {
  var y = 149.5, xx = 20.0;
  dot(xx + 2.0, y - 3.1, 2.0, S.aOn ? C_ORANGE : C_DIM); xx += 7.0;
  xx += text(xx, y, "A", S.aOn ? C_ORANGE : C_DIM, 9.2, F_BOLD) + 8.0;
  dot(xx + 2.0, y - 3.1, 2.0, S.bOn ? C_CYAN : C_DIM); xx += 7.0;
  xx += text(xx, y, "B", S.bOn ? C_CYAN : C_DIM, 9.2, F_BOLD) + 10.0;
  var db = Math.round(Number(S.driftBars) || 0);
  if (db > 0) {
    var dtxt = "drift +" + Math.round(Number(S.drift) || 0) + " / " + db + (db === 1 ? " bar" : " bars");
    text(xx, y, dtxt, C_CYAN, 9.2, F_REG);
  } else {
    text(xx, y, "drift off", C_DIM, 9.2, F_REG);
  }
  var kk = Math.round(Number(S.k) || 0);
  if (kk > 0) text(254, y, "active " + Math.round(Number(S.effA) || 0) + "/" + kk, C_MUTED, 9.2, F_REG, "right");
  line(18, 153.0, 256, 153.0, C_WELL_EDGE, 1.0);
}

function drawPatternBody() {
  var x0 = 20, x1 = 254, T = 37, B = 140;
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
    var msg = Number(S.k) > 0 ? "Voices off" : "Hold a chord";
    text((x0 + x1) / 2.0, (T + B) / 2.0 + 3.0, msg, C_MUTED, 9.6, F_REG, "center");
    drawPatternLegend();
    return;
  }

  // zakres wysokosci nut (jak w docs: min. 12 poltonow)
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
  var nh = Math.max(2.0, Math.min(8.0, rowH * 0.84));

  // pasmo aktywnych stopni per takt (tlo)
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
        setColor(rgba(C_SILVER, 0.045));
        mgraphics.rectangle(bx1, top, bx2 - bx1, bot - top);
        mgraphics.fill();
        line(bx1, yHi, bx2, yHi, rgba(C_SILVER, 0.20), 1.0);
      }
    }
  }

  // cienkie poziome linie C
  var pc0 = Math.ceil(minP / 12) * 12;
  for (var pc = pc0; pc <= maxP; pc += 12) {
    line(x0, yOf(pc), x1, yOf(pc), C_GRID_BEAT, 1.0);
  }

  // siatka pionowa: takty i beaty
  var firstBeat = Math.max(0, Math.ceil(xStart - 1e-9));
  var lastBeat = Math.floor(xEnd + 1e-9);
  for (var eb = firstBeat; eb <= lastBeat; eb++) {
    var gx = xOf(eb);
    if (gx < x0 - 0.5 || gx > x1 + 0.5) continue;
    var barF = eb / bpb;
    var isBar = Math.abs(barF - Math.round(barF)) < 1e-6;
    line(gx, T, gx, B, isBar ? C_GRID_BAR : C_GRID_BEAT, 1.0);
  }

  // nuty: ghost podgladu pod spodem, historia na wierzchu
  drawPatternNotes(prevA, C_ORANGE, true, xStart, xEnd, xOf, yOf, nh, x0, x1);
  drawPatternNotes(prevB, C_CYAN, true, xStart, xEnd, xOf, yOf, nh, x0, x1);
  drawPatternNotes(histA, C_ORANGE, false, xStart, xEnd, xOf, yOf, nh, x0, x1);
  drawPatternNotes(histB, C_CYAN, false, xStart, xEnd, xOf, yOf, nh, x0, x1);

  // podpisy taktow nad nutami (z tlem wella, zeby nie ginely pod gestymi nutami)
  var maxBarLabel = Math.floor(xEnd / bpb + 1e-9);
  for (var lb = 0; lb <= maxBarLabel; lb++) {
    var lx = xOf(lb * bpb);
    if (lx < x0 - 0.5 || lx > x1 - 4) continue;
    var lab = cycleBarLabel(lb);
    var lw = textWidth(lab, 9.2, F_REG);
    if (lx + lw + 12.0 > x1) continue;
    mgraphics.new_path();
    setColor(rgba(C_WELL, 0.80));
    mgraphics.rectangle(lx + 2.0, T + 1.0, lw + 8.0, 11.5);
    mgraphics.fill();
    text(lx + 4.0, T + 9.5, lab, C_MUTED, 9.2, F_REG);
  }

  if (running) drawPatternPlayhead(beatNow, xStart, xEnd, xOf, T, B);

  drawPatternLegend();
}

function drawLadderPanel() {
  drawWellHeader();
  if (S.view === "pattern") drawPatternBody();
  else drawLadderBody();
  drawLadderFooter();
}

// ------------------------------------------------------------------ etykiety i wartosci kontrolek
function dialLabel(cx, row, s) {
  text(cx, row.label, s, C_LABEL, 9.6, F_REG, "center");
}

function dialValue(cx, row, s, c) {
  text(cx, row.value, s, c, 10.2, F_BOLD, "center");
}

function drawProcess(cx, row) {
  var labels = ["Octaves", "Start", "Target", "Evolve", "Drift Bars", "Drift Steps"];
  var vals = [
    String(S.octaves),
    String(S.start),
    String(S.target),
    String(S.evolveBars),
    (Number(S.driftBars) > 0 ? String(S.driftBars) : "Off"),
    String(S.driftSteps)
  ];
  for (var i = 0; i < cx.length; i++) {
    dialLabel(cx[i], row, labels[i]);
    var col = (i === 4 && !(Number(S.driftBars) > 0)) ? C_MUTED : C_ORANGE;
    dialValue(cx[i], row, vals[i], col);
  }
}

function drawVoice(cx, row, accent, isA) {
  var on = isA ? S.aOn : S.bOn;
  dialLabel(cx[0], row, "On");
  dialValue(cx[0], row, on ? "On" : "Off", on ? accent : C_MUTED);
  dialLabel(cx[1], row, "Rate");
  dialLabel(cx[2], row, "Mode");
  dialLabel(cx[3], row, "Shape");
  dialLabel(cx[4], row, "Phase");
  dialValue(cx[4], row, String(isA ? S.aPhase : S.bPhase), accent);
  dialLabel(cx[5], row, "Gate");
  dialValue(cx[5], row, (isA ? S.agate : S.bgate) + "%", accent);
  dialLabel(cx[6], row, "Octave");
  dialValue(cx[6], row, signed(isA ? S.aoct : S.boct) + " st", accent);
}

function drawOutput(cx, row) {
  dialLabel(cx[0], row, "Velocity");
  dialValue(cx[0], row, String(S.velocity), C_SILVER);
  dialLabel(cx[1], row, "Accent");
  dialValue(cx[1], row, String(S.accent), C_SILVER);
}

function drawControlsText() {
  // naglowki sekcji jak w natywnych urzadzeniach Live (sentence case, bez akcentu)
  text(280, R1.header, "Process", C_HEAD, 10.8, F_BOLD);
  text(606, R1.header, "Voice A", C_HEAD, 10.8, F_BOLD);
  text(280, R2.header, "Voice B", C_HEAD, 10.8, F_BOLD);
  text(716, R2.header, "Output", C_HEAD, 10.8, F_BOLD);

  drawProcess([298, 351, 404, 457, 510, 563], R1);
  drawVoice([621, 670, 756, 850, 914, 962, 1010], R1, C_ORANGE, true);
  drawVoice([285, 334, 420, 514, 578, 626, 674], R2, C_CYAN, false);
  drawOutput([746, 800], R2);
}

// ------------------------------------------------------------------ maly blok opisowy (bez prozy)
function drawFlow() {
  text(848, R2.header, "Flow", C_HEAD, 10.8, F_BOLD);
  var yy = 123.0, x = 848.0, gap = 5.0;

  // Chord -> Ladder -> A + B -> Out
  x += text(x, yy, "Chord", C_LABEL, 9.2, F_REG) + gap;
  arrow(x, yy - 3.0, C_MUTED, 9.0); x += 9.0 + gap;
  x += text(x, yy, "Ladder", C_LABEL, 9.2, F_REG) + gap;
  arrow(x, yy - 3.0, C_MUTED, 9.0); x += 9.0 + gap;
  x += text(x, yy, "A", C_ORANGE, 9.6, F_BOLD) + 3.0;
  x += text(x, yy, "+", C_LABEL, 9.2, F_REG) + 3.0;
  x += text(x, yy, "B", C_CYAN, 9.6, F_BOLD) + gap;
  arrow(x, yy - 3.0, C_MUTED, 9.0); x += 9.0 + gap;
  text(x, yy, "Out", C_LABEL, 9.2, F_REG);

  // A anchor · B phase voice
  var y2 = 139.0, xx = 848.0;
  xx += text(xx, y2, "A", C_ORANGE, 9.4, F_BOLD) + 4.0;
  xx += text(xx, y2, "anchor", C_LABEL, 9.2, F_REG) + 12.0;
  xx += text(xx, y2, "B", C_CYAN, 9.4, F_BOLD) + 4.0;
  text(xx, y2, "phase voice", C_LABEL, 9.2, F_REG);

  // hold chord · gates 5-200%
  text(848, 155.0, "Hold chord  ·  gates 5–200%", C_MUTED, 9.0, F_REG);
}

// ------------------------------------------------------------------ glowny paint
function paint() {
  var w = mgraphics.size[0], h = mgraphics.size[1];

  // tlo urzadzenia (#0f0f0f) + moduly (#343434) + panel Ladder
  setColor(C_BG);
  mgraphics.rectangle(0, 0, w, h);
  mgraphics.fill();

  drawModules();
  drawLadderPanel();
  drawControlsText();
  drawFlow();
}

// ------------------------------------------------------------------ state z silnika
function handleState(s) {
  try {
    var o = (typeof s === "string") ? JSON.parse(s) : s;
    for (var k in o) { if (o.hasOwnProperty(k)) S[k] = o[k]; }
    mgraphics.redraw();
  } catch (e) { /* ignore malformed state */ }
}

function msg_state(s) { handleState(s); }
function state(s) { handleState(s); }

// przelacznik widoku (nieparametryczne live.text Ladder / Pattern)
function setView(v) {
  S.view = (v === "pattern") ? "pattern" : "ladder";
  mgraphics.redraw();
}
function viewladder() { setView("ladder"); }
function viewpattern() { setView("pattern"); }
function msg_viewladder() { setView("ladder"); }
function msg_viewpattern() { setView("pattern"); }

function loadbang() { mgraphics.redraw(); }
