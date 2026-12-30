// Metamorphosis — silnik M4L (Max js, ES5)
// Wejscie: surowe bajty MIDI z [midiin] + komunikaty parametrow z [prepend ...].
// Wyjscie: outlet 0 = surowe bajty MIDI do [midiout]; outlet 1 = komunikat "state <json>" do jsui.
autowatch = 1;
inlets = 1;
outlets = 2;

var BASE_RATES = [0.125, 0.25, 0.5, 1.0, 2.0];     // 1/32, 1/16, 1/8, 1/4, 1/2 (w beatach)
var BASE_RATE_LABELS = ["1/32", "1/16", "1/8", "1/4", "1/2"];
var RATE_MULTIPLIERS = [1.0, 2.0 / 3.0, 1.5];       // Straight, Triplet, Dotted
var RATE_MODE_LABELS = ["Straight", "Triplet", "Dotted"];
var RATE_SUFFIXES = ["", "T", "."];
var BASE_RATE_MAX = BASE_RATES.length - 1;
var RATE_MODE_MAX = RATE_MODE_LABELS.length - 1;
var SHAPE_LABELS = ["Up", "Down", "UpDown", "DownUp", "OutIn", "InOut", "Trill", "Wave", "Rock", "Pedal", "Fifth", "Block"];
var SHAPE_MAX = SHAPE_LABELS.length - 1;

var P = {
  octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2,
  driftbars: 4, driftsteps: 1,
  aon: 1, arate: 2, aratemode: 0, ashape: 0, aphase: 0, agate: 70, aoct: 0,
  bon: 1, brate: 1, bratemode: 0, bshape: 2, bphase: 0, bgate: 55, boct: 0,
  velocity: 96, accent: 12
};

var TICK_MS = 4;
var START_DELAY_MS = 25;   // czas na zlozenie akordu (wszystkie note-on z jednego ticku)
var GRACE_MS = 220;        // tolerancja na krotka przerwe miedzy akordami
var LATE_SKIP_MS = 20;     // pomijanie zaleglych krokow (bez bursts)

var held = {};
var running = false;
var startMs = 0;
var nextA = 0, nextB = 0;
var active = [];
var emptySince = -1;
var tickTask = null;
var bpm = 120, beatsPerBar = 4;
var outCh = 0;
var lastIdxA = -1, lastIdxB = -1;
var lastNoteA = -1, lastNoteB = -1;
var lastDisplayMs = 0;
var lastDisplayKey = "";

// Panel Pattern: historia faktycznie zagranych krokow + deterministyczny podglad.
// Format zdarzenia: [k, beat, pitch, durBeats, velocity, accentFlag, effA, ladderLen]
var HISTORY_BARS = 2;
var traceA = [], traceB = [];
var previewA = [], previewB = [];
var previewDirty = true, previewRunning = -1, previewBar = -1;

var midiStatus = 0;
var midiData = [];

function nowMs() { return (new Date()).getTime(); }
function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }
function clampInt(v, lo, hi) { v = Math.round(Number(v)); if (isNaN(v)) v = lo; return clamp(v, lo, hi); }
function num1(v) { if (v && v.length !== undefined) return Number(v[0]); return Number(v); }

// ------------------------------------------------------------------ Live state
function readSong() {
  try {
    var api = new LiveAPI("live_set");
    var t = num1(api.get("tempo"));
    if (t >= 20 && t <= 999) bpm = t;
    var num = num1(api.get("signature_numerator"));
    var den = num1(api.get("signature_denominator"));
    if (num > 0 && den > 0) beatsPerBar = num * 4.0 / den;
  } catch (e) { /* fallback 120 / 4 */ }
}

// ------------------------------------------------------------------ param setters
function octaves(v) { P.octaves = clampInt(v, 1, 3); changed(); }
function startnotes(v) { P.startnotes = clampInt(v, 1, 12); changed(); }
function targetnotes(v) { P.targetnotes = clampInt(v, 1, 12); changed(); }
function evolvebars(v) { P.evolvebars = clampInt(v, 1, 16); changed(); }
function driftbars(v) { P.driftbars = clampInt(v, 0, 16); changed(); }
function driftsteps(v) { P.driftsteps = clampInt(v, 1, 8); changed(); }
function aon(v) { var n = v ? 1 : 0; if (!n && P.aon) releaseVoice("A"); P.aon = n; changed(); }
function arate(v) { P.arate = clampInt(v, 0, BASE_RATE_MAX); changed(); }
function aratemode(v) { P.aratemode = clampInt(v, 0, RATE_MODE_MAX); changed(); }
function ashape(v) { P.ashape = clampInt(v, 0, SHAPE_MAX); changed(); }
function aphase(v) { P.aphase = clampInt(v, 0, 15); changed(); }
function agate(v) { P.agate = clamp(Number(v), 5, 200); changed(); }
function aoct(v) { P.aoct = clampInt(v, -2, 2); changed(); }
function bon(v) { var n = v ? 1 : 0; if (!n && P.bon) releaseVoice("B"); P.bon = n; changed(); }
function brate(v) { P.brate = clampInt(v, 0, BASE_RATE_MAX); changed(); }
function bratemode(v) { P.bratemode = clampInt(v, 0, RATE_MODE_MAX); changed(); }
function bshape(v) { P.bshape = clampInt(v, 0, SHAPE_MAX); changed(); }
function bphase(v) { P.bphase = clampInt(v, 0, 15); changed(); }
function bgate(v) { P.bgate = clamp(Number(v), 5, 200); changed(); }
function boct(v) { P.boct = clampInt(v, -2, 2); changed(); }
function velocity(v) { P.velocity = clampInt(v, 1, 127); changed(); }
function accent(v) { P.accent = clampInt(v, 0, 40); changed(); }

function changed() {
  previewDirty = true;
  sendDisplay(true);
}

// ------------------------------------------------------------------ MIDI input parsing
function msg_int(v) { processByte(v); }
function list() {
  var a = arrayfromargs(arguments);
  for (var i = 0; i < a.length; i++) processByte(a[i]);
}

function processByte(v) {
  v = v & 0xFF;
  if (v >= 0xF8) return;                        // realtime
  if (v & 0x80) {
    if (v >= 0xF0) { midiStatus = 0; midiData = []; return; } // system: ignore
    midiStatus = v; midiData = [];
    return;
  }
  if (!midiStatus) return;
  var type = midiStatus & 0xF0;
  if (type === 0xF0) return;
  var need = (type === 0xC0 || type === 0xD0) ? 1 : 2;
  midiData.push(v & 0x7F);
  if (midiData.length < need) return;
  var d0 = midiData[0], d1 = midiData[1];
  midiData = [];
  var ch = midiStatus & 0x0F;
  if (type === 0x90) {
    if (d1 > 0) noteOn(d0, d1, ch); else noteOff(d0);
  } else if (type === 0x80) {
    noteOff(d0);
  } else if (type === 0xB0) {
    if (d0 === 120 || d0 === 123) panic();      // All Sound Off / All Notes Off
  }
  // running status remains for subsequent data bytes
}

function heldCount() {
  var n = 0;
  for (var k in held) { if (held.hasOwnProperty(k)) n++; }
  return n;
}

function chordPitches() {
  var a = [];
  for (var k in held) { if (held.hasOwnProperty(k)) a.push(parseInt(k, 10)); }
  a.sort(function (x, y) { return x - y; });
  return a;
}

function noteOn(pitch, vel, ch) {
  if (!running) {
    held[pitch] = true;
    outCh = ch & 0x0F;
    startProcess(nowMs());
    sendDisplay(true);
    return;
  }
  held[pitch] = true;
  emptySince = -1;
  previewDirty = true;
  sendDisplay(true);
}

function noteOff(pitch) {
  if (held[pitch]) {
    delete held[pitch];
    if (heldCount() === 0) { emptySince = nowMs(); }
    previewDirty = true;
    sendDisplay(true);
  }
}

// ------------------------------------------------------------------ process control
function startProcess(now) {
  readSong();
  running = true;
  startMs = now + START_DELAY_MS;
  nextA = 0;
  nextB = 0;
  emptySince = -1;
  lastIdxA = -1; lastIdxB = -1; lastNoteA = -1; lastNoteB = -1;
  lastDisplayKey = "";
  resetTrace();
  ensureTask();
  sendDisplay(true);
}

function stopFromIdle() {
  releaseAll();
  running = false;
  emptySince = -1;
  lastIdxA = -1; lastIdxB = -1; lastNoteA = -1; lastNoteB = -1;
  resetTrace();
  sendDisplay(true);
}

function panic() {
  releaseAll();
  running = false;
  held = {};
  emptySince = -1;
  nextA = 0; nextB = 0;
  lastIdxA = -1; lastIdxB = -1; lastNoteA = -1; lastNoteB = -1;
  midiStatus = 0; midiData = [];
  resetTrace();
  sendDisplay(true);
}
function reset() { panic(); }

// ------------------------------------------------------------------ helpers
// Efektywna dlugosc kroku = wartosc bazowa * mnoznik trybu (prosty / triola / kropka).
function rateBeats(rateIdx, modeIdx) {
  return BASE_RATES[clampInt(rateIdx, 0, BASE_RATE_MAX)] *
    RATE_MULTIPLIERS[clampInt(modeIdx, 0, RATE_MODE_MAX)];
}

function rateLabel(rateIdx, modeIdx) {
  var r = clampInt(rateIdx, 0, BASE_RATE_MAX);
  var m = clampInt(modeIdx, 0, RATE_MODE_MAX);
  return BASE_RATE_LABELS[r] + RATE_SUFFIXES[m];
}

function stepMs(rateIdx, modeIdx) {
  return rateBeats(rateIdx, modeIdx) * 60000.0 / bpm;
}

function buildLadder(pitches, octaves) {
  var out = [];
  if (!pitches || !pitches.length) return out;
  octaves = clampInt(octaves, 1, 3);
  for (var o = 0; o < octaves; o++) {
    for (var i = 0; i < pitches.length; i++) {
      var p = pitches[i] + 12 * o;
      if (p >= 0 && p <= 127) out.push(p);
    }
  }
  out.sort(function (a, b) { return a - b; });
  var dedup = [];
  for (var j = 0; j < out.length; j++) {
    if (j === 0 || out[j] !== out[j - 1]) dedup.push(out[j]);
  }
  return dedup;
}

// Liczba aktywnych stopni drabiny w takcie `bar` (proces addytywny/subtrakcyjny).
function activeCountAtBar(bar) {
  var s = clampInt(P.startnotes, 1, 12);
  var t = clampInt(P.targetnotes, 1, 12);
  var e = Math.max(1, clampInt(P.evolvebars, 1, 16));
  if (s === t) return s;
  var b = Math.max(0, bar);
  if (s < t) return Math.min(t, s + Math.floor(b / e));
  return Math.max(t, s - Math.floor(b / e));
}

// Dryf fazy (w krokach patternu) narastajacy co `driftbars` taktow.
function driftAtBar(bar) {
  var db = clampInt(P.driftbars, 0, 16);
  if (db <= 0) return 0;
  return Math.floor(Math.max(0, bar) / db) * clampInt(P.driftsteps, 1, 8);
}

function modInt(v, m) {
  v = Math.round(Number(v) || 0);
  return ((v % m) + m) % m;
}

// Wielodzwiekowy Block: dolna para 0+1 ↔ gorny blok (do 3 nut).
function blockIndices(stepIndex, A) {
  A = Math.max(1, Math.round(Number(A) || 1));
  if (A <= 1) return [0];
  if (A === 2) return [modInt(stepIndex, 2)];
  if (modInt(stepIndex, 2) === 0) return [0, 1];
  var u = Math.max(2, A - 3);
  var out = [];
  for (var j = u; j < A; j++) out.push(j);
  return out;
}

// Indeks w aktywnej czesci drabiny (0..A-1) dla kroku `stepIndex` i konturu `shape`.
// Dla Block zwraca pierwszy indeks; pelna liste stopni zwraca contourIndices().
function contourIndex(shape, stepIndex, A) {
  A = Math.max(1, Math.round(Number(A) || 1));
  shape = clampInt(shape, 0, SHAPE_MAX);
  if (shape === 11) return blockIndices(stepIndex, A)[0];
  if (A <= 1) return 0;
  var r = modInt(stepIndex, A);
  switch (shape) {
    case 0: return r;                                             // Up
    case 1: return A - 1 - r;                                     // Down
    case 2: {                                                     // UpDown
      var p = 2 * A - 2; var q = modInt(stepIndex, p);
      return q < A ? q : p - q;
    }
    case 3: {                                                     // DownUp
      var p2 = 2 * A - 2; var q2 = modInt(stepIndex, p2);
      return q2 < A ? (A - 1 - q2) : (q2 - A + 1);
    }
    case 4:                                                       // OutIn (low, high, ...)
      if (r % 2 === 0) return Math.floor(r / 2);
      return A - 1 - Math.floor(r / 2);
    case 5: {                                                     // InOut (center out)
      var c = Math.floor((A - 1) / 2);
      if (r === 0) return c;
      if (r % 2 === 1) return c + Math.ceil(r / 2);
      return c - r / 2;
    }
    case 6:                                                       // Trill (srodek)
      return Math.floor((A - 1) / 2) + modInt(stepIndex, 2);
    case 7: {                                                     // Wave (c-1, c, c+1, c)
      if (A <= 2) return modInt(stepIndex, 2);
      var cw = Math.max(1, Math.min(A - 2, Math.floor(A / 2)));
      var qw = modInt(stepIndex, 4);
      if (qw === 0) return cw - 1;
      if (qw === 1) return cw;
      if (qw === 2) return cw + 1;
      return cw;
    }
    case 8: {                                                     // Rock (0, c, c+1, c)
      if (A <= 2) return modInt(stepIndex, 2);
      var cr = Math.floor((A - 1) / 2);
      var qr = modInt(stepIndex, 4);
      if (qr === 0) return 0;
      if (qr === 1) return cr;
      if (qr === 2) return cr + 1;
      return cr;
    }
    case 9: return 0;                                             // Pedal
    case 10: return modInt(stepIndex, 2) === 0 ? 0 : Math.min(2, A - 1); // Fifth
  }
  return r;
}

// Pelna lista indeksow konturu na krok (1 nuta dla wiekszosci kształtow, 1–3 dla Block).
function contourIndices(shape, stepIndex, A) {
  A = Math.max(1, Math.round(Number(A) || 1));
  shape = clampInt(shape, 0, SHAPE_MAX);
  if (shape === 11) return blockIndices(stepIndex, A);
  return [contourIndex(shape, stepIndex, A)];
}

// Okres sekwencji indeksow konturu (dlugosc cyklu w krokach) — zgodny z docs/model.js.
function contourPeriod(shape, A) {
  A = Math.max(1, Math.round(Number(A) || 1));
  shape = clampInt(shape, 0, SHAPE_MAX);
  if (A <= 1) return 1;
  if (shape === 2 || shape === 3) return 2 * A - 2;
  if (shape === 6 || shape === 10 || shape === 11) return 2;
  if (shape === 7 || shape === 8) return A <= 2 ? 2 : 4;
  if (shape === 9) return 1;
  return A;
}

function gcdInt(a, b) {
  a = Math.abs(Math.round(a));
  b = Math.abs(Math.round(b));
  while (b) { var t = b; b = a % b; a = t; }
  return a || 1;
}

function lcmInt(a, b) {
  a = Math.abs(Math.round(a));
  b = Math.abs(Math.round(b));
  if (!a || !b) return 0;
  return (a / gcdInt(a, b)) * b;
}

// Okres powtarzania calej sekwencji po dojsciu do Target (bez symulowania taktow).
// Zwraca { pre, len } (takt dojscia + dlugosc cyklu w taktach) lub null.
function sequenceCycle() {
  var K = buildLadder(chordPitches(), P.octaves).length;
  var aOn = !!P.aon, bOn = !!P.bon;
  if (!K || (!aOn && !bOn)) return null;

  var s = clampInt(P.startnotes, 1, 12);
  var t = clampInt(P.targetnotes, 1, 12);
  var e = Math.max(1, clampInt(P.evolvebars, 1, 16));
  var targetEff = Math.min(K, t);
  var pre = 0;
  if (Math.min(K, s) !== targetEff) {
    pre = (s < t) ? Math.max(0, (targetEff - s) * e) : Math.max(0, (s - targetEff) * e);
  }

  // SCALE = 48 * 1024: dokladne calkowite jednostki dla wszystkich baz, trybow
  // (triola = 2/3, kropka = 3/2) i typowych metrum w krokach 1/1024 beatu.
  var SCALE = 49152;
  var D = Math.round((beatsPerBar > 0 ? beatsPerBar : 4) * SCALE);
  var L = 1;

  if (aOn) {
    var rA = Math.round(rateBeats(P.arate, P.aratemode) * SCALE);
    var pA = contourPeriod(clampInt(P.ashape, 0, SHAPE_MAX), targetEff);
    L = lcmInt(L, (rA * pA) / gcdInt(rA * pA, D));
  }
  if (bOn) {
    var rB = Math.round(rateBeats(P.brate, P.bratemode) * SCALE);
    var pB = contourPeriod(clampInt(P.bshape, 0, SHAPE_MAX), targetEff);
    var db = clampInt(P.driftbars, 0, 16);
    var ds = clampInt(P.driftsteps, 1, 8);
    var LB;
    if (db === 0 || (ds % pB) === 0) {
      LB = (rB * pB) / gcdInt(rB * pB, D);
    } else {
      // Dryf kompensuje przesuniecie kroku: nB + (L/db)*ds = 0 (mod pB)
      var a1 = rB / gcdInt(rB, db * D);
      var c = db * D + ds * rB;
      var a2 = (pB * rB) / gcdInt(pB * rB, c);
      LB = db * lcmInt(a1, a2);
    }
    L = lcmInt(L, LB);
  }
  return { pre: pre, len: L };
}

// ------------------------------------------------------------------ ewaluacja kroku (wspolna dla schedulera i podgladu)
// Zwraca te same pola co docs/model.js evaluateStep; null gdy drabina jest pusta.
function stepInfo(voice, k) {
  var isA = (voice === "A");
  var rate = isA ? P.arate : P.brate;
  var mode = isA ? P.aratemode : P.bratemode;
  var shape = isA ? P.ashape : P.bshape;
  var gate = isA ? P.agate : P.bgate;
  var oct = isA ? P.aoct : P.boct;

  var stepBeats = rateBeats(rate, mode);
  var beats = k * stepBeats;
  var bar = Math.floor(beats / beatsPerBar + 1e-9);

  var ladder = buildLadder(chordPitches(), P.octaves);
  if (!ladder.length) return null;
  var ladderLen = ladder.length;
  var nominalA = activeCountAtBar(bar);
  var A = Math.min(ladderLen, nominalA);
  if (A < 1) A = 1;

  var phase = isA ? P.aphase : (P.bphase + driftAtBar(bar));
  var idxs = contourIndices(shape, k + phase, A);
  var accentMax = clampInt(P.accent, 0, 40);
  var notes = [];
  var anyPlayable = false;
  for (var ni = 0; ni < idxs.length; ni++) {
    var idx = idxs[ni];
    var pitch = ladder[idx] + 12 * oct;
    var accentApplied = idx === 0 ? accentMax : 0;
    var vel = clampInt(P.velocity + accentApplied, 1, 127);
    var notePlayable = pitch >= 0 && pitch <= 127;
    if (notePlayable) anyPlayable = true;
    notes.push({
      idx: idx, pitch: pitch, playable: notePlayable,
      velocity: vel, accentApplied: accentApplied
    });
  }
  var primary = notes[0];
  var dur = stepMs(rate, mode) * clamp(Number(gate), 5, 200) / 100.0;
  if (dur < 8) dur = 8;
  var msPerBeat = 60000.0 / bpm;

  return {
    voice: voice, isA: isA, k: k, rateIdx: clampInt(rate, 0, BASE_RATE_MAX),
    rateMode: clampInt(mode, 0, RATE_MODE_MAX), rateModeLabel: RATE_MODE_LABELS[clampInt(mode, 0, RATE_MODE_MAX)],
    rateLabel: rateLabel(rate, mode),
    stepBeats: stepBeats, beats: beats, bar: bar,
    ladderLen: ladderLen, nominalA: nominalA, A: A,
    phase: phase, idx: primary.idx, pitch: primary.pitch, playable: anyPlayable,
    velocity: primary.velocity, accentApplied: primary.accentApplied,
    notes: notes,
    durationMs: dur, durationBeats: dur / msPerBeat
  };
}

function round4(v) { return Math.round(v * 10000) / 10000; }

function compactEvent(info, note) {
  note = note || info.notes[0];
  return [
    info.k, round4(info.beats), note.pitch, round4(info.durationBeats),
    note.velocity, note.idx === 0 ? 1 : 0, info.A, info.ladderLen
  ];
}

function compactEvents(info) {
  var out = [];
  for (var i = 0; i < info.notes.length; i++) {
    if (info.notes[i].playable) out.push(compactEvent(info, info.notes[i]));
  }
  return out;
}

function resetTrace() {
  traceA = [];
  traceB = [];
  previewA = [];
  previewB = [];
  previewDirty = true;
  previewRunning = -1;
  previewBar = -1;
}

function trimTrace(list, windowStartBeat) {
  var i = 0;
  while (i < list.length && (list[i][1] + list[i][3]) < windowStartBeat - 0.001) i++;
  if (i > 0) list.splice(0, i);
  while (list.length > 192) list.shift();
}

function buildPreviewVoice(voice, k0, horizon, out) {
  var isA = (voice === "A");
  if (isA ? !P.aon : !P.bon) return;
  var rate = isA ? P.arate : P.brate;
  var mode = isA ? P.aratemode : P.bratemode;
  var stepBeats = rateBeats(rate, mode);
  if (!(stepBeats > 0)) return;
  var k = Math.max(0, Math.round(Number(k0) || 0));
  var guard = 0;
  while (k * stepBeats < horizon - 1e-9 && guard++ < 1024) {
    var info = stepInfo(voice, k);
    if (info && info.playable) {
      var evs = compactEvents(info);
      for (var e = 0; e < evs.length; e++) out.push(evs[e]);
    }
    k++;
  }
}

function rebuildPreview(barNow) {
  previewA = [];
  previewB = [];
  var horizon = running ? (barNow + 2) * beatsPerBar : (HISTORY_BARS * beatsPerBar);
  buildPreviewVoice("A", running ? nextA : 0, horizon, previewA);
  buildPreviewVoice("B", running ? nextB : 0, horizon, previewB);
  previewDirty = false;
  previewRunning = running ? 1 : 0;
  previewBar = barNow;
}

// ------------------------------------------------------------------ scheduler
function ensureTask() {
  if (tickTask) return;
  tickTask = new Task(tick, this);
  tickTask.interval = TICK_MS;
  tickTask.repeat();
}

function tick() {
  var now = nowMs();
  if (running) {
    if (heldCount() > 0) emptySince = -1;
    else if (emptySince >= 0 && (now - emptySince) > GRACE_MS) { stopFromIdle(); return; }

    if (now >= startMs) {
      var sA = stepMs(P.arate, P.aratemode);
      var sB = stepMs(P.brate, P.bratemode);
      // pomin zalegle kroki (np. po zmianie rate lub wlaczeniu glosu w trakcie)
      if (P.aon) { while (startMs + nextA * sA < now - LATE_SKIP_MS) { nextA++; previewDirty = true; } }
      if (P.bon) { while (startMs + nextB * sB < now - LATE_SKIP_MS) { nextB++; previewDirty = true; } }

      var guard = 0;
      while (running && guard++ < 64) {
        var dueA = P.aon ? startMs + nextA * sA : Infinity;
        var dueB = P.bon ? startMs + nextB * sB : Infinity;
        var due = Math.min(dueA, dueB);
        if (due > now + 0.5) break;
        if (dueA <= dueB) {
          nextA++;
          previewDirty = true;
          fireStep("A", nextA - 1, now);
        } else {
          nextB++;
          previewDirty = true;
          fireStep("B", nextB - 1, now);
        }
      }
    }
  }
  // note-off dla wybrzmialych nut
  if (active.length) {
    var keep = [];
    for (var i = 0; i < active.length; i++) {
      var a = active[i];
      if (a.offAt <= now) { sendRaw([0x80 | (a.ch & 0x0F), a.pitch & 0x7F, 0]); }
      else keep.push(a);
    }
    active = keep;
  }
  // odswiezanie displayu (bar / aktywna liczba nut / playhead)
  var dispEvery = running ? 40 : 120;
  if (now - lastDisplayMs > dispEvery) sendDisplay(false);
}

function fireStep(voice, k, now) {
  var info = stepInfo(voice, k);
  if (!info || !info.playable) return;
  var evs = compactEvents(info);
  if (!evs.length) return;
  var primary = null;
  for (var i = 0; i < info.notes.length; i++) {
    if (info.notes[i].playable) { primary = info.notes[i]; break; }
  }
  if (info.isA) { lastIdxA = primary.idx; lastNoteA = primary.pitch; }
  else { lastIdxB = primary.idx; lastNoteB = primary.pitch; }
  var trace = info.isA ? traceA : traceB;
  for (var t = 0; t < evs.length; t++) trace.push(evs[t]);
  previewDirty = true;
  for (var n = 0; n < info.notes.length; n++) {
    var note = info.notes[n];
    if (note.playable) hammer(voice, note.pitch, note.velocity, now, now + info.durationMs);
  }
  sendDisplay(true);
}

function hammer(voice, pitch, vel, onMs, offMs) {
  // jesli ta sama wysokosc juz brzmi (na tym samym kanale), najpierw note-off
  for (var i = active.length - 1; i >= 0; i--) {
    if (active[i].pitch === pitch && active[i].ch === outCh) {
      sendRaw([0x80 | (active[i].ch & 0x0F), pitch & 0x7F, 0]);
      active.splice(i, 1);
    }
  }
  sendRaw([0x90 | (outCh & 0x0F), pitch & 0x7F, vel & 0x7F]);
  active.push({ voice: voice, pitch: pitch, ch: outCh, offAt: offMs });
}

function releaseVoice(voice) {
  var keep = [];
  for (var i = 0; i < active.length; i++) {
    var a = active[i];
    if (a.voice === voice) sendRaw([0x80 | (a.ch & 0x0F), a.pitch & 0x7F, 0]);
    else keep.push(a);
  }
  active = keep;
}

function releaseAll() {
  for (var i = 0; i < active.length; i++) {
    var a = active[i];
    sendRaw([0x80 | (a.ch & 0x0F), a.pitch & 0x7F, 0]);
  }
  active = [];
}

function sendRaw(bytes) {
  if (!bytes || bytes.length < 2) return;
  if (bytes.length === 3) outlet(0, bytes[0], bytes[1], bytes[2]);
  else outlet(0, bytes[0], bytes[1]);
}

// ------------------------------------------------------------------ display state
function sendDisplay(force) {
  var now = nowMs();
  var beat = running ? Math.max(0, (now - startMs) * bpm / 60000.0) : 0;
  var bar = running ? Math.floor(beat / beatsPerBar + 1e-9) : 0;
  var ladder = buildLadder(chordPitches(), P.octaves);
  var k = ladder.length;
  var nomA = activeCountAtBar(bar);
  var effA = k ? Math.min(k, nomA) : nomA;
  var drift = driftAtBar(bar);

  // historia: tylko zdarzenia, ktorych koniec wpada w okno [beat - bpb, ...]
  if (running) {
    var winStart = beat - beatsPerBar;
    trimTrace(traceA, winStart);
    trimTrace(traceB, winStart);
  }
  if (previewDirty || previewRunning !== (running ? 1 : 0) || previewBar !== bar) {
    rebuildPreview(bar);
  }

  var state = {
    running: running ? 1 : 0,
    bar: bar,
    beat: Math.round(beat * 100) / 100,
    effA: effA, k: k, nomA: nomA,
    start: P.startnotes, target: P.targetnotes,
    drift: drift, driftSteps: P.driftsteps, driftBars: P.driftbars,
    evolveBars: P.evolvebars,
    octaves: P.octaves, agate: P.agate, bgate: P.bgate,
    aoct: P.aoct, boct: P.boct, velocity: P.velocity, accent: P.accent,
    aOn: P.aon, bOn: P.bon,
    aRate: rateLabel(P.arate, P.aratemode), bRate: rateLabel(P.brate, P.bratemode),
    aRateMode: RATE_MODE_LABELS[clampInt(P.aratemode, 0, RATE_MODE_MAX)],
    bRateMode: RATE_MODE_LABELS[clampInt(P.bratemode, 0, RATE_MODE_MAX)],
    aShape: SHAPE_LABELS[clampInt(P.ashape, 0, SHAPE_MAX)], bShape: SHAPE_LABELS[clampInt(P.bshape, 0, SHAPE_MAX)],
    aPhase: P.aphase, bPhase: P.bphase + drift, bPhaseStatic: P.bphase,
    aLast: lastIdxA, bLast: lastIdxB,
    aNote: lastNoteA, bNote: lastNoteB,
    bpm: Math.round(bpm * 10) / 10,
    beatsPerBar: beatsPerBar,
    lad: ladder,
    cyc: sequenceCycle(),
    tr: { a: traceA, b: traceB },
    pv: { a: previewA, b: previewB }
  };
  var key = JSON.stringify(state);
  if (!force && key === lastDisplayKey && (now - lastDisplayMs) < 250) return;
  lastDisplayKey = key;
  lastDisplayMs = now;
  outlet(1, "state", key);
}

// ------------------------------------------------------------------ lifecycle
function loadbang() {
  ensureTask();
  readSong();
  sendDisplay(true);
}

// live.thisdevice → bang
function bang() {
  readSong();
  previewDirty = true;
  sendDisplay(true);
}
