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
  aOn: 1, bOn: 1, aRate: "1/8", bRate: "1/16", aShape: "Up", bShape: "UpDown",
  aPhase: 0, bPhase: 0, bPhaseStatic: 0, aLast: -1, bLast: -1, aNote: -1, bNote: -1,
  bpm: 120, beatsPerBar: 4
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

var F_REG  = "Ableton Sans Small";
var F_BOLD = "Ableton Sans Small Bold";

// --- geometria wierszy (162 px: gorny padding 6, dolny baseline 156 = 6 px nad dolem) ---
var R1 = { header: 18.5, label: 31.0, cy: 50.0, value: 76.0 };
var R2 = { header: 100.0, label: 111.0, cy: 131.0, value: 156.0 };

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
  // gorny rzad: Process + Voice A
  fillRound(270, 6, 322, 78, 4, C_MODULE);
  strokeRound(270.5, 6.5, 321, 77, 4, C_MOD_EDGE, 1.0);
  fillRound(596, 6, 343, 78, 4, C_MODULE);
  strokeRound(596.5, 6.5, 342, 77, 4, C_MOD_EDGE, 1.0);
  // dolny rzad: Voice B + Output + Flow
  fillRound(270, 89, 322, 70, 4, C_MODULE);
  strokeRound(270.5, 89.5, 321, 69, 4, C_MOD_EDGE, 1.0);
  fillRound(596, 89, 126, 70, 4, C_MODULE);
  strokeRound(596.5, 89.5, 125, 69, 4, C_MOD_EDGE, 1.0);
  fillRound(728, 89, 211, 70, 4, C_MODULE);
  strokeRound(728.5, 89.5, 210, 69, 4, C_MOD_EDGE, 1.0);
}

// ------------------------------------------------------------------ lewy panel: wizualizacja
function drawLadderPanel() {
  // well #0f0f0f z ramka #242424 (jak natywne wizualizatory)
  fillRound(8, 8, 258, 146, 4, C_WELL);
  strokeRound(8.5, 8.5, 257, 145, 4, C_WELL_EDGE, 1.0);

  // naglowek panelu + status
  text(20, 24.5, "Ladder", C_HEAD, 10.8, F_BOLD);
  if (S.running) text(254, 24.5, "bar " + S.bar, C_ORANGE, 10.2, F_BOLD, "right");
  else text(254, 24.5, "idle", C_DIM, 9.6, F_REG, "right");

  // drabina akordu
  var x0 = 20, x1 = 254, y = 35, bh = 21;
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
  var y1 = 79.0, xx = 20.0;
  xx += text(xx, y1, "Notes", C_MUTED, 9.6, F_REG) + 7.0;
  xx += text(xx, y1, String(S.start), C_ORANGE, 10.2, F_BOLD) + 4.0;
  arrow(xx, y1 - 3.2, C_ORANGE, 8.0);
  xx += 12.0;
  xx += text(xx, y1, String(S.target), C_ORANGE, 10.2, F_BOLD) + 6.0;
  var evN = Math.round(Number(S.evolveBars)) || 1;
  text(xx, y1, "/ " + evN + (evN === 1 ? " bar" : " bars"), C_LABEL, 9.6, F_REG);

  // glos A
  var y2 = 98.0;
  text(20, y2, "A", S.aOn ? C_ORANGE : C_DIM, 10.6, F_BOLD);
  var aTxt = S.aRate + "  ·  " + S.aShape + "  ·  phase " + Math.round(Number(S.aPhase) || 0) + (S.aOn ? "" : "  ·  off");
  text(35, y2, aTxt, S.aOn ? C_ROW : C_DIM, 9.8, F_REG);

  // glos B
  var y3 = 114.0;
  text(20, y3, "B", S.bOn ? C_CYAN : C_DIM, 10.6, F_BOLD);
  var bTxt = S.bRate + "  ·  " + S.bShape + "  ·  phase +" + Math.round(Number(S.bPhase) || 0) + (S.bOn ? "" : "  ·  off");
  text(35, y3, bTxt, S.bOn ? C_ROW : C_DIM, 9.8, F_REG);

  // dryf fazy B
  var y4 = 130.0;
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

  // stopka statusu
  line(18, 138.5, 256, 138.5, C_WELL_EDGE, 1.0);
  if (S.running) {
    dot(22.0, 146.5, 2.6, C_ORANGE);
    text(29.0, 150.0, "Run", C_TEXT, 9.5, F_BOLD);
    text(55.0, 150.0, "·  " + S.bpm + " BPM", C_LABEL, 9.5, F_REG);
    var beat = Number(S.beat);
    if (isNaN(beat)) beat = 0;
    text(254, 150.0, "beat " + beat.toFixed(2), C_MUTED, 9.5, F_REG, "right");
  } else {
    dot(22.0, 146.5, 2.6, C_DIM);
    text(29.0, 150.0, "Idle", C_LABEL, 9.5, F_BOLD);
    text(55.0, 150.0, "·  hold a chord to start", C_MUTED, 9.5, F_REG);
  }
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
  dialLabel(cx[2], row, "Shape");
  dialLabel(cx[3], row, "Phase");
  dialValue(cx[3], row, String(isA ? S.aPhase : S.bPhase), accent);
  dialLabel(cx[4], row, "Gate");
  dialValue(cx[4], row, (isA ? S.agate : S.bgate) + "%", accent);
  dialLabel(cx[5], row, "Octave");
  dialValue(cx[5], row, signed(isA ? S.aoct : S.boct) + " st", accent);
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
  text(606, R2.header, "Output", C_HEAD, 10.8, F_BOLD);

  drawProcess([298, 351, 404, 457, 510, 563], R1);
  drawVoice([621, 670, 740, 804, 852, 900], R1, C_ORANGE, true);
  drawVoice([285, 334, 404, 468, 516, 564], R2, C_CYAN, false);
  drawOutput([636, 690], R2);
}

// ------------------------------------------------------------------ maly blok opisowy (bez prozy)
function drawFlow() {
  text(737, R2.header, "Flow", C_HEAD, 10.8, F_BOLD);
  var yy = 116.0, x = 737.0, gap = 5.0;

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
  var y2 = 131.0, xx = 737.0;
  xx += text(xx, y2, "A", C_ORANGE, 9.4, F_BOLD) + 4.0;
  xx += text(xx, y2, "anchor", C_LABEL, 9.2, F_REG) + 12.0;
  xx += text(xx, y2, "B", C_CYAN, 9.4, F_BOLD) + 4.0;
  text(xx, y2, "phase voice", C_LABEL, 9.2, F_REG);

  // hold chord · gates 5-200%
  text(737, 146.0, "Hold chord  ·  gates 5–200%", C_MUTED, 9.0, F_REG);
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
function loadbang() { mgraphics.redraw(); }
