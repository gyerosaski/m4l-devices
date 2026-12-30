/* Metamorphosis — interaktywna dokumentacja: UI, symulator, wizualizacje, dźwięk demo. */
(function () {
  'use strict';

  var M = window.MetamorphosisModel;
  if (!M) {
    if (window.console) console.error('Metamorphosis: brak model.js');
    return;
  }

  var DEFAULTS = M.cloneDefaults();
  var FONT = '"Segoe UI", system-ui, sans-serif';
  var COLORS = {
    orange: '#ffad56', cyan: '#03c3d5', silver: '#d8d8d8',
    text: '#eef2f6', muted: '#8b98a9', dim: '#6f7c8d', green: '#8bd98c', yellow: '#f2c66d', red: '#ff7b72'
  };
  var CHORDS = {
    fmaj: [53, 57, 60, 65, 69, 72],   // F A C F A C (2 oktawy)
    cmaj7: [48, 52, 55, 59, 64, 67],  // C E G B E G
    am7: [57, 60, 64, 67, 69, 72],    // A C E G A C
    cm9: [48, 51, 55, 58, 62, 67]     // C Eb G Bb D G
  };
  var KEY_LO = 48, KEY_HI = 72;

  var SCENARIOS = {
    additive: {
      chord: CHORDS.fmaj,
      params: {
        octaves: 2, startnotes: 2, targetnotes: 6, evolvebars: 2, driftbars: 2, driftsteps: 1,
        aon: 1, arate: 2, ashape: 0, aphase: 0, agate: 70, aoct: 0,
        bon: 1, brate: 2, bshape: 2, bphase: 0, bgate: 55, boct: 0,
        velocity: 96, accent: 12
      }
    },
    canon: {
      chord: CHORDS.fmaj,
      params: {
        octaves: 1, startnotes: 4, targetnotes: 4, evolvebars: 1, driftbars: 1, driftsteps: 1,
        aon: 1, arate: 1, ashape: 0, aphase: 0, agate: 70, aoct: 0,
        bon: 1, brate: 1, bshape: 0, bphase: 0, bgate: 55, boct: 0,
        velocity: 96, accent: 12
      }
    },
    subtract: {
      chord: CHORDS.fmaj,
      params: {
        octaves: 2, startnotes: 6, targetnotes: 2, evolvebars: 1, driftbars: 4, driftsteps: 1,
        aon: 1, arate: 2, ashape: 1, aphase: 0, agate: 70, aoct: 0,
        bon: 1, brate: 1, bshape: 4, bphase: 0, bgate: 55, boct: 0,
        velocity: 96, accent: 12
      }
    }
  };

  var GROUP_DEFS = [
    { key: 'process', cls: 'module-process', title: 'Process', sub: 'Start → Target' },
    { key: 'voiceA', cls: 'module-a', title: 'Voice A', sub: 'głos kotwicy' },
    { key: 'voiceB', cls: 'module-b', title: 'Voice B', sub: 'głos fazowy' },
    { key: 'output', cls: 'module-output', title: 'Output', sub: 'Velocity · Accent' }
  ];

  var paramByKey = {};
  M.PARAMS.forEach(function (p) { paramByKey[p.key] = p; });

  // ------------------------------------------------------------------ helpers
  function $(id) { return document.getElementById(id); }
  function $$(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }
  function escAttr(s) {
    return String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  }
  function pad3(n) { return (n < 100 ? (n < 10 ? '00' : '0') : '') + n; }
  function fmt(v, digits) {
    if (digits === undefined) digits = 2;
    var n = Number(v);
    if (!isFinite(n)) n = 0;
    return n.toFixed(digits).replace('.', ',');
  }
  function fmtSigned(v) { var n = Math.round(Number(v) || 0); return (n > 0 ? '+' : '') + n; }
  function plural(n, one, few, many) {
    n = Math.abs(Number(n) || 0);
    if (n === 1) return one;
    var m10 = n % 10, m100 = n % 100;
    if (m10 >= 2 && m10 <= 4 && !(m100 >= 12 && m100 <= 14)) return few;
    return many;
  }
  function gcd(a, b) { a = Math.abs(a); b = Math.abs(b); while (b) { var t = b; b = a % b; a = t; } return a; }
  function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }
  function shapeMax() { return M.SHAPE_MAX; }
  function idxListText(idxs) { return idxs.join('+'); }
  function idxListHasZero(idxs) { return idxs.indexOf(0) >= 0; }
  function prefersReducedMotion() {
    return !!(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);
  }
  function latchedSorted() {
    return Array.from(latched).sort(function (a, b) { return a - b; });
  }
  function formatBpb(v) {
    var n = Math.round(Number(v) * 100) / 100;
    return String(n).replace('.', ',') + ' ' + plural(n, 'beat', 'beaty', 'beatów');
  }

  // ------------------------------------------------------------------ audio demo
  function AudioEngine() {
    this.ctx = null;
    this.master = null;
    this.enabled = false;
    this.volume = 0.55;
    this.voices = {};
    this.seq = 0;
  }
  AudioEngine.prototype.init = function () {
    if (this.ctx) return true;
    var AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return false;
    try {
      this.ctx = new AC();
      this.master = this.ctx.createGain();
      this.master.gain.value = this.volume;
      if (this.ctx.createDynamicsCompressor) {
        var comp = this.ctx.createDynamicsCompressor();
        comp.threshold.value = -18;
        comp.knee.value = 18;
        comp.ratio.value = 4;
        comp.attack.value = 0.003;
        comp.release.value = 0.18;
        this.master.connect(comp);
        comp.connect(this.ctx.destination);
      } else {
        this.master.connect(this.ctx.destination);
      }
      return true;
    } catch (e) {
      this.ctx = null;
      this.master = null;
      return false;
    }
  };
  AudioEngine.prototype.setEnabled = function (on) {
    if (on) {
      if (!this.init()) { this.enabled = false; return false; }
      this.enabled = true;
      if (this.ctx.state === 'suspended' && this.ctx.resume) {
        try { this.ctx.resume(); } catch (e) { /* ignore */ }
      }
      return true;
    }
    this.enabled = false;
    this.silence();
    return false;
  };
  AudioEngine.prototype.setVolume = function (v) {
    this.volume = clamp(Number(v), 0, 1);
    if (this.master && this.ctx) {
      this.master.gain.setTargetAtTime(this.volume, this.ctx.currentTime, 0.02);
    }
  };
  AudioEngine.prototype.noteOn = function (meta) {
    if (!this.enabled || !this.ctx || !this.master) return;
    var ctx = this.ctx, now = ctx.currentTime;
    var isA = meta.voice === 'A';
    var peak = clamp(0.12 + 0.24 * (meta.velocity / 127), 0.05, 0.42);
    var durSec = Math.max(0.03, meta.durationMs / 1000);
    var freq = 440 * Math.pow(2, (meta.pitch - 69) / 12);

    var gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.exponentialRampToValueAtTime(peak, now + 0.006);
    gain.gain.exponentialRampToValueAtTime(Math.max(0.0001, peak * 0.62), now + Math.min(0.09, durSec * 0.5));
    gain.gain.setValueAtTime(Math.max(0.0001, peak * 0.62), now + durSec);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + durSec + 0.05);

    var tail = gain;
    if (ctx.createStereoPanner) {
      var pan = ctx.createStereoPanner();
      pan.pan.value = isA ? -0.16 : 0.16;
      gain.connect(pan);
      tail = pan;
    }
    tail.connect(this.master);

    var osc1 = ctx.createOscillator();
    var osc2 = ctx.createOscillator();
    var mix = ctx.createGain();
    var filter = ctx.createBiquadFilter();
    if (isA) {
      osc1.type = 'triangle';
      osc1.frequency.value = freq;
      osc2.type = 'sine';
      osc2.frequency.value = freq;
      mix.gain.value = 0.58;
      filter.type = 'lowpass';
      filter.frequency.value = clamp(freq * 5, 900, 5200);
      filter.Q.value = 0.7;
    } else {
      osc1.type = 'sawtooth';
      osc1.frequency.value = freq;
      osc2.type = 'triangle';
      osc2.frequency.value = freq * 1.002;
      mix.gain.value = 0.34;
      filter.type = 'lowpass';
      filter.frequency.value = clamp(freq * 6, 1300, 6800);
      filter.Q.value = 1.1;
    }
    osc1.connect(mix);
    osc2.connect(mix);
    mix.connect(filter);
    filter.connect(gain);
    osc1.start(now);
    osc2.start(now);
    var stopAt = now + durSec + 0.1;
    try { osc1.stop(stopAt); osc2.stop(stopAt); } catch (e) { /* ignore */ }

    var id = ++this.seq;
    var handle = { id: id, key: meta.voice + ':' + meta.pitch, gain: gain, osc1: osc1, osc2: osc2, released: false };
    this.voices[id] = handle;
  };
  AudioEngine.prototype._release = function (h) {
    if (!h || h.released || !this.ctx) return;
    h.released = true;
    var now = this.ctx.currentTime;
    try {
      if (h.gain.gain.cancelAndHoldAtTime) {
        h.gain.gain.cancelAndHoldAtTime(now);
      } else {
        var cur = Math.max(0.0001, h.gain.gain.value);
        h.gain.gain.cancelScheduledValues(now);
        h.gain.gain.setValueAtTime(cur, now);
      }
      h.gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.035);
    } catch (e) { /* ignore */ }
    try { h.osc1.stop(now + 0.06); h.osc2.stop(now + 0.06); } catch (e) { /* ignore */ }
    delete this.voices[h.id];
  };
  AudioEngine.prototype.noteOff = function (voice, pitch) {
    var key = voice + ':' + pitch;
    var ids = Object.keys(this.voices);
    for (var i = 0; i < ids.length; i++) {
      var h = this.voices[ids[i]];
      if (h && h.key === key && !h.released) { this._release(h); return; }
    }
  };
  AudioEngine.prototype.silence = function () {
    var ids = Object.keys(this.voices);
    for (var i = 0; i < ids.length; i++) {
      if (this.voices[ids[i]]) this._release(this.voices[ids[i]]);
    }
    this.voices = {};
  };

  // ------------------------------------------------------------------ state
  var song = { bpm: 120, meter: '4/4', bpb: 4 };
  var latched = new Set(CHORDS.fmaj);
  var sim = null;
  var audio = new AudioEngine();
  var playing = false;
  var clockAccum = 0;
  var clockAnchor = 0;
  var tickTimer = null;

  var rollEvents = [];
  var logEntries = [];
  var logFilter = 'all';
  var logSeq = 0;

  var dirty = true;
  var staticDirty = true;
  var lastLadderKey = '';
  var lastPlanKey = '';
  var lastSongNoteKey = '';
  var lastMetaKey = '';
  var rollCanvas = null;

  var calcVoice = 'A';
  var calcK = 0;
  var contourLocal = { shape: 0, a: 4, phase: 0, k0: 0 };
  var driftLocal = { a: 4 };
  var rhythmLocal = { a: 4 };
  var pwBar = 0;

  // ------------------------------------------------------------------ sim / clock
  function makeSim(params) {
    var p = M.cloneDefaults();
    if (params) {
      for (var k in params) if (Object.prototype.hasOwnProperty.call(params, k)) p[k] = params[k];
    }
    return new M.Sim({
      params: p, bpm: song.bpm, beatsPerBar: song.bpb,
      onMidi: handleMidi
    });
  }
  function simNow() {
    return playing ? (clockAccum + (performance.now() - clockAnchor)) : clockAccum;
  }
  function activeSong() {
    if (sim && sim.running) return { bpm: sim.bpm, bpb: sim.beatsPerBar };
    return { bpm: song.bpm, bpb: song.bpb };
  }
  function applySongIfIdle() {
    if (sim && !sim.running) sim.setSong(song.bpm, song.bpb);
  }
  function stopClockCold() {
    playing = false;
    if (tickTimer !== null) { clearInterval(tickTimer); tickTimer = null; }
    clockAccum = 0;
    clockAnchor = 0;
    audio.silence();
  }
  function startPlayback() {
    if (playing) return;
    clockAnchor = performance.now();
    playing = true;
    if (tickTimer === null) tickTimer = setInterval(onTick, 4);
    if (sim && !sim.running && latched.size > 0) feedLatched();
    updateTransportUI();
    dirty = true;
  }
  function pausePlayback() {
    if (!playing) return;
    clockAccum = simNow();
    playing = false;
    if (tickTimer !== null) { clearInterval(tickTimer); tickTimer = null; }
    audio.silence();
    updateTransportUI();
    dirty = true;
  }
  function togglePlayback() {
    if (playing) pausePlayback(); else startPlayback();
  }
  function onTick() {
    if (!playing || !sim) return;
    sim.tick(simNow());
  }
  function resetTransport() {
    stopClockCold();
    var params = sim ? Object.assign({}, sim.P) : M.cloneDefaults();
    sim = makeSim(params);
    rollEvents = [];
    logEntries = [];
    logSeq = 0;
    lastLadderKey = '';
    lastPlanKey = '';
    lastMetaKey = '';
    lastSongNoteKey = '';
    renderLog();
    syncParams();
    updateTransportUI();
    dirty = true;
    staticDirty = true;
  }
  function panicNow() {
    if (!sim) return;
    sim.panic(simNow());
    latched = new Set();
    audio.silence();
    syncChordUI();
    dirty = true;
    staticDirty = true;
  }
  function prepareNewProcess() {
    if (rollEvents.length) rollEvents = [];
    if (logEntries.length && logEntries[logEntries.length - 1].kind !== 'sep') {
      addLogSeparator('nowy proces');
    }
  }
  function beforeStartFirstNote() {
    if (!sim.running) {
      applySongIfIdle();
      prepareNewProcess();
    }
  }
  function feedLatched() {
    var notes = latchedSorted();
    if (!notes.length) return;
    var now = simNow();
    if (!sim.running) {
      applySongIfIdle();
      prepareNewProcess();
    }
    for (var i = 0; i < notes.length; i++) sim.noteOn(notes[i], 100, 0, now);
  }

  // ------------------------------------------------------------------ MIDI handling
  function handleMidi(bytes, meta, time) {
    if (!meta) return;
    var status = bytes[0] & 0xF0;
    var isOn = (status === 0x90 && bytes[2] > 0);
    if (isOn) {
      if (meta.voice) {
        audio.noteOn(meta);
        var durBeats = meta.durationMs / (60000 / meta.bpm);
        rollEvents.push({
          voice: meta.voice, pitch: meta.pitch, startBeat: meta.beats, durBeats: durBeats,
          velocity: meta.velocity, k: meta.k, bar: meta.bar, idx: meta.ladderIndex, durMs: meta.durationMs
        });
        if (rollEvents.length > 2400) rollEvents.splice(0, rollEvents.length - 1600);
        addLogEntry({
          kind: 'on', voice: meta.voice, pitch: meta.pitch, vel: bytes[2], meta: meta, time: time
        });
      }
    } else if (status === 0x80 || (status === 0x90 && bytes[2] === 0)) {
      if (meta.voice) {
        audio.noteOff(meta.voice, meta.pitch);
        addLogEntry({ kind: 'off', voice: meta.voice, pitch: meta.pitch, meta: meta, time: time });
      }
    }
    dirty = true;
  }

  function addLogEntry(e) {
    e.id = ++logSeq;
    e.rel = (e.time - (sim ? sim.startMs : 0)) / 1000;
    logEntries.push(e);
    if (logEntries.length > 280) logEntries.splice(0, logEntries.length - 240);
    renderLog();
  }
  function addLogSeparator(text) {
    logEntries.push({ kind: 'sep', text: text, id: ++logSeq });
    if (logEntries.length > 280) logEntries.splice(0, logEntries.length - 240);
    renderLog();
    dirty = true;
  }
  var OFF_REASONS = {
    gate: 'koniec Gate', retrigger: 'to samo brzmienie', 'voice-off': 'głos wyłączony',
    panic: 'panic', idle: 'koniec procesu', release: 'zwolnienie'
  };
  function formatRel(sec) {
    var neg = sec < -0.0005;
    var a = Math.abs(sec);
    var whole = Math.floor(a + 1e-7);
    var ms = Math.round((a - whole) * 1000);
    if (ms >= 1000) { whole += 1; ms -= 1000; }
    return (neg ? '−' : '+') + (whole < 10 ? '0' : '') + whole + '.' + pad3(ms);
  }
  function renderLog() {
    var box = $('midi-log');
    if (!box) return;
    var stick = (box.scrollHeight - box.scrollTop - box.clientHeight) < 56;
    var html = '';
    for (var i = 0; i < logEntries.length; i++) {
      var e = logEntries[i];
      if (e.kind === 'sep') {
        if (logFilter === 'all') html += '<div class="log-sep">— ' + escAttr(e.text) + ' —</div>';
        continue;
      }
      if (logFilter !== 'all' && e.voice !== logFilter) continue;
      var vc = e.voice === 'A' ? 'v-a' : 'v-b';
      var t = formatRel(e.rel);
      if (e.kind === 'on') {
        html += '<div class="log-row on ' + vc + '">' +
          '<span class="log-time">' + t + '</span><span class="log-tag">' + e.voice + '</span>' +
          '<span class="log-main">Note On <b>' + M.midiName(e.pitch) + '</b> · vel ' + e.vel + '</span>' +
          '<span class="log-sub">k=' + e.meta.k + ' · idx ' + e.meta.ladderIndex + ' · takt ' + e.meta.bar +
          ' · ' + fmt(e.meta.durationMs, 0) + ' ms' + (e.meta.accentApplied ? ' · akcent +' + e.meta.accentApplied : '') + '</span></div>';
      } else {
        var reason = OFF_REASONS[e.meta.reason] || e.meta.reason || 'Note Off';
        html += '<div class="log-row off ' + vc + '">' +
          '<span class="log-time">' + t + '</span><span class="log-tag">' + e.voice + '</span>' +
          '<span class="log-main">Note Off ' + M.midiName(e.pitch) + ' <span>· ' + escAttr(reason) + '</span></span>' +
          '<span class="log-sub">k=' + (e.meta.k === undefined ? '?' : e.meta.k) + ' · takt ' + (e.meta.bar === undefined ? '?' : e.meta.bar) + '</span></div>';
      }
    }
    box.innerHTML = html;
    if (stick) box.scrollTop = box.scrollHeight;
  }

  // ------------------------------------------------------------------ parameter controls
  function controlHtml(p, prefix) {
    var domId = prefix + '-' + p.key;
    if (p.kind === 'range') {
      return '<label class="ctl" for="' + domId + '">' +
        '<span class="ctl-head"><span class="ctl-label">' + p.label + '</span>' +
        '<output data-out="' + p.key + '" for="' + domId + '">' + M.formatParam(p.key, p.def) + '</output></span>' +
        '<input id="' + domId + '" type="range" data-param="' + p.key + '" min="' + p.min + '" max="' + p.max +
        '" step="1" value="' + p.def + '" aria-label="' + escAttr(p.title) + '"></label>';
    }
    if (p.kind === 'select') {
      var opts = '';
      for (var i = 0; i < p.options.length; i++) {
        opts += '<option value="' + i + '"' + (i === p.def ? ' selected' : '') + '>' + p.options[i] + '</option>';
      }
      return '<label class="ctl" for="' + domId + '"><span class="ctl-label">' + p.label + '</span>' +
        '<select id="' + domId + '" data-param="' + p.key + '" aria-label="' + escAttr(p.title) + '">' + opts + '</select></label>';
    }
    if (p.kind === 'segmented') {
      var segs = '';
      for (var si = 0; si < p.options.length; si++) {
        segs += '<label><input type="radio" name="' + domId + '" data-param="' + p.key + '" value="' + si + '"' +
          (si === p.def ? ' checked' : '') + '><span>' + p.options[si] + '</span></label>';
      }
      return '<div class="ctl ctl-segmented"><span class="ctl-label">' + p.label + '</span>' +
        '<div class="segmented" role="radiogroup" aria-label="' + escAttr(p.title) + '">' + segs + '</div></div>';
    }
    return '<div class="ctl ctl-toggle">' +
      '<span class="ctl-head"><span class="ctl-label">' + p.label + '</span>' +
      '<output data-out="' + p.key + '" for="' + domId + '">' + M.formatParam(p.key, p.def) + '</output></span>' +
      '<label class="switch" for="' + domId + '"><input id="' + domId + '" type="checkbox" data-param="' + p.key + '"' +
      (p.def ? ' checked' : '') + ' aria-label="' + escAttr(p.title) + '"><span class="track"></span></label></div>';
  }
  function buildDeck() {
    var host = $('control-deck');
    if (!host) return;
    var html = '';
    for (var g = 0; g < GROUP_DEFS.length; g++) {
      var def = GROUP_DEFS[g];
      var list = M.PARAMS.filter(function (p) { return p.group === def.key; });
      html += '<section class="module ' + def.cls + '" aria-label="' + def.title + '">' +
        '<div class="module-head"><span class="module-title">' + def.title + '</span>' +
        '<span class="module-sub">' + def.sub + '</span></div><div class="module-controls">';
      for (var i = 0; i < list.length; i++) html += controlHtml(list[i], 'sim');
      html += '</div></section>';
    }
    host.innerHTML = html;
  }
  function paintRange(el) {
    if (!el) return;
    var min = Number(el.min), max = Number(el.max), v = Number(el.value);
    if (!isFinite(min)) min = 0;
    if (!isFinite(max) || max === min) max = min + 1;
    var pct = ((v - min) / (max - min)) * 100;
    el.style.setProperty('--pct', clamp(pct, 0, 100) + '%');
  }
  function syncParams() {
    if (!sim) return;
    var P = sim.P;
    var inputs = $$('[data-param]');
    for (var i = 0; i < inputs.length; i++) {
      var el = inputs[i], key = el.dataset.param, p = paramByKey[key];
      if (!p) continue;
      if (p.kind === 'toggle') el.checked = !!P[key];
      else if (p.kind === 'segmented') el.checked = Number(el.value) === Number(P[key]);
      else el.value = P[key];
      if (el.type === 'range') paintRange(el);
    }
    var outs = $$('[data-out]');
    for (var j = 0; j < outs.length; j++) {
      var o = outs[j], k = o.dataset.out;
      if (paramByKey[k]) o.textContent = M.formatParam(k, P[k]);
    }
  }
  function bindParamInputs() {
    var inputs = $$('[data-param]');
    for (var i = 0; i < inputs.length; i++) {
      (function (el) {
        if (el.dataset.bound === '1') return;
        el.dataset.bound = '1';
        var evt = (el.tagName === 'SELECT' || el.type === 'checkbox' || el.type === 'radio') ? 'change' : 'input';
        el.addEventListener(evt, function () { onParamInput(el); });
        if (el.type === 'range') paintRange(el);
      })(inputs[i]);
    }
  }
  function onParamInput(el) {
    var p = paramByKey[el.dataset.param];
    if (!p) return;
    if (p.kind === 'segmented' && !el.checked) return;
    var v = p.kind === 'toggle' ? (el.checked ? 1 : 0) : Number(el.value);
    sim.setParam(p.key, v, simNow());
    syncParams();
    dirty = true;
    staticDirty = true;
  }
  function setSimParam(key, value) {
    sim.setParam(key, value, simNow());
    syncParams();
    updateStaticWidgets();
    dirty = true;
  }

  // ------------------------------------------------------------------ chord / keyboard
  function buildPiano() {
    var host = $('piano');
    if (!host) return;
    var whites = [], blacks = [];
    for (var p = KEY_LO; p <= KEY_HI; p++) {
      var pc = ((p % 12) + 12) % 12;
      if (pc === 1 || pc === 3 || pc === 6 || pc === 8 || pc === 10) blacks.push(p); else whites.push(p);
    }
    var whiteW = 100 / whites.length;
    var html = '<div class="piano-inner">';
    for (var i = 0; i < whites.length; i++) {
      var w = whites[i];
      html += '<button type="button" class="pkey pkey-white" data-pkey="' + w + '" style="left:' + (i * whiteW).toFixed(4) +
        '%;width:' + whiteW.toFixed(4) + '%" aria-label="' + M.midiName(w) + ' (MIDI ' + w + ')" aria-pressed="false" title="' +
        M.midiName(w) + ' · MIDI ' + w + '">' + M.midiName(w) + '</button>';
    }
    for (var b = 0; b < blacks.length; b++) {
      var pitch = blacks[b];
      var before = 0;
      for (var wi = 0; wi < whites.length; wi++) if (whites[wi] < pitch) before++;
      html += '<button type="button" class="pkey pkey-black" data-pkey="' + pitch + '" style="left:' + (before * whiteW).toFixed(4) +
        '%;width:' + (whiteW * 0.62).toFixed(4) + '%;transform:translateX(-50%)" aria-label="' + M.midiName(pitch) +
        ' (MIDI ' + pitch + ')" aria-pressed="false" title="' + M.midiName(pitch) + ' · MIDI ' + pitch + '"></button>';
    }
    html += '</div>';
    host.innerHTML = html;
    host.addEventListener('click', function (ev) {
      var b = ev.target.closest ? ev.target.closest('[data-pkey]') : null;
      if (!b) return;
      toggleKey(Number(b.dataset.pkey));
    });
  }
  function syncChordUI() {
    var keys = $$('#piano [data-pkey]');
    for (var i = 0; i < keys.length; i++) {
      var held = latched.has(Number(keys[i].dataset.pkey));
      keys[i].classList.toggle('is-held', held);
      keys[i].setAttribute('aria-pressed', held ? 'true' : 'false');
    }
    var notes = latchedSorted();
    var ro = $('held-readout');
    if (!ro) return;
    if (!notes.length) {
      ro.innerHTML = '<b>Brak nut.</b> Zaznacz co najmniej jedną nutę, aby uruchomić proces.';
    } else {
      var names = [];
      for (var j = 0; j < notes.length; j++) names.push(M.midiName(notes[j]) + ' (' + notes[j] + ')');
      ro.innerHTML = '<b>' + notes.length + ' ' + plural(notes.length, 'nuta', 'nuty', 'nut') + '</b> · ' +
        '<span class="held-notes">' + names.join(' · ') + '</span>';
    }
  }
  function toggleKey(pitch) {
    var next = new Set(latched);
    if (next.has(pitch)) next.delete(pitch); else next.add(pitch);
    setLatchedChord(Array.from(next));
  }
  function setLatchedChord(pitches) {
    var next = new Set(pitches);
    var added = [], removed = [];
    latched.forEach(function (p) { if (!next.has(p)) removed.push(p); });
    next.forEach(function (p) { if (!latched.has(p)) added.push(p); });
    latched = next;
    applyChordChanges(added, removed);
    syncChordUI();
    dirty = true;
    staticDirty = true;
  }
  function applyChordChanges(added, removed) {
    if (!sim) return;
    var now = simNow();
    for (var i = 0; i < removed.length; i++) {
      if (sim.held[removed[i]]) sim.noteOff(removed[i], now);
    }
    if (!added.length || (!playing && !sim.running)) return;
    var sorted = added.slice().sort(function (a, b) { return a - b; });
    for (var j = 0; j < sorted.length; j++) {
      if (!sim.running) {
        if (!playing) continue; // podgląd, proces nie działa — nie startujemy z ukrytego stanu pauzy
        applySongIfIdle();
        prepareNewProcess();
      }
      sim.noteOn(sorted[j], 100, 0, now);
    }
  }

  // ------------------------------------------------------------------ transport / songs / audio UI
  function updateTransportUI() {
    var btn = $('btn-play');
    if (btn) {
      btn.textContent = playing ? '❚❚ Pauza' : '▶ Play';
      btn.setAttribute('aria-pressed', playing ? 'true' : 'false');
    }
    updateSongNote();
  }
  function updateAudioLabel() {
    var lab = $('audio-state');
    if (!lab) return;
    if (!window.AudioContext && !window.webkitAudioContext) { lab.textContent = 'Web Audio: niedostępne'; return; }
    if (audio.enabled) lab.textContent = 'Web Audio: włączone';
    else lab.textContent = audio.ctx ? 'Web Audio: wyciszone' : 'Web Audio: wyłączone';
  }
  function parseMeter(m) {
    var parts = String(m).split('/');
    var n = Number(parts[0]), d = Number(parts[1]);
    if (!(n > 0) || !(d > 0)) return 4;
    return n * 4 / d;
  }
  function updateSongNote() {
    var note = $('song-note');
    if (!note || !sim) return;
    var pending = song.bpm !== sim.bpm || Math.abs(song.bpb - sim.beatsPerBar) > 1e-9;
    var show = !!(sim.running && pending);
    var key = show ? (sim.running + '|' + song.bpm + '|' + song.meter + '|' + sim.bpm + '|' + sim.beatsPerBar) : '';
    if (key === lastSongNoteKey) return;
    lastSongNoteKey = key;
    if (!show) { note.hidden = true; note.textContent = ''; return; }
    note.hidden = false;
    note.textContent = 'Nowe tempo/metrum (' + song.bpm + ' BPM, ' + song.meter + ') zadziała od następnego startu procesu. Trwający proces używa ' +
      sim.bpm + ' BPM i ' + formatBpb(sim.beatsPerBar) + ' na takt.';
  }
  function onTempoInput() {
    var el = $('tempo');
    song.bpm = Number(el.value);
    var out = $('tempo-out');
    if (out) out.textContent = song.bpm + ' BPM';
    paintRange(el);
    applySongIfIdle();
    dirty = true;
    staticDirty = true;
  }
  function onMeterChange() {
    var el = $('meter');
    song.meter = el.value;
    song.bpb = parseMeter(song.meter);
    applySongIfIdle();
    dirty = true;
    staticDirty = true;
  }
  function onAudioToggle() {
    var el = $('chk-audio');
    if (el.checked) {
      var ok = audio.setEnabled(true);
      if (!ok) {
        el.checked = false;
        if ($('audio-state')) $('audio-state').textContent = 'Web Audio: niedostępne';
        return;
      }
    } else {
      audio.setEnabled(false);
    }
    updateAudioLabel();
  }
  function onAudioVol() {
    var el = $('audio-vol');
    paintRange(el);
    audio.setVolume(Number(el.value) / 100);
  }

  // ------------------------------------------------------------------ local control sync
  function syncLocalControls() {
    var b;
    b = $('pw-bar'); if (b) { b.value = pwBar; paintRange(b); }
    setText('pw-bar-out', String(pwBar));
    b = $('ct-a'); if (b) { b.value = contourLocal.a; paintRange(b); }
    setText('ct-a-out', String(contourLocal.a));
    b = $('ct-phase'); if (b) { b.value = contourLocal.phase; paintRange(b); }
    setText('ct-phase-out', String(contourLocal.phase));
    b = $('ct-k0'); if (b) { b.value = contourLocal.k0; paintRange(b); }
    setText('ct-k0-out', String(contourLocal.k0));
    b = $('drift-a'); if (b) { b.value = driftLocal.a; paintRange(b); }
    setText('drift-a-out', String(driftLocal.a));
    b = $('rhythm-a'); if (b) { b.value = rhythmLocal.a; paintRange(b); }
    setText('rhythm-a-out', String(rhythmLocal.a));
    b = $('calc-k'); if (b) { b.value = calcK; paintRange(b); }
    setText('calc-k-out', String(calcK));
    var tabs = $$('#ct-shape-tabs [data-cshape]');
    for (var i = 0; i < tabs.length; i++) {
      var on = Number(tabs[i].dataset.cshape) === contourLocal.shape;
      tabs[i].classList.toggle('is-active', on);
      tabs[i].setAttribute('aria-pressed', on ? 'true' : 'false');
    }
    var va = $('calc-voice-a'), vb = $('calc-voice-b');
    if (va) { va.classList.toggle('is-active', calcVoice === 'A'); va.setAttribute('aria-pressed', calcVoice === 'A' ? 'true' : 'false'); }
    if (vb) { vb.classList.toggle('is-active', calcVoice === 'B'); vb.setAttribute('aria-pressed', calcVoice === 'B' ? 'true' : 'false'); }
  }
  function setText(id, text) {
    var el = $(id);
    if (el) el.textContent = text;
  }

  // ------------------------------------------------------------------ process segments
  function buildProcessSegments(P) {
    var s = M.clampInt(P.startnotes, 1, 12), t = M.clampInt(P.targetnotes, 1, 12), e = Math.max(1, M.clampInt(P.evolvebars, 1, 16));
    var segs = [];
    if (s === t) {
      segs.push({ from: 0, to: null, count: s, open: true, label: '0+' });
      return segs;
    }
    var dir = s < t ? 1 : -1;
    var steps = Math.abs(t - s);
    for (var i = 0; i < steps; i++) {
      var from = i * e;
      var open = (i === steps - 1);
      segs.push({
        from: from, to: open ? null : (i + 1) * e - 1, count: s + dir * i, open: open,
        label: open ? (from + '+') : (from + '–' + ((i + 1) * e - 1))
      });
    }
    return segs;
  }
  function renderPlanSegments(container, segs, previewBar, liveBar, small) {
    if (!container) return;
    var e = Math.max(1, M.clampInt(sim.P.evolvebars, 1, 16));
    var html = '';
    for (var i = 0; i < segs.length; i++) {
      var sg = segs[i];
      var w = sg.open ? Math.max(2.2, e * 1.7) : e;
      var cls = 'seg';
      if (previewBar !== null && previewBar >= 0 && previewBar >= sg.from && (sg.open || previewBar <= sg.to)) cls += ' is-preview';
      if (liveBar !== null && liveBar >= 0 && liveBar >= sg.from && (sg.open || liveBar <= sg.to)) cls += ' is-now';
      var rangeText = (small ? '' : 'takty ') + sg.label;
      var title = sg.open ? ('Od taktu ' + sg.from + ' do końca: ' + sg.count + ' aktywnych') : ('Takty ' + sg.from + '–' + sg.to + ': ' + sg.count + ' aktywnych');
      html += '<div class="' + cls + '" style="--w:' + w + '" title="' + title + '">' +
        '<span class="seg-count">' + sg.count + '<small>akt.</small></span>' +
        '<span class="seg-range">' + rangeText + '</span></div>';
    }
    container.innerHTML = html;
  }

  // ------------------------------------------------------------------ process widget
  function updateProcessWidget() {
    var P = sim.P;
    var s = M.clampInt(P.startnotes, 1, 12), t = M.clampInt(P.targetnotes, 1, 12), e = Math.max(1, M.clampInt(P.evolvebars, 1, 16));
    var K = M.buildLadder(latchedSorted(), P.octaves).length;
    var bar = clamp(Math.round(Number(pwBar) || 0), 0, 200);
    pwBar = bar;
    var barEl = $('pw-bar');
    if (barEl) { barEl.value = bar; paintRange(barEl); }
    setText('pw-bar-out', String(bar));
    var nominal = M.activeCountAtBar(P, bar);
    var raw = Math.floor(bar / e);
    var expr;
    if (s === t) {
      expr = 'A(' + bar + ') = ' + s + ' <span class="muted">(Start = Target — brak procesu)</span>';
    } else if (s < t) {
      expr = 'A(' + bar + ') = min(' + t + ', ' + s + ' + floor(' + bar + ' / ' + e + ')) = min(' + t + ', ' + (s + raw) + ') = <b>' + nominal + '</b>';
    } else {
      expr = 'A(' + bar + ') = max(' + t + ', ' + s + ' − floor(' + bar + ' / ' + e + ')) = max(' + t + ', ' + (s - raw) + ') = <b>' + nominal + '</b>';
    }
    var eff = K > 0 ? Math.min(K, nominal) : null;
    var html = '<span class="line">' + expr + '</span>';
    html += '<span class="line muted">Start = ' + s + ' · Target = ' + t + ' · Evolve Bars = ' + e + ' · takt = ' + bar + '</span>';
    if (K === 0) {
      html += '<span class="line warn">Brak akordu — długość drabiny wynosi 0; powyżej pokazujemy wartość żądaną A(bar).</span>';
    } else if (nominal > K) {
      html += '<span class="line">Efektywnie: min(' + K + ', ' + nominal + ') = <b>' + eff + '</b> <span class="muted">— drabina ma tylko ' + K + ' ' + plural(K, 'stopień', 'stopnie', 'stopni') + '.</span></span>';
    } else {
      html += '<span class="line muted">Drabina ma ' + K + ' ' + plural(K, 'stopień', 'stopnie', 'stopni') + ' — wszyscy żądani aktywni mieszczą się w niej.</span>';
    }
    $('pw-formula').innerHTML = html;

    var dir = s === t ? 'stała liczba' : (s < t ? 'dodawanie' : 'odejmowanie');
    var targetBar = Math.abs(t - s) * e;
    var stats = '';
    stats += '<span class="chip">Kierunek: <b>' + dir + '</b></span>';
    stats += '<span class="chip">Cel: <b>' + t + '</b> ' + plural(t, 'nuta', 'nuty', 'nut') + '</span>';
    if (s === t) stats += '<span class="chip">Bez zmian od <b>taktu 0</b></span>';
    else stats += '<span class="chip">Cel osiągnięty w takcie <b>' + targetBar + '</b></span>';
    stats += '<span class="chip">Drabina: <b>' + K + '</b> ' + plural(K, 'stopień', 'stopnie', 'stopni') + '</span>';
    stats += '<span class="chip">W takcie ' + bar + ': <b>' + nominal + '</b> żądane' + (eff !== null ? ', <b>' + eff + '</b> efektywne' : '') + '</span>';
    $('pw-stats').innerHTML = stats;

    renderPlanSegments($('pw-timeline'), buildProcessSegments(P), bar, null, false);
  }

  // ------------------------------------------------------------------ contours widget
  function updateContours() {
    var L = contourLocal;
    var shape = M.clampInt(L.shape, 0, shapeMax());
    var A = clamp(Math.round(L.a), 1, 12);
    var phase = clamp(Math.round(L.phase), 0, 15);
    var k0 = clamp(Math.round(L.k0), 0, 31);
    contourLocal = { shape: shape, a: A, phase: phase, k0: k0 };
    var inputs = [['ct-a', A, 'ct-a-out'], ['ct-phase', phase, 'ct-phase-out'], ['ct-k0', k0, 'ct-k0-out']];
    for (var u = 0; u < inputs.length; u++) {
      var inp = $(inputs[u][0]);
      if (inp) { inp.value = inputs[u][1]; paintRange(inp); }
      setText(inputs[u][2], String(inputs[u][1]));
    }
    var tabs = $$('#ct-shape-tabs [data-cshape]');
    for (var t = 0; t < tabs.length; t++) {
      var on = Number(tabs[t].dataset.cshape) === shape;
      tabs[t].classList.toggle('is-active', on);
      tabs[t].setAttribute('aria-pressed', on ? 'true' : 'false');
    }
    var period = M.contourPeriod(shape, A);
    $('ct-meta').innerHTML =
      '<span class="chip chip-orange">Kształt: <b>' + M.SHAPE_LABELS[shape] + '</b> — ' + M.contourDescription(shape) + '</span>' +
      '<span class="chip">Aktywne stopnie (A): <b>' + A + '</b></span>' +
      '<span class="chip">Faza: <b>' + phase + '</b></span>' +
      '<span class="chip">Okres: <b>' + period + '</b> ' + plural(period, 'krok', 'kroki', 'kroków') + '</span>' +
      (shape === 11 ? '<span class="chip">Wielodźwięki: <b>Block</b> gra kilka nut w jednym kroku</span>' : '');

    var seqHtml = '';
    for (var j = 0; j < 16; j++) {
      var k = k0 + j;
      var idxs = M.contourIndices(shape, k + phase, A);
      var idxTxt = idxListText(idxs);
      var multi = idxs.length > 1;
      var zero = idxListHasZero(idxs);
      seqHtml += '<div class="seq-cell' + (zero ? ' is-zero' : '') + (multi ? ' is-multi' : '') +
        '" title="k=' + k + ', k+faza=' + (k + phase) + ' → indeksy ' + idxTxt + '">' +
        '<span class="seq-idx' + (multi ? ' is-multi' : '') + '">' + idxTxt + '</span><span class="seq-k">k ' + k + '</span></div>';
    }
    $('ct-seq').innerHTML = seqHtml;

    var matrix = '';
    for (var s = 0; s < M.SHAPE_LABELS.length; s++) {
      var cells = '';
      for (var c = 0; c < 8; c++) {
        var mi = M.contourIndices(s, k0 + c + phase, A);
        var miTxt = idxListText(mi);
        cells += '<div class="ct-cell' + (idxListHasZero(mi) ? ' is-zero' : '') + (mi.length > 1 ? ' is-multi' : '') +
          '" title="' + M.SHAPE_LABELS[s] + ', k=' + (k0 + c) + ' → indeksy ' + miTxt + '">' + miTxt + '</div>';
      }
      matrix += '<div class="ct-row' + (s === shape ? ' is-active' : '') + '">' +
        '<span class="ct-row-name">' + M.SHAPE_LABELS[s] + '</span><div class="ct-cells">' + cells + '</div></div>';
    }
    $('ct-matrix').innerHTML = matrix;

    var aBtn = $('ct-apply-a'), bBtn = $('ct-apply-b');
    if (aBtn) aBtn.textContent = 'Ustaw dla głosu A (teraz: ' + M.SHAPE_LABELS[clamp(sim.P.ashape, 0, shapeMax())] + ')';
    if (bBtn) bBtn.textContent = 'Ustaw dla głosu B (teraz: ' + M.SHAPE_LABELS[clamp(sim.P.bshape, 0, shapeMax())] + ')';
  }

  // ------------------------------------------------------------------ drift widget
  function updateDrift() {
    var P = sim.P;
    var A = clamp(Math.round(driftLocal.a), 1, 12);
    driftLocal.a = A;
    var inp = $('drift-a');
    if (inp) { inp.value = A; paintRange(inp); }
    setText('drift-a-out', String(A));

    var db = M.clampInt(P.driftbars, 0, 16), ds = M.clampInt(P.driftsteps, 1, 8);
    var bphi = M.clampInt(P.bphase, 0, 15), shape = M.clampInt(P.bshape, 0, shapeMax());
    var period = M.contourPeriod(shape, A);
    var nReturn = period > 1 ? period / gcd(period, ds) : 0;
    var returnBars = (db > 0 && period > 1) ? nReturn * db : null;
    var drift12 = M.driftAtBar(P, 12);
    var chips = '';
    chips += '<span class="chip chip-cyan">Kształt B: <b>' + M.SHAPE_LABELS[shape] + '</b> · A = <b>' + A + '</b> · okres <b>' + period + '</b> ' + plural(period, 'krok', 'kroki', 'kroków') + '</span>';
    if (db > 0) {
      chips += '<span class="chip chip-cyan">Dryf: <b>+' + ds + '</b> ' + plural(ds, 'krok', 'kroki', 'kroków') + ' co <b>' + db + '</b> ' + plural(db, 'takt', 'takty', 'taktów') + '</span>';
    } else {
      chips += '<span class="chip chip-warn">Dryf: <b>wyłączony</b> (Drift Bars = 0)</span>';
    }
    if (db === 0) {
      chips += '<span class="chip">Faza B jest stała: <b>' + bphi + '</b></span>';
    } else if (period === 1) {
      chips += '<span class="chip">Kształt ma tylko 1 stopień — faza nie zmienia sekwencji</span>';
    } else {
      chips += '<span class="chip chip-good">Powrót fazy modulo okres: <b>' + returnBars + '</b> ' + plural(returnBars, 'takt', 'takty', 'taktów') + ' <span>(' + nReturn + ' × ' + db + ')</span></span>';
    }
    chips += '<span class="chip">Po 12 taktach: dryf <b>+' + drift12 + '</b>, faza B <b>' + (bphi + drift12) + '</b></span>';
    $('drift-cards').innerHTML = chips;

    var rows = '';
    for (var b = 0; b < 12; b++) {
      var drift = M.driftAtBar(P, b);
      var eff = bphi + drift;
      var isReturn = (db > 0 && period > 1 && b > 0 && drift > 0 && drift % period === 0);
      var seq = '';
      for (var j = 0; j < 8; j++) {
        var idxs = M.contourIndices(shape, j + eff, A);
        var multi = idxs.length > 1;
        seq += '<span class="seq-pill' + (idxListHasZero(idxs) ? ' is-zero' : '') + (multi ? ' is-multi' : '') + '">' +
          idxListText(idxs) + '</span>';
      }
      var modTxt = period > 1 ? ' <span class="hint">(mod ' + period + ' = ' + (((eff % period) + period) % period) + ')</span>' : '';
      rows += '<tr' + (isReturn ? ' class="is-return"' : '') + '>' +
        '<td>' + b + (isReturn ? ' <span class="chip chip-good" style="margin-left:6px">powrót</span>' : '') + '</td>' +
        '<td>+' + drift + '</td>' +
        '<td>' + bphi + ' + ' + drift + ' = ' + eff + modTxt + '</td>' +
        '<td><div class="seq-mini">' + seq + '</div></td></tr>';
    }
    $('drift-table').innerHTML = rows;
  }

  // ------------------------------------------------------------------ rhythm widget
  function roundRectPath(ctx, x, y, w, h, r) {
    r = Math.min(r, w / 2, h / 2);
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + r);
    ctx.lineTo(x + w, y + h - r);
    ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    ctx.lineTo(x + r, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - r);
    ctx.lineTo(x, y + r);
    ctx.quadraticCurveTo(x, y, x + r, y);
    ctx.closePath();
  }
  function resizeCanvas(canvas) {
    var dpr = window.devicePixelRatio || 1;
    var w = Math.max(10, Math.round(canvas.clientWidth || 300));
    var h = Math.max(10, Math.round(canvas.clientHeight || 180));
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
      canvas.width = Math.round(w * dpr);
      canvas.height = Math.round(h * dpr);
    }
    var ctx = canvas.getContext('2d');
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    return { ctx: ctx, w: w, h: h, dpr: dpr };
  }
  function updateRhythm() {
    var P = sim.P;
    var A = clamp(Math.round(rhythmLocal.a), 1, 12);
    rhythmLocal.a = A;
    var inp = $('rhythm-a');
    if (inp) { inp.value = A; paintRange(inp); }
    setText('rhythm-a-out', String(A));

    var emptyEl = $('rhythm-empty');
    var statsEl = $('rhythm-stats');
    var chord = latchedSorted();
    if (!chord.length) {
      if (emptyEl) emptyEl.hidden = false;
      if (statsEl) statsEl.innerHTML = '';
      var cv0 = $('rhythm-canvas');
      if (cv0) {
        var c0 = resizeCanvas(cv0);
        c0.ctx.clearRect(0, 0, c0.w, c0.h);
        c0.ctx.fillStyle = '#0d1014';
        c0.ctx.fillRect(0, 0, c0.w, c0.h);
      }
      return;
    }
    if (emptyEl) emptyEl.hidden = true;
    var as = activeSong();
    var localP = Object.assign({}, P, { startnotes: A, targetnotes: A, evolvebars: 1, driftbars: 0, aon: 1, bon: 1 });
    var spanBeats = 2 * as.bpb;
    var events = [];
    ['A', 'B'].forEach(function (voice) {
      var rateIdx = M.clampInt(voice === 'A' ? localP.arate : localP.brate, 0, 4);
      var modeIdx = M.clampInt(voice === 'A' ? localP.aratemode : localP.bratemode, 0, 2);
      var sb = M.rateBeats(rateIdx, modeIdx);
      for (var k = 0; k < 1024; k++) {
        if (k * sb >= spanBeats - 1e-9) break;
        var ev = M.evaluateStep(localP, chord, voice, k, as.bpm, as.bpb);
        if (ev && ev.playable) events.push(ev);
      }
    });

    var evA = events.filter(function (e) { return e.voice === 'A'; });
    var evB = events.filter(function (e) { return e.voice === 'B'; });
    function overlaps(list) {
      var n = 0;
      for (var i = 1; i < list.length; i++) {
        if (list[i].beats + 1e-6 < list[i - 1].beats + list[i - 1].durationBeats) n++;
      }
      return n;
    }
    var sharedStarts = 0;
    for (var ia = 0; ia < evA.length; ia++) {
      for (var ib = 0; ib < evB.length; ib++) {
        if (Math.abs(evA[ia].beats - evB[ib].beats) < 1e-6) { sharedStarts++; break; }
      }
    }
    var accents = events.filter(function (e) { return e.ladderIndex === 0; }).length;
    statsEl.innerHTML =
      '<span class="chip chip-orange">Głos A: <b>' + evA.length + '</b> ' + plural(evA.length, 'nuta', 'nuty', 'nut') + ' · nakładki: <b>' + overlaps(evA) + '</b></span>' +
      '<span class="chip chip-cyan">Głos B: <b>' + evB.length + '</b> ' + plural(evB.length, 'nuta', 'nuty', 'nut') + ' · nakładki: <b>' + overlaps(evB) + '</b></span>' +
      '<span class="chip">Wspólne starty A + B: <b>' + sharedStarts + '</b></span>' +
      '<span class="chip">Nuty z akcentem (idx 0): <b>' + accents + '</b></span>' +
      '<span class="chip">Podgląd: <b>2 ' + plural(2, 'takt', 'takty', 'taktów') + '</b> · ' + as.bpm + ' BPM</span>';

    drawRhythm(events, spanBeats, as.bpb);
  }
  function drawRhythm(events, spanBeats, bpb) {
    var canvas = $('rhythm-canvas');
    if (!canvas) return;
    var c = resizeCanvas(canvas), ctx = c.ctx, w = c.w, h = c.h;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = '#0d1014';
    ctx.fillRect(0, 0, w, h);
    var L = 46, R = 14, T = 22, B = 24;
    var plotW = w - L - R, plotH = h - T - B;
    if (plotW < 20 || plotH < 20) return;
    var gap = 14, laneH = (plotH - gap) / 2;
    var xOf = function (beat) { return L + (beat / spanBeats) * plotW; };
    var lanes = [
      { voice: 'A', top: T, color: COLORS.orange, label: 'Głos A' },
      { voice: 'B', top: T + laneH + gap, color: COLORS.cyan, label: 'Głos B' }
    ];

    // tło pasm
    for (var li = 0; li < lanes.length; li++) {
      ctx.fillStyle = 'rgba(255,255,255,.024)';
      ctx.fillRect(L, lanes[li].top, plotW, laneH);
      ctx.fillStyle = lanes[li].color;
      ctx.font = '700 11px ' + FONT;
      ctx.textAlign = 'right';
      ctx.textBaseline = 'middle';
      ctx.fillText(lanes[li].label, L - 8, lanes[li].top + laneH / 2);
    }

    // pionowa siatka: beaty i takty
    for (var b = 0; b <= spanBeats + 1e-9; b += 1) {
      var x = xOf(b);
      var isBar = Math.abs(b / bpb - Math.round(b / bpb)) < 1e-6;
      ctx.strokeStyle = isBar ? 'rgba(255,255,255,.2)' : 'rgba(255,255,255,.06)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(x, T - 4);
      ctx.lineTo(x, T + plotH + 5);
      ctx.stroke();
      if (isBar && x < w - R - 40) {
        ctx.fillStyle = '#93a1b2';
        ctx.font = '600 10px ' + FONT;
        ctx.textAlign = 'left';
        ctx.textBaseline = 'top';
        ctx.fillText('takt ' + Math.round(b / bpb), x + 4, 4);
      }
    }
    // linia środka drugiego taktu
    var xMid = xOf(bpb);
    ctx.strokeStyle = 'rgba(255,255,255,.22)';
    ctx.beginPath(); ctx.moveTo(xMid, T - 4); ctx.lineTo(xMid, T + plotH + 5); ctx.stroke();

    // zakres wysokości nut
    var minP = 127, maxP = 0;
    for (var i = 0; i < events.length; i++) {
      if (events[i].pitch < minP) minP = events[i].pitch;
      if (events[i].pitch > maxP) maxP = events[i].pitch;
    }
    if (minP > maxP) { minP = 60; maxP = 72; }
    if (maxP - minP < 11) { var mid = (minP + maxP) / 2; minP = Math.floor(mid - 6); maxP = Math.ceil(mid + 6); }
    else { minP -= 1; maxP += 1; }
    var range = Math.max(1, maxP - minP);

    for (var e = 0; e < events.length; e++) {
      var ev = events[e];
      var lane = ev.voice === 'A' ? lanes[0] : lanes[1];
      var x1 = xOf(ev.beats);
      var x2 = xOf(ev.beats + ev.durationBeats);
      var ew = Math.max(2, x2 - x1 - 1);
      var rowH = (laneH - 4) / (range + 1);
      var eh = Math.max(4, rowH - 1);
      var y = lane.top + 2 + ((maxP - ev.pitch) / range) * (laneH - 4 - eh);
      ctx.globalAlpha = 0.62 + 0.36 * (ev.velocity / 127);
      ctx.fillStyle = lane.color;
      roundRectPath(ctx, x1, y, ew, eh, Math.min(3, eh / 2));
      ctx.fill();
      if (ev.beats + ev.durationBeats > spanBeats + 0.02) {
        // nuta wychodzi poza okno podglądu — zaznacz strzałką przy krawędzi
        ctx.fillStyle = 'rgba(255,255,255,.55)';
        ctx.fillRect(L + plotW - 2, y, 2, eh);
      }
      ctx.globalAlpha = 1;
      if (ew >= 28 && eh >= 9) {
        ctx.fillStyle = 'rgba(10,12,15,.82)';
        ctx.font = '700 10px ' + FONT;
        ctx.textAlign = 'left';
        ctx.textBaseline = 'middle';
        ctx.save();
        ctx.beginPath();
        ctx.rect(x1, y, ew, eh);
        ctx.clip();
        ctx.fillText(M.midiName(ev.pitch) + (ew > 62 ? ' · ' + ev.velocity : ''), x1 + 4, y + eh / 2 + 0.5);
        ctx.restore();
      }
    }
    if (!events.length) {
      ctx.fillStyle = '#7c8999';
      ctx.font = '12px ' + FONT;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText('Brak nut w podglądzie — sprawdź zakres oktaw i akord.', L + plotW / 2, T + plotH / 2);
    }
  }

  // ------------------------------------------------------------------ calculator
  function updateCalculator() {
    var P = sim.P;
    var chord = latchedSorted();
    var as = activeSong();
    var kv = clamp(Math.round(calcK), 0, 255);
    calcK = kv;
    var kEl = $('calc-k');
    if (kEl) { kEl.value = kv; paintRange(kEl); }
    setText('calc-k-out', String(kv));
    var va = $('calc-voice-a'), vb = $('calc-voice-b');
    if (va) { va.classList.toggle('is-active', calcVoice === 'A'); va.setAttribute('aria-pressed', calcVoice === 'A' ? 'true' : 'false'); }
    if (vb) { vb.classList.toggle('is-active', calcVoice === 'B'); vb.setAttribute('aria-pressed', calcVoice === 'B' ? 'true' : 'false'); }

    var warn = $('calc-warning');
    var formula = $('calc-formula');
    var ladderEl = $('calc-ladder');
    if (!chord.length) {
      warn.hidden = false;
      warn.textContent = 'Brak akordu — zaznacz nuty na klawiaturze w symulatorze, aby obliczyć krok.';
      formula.innerHTML = '<p class="hint">Kalkulator potrzebuje co najmniej jednej nuty w akordzie i aktywnej drabiny.</p>';
      ladderEl.innerHTML = '';
      return;
    }
    var ev = M.evaluateStep(P, chord, calcVoice, kv, as.bpm, as.bpb);
    if (!ev) {
      warn.hidden = false;
      warn.textContent = 'Nie udało się obliczyć kroku dla bieżących ustawień.';
      formula.innerHTML = '';
      ladderEl.innerHTML = '';
      return;
    }
    var voiceOn = calcVoice === 'A' ? P.aon : P.bon;
    var msgs = [];
    if (!voiceOn) msgs.push('Głos ' + calcVoice + ' jest wyłączony w symulatorze — liczymy, co zagrałby po włączeniu.');
    var skippedNotes = ev.notes.filter(function (n) { return !n.playable; });
    if (skippedNotes.length) {
      msgs.push('Po transpozycji poza MIDI 0–127 wypada ' + skippedNotes.length + ' z ' + ev.notes.length +
        ' nut (pitch = ' + skippedNotes.map(function (n) { return n.pitch; }).join(', ') + ') — urządzenie je pominie.');
    }
    warn.hidden = msgs.length === 0;
    warn.textContent = msgs.join(' ');

    var rows = [];
    function row(n, expr, note) {
      return '<div class="calc-row"><span class="calc-step">' + n + '</span><div><div class="calc-expr">' + expr + '</div>' +
        (note ? '<div class="calc-note">' + note + '</div>' : '') + '</div></div>';
    }
    rows.push(row(1,
      'beat = k × stepBeats = ' + kv + ' × ' + fmt(ev.stepBeats, 3) + ' = <b>' + fmt(ev.beats, 2) + '</b>',
      'Rate = ' + ev.rateLabel + ' → stepBeats = ' + fmt(ev.stepBeats, 3) + ' beatu. Krok trwa ' + fmt(ev.stepDurationMs, 1) + ' ms przy ' + fmt(ev.bpm, 1) + ' BPM; tempo nie zmienia numeru taktu.'));
    rows.push(row(2,
      'bar = floor(beat / beatsPerBar) = floor(' + fmt(ev.beats, 2) + ' / ' + fmt(ev.beatsPerBar, 2) + ') = <b>' + ev.bar + '</b>',
      'Metrum daje ' + formatBpb(ev.beatsPerBar) + ' na takt. Numer taktu liczy się od startu procesu.'));
    var s = M.clampInt(P.startnotes, 1, 12), t = M.clampInt(P.targetnotes, 1, 12), e = Math.max(1, M.clampInt(P.evolvebars, 1, 16));
    var raw = Math.floor(ev.bar / e);
    var aExpr;
    if (s === t) aExpr = 'A(' + ev.bar + ') = ' + s + ' <span class="muted">(Start = Target)</span>';
    else if (s < t) aExpr = 'A(' + ev.bar + ') = min(' + t + ', ' + s + ' + floor(' + ev.bar + ' / ' + e + ')) = <b>' + ev.nominalA + '</b>';
    else aExpr = 'A(' + ev.bar + ') = max(' + t + ', ' + s + ' − floor(' + ev.bar + ' / ' + e + ')) = <b>' + ev.nominalA + '</b>';
    rows.push(row(3,
      aExpr + '<br>efektywnie A = min(długość drabiny, ' + ev.nominalA + ') = min(' + ev.ladderLen + ', ' + ev.nominalA + ') = <b>' + ev.A + '</b>',
      'Aktywna jest zawsze pierwsza część drabiny: indeksy 0…' + (ev.A - 1) + '. „A” w formule to liczba aktywnych stopni, nie głos A.'));
    var phaseExpr, phaseNote;
    if (calcVoice === 'A') {
      phaseExpr = 'faza = A Phase = <b>' + ev.phase + '</b>';
      phaseNote = 'Faza głosu A jest stała i jednakowa w każdym takcie.';
    } else {
      var db = M.clampInt(P.driftbars, 0, 16), ds = M.clampInt(P.driftsteps, 1, 8);
      if (db > 0) {
        phaseExpr = 'dryf = floor(' + ev.bar + ' / ' + db + ') × ' + ds + ' = <b>' + ev.drift + '</b><br>' +
          'faza B = B Phase + dryf = ' + ev.staticPhase + ' + ' + ev.drift + ' = <b class="cyan">' + ev.phase + '</b>';
        phaseNote = 'Dryf rośnie co ' + db + ' ' + plural(db, 'takt', 'takty', 'taktów') + ' o ' + ds + ' ' + plural(ds, 'krok', 'kroki', 'kroków') + '.';
      } else {
        phaseExpr = 'dryf = 0 <span class="muted">(Drift Bars = 0)</span><br>faza B = B Phase + 0 = <b class="cyan">' + ev.phase + '</b>';
        phaseNote = 'Dryf fazy jest wyłączony.';
      }
    }
    rows.push(row(4, phaseExpr, phaseNote));
    var stepIdxs = ev.notes.map(function (n) { return n.idx; });
    var stepIdxTxt = idxListText(stepIdxs);
    rows.push(row(5,
      'indeksy = contourIndices(' + ev.shapeLabel + ', k + faza, A) = contourIndices(' + ev.shapeLabel + ', ' + kv + ' + ' + ev.phase + ', ' + ev.A + ') = <b>' + stepIdxTxt + '</b>',
      'k + faza = ' + ev.patternStep + '; kształt ' + ev.shapeLabel + ': ' + M.contourDescription(ev.shape) +
      '. Indeks 0 to najniższy aktywny stopień drabiny' + (ev.notes.length > 1 ? '; Block zwraca kilka indeksów naraz.' : '.')));
    var pitchParts = ev.notes.map(function (n) {
      return 'pitch = drabina[' + n.idx + '] + 12 × (' + fmtSigned(ev.octave) + ') = ' + n.basePitch + ' (' + M.midiName(n.basePitch) + ') + ' +
        (12 * ev.octave) + ' = <b' + (n.playable ? '' : ' class="warn"') + '>' + n.pitch + ' (' + M.midiName(n.pitch) + ')</b>';
    });
    var allPlayable = skippedNotes.length === 0;
    rows.push(row(6, pitchParts.join('<br>'),
      allPlayable ? (ev.notes.length > 1 ? 'Wszystkie nuty mieszczą się w MIDI 0–127 — zostaną wysłane razem.' : 'Wynik mieści się w MIDI 0–127 — nuta może zostać wysłana.')
        : 'Nuty poza MIDI 0–127 zostaną pominięte' + (ev.playable ? ', pozostałe zostaną wysłane.' : ' — ten krok nie wyśle żadnej nuty.')));
    var accentVal = M.clampInt(P.accent, 0, 40);
    var anyAccent = false;
    var velParts = ev.notes.map(function (n) {
      if (n.idx === 0) {
        anyAccent = true;
        var rawVel = ev.baseVelocity + accentVal;
        return 'indeks 0: velocity = Velocity + Accent = ' + ev.baseVelocity + ' + ' + accentVal + ' = ' + rawVel +
          (rawVel > 127 ? ' → min(127, ' + rawVel + ')' : '') + ' = <b>' + n.velocity + '</b>';
      }
      return 'indeks ' + n.idx + ': velocity = Velocity + 0 = ' + ev.baseVelocity + ' = <b>' + n.velocity + '</b>';
    });
    rows.push(row(7, velParts.join('<br>'),
      anyAccent ? 'Indeks 0 dostaje akcent; wynik jest ograniczany do 1–127.' : 'W tym kroku nie ma indeksu 0, więc akcent nie jest dodawany.'));
    var rawMs = ev.stepDurationMs * ev.gate / 100;
    rows.push(row(8,
      'duration = max(8 ms, stepMs × Gate / 100%) = max(8, ' + fmt(ev.stepDurationMs, 1) + ' × ' + fmt(ev.gate, 0) + ' / 100) = <b>' + fmt(ev.durationMs, 1) + ' ms</b>',
      fmt(ev.rawDurationMs, 1) + ' ms przed ograniczeniem → ' + fmt(ev.durationBeats, 3) + ' beatu. ' +
      (ev.gate > 100 ? 'Gate > 100%: nuta trwa dłużej niż krok, więc może nakładać się na następną.' : 'Gate ≤ 100%: nuta kończy się w obrębie kroku.')));
    formula.innerHTML = rows.join('');

    var total = ev.ladder.length;
    var pitchHtml = '';
    for (var i = 0; i < total; i++) {
      var picked = stepIdxs.indexOf(i) >= 0;
      var cls = 'calc-step-box' + (i < ev.A ? ' is-active' : ' is-out') + (picked ? ' is-picked' : '');
      pitchHtml += '<span class="' + cls + '" title="indeks ' + i + ' · MIDI ' + ev.ladder[i] + ' · ' + (i < ev.A ? 'aktywny' : 'nieaktywny') + (picked ? ' · wybrany w tym kroku' : '') + '">' +
        '<span class="csb-note">' + M.midiName(ev.ladder[i]) + (picked ? ' ←' : '') + '</span>' +
        '<span class="csb-i">idx ' + i + ' · ' + ev.ladder[i] + '</span></span>';
    }
    ladderEl.innerHTML = pitchHtml;
  }

  // ------------------------------------------------------------------ piano roll + live
  function getDisplayState(now) {
    var P = sim.P;
    var st = sim.state(now);
    var chord = latchedSorted();
    var ladder = st.ladder, k = st.k, preview = false;
    if (!sim.running) {
      ladder = M.buildLadder(chord, P.octaves);
      k = ladder.length;
      preview = k > 0;
    }
    var nomA = M.activeCountAtBar(P, st.bar);
    var effA = k ? Math.min(k, nomA) : 0;
    var drift = st.drift;
    return {
      running: !!sim.running, preview: preview, bar: st.bar, beat: sim.running ? st.beat : 0,
      ladder: ladder, k: k, nomA: nomA, effA: effA, drift: drift,
      bPhase: P.bphase + drift, aLast: st.aLast, bLast: st.bLast,
      bpm: st.bpm, beatsPerBar: st.beatsPerBar
    };
  }
  function renderLadder(disp) {
    var track = $('ladder-track');
    if (!track) return;
    var P = sim.P;
    var K = disp.k;
    var key = K + '|' + disp.effA + '|' + disp.ladder.join(',') + '|' + disp.aLast + '|' + disp.bLast + '|' + P.aon + P.bon;
    if (key === lastLadderKey) return;
    lastLadderKey = key;
    var html = '';
    if (K === 0) {
      for (var z = 0; z < 9; z++) {
        html += '<div class="ladder-slot is-empty"><span class="ladder-marker marker-b"></span><span class="ladder-block"></span><span class="ladder-marker marker-a"></span></div>';
      }
      track.className = 'ladder-track';
      track.style.setProperty('--k', 9);
      track.setAttribute('aria-label', 'Drabina pusta — brak akordu');
    } else {
      for (var i = 0; i < K; i++) {
        var active = i < disp.effA;
        var cls = 'ladder-slot' + (active ? ' is-active' : '');
        if (P.aon && disp.aLast === i) cls += ' is-last-a';
        if (P.bon && disp.bLast === i) cls += ' is-last-b';
        html += '<div class="' + cls + '" title="Stopień ' + i + ': ' + M.midiName(disp.ladder[i]) + ' (MIDI ' + disp.ladder[i] + ')' + (active ? ' — aktywny' : ' — nieaktywny') + '">' +
          '<span class="ladder-marker marker-b"></span>' +
          '<span class="ladder-block"><span class="ladder-note">' + M.midiName(disp.ladder[i]) + '</span><span class="ladder-idx">' + i + '</span></span>' +
          '<span class="ladder-marker marker-a"></span></div>';
      }
      track.className = 'ladder-track' + (K > 13 ? ' is-dense' : '');
      track.style.setProperty('--k', K);
      track.setAttribute('aria-label', 'Drabina: ' + K + ' stopni, aktywnych ' + disp.effA);
    }
    track.innerHTML = html;
  }
  function updateLadderMeta(disp) {
    var P = sim.P;
    var badgeClass = 'status-badge' + (disp.running ? ' is-live' : (disp.preview ? ' is-preview' : ''));
    var badgeText = disp.running ? ('bar ' + disp.bar + (playing ? '' : ' · pauza')) : (disp.preview ? 'podgląd' : 'idle');
    var summaryText;
    if (disp.k === 0) {
      summaryText = 'Brak akordu — zaznacz nuty po prawej.';
    } else {
      summaryText = 'Aktywne: ' + disp.effA + ' z ' + disp.nomA + ' żądanych · drabina ' + disp.k + ' ' + plural(disp.k, 'stopień', 'stopnie', 'stopni');
      if (disp.nomA > disp.k) summaryText += ' · żądane obcięte do długości drabiny';
      if (disp.preview) summaryText += ' · podgląd';
    }
    var aText = M.rateLabel(P.arate, P.aratemode) + ' · ' + M.SHAPE_LABELS[M.clampInt(P.ashape, 0, shapeMax())] +
      ' · faza ' + P.aphase + ' · Gate ' + P.agate + '% · okt ' + fmtSigned(P.aoct) + ' st' + (P.aon ? '' : ' · wyłączony');
    var driftTxt = P.driftbars > 0
      ? 'faza ' + disp.bPhase + ' = ' + P.bphase + ' + dryf ' + disp.drift
      : 'faza ' + P.bphase + ' (dryf wyłączony)';
    var bText = M.rateLabel(P.brate, P.bratemode) + ' · ' + M.SHAPE_LABELS[M.clampInt(P.bshape, 0, shapeMax())] +
      ' · ' + driftTxt + ' · Gate ' + P.bgate + '% · okt ' + fmtSigned(P.boct) + ' st' + (P.bon ? '' : ' · wyłączony');
    var showPrev = !!(disp.preview && !disp.running);
    var key = badgeClass + '|' + badgeText + '|' + summaryText + '|' + (P.aon ? 1 : 0) + aText + '|' + (P.bon ? 1 : 0) + bText + '|' + (showPrev ? 1 : 0) + '|' + (playing ? 1 : 0);
    if (key === lastMetaKey) return;
    lastMetaKey = key;

    var badge = $('ladder-status');
    if (badge) {
      badge.className = badgeClass;
      badge.textContent = badgeText;
    }
    var summary = $('ladder-summary');
    if (summary) summary.textContent = summaryText;
    var la = $('ladder-a'), lb = $('ladder-b');
    if (la) {
      la.className = 'voice-line voice-a' + (P.aon ? '' : ' is-off');
      la.innerHTML = '<span class="dot"></span><b>A</b> <span>' + aText + '</span>';
    }
    if (lb) {
      lb.className = 'voice-line voice-b' + (P.bon ? '' : ' is-off');
      lb.innerHTML = '<span class="dot"></span><b>B</b> <span>' + bText + '</span>';
    }
    var prev = $('ladder-preview');
    if (prev) {
      prev.hidden = !showPrev;
      if (showPrev) prev.textContent = 'Proces nie działa — to podgląd drabiny zatrzaskiwanego akordu. Naciśnij Play, aby uruchomić.';
    }
  }
  function updateStatusStrip(disp) {
    var st = $('st-run');
    if (st) {
      st.textContent = disp.running ? (playing ? 'running' : 'pauza') : (disp.preview ? 'podgląd' : 'idle');
      st.classList.toggle('is-live', disp.running);
    }
    setText('st-bar', disp.running ? String(disp.bar) : '—');
    setText('st-beat', disp.running ? fmt(disp.beat, 2) : '—');
    setText('st-active', disp.k ? (disp.effA + ' / ' + disp.k + (disp.nomA > disp.k ? ' (żąd. ' + disp.nomA + ')' : '')) : '—');
    setText('st-drift', disp.running ? '+' + (disp.drift || 0) : '+0');
    setText('st-tempo', sim.bpm + ' BPM · ' + formatBpb(sim.beatsPerBar));
  }
  function updatePlanLive(disp) {
    var P = sim.P;
    var liveBar = disp.running ? disp.bar : -1;
    var key = sim.P.startnotes + '|' + sim.P.targetnotes + '|' + sim.P.evolvebars + '|' + liveBar;
    if (key === lastPlanKey) return;
    lastPlanKey = key;
    renderPlanSegments($('sim-plan'), buildProcessSegments(P), null, liveBar, true);
    var s = P.startnotes, t = P.targetnotes, e = P.evolvebars;
    var cap = $('sim-plan-caption');
    if (cap) {
      cap.textContent = s === t ? ('stała liczba: ' + s + ' ' + plural(s, 'nuta', 'nuty', 'nut')) :
        ('Start ' + s + ' → Target ' + t + ' · zmiana co ' + e + ' ' + plural(e, 'takt', 'takty', 'taktów') + (disp.running ? ' · bieżący takt: ' + disp.bar : ''));
    }
  }
  function drawRoll(now, disp) {
    if (!rollCanvas) return;
    var c = resizeCanvas(rollCanvas), ctx = c.ctx, w = c.w, h = c.h;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = '#0d1014';
    ctx.fillRect(0, 0, w, h);
    var bpb = sim.beatsPerBar;
    var beatNow = disp.running ? disp.beat : 0;
    var visibleBeats = 4 * bpb;
    var xStart = Math.max(0, beatNow - visibleBeats * 0.62);
    var xEnd = xStart + visibleBeats;
    var L = 42, R = 12, T = 22, B = 20;
    var plotW = w - L - R, plotH = h - T - B;
    if (plotW < 20 || plotH < 20) return;
    var xOf = function (q) { return L + ((q - xStart) / (xEnd - xStart)) * plotW; };

    if (rollEvents.length > 800 && xStart > 8) {
      rollEvents = rollEvents.filter(function (e) { return e.startBeat + e.durBeats >= xStart - 8; });
    }
    var vis = [];
    for (var i = 0; i < rollEvents.length; i++) {
      var e = rollEvents[i];
      if (e.startBeat + e.durBeats >= xStart - 0.01 && e.startBeat <= xEnd + 0.01) vis.push(e);
    }
    var minP = 127, maxP = 0;
    for (var j = 0; j < vis.length; j++) {
      if (vis[j].pitch < minP) minP = vis[j].pitch;
      if (vis[j].pitch > maxP) maxP = vis[j].pitch;
    }
    if (minP > maxP) {
      var base = disp.ladder.length ? disp.ladder : [60];
      minP = Math.min.apply(null, base);
      maxP = Math.max.apply(null, base);
    }
    if (maxP - minP < 11) {
      var mid = Math.round((minP + maxP) / 2);
      minP = mid - 6; maxP = mid + 6;
    } else {
      minP -= 1; maxP += 1;
    }
    minP = Math.max(0, minP); maxP = Math.min(127, maxP);
    if (maxP <= minP) { minP = 48; maxP = 84; }
    var range = maxP - minP;
    var yOf = function (p) { return T + ((maxP - p) / range) * plotH; };
    var rowH = plotH / (range + 1);

    // poziome linie wysokości + podpisy C
    for (var p = minP; p <= maxP; p++) {
      var y = yOf(p);
      var isC = (((p % 12) + 12) % 12) === 0;
      ctx.strokeStyle = isC ? 'rgba(255,255,255,.075)' : 'rgba(255,255,255,.026)';
      ctx.lineWidth = 1;
      ctx.beginPath(); ctx.moveTo(L, y); ctx.lineTo(w - R, y); ctx.stroke();
      if (isC) {
        ctx.fillStyle = '#7a8798';
        ctx.font = '10px ' + FONT;
        ctx.textAlign = 'right';
        ctx.textBaseline = 'middle';
        ctx.fillText(M.midiName(p), L - 6, y);
      }
    }

    // pionowa siatka: beaty i takty
    var firstBeat = Math.ceil(xStart - 1e-6);
    var lastBeat = Math.floor(xEnd + 1e-6);
    for (var b = firstBeat; b <= lastBeat; b++) {
      var x = xOf(b);
      var bar = b / bpb;
      var isBar = Math.abs(bar - Math.round(bar)) < 1e-6;
      ctx.strokeStyle = isBar ? 'rgba(255,255,255,.16)' : 'rgba(255,255,255,.05)';
      ctx.lineWidth = 1;
      ctx.beginPath(); ctx.moveTo(x, T - 3); ctx.lineTo(x, h - B + 3); ctx.stroke();
      if (isBar && x < w - R - 34) {
        ctx.fillStyle = '#8b98a9';
        ctx.font = '10px ' + FONT;
        ctx.textAlign = 'left';
        ctx.textBaseline = 'top';
        ctx.fillText('takt ' + Math.round(bar), x + 4, 4);
      }
    }

    // nuty
    for (var n = 0; n < vis.length; n++) {
      var ev = vis[n];
      var x1 = xOf(ev.startBeat), x2 = xOf(ev.startBeat + ev.durBeats);
      var cx1 = Math.max(L, x1), cx2 = Math.min(w - R, x2);
      if (cx2 <= cx1) cx2 = Math.min(w - R, cx1 + 2);
      var nw = Math.max(2, cx2 - cx1);
      var nh = Math.max(3, rowH * 0.84);
      var ny = yOf(ev.pitch) - nh / 2;
      ctx.globalAlpha = 0.55 + 0.42 * (ev.velocity / 127);
      ctx.fillStyle = ev.voice === 'A' ? COLORS.orange : COLORS.cyan;
      roundRectPath(ctx, cx1, ny, nw, nh, Math.min(3, nh / 2));
      ctx.fill();
      ctx.globalAlpha = 1;
      if (nh >= 9 && nw >= 28) {
        ctx.fillStyle = 'rgba(10,12,15,.82)';
        ctx.font = '700 10px ' + FONT;
        ctx.textAlign = 'left';
        ctx.textBaseline = 'middle';
        ctx.save();
        ctx.beginPath(); ctx.rect(cx1, ny, nw, nh); ctx.clip();
        var lab = M.midiName(ev.pitch) + (nw > 58 ? ' · ' + ev.velocity : '');
        ctx.fillText(lab, cx1 + 4, ny + nh / 2 + 0.5);
        ctx.restore();
      }
      if (x1 < L - 1) {
        // nuta zaczyna się przed oknem — mała klamra przy lewej krawędzi
        ctx.fillStyle = 'rgba(255,255,255,.5)';
        ctx.fillRect(L, ny, 2, nh);
      }
    }

    // playhead
    if (disp.running) {
      var px = xOf(beatNow);
      if (px >= L - 1 && px <= w - R + 1) {
        ctx.strokeStyle = 'rgba(255,255,255,.82)';
        ctx.lineWidth = 1.5;
        ctx.beginPath(); ctx.moveTo(px, T - 3); ctx.lineTo(px, h - B + 3); ctx.stroke();
        ctx.fillStyle = '#fff';
        ctx.beginPath(); ctx.moveTo(px - 4, T - 5); ctx.lineTo(px + 4, T - 5); ctx.lineTo(px, T + 2); ctx.closePath(); ctx.fill();
      }
    }

    if (!vis.length && !rollEvents.length) {
      ctx.fillStyle = '#7c8999';
      ctx.font = '12px ' + FONT;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText('Naciśnij Play — tutaj pojawią się zagrane nuty A i B', L + plotW / 2, T + plotH / 2);
    }

    var cap = $('roll-caption');
    if (cap) {
      cap.textContent = rollEvents.length
        ? ('okno: takt ' + Math.floor(xStart / bpb) + '–' + Math.ceil(xEnd / bpb) + ' · w oknie ' + vis.length + ' ' + plural(vis.length, 'nuta', 'nuty', 'nut'))
        : 'oś czasu: 4 takty';
    }
  }
  function updateLive(now) {
    var disp = getDisplayState(now);
    renderLadder(disp);
    updateLadderMeta(disp);
    updateStatusStrip(disp);
    updatePlanLive(disp);
    drawRoll(now, disp);
    updateSongNote();
    return disp;
  }

  // ------------------------------------------------------------------ static widgets
  function updateStaticWidgets() {
    if (!sim) return;
    updateProcessWidget();
    updateContours();
    updateDrift();
    updateRhythm();
    updateCalculator();
  }

  // ------------------------------------------------------------------ scenarios / param table
  function loadScenario(name, autoplay) {
    var sc = SCENARIOS[name];
    if (!sc) return;
    stopClockCold();
    var params = M.cloneDefaults();
    for (var k in sc.params) if (Object.prototype.hasOwnProperty.call(sc.params, k)) params[k] = sc.params[k];
    sim = makeSim(params);
    latched = new Set(sc.chord || []);
    rollEvents = [];
    logEntries = [];
    logSeq = 0;
    logFilter = 'all';
    var lf = $('log-filter'); if (lf) lf.value = 'all';
    lastLadderKey = ''; lastPlanKey = ''; lastSongNoteKey = ''; lastMetaKey = '';
    calcVoice = 'A'; calcK = 0;
    contourLocal = { shape: sim.P.ashape, a: 4, phase: 0, k0: 0 };
    driftLocal.a = 4;
    rhythmLocal.a = 4;
    pwBar = 0;
    renderLog();
    syncChordUI();
    syncParams();
    syncLocalControls();
    updateTransportUI();
    dirty = true;
    staticDirty = true;
    if (autoplay) startPlayback();
    var target = $('symulator');
    if (target && target.scrollIntoView) {
      target.scrollIntoView({ behavior: prefersReducedMotion() ? 'auto' : 'smooth', block: 'start' });
    }
  }

  function rangeText(p) {
    if (p.kind === 'toggle') return 'Off / On';
    if (p.kind === 'select' || p.kind === 'segmented') return p.options.join(' · ');
    var unit = p.unit || '';
    if (unit === '%') return p.min + '–' + p.max + '%';
    if (unit === 'st') return (p.min > 0 ? '+' : '') + String(p.min).replace('-', '−') + '…' + (p.max > 0 ? '+' : '') + p.max + ' st';
    return p.min + '–' + p.max + (unit ? ' ' + unit : '');
  }
  function buildParamTable() {
    var body = $('param-rows');
    if (!body) return;
    var html = '';
    for (var i = 0; i < M.PARAMS.length; i++) {
      var p = M.PARAMS[i];
      var search = (p.shortname + ' ' + p.longname + ' ' + p.title + ' ' + p.key + ' ' + p.annotation + ' ' + M.GROUP_LABELS[p.group]).toLowerCase();
      html += '<tr data-group="' + p.group + '" data-search="' + escAttr(search) + '">' +
        '<td><span class="param-name">' + p.shortname + '</span><span class="param-title">' + p.title + '</span></td>' +
        '<td><span class="group-badge group-' + p.group + '">' + M.GROUP_LABELS[p.group] + '</span></td>' +
        '<td><span class="param-auto">' + p.longname + '</span></td>' +
        '<td><span class="param-range">' + rangeText(p) + '</span></td>' +
        '<td><span class="param-def">' + M.formatParam(p.key, p.def) + '</span></td>' +
        '<td><div class="param-desc">' + p.annotation + '</div></td></tr>';
    }
    body.innerHTML = html;
  }
  function filterParamTable() {
    var q = String(($('param-search') || {}).value || '').trim().toLowerCase();
    var group = ($('param-group-filter') || {}).value || '';
    var rows = $$('#param-rows tr[data-group]');
    var shown = 0;
    for (var i = 0; i < rows.length; i++) {
      var r = rows[i];
      var ok = (!group || r.dataset.group === group) && (!q || r.dataset.search.indexOf(q) >= 0);
      r.hidden = !ok;
      if (ok) shown++;
    }
    setText('param-count', 'Wyświetlane: ' + shown + ' z ' + rows.length);
    var tbody = $('param-rows');
    if (tbody && !tbody.querySelector('.param-empty')) {
      var empty = document.createElement('tr');
      empty.className = 'param-empty';
      empty.innerHTML = '<td colspan="6">Brak parametrów spełniających kryteria.</td>';
      tbody.appendChild(empty);
    }
    var emptyRow = tbody ? tbody.querySelector('.param-empty') : null;
    if (emptyRow) emptyRow.hidden = shown !== 0;
  }

  // ------------------------------------------------------------------ event binding
  function bindEvents() {
    var on = function (id, evt, fn) { var el = $(id); if (el) el.addEventListener(evt, fn); };

    on('btn-play', 'click', togglePlayback);
    on('btn-reset', 'click', resetTransport);
    on('btn-panic', 'click', panicNow);
    on('btn-defaults', 'click', function () {
      for (var i = 0; i < M.PARAMS.length; i++) {
        var p = M.PARAMS[i];
        sim.setParam(p.key, p.def, simNow());
      }
      syncParams();
      dirty = true;
      staticDirty = true;
    });

    on('tempo', 'input', onTempoInput);
    on('meter', 'change', onMeterChange);
    on('chk-audio', 'change', onAudioToggle);
    on('audio-vol', 'input', onAudioVol);

    $$('[data-chord]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var key = btn.dataset.chord;
        if (key === 'clear') setLatchedChord([]);
        else if (CHORDS[key]) setLatchedChord(CHORDS[key]);
      });
    });

    on('log-filter', 'change', function () {
      logFilter = $('log-filter').value;
      renderLog();
    });
    on('log-clear', 'click', function () {
      logEntries = [];
      logSeq = 0;
      renderLog();
    });

    $$('[data-scenario]').forEach(function (btn) {
      btn.addEventListener('click', function () { loadScenario(btn.dataset.scenario, true); });
    });

    on('param-search', 'input', filterParamTable);
    on('param-group-filter', 'change', filterParamTable);

    // kalkulator
    on('calc-voice-a', 'click', function () { calcVoice = 'A'; updateCalculator(); });
    on('calc-voice-b', 'click', function () { calcVoice = 'B'; updateCalculator(); });
    on('calc-k', 'input', function () {
      calcK = clamp(Math.round(Number($('calc-k').value)), 0, 255);
      updateCalculator();
    });
    on('calc-prev', 'click', function () {
      calcK = clamp(calcK - 1, 0, 255);
      updateCalculator();
    });
    on('calc-next', 'click', function () {
      calcK = clamp(calcK + 1, 0, 255);
      updateCalculator();
    });

    // proces — podgląd taktu
    on('pw-bar', 'input', function () {
      pwBar = clamp(Math.round(Number($('pw-bar').value)), 0, 200);
      updateProcessWidget();
    });

    // kontury
    $$('#ct-shape-tabs [data-cshape]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        contourLocal.shape = M.clampInt(Number(btn.dataset.cshape), 0, shapeMax());
        updateContours();
      });
    });
    on('ct-a', 'input', function () {
      contourLocal.a = clamp(Math.round(Number($('ct-a').value)), 1, 12);
      updateContours();
    });
    on('ct-phase', 'input', function () {
      contourLocal.phase = clamp(Math.round(Number($('ct-phase').value)), 0, 15);
      updateContours();
    });
    on('ct-k0', 'input', function () {
      contourLocal.k0 = clamp(Math.round(Number($('ct-k0').value)), 0, 31);
      updateContours();
    });
    on('ct-apply-a', 'click', function () { setSimParam('ashape', contourLocal.shape); });
    on('ct-apply-b', 'click', function () { setSimParam('bshape', contourLocal.shape); });

    // dryf
    on('drift-a', 'input', function () {
      driftLocal.a = clamp(Math.round(Number($('drift-a').value)), 1, 12);
      updateDrift();
    });

    // rytm
    on('rhythm-a', 'input', function () {
      rhythmLocal.a = clamp(Math.round(Number($('rhythm-a').value)), 1, 12);
      updateRhythm();
    });

    window.addEventListener('resize', function () { dirty = true; staticDirty = true; });
  }

  // ------------------------------------------------------------------ frame loop
  function frame() {
    var now = simNow();
    if (playing) {
      if (staticDirty) { staticDirty = false; updateStaticWidgets(); }
      updateLive(now);
      dirty = false;
    } else if (dirty) {
      updateLive(now);
      dirty = false;
      if (staticDirty) { staticDirty = false; updateStaticWidgets(); }
    } else if (staticDirty) {
      staticDirty = false;
      updateStaticWidgets();
    }
    window.requestAnimationFrame(frame);
  }

  // ------------------------------------------------------------------ init
  function init() {
    rollCanvas = $('roll-canvas');
    buildDeck();
    buildPiano();
    buildParamTable();
    bindEvents();
    bindParamInputs();

    var tempoEl = $('tempo');
    if (tempoEl) { tempoEl.value = song.bpm; paintRange(tempoEl); }
    var volEl = $('audio-vol');
    if (volEl) paintRange(volEl);
    if ($('tempo-out')) $('tempo-out').textContent = song.bpm + ' BPM';
    if ($('meter')) $('meter').value = song.meter;

    // start: domyślne ustawienia i przykładowy akord w podglądzie (proces nie działa)
    sim = makeSim(DEFAULTS);
    syncChordUI();
    syncParams();
    syncLocalControls();
    updateTransportUI();
    updateAudioLabel();
    filterParamTable();
    lastLadderKey = ''; lastPlanKey = ''; lastSongNoteKey = ''; lastMetaKey = '';
    updateStaticWidgets();
    dirty = true;
    window.requestAnimationFrame(frame);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
