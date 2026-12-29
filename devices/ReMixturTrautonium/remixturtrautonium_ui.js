// ReMixturTrautonium v1.2 (Etap 1: oscylatory i barwa) - panel jsui (mgraphics) w stylu natywnych urzadzen Live 12
// Tlo, panele, naglowki, podpisy i wartosci rysuje jsui; kontrolki to prawdziwe
// live.dial i live.menu. Odbiera komunikaty "<param> <wartosc>" z prependow
// oraz "pitch"/"gate" z routingu MIDI.
autowatch = 1;
inlets = 1;
outlets = 0;

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 1;

var W = 1260, H = 162;

// --- paleta Live 12 (natywne tokeny)
var C_BG       = [0.059, 0.059, 0.059, 1.0];
var C_MODULE   = [0.204, 0.204, 0.204, 1.0];
var C_MOD_EDGE = [0.251, 0.251, 0.251, 1.0];
var C_WELL     = [0.059, 0.059, 0.059, 1.0];
var C_WELL_EDGE= [0.141, 0.141, 0.141, 1.0];
var C_HEAD     = [0.847, 0.847, 0.847, 1.0];
var C_LABEL    = [0.667, 0.667, 0.667, 1.0];
var C_ROW      = [0.760, 0.760, 0.760, 1.0];
var C_DIM      = [0.439, 0.439, 0.439, 1.0];
var C_ORANGE   = [1.000, 0.678, 0.337, 1.0];
var C_CYAN     = [0.012, 0.765, 0.835, 1.0];
var C_PINK     = [1.000, 0.412, 0.498, 1.0];
var C_SILVER   = [0.847, 0.847, 0.847, 1.0];

var F_REG  = "Ableton Sans Small";
var F_BOLD = "Ableton Sans Small Bold";

// --- geometria (logiczne px, 1260 x 162) - spojna z build_device.py
var R1_HEAD = 19.0, R1_CAP = 33.0, R1_CY = 54.0, R1_VAL = 80.0;
var R2_HEAD = 103.0, R2_CAP = 114.0, R2_CY = 132.0, R2_VAL = 156.0;
var ROMANS = ["I", "II", "III"];
var PANEL_CH = [8, 190, 372, 554];
var PANEL_CH_W = 178;
var DIAL_CH = [106, 152];
var MENU_Y = [22, 42, 62];
var PANEL_NB = 736, W_NB = 248;
var DIAL_NB = [842, 888, 934];
var PANEL_AUX = 988, W_AUX = 92;
var DIAL_AUX = [1011, 1057];
var BANK_PANEL = [1076, 90, 176, 70];
var STAN_PANEL = [974, 90, 98, 70];
var VIB_MENU_CX = 409.0;
var PAGE_PANEL = [1084, 4, 168, 84];
var FILTER_X = [8, 276, 544, 812], FILTER_W = 264, FILTER_CY = 92.0;
var FILTER_DX_CF = 78, FILTER_DX_Q = 142, FILTER_DX_TOG = 212;
var FILTER_TYPE_PANEL = [1084, 92, 168, 68];
var FILTER_TYPE_LABEL_X = [1088, 1169];
var FILTER_TYPE_MENU_X = [1103, 1184];
var FILTER_TYPE_ROW_Y = [112, 136];
var SR_EXP_CX = [670, 760, 850], SR_EXP_CY = 92.0;
var SR_FSMOD_CX = 966.0;
var SR_FSMODSRC_X = 1016.0;
// strona "Oscyl" (Etap 1) - spojne z build_device.py
var OSC_PANEL_X = [8, 202, 396, 590, 784], OSC_PANEL_W = 190;
var OSC_DIAL_DX = [52, 138], OSC_DIAL_CY = 104.0;
var OSC_SUF = ["1", "2", "3", "4", "x"];
var OSC_TITLES = ["Kanał 1", "Kanał 2", "Kanał 3", "Kanał 4", "Pomocniczy"];
var PM_PANEL = [978, 4, 94, 156], PM_DIAL_CX = 1025.0, PM_DIAL_CY = 66.0;
var BARWA_PANEL = [1076, 90, 176, 70], BARWA_DIAL_CX = [1109, 1164, 1219];

// --- parametry: wartosci domyslne
var P = {
  d1a: 0, d1b: 0, d1c: 1,
  d2a: 1, d2b: 2, d2c: 2,
  d3a: 2, d3b: 3, d3c: 4,
  d4a: 3, d4b: 5, d4c: 7,
  nba: 0, nbb: 0, nbc: 0,
  fp1: 4.47, fr1: 4.07, fol1: 1, ft1: 0, mix1: 70, pan1: -40,
  fp2: 6.64, fr2: 4.53, fol2: 1, ft2: 0, mix2: 65, pan2: 40,
  fp3: 6.61, fr3: 3.33, fol3: 1, ft3: 0, mix3: 55, pan3: -20,
  fp4: 7.30, fr4: 4.25, fol4: 1, ft4: 0, mix4: 50, pan4: 20,
  auxdet: 4.8, auxmix: 7.26,
  transpose: 0, tune: 0, portamento: 0, vibrato: 12,
  vbrate: 6.0, vbatk: 25, vbrel: 20,
  attack: 15, decay: 39, sustain: 80, release: 40, velsens: 60,
  fshift: 0, ffine: 0, fmix: 0, fmod: 0, frate: 0.5,
  level: 80, bank: 0, page: 0, playmode: 0, octave: 1, monoprio: 3, retrig: 0, clkdiv: 0,
  tproot: 0, tpreset: 0, preset: 0,
  smod: 0, rmod: 0, smodsrc: 0, rmodsrc: 0,
  aftertouch: 0, modsens: 0, gateadsr: 3.0, fsmod: 0, fsmodsrc: 0,
  wave1: 0, wave2: 0, wave3: 0, wave4: 0, wavex: 0,
  pw1: 50, pw2: 50, pw3: 50, pw4: 50, pwx: 50,
  pmd1: 0, pmd2: 0, pmd3: 0, pmd4: 0, pmdx: 0,
  pm: 2.0, wdrive: 20, analog: 30, noise: 20,
  pitch: 60, gate: 0
};
var SR_DIAL_CX = [72, 180], SR_DIAL_CY = 84.0;
var SR_SRC_X = 248, SR_SRC_W = 320;
for (var _ti = 1; _ti <= 11; _ti++) P["tp" + _ti] = 0;
var TP_DIAL_CX = [128, 174, 220, 266, 312, 358, 404, 450, 496, 542, 588];
var TP_ROMANS = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];

var ACC = {};
var CH_COL = [C_ORANGE, C_CYAN, C_SILVER, C_SILVER];
var chans = ["1", "2", "3", "4"];
for (var i = 0; i < 4; i++) {
  ACC["fp" + chans[i]] = CH_COL[i];
  ACC["fr" + chans[i]] = CH_COL[i];
  ACC["fol" + chans[i]] = CH_COL[i];
  ACC["ft" + chans[i]] = CH_COL[i];
  ACC["mix" + chans[i]] = CH_COL[i];
  ACC["pan" + chans[i]] = CH_COL[i];
  ACC["wave" + chans[i]] = CH_COL[i];
  ACC["pw" + chans[i]] = CH_COL[i];
  ACC["pmd" + chans[i]] = CH_COL[i];
}
ACC.wavex = C_PINK; ACC.pwx = C_PINK; ACC.pmdx = C_PINK;
ACC.pm = C_CYAN; ACC.wdrive = C_ORANGE; ACC.analog = C_ORANGE; ACC.noise = C_ORANGE;
ACC.nba = C_SILVER; ACC.nbb = C_SILVER; ACC.nbc = C_SILVER;
ACC.auxdet = C_PINK; ACC.auxmix = C_PINK;
ACC.transpose = C_LABEL; ACC.tune = C_LABEL; ACC.portamento = C_LABEL;
ACC.vibrato = C_CYAN; ACC.vbrate = C_CYAN; ACC.vbatk = C_CYAN; ACC.vbrel = C_CYAN;
ACC.attack = C_ORANGE; ACC.decay = C_ORANGE; ACC.sustain = C_ORANGE; ACC.release = C_ORANGE; ACC.velsens = C_ORANGE;
ACC.fshift = C_SILVER; ACC.ffine = C_SILVER; ACC.fmix = C_SILVER; ACC.fmod = C_SILVER; ACC.frate = C_SILVER;
ACC.level = C_SILVER;
ACC.smod = C_CYAN; ACC.rmod = C_CYAN; ACC.smodsrc = C_CYAN; ACC.rmodsrc = C_CYAN;
ACC.aftertouch = C_CYAN; ACC.modsens = C_CYAN; ACC.gateadsr = C_ORANGE;
ACC.fsmod = C_SILVER; ACC.fsmodsrc = C_SILVER;

var CAP = {
  fp1: "Pitch", fr1: "Rezon.", mix1: "Mix", pan1: "Pan",
  fp2: "Pitch", fr2: "Rezon.", mix2: "Mix", pan2: "Pan",
  fp3: "Pitch", fr3: "Rezon.", mix3: "Mix", pan3: "Pan",
  fp4: "Pitch", fr4: "Rezon.", mix4: "Mix", pan4: "Pan",
  nba: "I", nbb: "II", nbc: "III",
  auxdet: "Frequenz", auxmix: "Mix",
  transpose: "Transp.", tune: "Fine", portamento: "Portam.",
  vibrato: "Głęb.", vbrate: "Tempo", vbatk: "Atak", vbrel: "Release",
  attack: "Atak", decay: "Decay", sustain: "Sustain", release: "Release", velsens: "Velocity",
  fshift: "Shift", ffine: "Fine", fmix: "Mix", fmod: "Mod.", frate: "Rate",
  level: "Poziom",
  smod: "S Mod", rmod: "R Mod",
  aftertouch: "Aftert.", modsens: "Modul.", gateadsr: "Gate/ADSR", fsmod: "FS Mod",
  pw1: "PW", pw2: "PW", pw3: "PW", pw4: "PW", pwx: "PW",
  pmd1: "PM Depth", pmd2: "PM Depth", pmd3: "PM Depth", pmd4: "PM Depth", pmdx: "PM Depth",
  pm: "Stosunek", wdrive: "Drive", analog: "Analog", noise: "Noise"
};
for (var _ti2 = 0; _ti2 < 11; _ti2++) {
  var _tk = "tp" + (_ti2 + 1);
  CAP[_tk] = TP_ROMANS[_ti2];
  ACC[_tk] = C_CYAN;
}

function fmt(key, v) {
  v = Number(v);
  if (isNaN(v)) v = 0;
  if (key.indexOf("fp") === 0) return v.toFixed(2) + " V";
  if (key === "fr1" || key === "fr2" || key === "fr3" || key === "fr4") return v.toFixed(1) + " V";
  if (key === "mix1" || key === "mix2" || key === "mix3" || key === "mix4") return Math.round(v) + "%";
  if (key.indexOf("pan") === 0) {
    var r = Math.round(v);
    if (r === 0) return "C";
    return (r < 0 ? "L " + (-r) : "R " + r);
  }
  if (key === "auxmix") return v.toFixed(2) + " V";
  if (key === "velsens" || key === "level" || key === "sustain" || key === "smod" || key === "rmod") return Math.round(v) + "%";
  if (key === "auxdet") return "+" + v.toFixed(1) + " ct";
  if (key === "transpose") {
    var s = Math.round(v);
    return (s > 0 ? "+" : "") + s + " st";
  }
  if (key === "tune" || key === "nba" || key === "nbb" || key === "nbc") {
    var c = Math.round(v);
    return (c > 0 ? "+" : "") + c + " ct";
  }
  if (key.indexOf("tp") === 0 && key.length <= 4) return (v > 0 ? "+" : "") + v.toFixed(1) + " ct";
  if (key === "vibrato") return Math.round(v) + " ct";
  if (key === "vbrate") return v.toFixed(1) + " Hz";
  if (key === "fshift") {
    var fsh = Math.round(v);
    return (fsh > 0 ? "+" : "") + fsh + " Hz";
  }
  if (key === "ffine") return (v >= 0 ? "+" : "") + v.toFixed(1) + " Hz";
  if (key === "fmix") return Math.round(v) + "%";
  if (key === "fmod") return Math.round(v) + " Hz";
  if (key === "fsmod") return Math.round(v) + " Hz";
  if (key === "frate") return v.toFixed(2) + " Hz";
  if (key === "portamento" || key === "attack" || key === "decay" || key === "release" || key === "vbatk" || key === "vbrel") {
    var ms = 0, f = v / 100.0;
    if (key === "portamento") ms = 2000.0 * Math.pow(v / 10.0, 2);
    else if (key === "attack") ms = 2000.0 * f * f * f;
    else if (key === "decay") ms = 2000.0 * f * f;
    else if (key === "vbatk" || key === "vbrel") ms = 12000.0 * f * f;
    else ms = 5000.0 * Math.pow(f, 2.5);
    if (ms >= 1000.0) return (ms / 1000.0).toFixed(2) + " s";
    if (ms < 10.0) return ms.toFixed(1) + " ms";
    return Math.round(ms) + " ms";
  }
  if (key === "aftertouch" || key === "modsens") return v.toFixed(1) + " V";
  if (key === "gateadsr") return (v > 0 ? "+" : "") + v.toFixed(1) + " V";
  if (key === "pw1" || key === "pw2" || key === "pw3" || key === "pw4" || key === "pwx" ||
      key === "pmd1" || key === "pmd2" || key === "pmd3" || key === "pmd4" || key === "pmdx" ||
      key === "wdrive" || key === "analog" || key === "noise") return Math.round(v) + "%";
  if (key === "pm") return v.toFixed(2) + "×";
  return String(Math.round(v));
}

// --- rysowanie
function setColor(c) { mgraphics.set_source_rgba(c[0], c[1], c[2], c[3]); }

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
function fillRound(x, y, w, h, r, c) { roundPath(x, y, w, h, r); setColor(c); mgraphics.fill(); }
function strokeRound(x, y, w, h, r, c, lw) { roundPath(x, y, w, h, r); setColor(c); mgraphics.set_line_width(lw || 1.0); mgraphics.stroke(); }
function dot(x, y, r, c) { mgraphics.new_path(); mgraphics.arc(x, y, r, 0, 2.0 * Math.PI); setColor(c); mgraphics.fill(); }
function panel(x, y, w, h) { fillRound(x, y, w, h, 4, C_MODULE); strokeRound(x + 0.5, y + 0.5, w - 1, h - 1, 4, C_MOD_EDGE, 1.0); }
function caption(x, y, key) { text(x, y, CAP[key], C_LABEL, 9.2, F_REG, "center"); }
function value(x, y, key) { var c = ACC[key] || C_SILVER; text(x, y, fmt(key, P[key]), c, 9.8, F_BOLD, "center"); }

var PANELS_R2 = [
  { x: 8,   w: 180, title: "Strojenie" },
  { x: 192, w: 250, title: "Wibrato" },
  { x: 446, w: 234, title: "Obwiednia" },
  { x: 684, w: 230, title: "Frequency shifter" },
  { x: 918, w: 52,  title: "Wyj." },
  { x: 974, w: 98,  title: "Stan" },
  { x: 1076, w: 176, title: "Bank" }
];
var DIAL_R2 = [38, 94, 150,
               220, 264, 308, 352,
               470, 514, 558, 602, 646,
               708, 752, 796, 840, 884,
               944];
var KEYS_R2 = ["transpose", "tune", "portamento",
               "vibrato", "vbrate", "vbatk", "vbrel",
               "attack", "decay", "sustain", "release", "velsens",
               "fshift", "ffine", "fmix", "fmod", "frate",
               "level"];

function noteName(p) {
  var names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"];
  var n = Math.round(Number(p));
  if (isNaN(n) || n < 0) n = 0;
  return names[n % 12] + (Math.floor(n / 12) - 1);
}

function drawStan() {
  var x0 = STAN_PANEL[0], xr = x0 + STAN_PANEL[2];
  var y1 = 122.0, y2 = 137.0, y3 = 152.0;
  var active = P.gate > 0.5;
  dot(xr - 9, R2_HEAD - 3.5, 2.8, active ? C_ORANGE : C_DIM);
  var xv = x0 + 34;
  text(x0 + 6, y1, "Nuta", C_LABEL, 8.6, F_REG);
  text(xv, y1, noteName(P.pitch), C_HEAD, 8.8, F_BOLD);
  var f = 440.0 * Math.pow(2.0, (Number(P.pitch) - 69.0) / 12.0);
  text(x0 + 6, y2, "Hz", C_LABEL, 8.6, F_REG);
  text(xv, y2, f.toFixed(1), C_ROW, 8.8, F_BOLD);
  text(x0 + 6, y3, "Bramka", C_LABEL, 8.6, F_REG);
  text(xv, y3, active ? "on" : "off", active ? C_ORANGE : C_DIM, 8.8, F_BOLD);
}

function drawBank() {
  text(BANK_PANEL[0] + 8, R2_HEAD, "Bank", C_HEAD, 10.8, F_BOLD);
  text(BANK_PANEL[0] + 8, 148, "Mod wheel CC1", C_LABEL, 9.0, F_REG);
}

function drawTabs() {
  panel(PAGE_PANEL[0], PAGE_PANEL[1], PAGE_PANEL[2], PAGE_PANEL[3]);
  text(PAGE_PANEL[0] + 10, R1_HEAD, "Strona", C_HEAD, 10.8, F_BOLD);
  var hint = "Miks: kanały, efekty";
  if (P.page > 4.5) hint = "Oscyl: przebieg, PW, PM, barwa";
  else if (P.page > 3.5) hint = "S/R: Sustain, ekspresja";
  else if (P.page > 2.5) hint = "Strój: temperament, preset";
  else if (P.page > 1.5) hint = "Gra: tryb, oktawa, zegar";
  else if (P.page > 0.5) hint = "Filtry: Pitch, Rezonans, Typ";
  text(PAGE_PANEL[0] + PAGE_PANEL[2] / 2.0, 77, hint, C_LABEL, 8.6, F_REG, "center");
}

function paintMiks() {
  // --- wiersz 1: 4 kanaly + Nachbar kanalu 4 + Pomocniczy
  for (var i = 0; i < 4; i++) {
    var px = PANEL_CH[i];
    panel(px, 4, PANEL_CH_W, 84);
    text(px + 10, R1_HEAD, "Kanał " + (i + 1), C_HEAD, 10.8, F_BOLD);
    for (var b = 0; b < 3; b++) text(px + 13, MENU_Y[b] + 14.0, ROMANS[b], C_LABEL, 9.2, F_BOLD, "center");
    var keys = ["mix", "pan"];
    for (var j = 0; j < 2; j++) {
      var k = keys[j] + (i + 1);
      var cx = px + DIAL_CH[j];
      caption(cx, R1_CAP, k);
      value(cx, R1_VAL, k);
    }
  }
  panel(PANEL_NB, 4, W_NB, 84);
  text(PANEL_NB + 10, R1_HEAD, "Nachbar (kanał 4, 0…−240 ct)", C_HEAD, 10.2, F_BOLD);
  var nbk = ["nba", "nbb", "nbc"];
  for (var n = 0; n < 3; n++) { caption(DIAL_NB[n], R1_CAP, nbk[n]); value(DIAL_NB[n], R1_VAL, nbk[n]); }
  panel(PANEL_AUX, 4, W_AUX, 84);
  text(PANEL_AUX + 8, R1_HEAD, "Pomocniczy", C_HEAD, 10.2, F_BOLD);
  caption(DIAL_AUX[0], R1_CAP, "auxdet"); value(DIAL_AUX[0], R1_VAL, "auxdet");
  caption(DIAL_AUX[1], R1_CAP, "auxmix"); value(DIAL_AUX[1], R1_VAL, "auxmix");

  // --- wiersz 2
  for (var g = 0; g < PANELS_R2.length; g++) {
    var pn = PANELS_R2[g];
    panel(pn.x, 90, pn.w, 70);
    if (pn.title !== "Bank") text(pn.x + 6, R2_HEAD, pn.title, C_HEAD, 10.4, F_BOLD);
  }
  for (var m = 0; m < KEYS_R2.length; m++) { caption(DIAL_R2[m], R2_CAP, KEYS_R2[m]); value(DIAL_R2[m], R2_VAL, KEYS_R2[m]); }
  text(VIB_MENU_CX, R2_CAP, "Preset", C_LABEL, 9.0, F_REG, "center");
  drawStan();
  drawBank();
}

function paintFiltry() {
  for (var i = 0; i < 4; i++) {
    var fx = FILTER_X[i], n = i + 1;
    var kp = "fp" + n, kq = "fr" + n, kf = "fol" + n;
    panel(fx, 4, FILTER_W, 156);
    text(fx + 10, 24, "Kanał " + n + " – 2× SV Filter", C_HEAD, 10.4, F_BOLD);
    text(fx + FILTER_DX_CF, 62, "Pitch", C_LABEL, 9.2, F_REG, "center");
    text(fx + FILTER_DX_Q, 62, "Rezonans", C_LABEL, 9.2, F_REG, "center");
    text(fx + FILTER_DX_TOG, 62, "Tryb", C_LABEL, 9.2, F_REG, "center");
    value(fx + FILTER_DX_CF, 126, kp);
    value(fx + FILTER_DX_Q, 126, kq);
    var on = P[kf] > 0.5;
    text(fx + FILTER_DX_TOG, 118, on ? "Follow" : "Formant", on ? CH_COL[i] : C_LABEL, 9.4, F_BOLD, "center");
    text(fx + FILTER_W / 2.0, 147, "Formant: stały cutoff · Follow: + ton (1 V/okt)",
         C_DIM, 8.4, F_REG, "center");
    text(fx + FILTER_W / 2.0, 157, "cutoff = clamp(Pitch + Tryb, 1…8,5) − 0,5 V", C_DIM, 8.0, F_REG, "center");
  }
  // panel Typ filtra (K1..K4) w wolnym miejscu pod panelem Strona
  panel(FILTER_TYPE_PANEL[0], FILTER_TYPE_PANEL[1], FILTER_TYPE_PANEL[2], FILTER_TYPE_PANEL[3]);
  text(FILTER_TYPE_PANEL[0] + 10, 107, "Typ filtra", C_HEAD, 10.2, F_BOLD);
  for (var t = 0; t < 4; t++) {
    var tc = t % 2, tr = (t - tc) / 2;
    text(FILTER_TYPE_LABEL_X[tc], FILTER_TYPE_ROW_Y[tr] + 14, "K" + (t + 1), C_LABEL, 9.0, F_BOLD);
  }
}

function paintGra() {
  panel(8, 4, 470, 156);
  text(18, 24, "Gra i strój głosu", C_HEAD, 10.8, F_BOLD);
  text(24, 46, "Tryb gry", C_LABEL, 9.2, F_REG);
  text(24, 86, "Oktawa (Tuner)", C_LABEL, 9.2, F_REG);
  text(24, 126, "Priorytet mono", C_LABEL, 9.2, F_REG);
  text(220, 126, "Retrigger", C_LABEL, 9.2, F_REG);
  text(220, 86, "Zegar ADSR (Live)", C_LABEL, 9.2, F_REG);
  panel(486, 4, 766, 156);
  text(496, 24, "Głosy, legato, MPE per głos i zegar", C_HEAD, 10.8, F_BOLD);
  var lines = [
    "Dwa głosy: każdy ma 4 oscylatory subharmoniczne + aux, wspólną szynę, 2× SV Filter na kanał, ADSR i wibrato.",
    "Polifonia 2: dwie nuty brzmią jednocześnie; przy trzeciej nowa nuta przejmuje głos, który zaczął się najwcześniej.",
    "Legato: nakładane nuty zmieniają tylko wysokość (bez ataku); Mono: każda nowa nuta uruchamia atak od nowa.",
    "Priorytet mono (Low/High/Last) wybiera nutę przy puszczaniu lub nakładaniu klawiszy; Off działa jak Last.",
    "MPE per głos: bend/press/slide z kanału nuty (kanały 2–16); kanał 1 = globalny bend/press/slide (legacy).",
    "Zegar ADSR: podział 1/4…1/64 z transportu Live bramkuje ADSR przez AND z nutą; Wył. = zachowanie v1.1."
  ];
  for (var i = 0; i < lines.length; i++) text(496, 49 + i * 18, lines[i], C_LABEL, 9.0, F_REG);
}

function paintTemper() {
  panel(8, 4, 700, 156);
  text(18, 24, "Temperament", C_HEAD, 10.8, F_BOLD);
  text(504, 29, "Root", C_LABEL, 9.2, F_REG, "right");
  for (var i = 0; i < 11; i++) {
    caption(TP_DIAL_CX[i], 66.0, "tp" + (i + 1));
    value(TP_DIAL_CX[i], 128.0, "tp" + (i + 1));
  }
  text(358, 148, "Odchyłki w centach względem stroju równomiernego (0 = 12-TET); stopnie powtarzają się co oktawę.",
       C_DIM, 8.4, F_REG, "center");
  panel(712, 4, 540, 156);
  text(722, 24, "Presety oryginału i stroje", C_HEAD, 10.8, F_BOLD);
  text(722, 39, "Preset fabryczny (16)", C_LABEL, 8.8, F_REG);
  text(722, 73, "Preset stroju", C_LABEL, 8.8, F_REG);
  text(722, 112, "Fabryczne: Morton, Josef, Ryuichi, Zippy, N-S_strings_I, N-S_strings2_II,", C_LABEL, 8.6, F_REG);
  text(722, 126, "N-S_strange_I, N-S_sadStrings_I, N-S_organ_I, N-S_far theremin_II,", C_LABEL, 8.6, F_REG);
  text(722, 140, "N-S_metallo, N-S_cello_III, Telstar, deMille, Velvet Bassoon, Plucked.", C_LABEL, 8.6, F_REG);
  text(722, 154, "Strój: 12-TET, pitagorejski, 1/4, JI, Werckmeister III, Kirnberger III, Maqam Rast (Root = C).", C_DIM, 8.2, F_REG);
}

function paintSR() {
  panel(8, 4, 588, 156);
  text(18, 24, "Modulacje S/R (Sustain / Release)", C_HEAD, 10.8, F_BOLD);
  caption(SR_DIAL_CX[0], 110.0, "smod"); value(SR_DIAL_CX[0], 132.0, "smod");
  caption(SR_DIAL_CX[1], 110.0, "rmod"); value(SR_DIAL_CX[1], 132.0, "rmod");
  text(SR_SRC_X, 44, "Źródło S Mod (Sustain)", C_LABEL, 9.0, F_REG);
  text(SR_SRC_X, 90, "Źródło R Mod (Release)", C_LABEL, 9.0, F_REG);
  text(SR_SRC_X, 144, "S Mod podnosi Sustain (do 100%), R Mod wydłuża Release (do 8×).", C_DIM, 8.4, F_REG);
  panel(604, 4, 648, 156);
  text(614, 24, "Ekspresja, bramka i modulacja FS", C_HEAD, 10.8, F_BOLD);
  for (var i = 0; i < 3; i++) caption(SR_EXP_CX[i], 64.0, ["aftertouch", "modsens", "gateadsr"][i]);
  for (var i = 0; i < 3; i++) value(SR_EXP_CX[i], 126.0, ["aftertouch", "modsens", "gateadsr"][i]);
  caption(SR_FSMOD_CX, 64.0, "fsmod");
  value(SR_FSMOD_CX, 126.0, "fsmod");
  text(SR_FSMODSRC_X, 64, "Źródło FS Mod", C_LABEL, 9.0, F_REG);
  text(614, 144, "Aftertouch i Modulation podnoszą Sustain (wolty); Gate/ADSR Mix miesza ADSR z bramką (X-Mix).", C_DIM, 8.2, F_REG);
  text(614, 155, "FS Mod dodaje źródło (Osmose/CC) do Shift; źródła S/R i Mod Wheel CC1 działają jak w v1.1.", C_DIM, 8.2, F_REG);
}

function paintOscyl() {
  for (var i = 0; i < 5; i++) {
    var px = OSC_PANEL_X[i], s = OSC_SUF[i];
    panel(px, 4, OSC_PANEL_W, 156);
    text(px + 8, 22, OSC_TITLES[i], C_HEAD, 10.4, F_BOLD);
    text(px + 9, 39, "Przebieg", C_LABEL, 8.6, F_REG);
    caption(px + OSC_DIAL_DX[0], OSC_DIAL_CY - 21, "pw" + s);
    value(px + OSC_DIAL_DX[0], OSC_DIAL_CY + 26, "pw" + s);
    caption(px + OSC_DIAL_DX[1], OSC_DIAL_CY - 21, "pmd" + s);
    value(px + OSC_DIAL_DX[1], OSC_DIAL_CY + 26, "pmd" + s);
    text(px + 95, 146, "Saw = piła rosnąca (zgodna z v1.1)", C_DIM, 8.0, F_REG, "center");
    text(px + 95, 156, "PW działa z Pulse, PM Depth z Phase Mod.", C_DIM, 8.0, F_REG, "center");
  }
  panel(PM_PANEL[0], PM_PANEL[1], PM_PANEL[2], PM_PANEL[3]);
  text(PM_PANEL[0] + PM_PANEL[2] / 2.0, 21, "Phase Mod", C_HEAD, 9.8, F_BOLD, "center");
  caption(PM_DIAL_CX, PM_DIAL_CY - 21, "pm");
  value(PM_DIAL_CX, PM_DIAL_CY + 26, "pm");
  text(PM_DIAL_CX, 114, "Modulacja fazy", C_DIM, 8.0, F_REG, "center");
  text(PM_DIAL_CX, 126, "wszystkich osc.;", C_DIM, 8.0, F_REG, "center");
  text(PM_DIAL_CX, 138, "stosunek × f.", C_DIM, 8.0, F_REG, "center");
  text(PM_DIAL_CX, 150, "0 = wyłączona", C_DIM, 8.0, F_REG, "center");
  panel(BARWA_PANEL[0], BARWA_PANEL[1], BARWA_PANEL[2], BARWA_PANEL[3]);
  text(BARWA_PANEL[0] + 6, R2_HEAD, "Barwa", C_HEAD, 10.4, F_BOLD);
  var bk = ["wdrive", "analog", "noise"];
  for (var j = 0; j < 3; j++) {
    caption(BARWA_DIAL_CX[j], R2_CAP, bk[j]);
    value(BARWA_DIAL_CX[j], R2_VAL, bk[j]);
  }
}

function paint() {
  setColor(C_BG); mgraphics.rectangle(0, 0, W, H); mgraphics.fill();
  if (P.page > 4.5) paintOscyl();
  else if (P.page > 3.5) paintSR();
  else if (P.page > 2.5) paintTemper();
  else if (P.page > 1.5) paintGra();
  else if (P.page > 0.5) paintFiltry();
  else paintMiks();
  drawTabs();
}

function setParam(key, v) { P[key] = Number(v); mgraphics.redraw(); }
function fp1(v) { setParam("fp1", v); } function fp2(v) { setParam("fp2", v); } function fp3(v) { setParam("fp3", v); } function fp4(v) { setParam("fp4", v); }
function fr1(v) { setParam("fr1", v); } function fr2(v) { setParam("fr2", v); } function fr3(v) { setParam("fr3", v); } function fr4(v) { setParam("fr4", v); }
function fol1(v) { setParam("fol1", v); } function fol2(v) { setParam("fol2", v); } function fol3(v) { setParam("fol3", v); } function fol4(v) { setParam("fol4", v); }
function ft1(v) { setParam("ft1", v); } function ft2(v) { setParam("ft2", v); } function ft3(v) { setParam("ft3", v); } function ft4(v) { setParam("ft4", v); }
function mix1(v) { setParam("mix1", v); } function mix2(v) { setParam("mix2", v); } function mix3(v) { setParam("mix3", v); } function mix4(v) { setParam("mix4", v); }
function pan1(v) { setParam("pan1", v); } function pan2(v) { setParam("pan2", v); } function pan3(v) { setParam("pan3", v); } function pan4(v) { setParam("pan4", v); }
function d1a(v) { setParam("d1a", v); } function d1b(v) { setParam("d1b", v); } function d1c(v) { setParam("d1c", v); }
function d2a(v) { setParam("d2a", v); } function d2b(v) { setParam("d2b", v); } function d2c(v) { setParam("d2c", v); }
function d3a(v) { setParam("d3a", v); } function d3b(v) { setParam("d3b", v); } function d3c(v) { setParam("d3c", v); }
function d4a(v) { setParam("d4a", v); } function d4b(v) { setParam("d4b", v); } function d4c(v) { setParam("d4c", v); }
function nba(v) { setParam("nba", v); } function nbb(v) { setParam("nbb", v); } function nbc(v) { setParam("nbc", v); }
function auxdet(v) { setParam("auxdet", v); } function auxmix(v) { setParam("auxmix", v); }
function page(v) { setParam("page", v); }
function playmode(v) { setParam("playmode", v); }
function octave(v) { setParam("octave", v); }
function monoprio(v) { setParam("monoprio", v); }
function retrig(v) { setParam("retrig", v); }
function clkdiv(v) { setParam("clkdiv", v); }
function tproot(v) { setParam("tproot", v); } function tpreset(v) { setParam("tpreset", v); } function preset(v) { setParam("preset", v); }
function smod(v) { setParam("smod", v); } function rmod(v) { setParam("rmod", v); }
function smodsrc(v) { setParam("smodsrc", v); } function rmodsrc(v) { setParam("rmodsrc", v); }
function aftertouch(v) { setParam("aftertouch", v); } function modsens(v) { setParam("modsens", v); } function gateadsr(v) { setParam("gateadsr", v); }
function fsmod(v) { setParam("fsmod", v); } function fsmodsrc(v) { setParam("fsmodsrc", v); }
function tp1(v) { setParam("tp1", v); } function tp2(v) { setParam("tp2", v); } function tp3(v) { setParam("tp3", v); } function tp4(v) { setParam("tp4", v); }
function tp5(v) { setParam("tp5", v); } function tp6(v) { setParam("tp6", v); } function tp7(v) { setParam("tp7", v); } function tp8(v) { setParam("tp8", v); }
function tp9(v) { setParam("tp9", v); } function tp10(v) { setParam("tp10", v); } function tp11(v) { setParam("tp11", v); }
function transpose(v) { setParam("transpose", v); } function tune(v) { setParam("tune", v); } function portamento(v) { setParam("portamento", v); }
function vibrato(v) { setParam("vibrato", v); } function vbrate(v) { setParam("vbrate", v); } function vbatk(v) { setParam("vbatk", v); } function vbrel(v) { setParam("vbrel", v); }
function attack(v) { setParam("attack", v); } function decay(v) { setParam("decay", v); } function sustain(v) { setParam("sustain", v); } function release(v) { setParam("release", v); } function velsens(v) { setParam("velsens", v); }
function fshift(v) { setParam("fshift", v); } function ffine(v) { setParam("ffine", v); } function fmix(v) { setParam("fmix", v); } function fmod(v) { setParam("fmod", v); } function frate(v) { setParam("frate", v); }
function level(v) { setParam("level", v); } function bank(v) { setParam("bank", v); }
function wave1(v) { setParam("wave1", v); } function wave2(v) { setParam("wave2", v); } function wave3(v) { setParam("wave3", v); } function wave4(v) { setParam("wave4", v); } function wavex(v) { setParam("wavex", v); }
function pw1(v) { setParam("pw1", v); } function pw2(v) { setParam("pw2", v); } function pw3(v) { setParam("pw3", v); } function pw4(v) { setParam("pw4", v); } function pwx(v) { setParam("pwx", v); }
function pmd1(v) { setParam("pmd1", v); } function pmd2(v) { setParam("pmd2", v); } function pmd3(v) { setParam("pmd3", v); } function pmd4(v) { setParam("pmd4", v); } function pmdx(v) { setParam("pmdx", v); }
function pm(v) { setParam("pm", v); } function wdrive(v) { setParam("wdrive", v); } function analog(v) { setParam("analog", v); } function noise(v) { setParam("noise", v); }
function pitch(v) { P.pitch = Number(v); mgraphics.redraw(); } function gate(v) { P.gate = Number(v); mgraphics.redraw(); }
