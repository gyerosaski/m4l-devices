// Metamorphosis — silnik M4L (Max js, ES5)
// Wejscie: surowe bajty MIDI z [midiin] + komunikaty parametrow z [prepend ...].
// Wyjscie: outlet 0 = surowe bajty MIDI do [midiout]; outlet 1 = komunikat "state <json>" do jsui.
autowatch = 1;
inlets = 1;
outlets = 2;

var RATES = [0.125, 0.25, 0.5, 1.0, 2.0];          // 1/32, 1/16, 1/8, 1/4, 1/2 (w beatach)
var RATE_LABELS = ["1/32", "1/16", "1/8", "1/4", "1/2"];
var SHAPE_LABELS = ["Up", "Down", "UpDown", "DownUp", "OutIn", "InOut"];

var P = {
  octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2,
  driftbars: 4, driftsteps: 1,
  aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 70, aoct: 0,
  bon: 1, brate: 1, bshape: 2, bphase: 0, bgate: 55, boct: 0,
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
function arate(v) { P.arate = clampInt(v, 0, 4); changed(); }
function ashape(v) { P.ashape = clampInt(v, 0, 5); changed(); }
function aphase(v) { P.aphase = clampInt(v, 0, 15); changed(); }
function agate(v) { P.agate = clamp(Number(v), 5, 200); changed(); }
function aoct(v) { P.aoct = clampInt(v, -2, 2); changed(); }
function bon(v) { var n = v ? 1 : 0; if (!n && P.bon) releaseVoice("B"); P.bon = n; changed(); }
function brate(v) { P.brate = clampInt(v, 0, 4); changed(); }
function bshape(v) { P.bshape = clampInt(v, 0, 5); changed(); }
function bphase(v) { P.bphase = clampInt(v, 0, 15); changed(); }
function bgate(v) { P.bgate = clamp(Number(v), 5, 200); changed(); }
function boct(v) { P.boct = clampInt(v, -2, 2); changed(); }
function velocity(v) { P.velocity = clampInt(v, 1, 127); changed(); }
function accent(v) { P.accent = clampInt(v, 0, 40); changed(); }

function changed() {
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
  sendDisplay(true);
}

function noteOff(pitch) {
  if (held[pitch]) {
    delete held[pitch];
    if (heldCount() === 0) { emptySince = nowMs(); }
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
  ensureTask();
  sendDisplay(true);
}

function stopFromIdle() {
  releaseAll();
  running = false;
  emptySince = -1;
  lastIdxA = -1; lastIdxB = -1; lastNoteA = -1; lastNoteB = -1;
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
  sendDisplay(true);
}
function reset() { panic(); }

// ------------------------------------------------------------------ helpers
function stepMs(rateIdx) {
  return RATES[clampInt(rateIdx, 0, 4)] * 60000.0 / bpm;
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

// Indeks w aktywnej czesci drabiny (0..A-1) dla kroku `stepIndex` i konturu `shape`.
function contourIndex(shape, stepIndex, A) {
  if (A <= 1) return 0;
  var r = ((stepIndex % A) + A) % A;
  switch (shape) {
    case 0: return r;                                             // Up
    case 1: return A - 1 - r;                                     // Down
    case 2: {                                                     // UpDown
      var p = 2 * A - 2; var q = ((stepIndex % p) + p) % p;
      return q < A ? q : p - q;
    }
    case 3: {                                                     // DownUp
      var p2 = 2 * A - 2; var q2 = ((stepIndex % p2) + p2) % p2;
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
  }
  return r;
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
      var sA = stepMs(P.arate);
      var sB = stepMs(P.brate);
      // pomin zalegle kroki (np. po zmianie rate lub wlaczeniu glosu w trakcie)
      if (P.aon) { while (startMs + nextA * sA < now - LATE_SKIP_MS) nextA++; }
      if (P.bon) { while (startMs + nextB * sB < now - LATE_SKIP_MS) nextB++; }

      var guard = 0;
      while (running && guard++ < 64) {
        var dueA = P.aon ? startMs + nextA * sA : Infinity;
        var dueB = P.bon ? startMs + nextB * sB : Infinity;
        var due = Math.min(dueA, dueB);
        if (due > now + 0.5) break;
        if (dueA <= dueB) { fireStep("A", nextA, now); nextA++; }
        else { fireStep("B", nextB, now); nextB++; }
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
  // odswiezanie displayu (bar / aktywna liczba nut)
  if (now - lastDisplayMs > 120) sendDisplay(false);
}

function fireStep(voice, k, now) {
  var isA = (voice === "A");
  var rate = isA ? P.arate : P.brate;
  var shape = isA ? P.ashape : P.bshape;
  var gate = isA ? P.agate : P.bgate;
  var oct = isA ? P.aoct : P.boct;

  var stepBeats = RATES[clampInt(rate, 0, 4)];
  var beats = k * stepBeats;                              // pozycja kroku od poczatku procesu
  var bar = Math.floor(beats / beatsPerBar + 1e-9);

  var ladder = buildLadder(chordPitches(), P.octaves);
  if (!ladder.length) return;
  var A = Math.min(ladder.length, activeCountAtBar(bar));
  if (A < 1) A = 1;

  var phase = isA ? P.aphase : (P.bphase + driftAtBar(bar));
  var idx = contourIndex(shape, k + phase, A);
  var pitch = ladder[idx] + 12 * oct;
  if (pitch < 0 || pitch > 127) return;

  var vel = clampInt(P.velocity + (idx === 0 ? P.accent : 0), 1, 127);
  var dur = stepMs(rate) * clamp(Number(gate), 5, 200) / 100.0;
  if (dur < 8) dur = 8;

  if (isA) { lastIdxA = idx; lastNoteA = pitch; } else { lastIdxB = idx; lastNoteB = pitch; }
  hammer(voice, pitch, vel, now, now + dur);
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
  var bar = running ? Math.floor(beat / beatsPerBar) : 0;
  var ladder = buildLadder(chordPitches(), P.octaves);
  var k = ladder.length;
  var nomA = activeCountAtBar(bar);
  var effA = k ? Math.min(k, nomA) : nomA;
  var drift = driftAtBar(bar);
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
    aRate: RATE_LABELS[clampInt(P.arate, 0, 4)], bRate: RATE_LABELS[clampInt(P.brate, 0, 4)],
    aShape: SHAPE_LABELS[clampInt(P.ashape, 0, 5)], bShape: SHAPE_LABELS[clampInt(P.bshape, 0, 5)],
    aPhase: P.aphase, bPhase: P.bphase + drift, bPhaseStatic: P.bphase,
    aLast: lastIdxA, bLast: lastIdxB,
    aNote: lastNoteA, bNote: lastNoteB,
    bpm: Math.round(bpm * 10) / 10,
    beatsPerBar: beatsPerBar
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
  sendDisplay(true);
}
