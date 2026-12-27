// NeuTrautonium - panel jsui (mgraphics) w stylu natywnych urzadzen Live 12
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
var C_BG       = [0.059, 0.059, 0.059, 1.0];   // #0f0f0f
var C_MODULE   = [0.204, 0.204, 0.204, 1.0];   // #343434
var C_MOD_EDGE = [0.251, 0.251, 0.251, 1.0];   // #404040
var C_WELL     = [0.059, 0.059, 0.059, 1.0];   // #0f0f0f
var C_WELL_EDGE= [0.141, 0.141, 0.141, 1.0];   // #242424
var C_HEAD     = [0.847, 0.847, 0.847, 1.0];   // #d8d8d8
var C_LABEL    = [0.667, 0.667, 0.667, 1.0];   // #aaaaaa
var C_ROW      = [0.760, 0.760, 0.760, 1.0];   // #c2c2c2
var C_DIM      = [0.439, 0.439, 0.439, 1.0];   // #707070
var C_ORANGE   = [1.000, 0.678, 0.337, 1.0];   // #ffad56
var C_CYAN     = [0.012, 0.765, 0.835, 1.0];   // #03c3d5
var C_PINK     = [1.000, 0.412, 0.498, 1.0];   // #ff697f
var C_SILVER   = [0.847, 0.847, 0.847, 1.0];   // #d8d8d8

var F_REG  = "Ableton Sans Small";
var F_BOLD = "Ableton Sans Small Bold";

// --- geometria (logiczne px, 1260 x 162) - spojna z build_device.py
var R1_HEAD = 19.0, R1_CAP = 33.0, R1_CY = 54.0, R1_VAL = 80.0;
var R2_HEAD = 103.0, R2_CAP = 114.0, R2_CY = 132.0, R2_VAL = 156.0;
var ROMANS = ["I", "II", "III"];
var PANEL_CH = [8, 190, 372, 554];
var PANEL_CH_W = 178;
var DIAL_CH = [106, 152];             // Mix, Pan wzgledem px panelu kanalu
var MENU_Y = [22, 42, 62];            // wiersze menu bankow I/II/III
var PANEL_NB = 736, W_NB = 248;
var DIAL_NB = [842, 888, 934];         // Nachbar: banki I/II/III (centy)
var PANEL_AUX = 988, W_AUX = 92;
var DIAL_AUX = [1011, 1057];           // oscylator pomocniczy (wiersz 1)
var BANK_PANEL = [1136, 90, 116, 70];
var STAN_PANEL = [1020, 90, 112, 70];
var VIB_MENU_CX = 193.0;               // srodek menu presetu wibrata (x 164..222)
var PAGE_PANEL = [1084, 4, 168, 84];
var FILTER_X = [8, 276, 544, 812], FILTER_W = 264, FILTER_CY = 92.0;
var FILTER_DX_CF = 78, FILTER_DX_Q = 142, FILTER_DX_TOG = 212;

// --- parametry: wartosc domyslna (bank: 0=I, 1=II, 2=III)
var P = {
  d1a: 0, d1b: 0, d1c: 1,
  d2a: 1, d2b: 2, d2c: 2,
  d3a: 2, d3b: 3, d3c: 4,
  d4a: 3, d4b: 5, d4c: 7,
  nba: 0, nbb: 0, nbc: 0,
  q1: 50, cf1: 0.44, fol1: 1, mix1: 70, pan1: -40,
  q2: 50, cf2: 0.22, fol2: 1, mix2: 65, pan2: 40,
  q3: 50, cf3: 0.1467, fol3: 1, mix3: 55, pan3: -20,
  q4: 50, cf4: 0.11, fol4: 1, mix4: 50, pan4: 20,
  auxdet: 4.8, auxmix: 0,
  transpose: 0, tune: 0, portamento: 0, vibrato: 15,
  vbrate: 6.0, vbatk: 25, vbrel: 20, bendr: 1.0,
  attack: 15, decay: 39, sustain: 80, release: 40, velsens: 60,
  revmix: 25, revsize: 50, pshift: 0, psmix: 0, level: 80,
  bank: 0, page: 0, playmode: 0, tproot: 0, tpreset: 0,
  smod: 0, rmod: 0, smodsrc: 0, rmodsrc: 0,
  pitch: 60, gate: 0
};
var SR_DIAL_CX = [72, 180], SR_DIAL_CY = 84.0;
var SR_SRC_X = 248, SR_SRC_W = 320;
for (var _ti = 1; _ti <= 11; _ti++) P["tp" + _ti] = 0;
var TP_DIAL_CX = [128, 174, 220, 266, 312, 358, 404, 450, 496, 542, 588];
var TP_ROMANS = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];

// akcenty sekcji (pomarancz = glowny, cyjan = modulacja, srebro = wyjscie, roz = auxiliary)
var ACC = {};
var CH_COL = [C_ORANGE, C_CYAN, C_SILVER, C_SILVER];
var chans = ["1", "2", "3", "4"];
for (var i = 0; i < 4; i++) {
  ACC["q" + chans[i]] = CH_COL[i];
  ACC["cf" + chans[i]] = CH_COL[i];
  ACC["fol" + chans[i]] = CH_COL[i];
  ACC["mix" + chans[i]] = CH_COL[i];
  ACC["pan" + chans[i]] = CH_COL[i];
}
ACC.nba = C_SILVER; ACC.nbb = C_SILVER; ACC.nbc = C_SILVER;
ACC.auxdet = C_PINK; ACC.auxmix = C_PINK;
ACC.transpose = C_LABEL; ACC.tune = C_LABEL; ACC.portamento = C_LABEL;
ACC.vibrato = C_CYAN; ACC.vbrate = C_CYAN; ACC.vbatk = C_CYAN; ACC.vbrel = C_CYAN;
ACC.bendr = C_CYAN;
ACC.attack = C_ORANGE; ACC.decay = C_ORANGE; ACC.sustain = C_ORANGE; ACC.release = C_ORANGE; ACC.velsens = C_ORANGE;
ACC.revmix = C_CYAN; ACC.revsize = C_CYAN;
ACC.pshift = C_SILVER; ACC.psmix = C_SILVER;
ACC.level = C_SILVER;
ACC.smod = C_CYAN; ACC.rmod = C_CYAN; ACC.smodsrc = C_CYAN; ACC.rmodsrc = C_CYAN;

// --- tabele podpisow dla diali
var CAP = {
  q1: "Q", cf1: "Częst.", mix1: "Mix", pan1: "Pan",
  q2: "Q", cf2: "Częst.", mix2: "Mix", pan2: "Pan",
  q3: "Q", cf3: "Częst.", mix3: "Mix", pan3: "Pan",
  q4: "Q", cf4: "Częst.", mix4: "Mix", pan4: "Pan",
  nba: "I", nbb: "II", nbc: "III",
  auxdet: "Frequenz", auxmix: "Mix",
  transpose: "Transp.", tune: "Tune", portamento: "Portam.",
  vibrato: "Głęb.", vbrate: "Tempo", vbatk: "Atak", vbrel: "Release",
  bendr: "Zgięcie",
  attack: "Atak", decay: "Decay", sustain: "Sustain", release: "Release", velsens: "Velocity",
  revmix: "Pogłos", revsize: "Rozmiar",
  pshift: "Shift", psmix: "Mix",
  level: "Poziom",
  smod: "S Mod", rmod: "R Mod"
};
for (var _ti2 = 0; _ti2 < 11; _ti2++) {
  var _tk = "tp" + (_ti2 + 1);
  CAP[_tk] = TP_ROMANS[_ti2];
  ACC[_tk] = C_CYAN;
}

function fmt(key, v) {
  v = Number(v);
  if (isNaN(v)) v = 0;
  var k = key.charAt(0);
  if (k === "q" && key.length === 2) return Math.round(v) + "%";
  if (key === "mix1" || key === "mix2" || key === "mix3" || key === "mix4") return Math.round(v) + "%";
  if (key.indexOf("pan") === 0) {
    var r = Math.round(v);
    if (r === 0) return "C";
    return (r < 0 ? "L " + (-r) : "R " + r);
  }
  if (key === "auxmix" || key === "velsens" || key === "revmix" || key === "revsize" ||
      key === "psmix" || key === "level" || key === "sustain" ||
      key === "smod" || key === "rmod") return Math.round(v) + "%";
  if (key === "auxdet") return "+" + v.toFixed(1) + " ct";
  if (key.indexOf("cf") === 0) {
    if (v < 1.0) return Math.round(v * 1000.0) + " Hz";
    return v.toFixed(2) + " kHz";
  }
  if (key === "transpose" || key === "pshift") {
    var s = Math.round(v);
    return (s > 0 ? "+" : "") + s + " st";
  }
  if (key === "tune" || key === "nba" || key === "nbb" || key === "nbc") {
    var c = Math.round(v);
    return (c > 0 ? "+" : "") + c + " ct";
  }
  if (key === "bendr") return "±" + v.toFixed(2) + " st";
  if (key.indexOf("tp") === 0 && key.length <= 4) {
    return (v > 0 ? "+" : "") + v.toFixed(1) + " ct";
  }
  if (key === "vibrato") return Math.round(v) + " ct";
  if (key === "vbrate") return v.toFixed(1) + " Hz";
  if (key === "portamento" || key === "attack" || key === "decay" || key === "release" ||
      key === "vbatk" || key === "vbrel") {
    var ms = 0;
    var f = v / 100.0;
    if (key === "portamento") ms = 2000.0 * f * f;
    else if (key === "attack") ms = 2000.0 * f * f * f;
    else if (key === "decay") ms = 2000.0 * f * f;
    else if (key === "vbatk" || key === "vbrel") ms = 12000.0 * f * f;
    else ms = 5000.0 * Math.pow(f, 2.5);
    if (ms >= 1000.0) return (ms / 1000.0).toFixed(2) + " s";
    if (ms < 10.0) return ms.toFixed(1) + " ms";
    return Math.round(ms) + " ms";
  }
  return String(Math.round(v));
}

// --- rysowanie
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

function dot(x, y, r, c) {
  mgraphics.new_path();
  mgraphics.arc(x, y, r, 0, 2.0 * Math.PI);
  setColor(c);
  mgraphics.fill();
}

function panel(x, y, w, h) {
  fillRound(x, y, w, h, 4, C_MODULE);
  strokeRound(x + 0.5, y + 0.5, w - 1, h - 1, 4, C_MOD_EDGE, 1.0);
}

function caption(x, y, key) {
  text(x, y, CAP[key], C_LABEL, 9.2, F_REG, "center");
}

function value(x, y, key) {
  var c = ACC[key] || C_SILVER;
  text(x, y, fmt(key, P[key]), c, 9.8, F_BOLD, "center");
}

var PANELS_R2 = [
  { x: 8,   w: 144, title: "Strojenie" },
  { x: 156, w: 306, title: "Wibrato" },
  { x: 466, w: 238, title: "Obwiednia" },
  { x: 708, w: 92,  title: "Pogłos" },
  { x: 804, w: 92,  title: "Pitch shifter" },
  { x: 900, w: 56,  title: "Wyjście" },
  { x: 960, w: 56,  title: "Osmose" }
];
var DIAL_R2 = [35, 81, 127,
               266, 316, 366, 416,
               493, 539, 585, 631, 677,
               735, 781,
               831, 877,
               988, 928];
var KEYS_R2 = ["transpose", "tune", "portamento",
               "vibrato", "vbrate", "vbatk", "vbrel",
               "attack", "decay", "sustain", "release", "velsens",
               "revmix", "revsize",
               "pshift", "psmix",
               "bendr", "level"];

function noteName(p) {
  var names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"];
  var n = Math.round(Number(p));
  if (isNaN(n) || n < 0) n = 0;
  return names[n % 12] + (Math.floor(n / 12) - 1);
}

function drawStan() {
  var x0 = STAN_PANEL[0];
  var xr = x0 + STAN_PANEL[2];
  fillRound(STAN_PANEL[0], STAN_PANEL[1], STAN_PANEL[2], STAN_PANEL[3], 4, C_WELL);
  strokeRound(STAN_PANEL[0] + 0.5, STAN_PANEL[1] + 0.5, STAN_PANEL[2] - 1, STAN_PANEL[3] - 1, 4, C_WELL_EDGE, 1.0);
  text(x0 + 8, R2_HEAD, "Stan", C_HEAD, 10.8, F_BOLD);
  var active = P.gate > 0.5;
  dot(xr - 12, R2_HEAD - 3.5, 3.0, active ? C_ORANGE : C_DIM);
  text(xr - 20, R2_HEAD, active ? "on" : "off", active ? C_ORANGE : C_DIM, 9.6, F_REG, "right");

  var y1 = 122.0, y2 = 137.0, y3 = 152.0;
  var xv = x0 + 48;
  text(x0 + 8, y1, "Nuta", C_LABEL, 9.4, F_REG);
  text(xv, y1, noteName(P.pitch) + " (" + Math.round(P.pitch) + ")", C_HEAD, 9.8, F_BOLD);

  var f = 440.0 * Math.pow(2.0, (Number(P.pitch) - 69.0) / 12.0);
  text(x0 + 8, y2, "Częst.", C_LABEL, 9.4, F_REG);
  text(xv, y2, f.toFixed(1) + " Hz", C_ROW, 9.8, F_BOLD);

  text(x0 + 8, y3, "Bramka", C_LABEL, 9.4, F_REG);
  text(xv, y3, active ? "otwarta" : "zamknięta", active ? C_ORANGE : C_DIM, 9.8, F_BOLD);
}

function drawBank() {
  panel(BANK_PANEL[0], BANK_PANEL[1], BANK_PANEL[2], BANK_PANEL[3]);
  text(BANK_PANEL[0] + 8, R2_HEAD, "Bank", C_HEAD, 10.8, F_BOLD);
  text(BANK_PANEL[0] + 8, 148, "Mod wheel CC1", C_LABEL, 9.0, F_REG);
}

function drawTabs() {
  panel(PAGE_PANEL[0], PAGE_PANEL[1], PAGE_PANEL[2], PAGE_PANEL[3]);
  text(PAGE_PANEL[0] + 10, R1_HEAD, "Strona", C_HEAD, 10.8, F_BOLD);
  var hint = "Miks: kanały, efekty";
  if (P.page > 3.5) hint = "S/R: Sustain, Release";
  else if (P.page > 2.5) hint = "Strój: temperament, presety";
  else if (P.page > 1.5) hint = "Gra: tryb gry, legato";
  else if (P.page > 0.5) hint = "Filtry: f, q, Follow";
  text(PAGE_PANEL[0] + PAGE_PANEL[2] / 2.0, 77, hint, C_LABEL, 8.8, F_REG, "center");
}

function paintMiks() {
  // --- wiersz 1: 4 kanaly (3 banki podzialu + Mix/Pan) + Nachbar kanalu 4 + Pomocniczy
  for (var i = 0; i < 4; i++) {
    var px = PANEL_CH[i];
    panel(px, 4, PANEL_CH_W, 84);
    text(px + 10, R1_HEAD, "Kanał " + (i + 1), C_HEAD, 10.8, F_BOLD);
    for (var b = 0; b < 3; b++) {
      text(px + 13, MENU_Y[b] + 14.0, ROMANS[b], C_LABEL, 9.2, F_BOLD, "center");
    }
    var keys = ["mix", "pan"];
    for (var j = 0; j < 2; j++) {
      var k = keys[j] + (i + 1);
      var cx = px + DIAL_CH[j];
      caption(cx, R1_CAP, k);
      value(cx, R1_VAL, k);
    }
  }
  panel(PANEL_NB, 4, W_NB, 84);
  text(PANEL_NB + 10, R1_HEAD, "Nachbar (kanał 4)", C_HEAD, 10.8, F_BOLD);
  var nbk = ["nba", "nbb", "nbc"];
  for (var n = 0; n < 3; n++) {
    caption(DIAL_NB[n], R1_CAP, nbk[n]);
    value(DIAL_NB[n], R1_VAL, nbk[n]);
  }
  panel(PANEL_AUX, 4, W_AUX, 84);
  text(PANEL_AUX + 8, R1_HEAD, "Pomocniczy", C_HEAD, 10.8, F_BOLD);
  caption(DIAL_AUX[0], R1_CAP, "auxdet");
  value(DIAL_AUX[0], R1_VAL, "auxdet");
  caption(DIAL_AUX[1], R1_CAP, "auxmix");
  value(DIAL_AUX[1], R1_VAL, "auxmix");

  // --- wiersz 2: strojenie, wibrato, obwiednia, pogłos, pitch shifter, wyjście, osmose, stan, bank
  for (var g = 0; g < PANELS_R2.length; g++) {
    var pn = PANELS_R2[g];
    panel(pn.x, 90, pn.w, 70);
    text(pn.x + 8, R2_HEAD, pn.title, C_HEAD, 10.8, F_BOLD);
  }
  for (var m = 0; m < KEYS_R2.length; m++) {
    caption(DIAL_R2[m], R2_CAP, KEYS_R2[m]);
    value(DIAL_R2[m], R2_VAL, KEYS_R2[m]);
  }
  text(VIB_MENU_CX, R2_CAP, "Preset", C_LABEL, 9.2, F_REG, "center");

  drawStan();
  drawBank();
}

function paintFiltry() {
  for (var i = 0; i < 4; i++) {
    var fx = FILTER_X[i];
    var n = i + 1;
    var kc = "cf" + n, kq = "q" + n, kf = "fol" + n;
    panel(fx, 4, FILTER_W, 156);
    text(fx + 10, 24, "Kanał " + n + " – filtr", C_HEAD, 10.8, F_BOLD);
    text(fx + FILTER_DX_CF, 62, "Częst.", C_LABEL, 9.2, F_REG, "center");
    text(fx + FILTER_DX_Q, 62, "Q", C_LABEL, 9.2, F_REG, "center");
    text(fx + FILTER_DX_TOG, 62, "Tryb", C_LABEL, 9.2, F_REG, "center");
    value(fx + FILTER_DX_CF, 126, kc);
    value(fx + FILTER_DX_Q, 126, kq);
    var on = P[kf] > 0.5;
    text(fx + FILTER_DX_TOG, 126, on ? "Follow" : "Formant",
         on ? CH_COL[i] : C_LABEL, 9.8, F_BOLD, "center");
    text(fx + FILTER_W / 2.0, 148, "Formant: stała częst. · Follow: podąża za tonem",
         C_DIM, 8.6, F_REG, "center");
  }
}

function paintGra() {
  panel(8, 4, 470, 156);
  text(18, 24, "Tryb gry", C_HEAD, 10.8, F_BOLD);
  var modes = [
    "Polifonia 2 — 2 głosy; trzecia nuta przejmuje najstarszy głos.",
    "Legato — 1 głos; nakładane nuty zmieniają wysokość bez nowego ataku.",
    "Mono — 1 głos; każda nowa nuta ponownie uruchamia obwiednię."
  ];
  for (var m = 0; m < 3; m++) {
    var on = Math.round(P.playmode) === m;
    text(24, 108 + m * 16, modes[m], on ? C_CYAN : C_LABEL, 8.8, on ? F_BOLD : F_REG);
  }
  panel(486, 4, 766, 156);
  text(496, 24, "Głosy i legato", C_HEAD, 10.8, F_BOLD);
  var lines = [
    "Dwa głosy jak w oryginalnym Mixturtrautonium: każdy ma własny zestaw oscylatorów, filtrów, obwiednię i wibrato.",
    "Polifonia 2: dwie nuty brzmią jednocześnie; przy trzeciej nucie nowy dźwięk przejmuje głos, który zaczął się najwcześniej.",
    "Legato: graj kolejne nuty bez puszczania poprzedniej — wysokość zmienia się płynnie (Portamento), bez ponownego ataku.",
    "Mono: każda nowa nuta uruchamia atak obwiedni od nowa, nawet gdy poprzednia jest jeszcze trzymana.",
    "Puszczając nutę w Legato/Mono wracasz do ostatnio trzymanego klawisza. Zmiana trybu gasi aktywne głosy."
  ];
  for (var i = 0; i < lines.length; i++) {
    text(496, 54 + i * 20, lines[i], C_LABEL, 9.2, F_REG);
  }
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
  text(722, 24, "Presety strojów", C_HEAD, 10.8, F_BOLD);
  text(722, 96, "Wybór presetu ustawia Root = C oraz 11 odchyłek.", C_LABEL, 9.2, F_REG);
  text(722, 116, "Dostępne: równomierny, pitagorejski, średniotonowy 1/4,", C_LABEL, 9.2, F_REG);
  text(722, 134, "just intonation, Werckmeister III, Kirnberger III, Maqam Rast.", C_LABEL, 9.2, F_REG);
}

function paintSR() {
  panel(8, 4, 588, 156);
  text(18, 24, "Modulacje S/R (Sustain / Release)", C_HEAD, 10.8, F_BOLD);
  caption(SR_DIAL_CX[0], 116.0, "smod");
  value(SR_DIAL_CX[0], 132.0, "smod");
  caption(SR_DIAL_CX[1], 116.0, "rmod");
  value(SR_DIAL_CX[1], 132.0, "rmod");
  text(SR_SRC_X, 44, "Źródło S Mod (Sustain)", C_LABEL, 9.2, F_REG);
  text(SR_SRC_X, 90, "Źródło R Mod (Release)", C_LABEL, 9.2, F_REG);
  text(SR_SRC_X, 144, "S Mod podnosi Sustain (do 100%), R Mod wydłuża Release (do 8×).",
       C_DIM, 8.4, F_REG);
  panel(604, 4, 648, 156);
  text(614, 24, "Osmose i Touché — źródła modulacji", C_HEAD, 10.8, F_BOLD);
  var lines = [
    "S Mod: źródło podnosi Sustain (0% = bez zmian, 100% = pełne wychylenie podnosi do 100%).",
    "R Mod: źródło wydłuża Release (0% = bez zmian, 100% = pełne wychylenie wydłuża 8×).",
    "Osmose: Press (MPE) i Slide (CC74) działają per nuta; Velocity pochodzi z klawiatury.",
    "Touché: dół CC16, góra CC17, lewo CC18, prawo CC19 (domyślne CC w trybie standalone).",
    "Inne: Mod Wheel CC1 (także wybór Banku), Breath CC2, Foot pedal CC4, Expression CC11.",
    "Przykład: S Mod ← Osmose Press, R Mod ← Touché góra — nacisk podtrzymuje dźwięk."
  ];
  for (var i = 0; i < lines.length; i++) {
    text(614, 48 + i * 19, lines[i], C_LABEL, 8.8, F_REG);
  }
}

function paint() {
  setColor(C_BG);
  mgraphics.rectangle(0, 0, W, H);
  mgraphics.fill();
  if (P.page > 3.5) paintSR();
  else if (P.page > 2.5) paintTemper();
  else if (P.page > 1.5) paintGra();
  else if (P.page > 0.5) paintFiltry();
  else paintMiks();
  drawTabs();
}

// --- handlery parametrow
function setParam(key, v) {
  P[key] = Number(v);
  mgraphics.redraw();
}

function q1(v) { setParam("q1", v); }
function mix1(v) { setParam("mix1", v); }
function pan1(v) { setParam("pan1", v); }
function q2(v) { setParam("q2", v); }
function mix2(v) { setParam("mix2", v); }
function pan2(v) { setParam("pan2", v); }
function q3(v) { setParam("q3", v); }
function mix3(v) { setParam("mix3", v); }
function pan3(v) { setParam("pan3", v); }
function q4(v) { setParam("q4", v); }
function mix4(v) { setParam("mix4", v); }
function pan4(v) { setParam("pan4", v); }
function d1a(v) { setParam("d1a", v); }
function d1b(v) { setParam("d1b", v); }
function d1c(v) { setParam("d1c", v); }
function d2a(v) { setParam("d2a", v); }
function d2b(v) { setParam("d2b", v); }
function d2c(v) { setParam("d2c", v); }
function d3a(v) { setParam("d3a", v); }
function d3b(v) { setParam("d3b", v); }
function d3c(v) { setParam("d3c", v); }
function d4a(v) { setParam("d4a", v); }
function d4b(v) { setParam("d4b", v); }
function d4c(v) { setParam("d4c", v); }
function nba(v) { setParam("nba", v); }
function nbb(v) { setParam("nbb", v); }
function nbc(v) { setParam("nbc", v); }
function auxdet(v) { setParam("auxdet", v); }
function auxmix(v) { setParam("auxmix", v); }
function cf1(v) { setParam("cf1", v); }
function cf2(v) { setParam("cf2", v); }
function cf3(v) { setParam("cf3", v); }
function cf4(v) { setParam("cf4", v); }
function fol1(v) { setParam("fol1", v); }
function fol2(v) { setParam("fol2", v); }
function fol3(v) { setParam("fol3", v); }
function fol4(v) { setParam("fol4", v); }
function page(v) { setParam("page", v); }
function playmode(v) { setParam("playmode", v); }
function tproot(v) { setParam("tproot", v); }
function tpreset(v) { setParam("tpreset", v); }
function smod(v) { setParam("smod", v); }
function rmod(v) { setParam("rmod", v); }
function smodsrc(v) { setParam("smodsrc", v); }
function rmodsrc(v) { setParam("rmodsrc", v); }
function tp1(v) { setParam("tp1", v); }
function tp2(v) { setParam("tp2", v); }
function tp3(v) { setParam("tp3", v); }
function tp4(v) { setParam("tp4", v); }
function tp5(v) { setParam("tp5", v); }
function tp6(v) { setParam("tp6", v); }
function tp7(v) { setParam("tp7", v); }
function tp8(v) { setParam("tp8", v); }
function tp9(v) { setParam("tp9", v); }
function tp10(v) { setParam("tp10", v); }
function tp11(v) { setParam("tp11", v); }
function transpose(v) { setParam("transpose", v); }
function tune(v) { setParam("tune", v); }
function portamento(v) { setParam("portamento", v); }
function vibrato(v) { setParam("vibrato", v); }
function vbrate(v) { setParam("vbrate", v); }
function vbatk(v) { setParam("vbatk", v); }
function vbrel(v) { setParam("vbrel", v); }
function bendr(v) { setParam("bendr", v); }
function attack(v) { setParam("attack", v); }
function decay(v) { setParam("decay", v); }
function sustain(v) { setParam("sustain", v); }
function release(v) { setParam("release", v); }
function velsens(v) { setParam("velsens", v); }
function revmix(v) { setParam("revmix", v); }
function revsize(v) { setParam("revsize", v); }
function pshift(v) { setParam("pshift", v); }
function psmix(v) { setParam("psmix", v); }
function level(v) { setParam("level", v); }
function bank(v) { setParam("bank", v); }
function pitch(v) { P.pitch = Number(v); mgraphics.redraw(); }
function gate(v) { P.gate = Number(v); mgraphics.redraw(); }
