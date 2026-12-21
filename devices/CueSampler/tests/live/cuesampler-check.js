#!/usr/bin/env node
"use strict";

// In-Live audio acceptance check for CueSampler (Windows-portable harness, no GUI).
//
// Requires:
//   - Live 12 running with an empty/disposable set, AbletonOSC selected as Control Surface
//     (see D:\repozytoria\ableton-live-test-harness\docs\windows.md),
//   - a dev build:  python devices\CueSampler\build_device.py --dev
//   - devices\CueSampler added to Live Places (node harness/add-place.js <dir> with Live quit),
//   - fixtures: node devices\CueSampler\tests\live\fixtures\make_fixtures.js
//
// Run: node devices\CueSampler\tests\live\cuesampler-check.js [--keep]
// Env: LIVE_HARNESS = path to the harness folder (default: ..\..\..\..\..\ableton-live-test-harness\harness)

const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const HARNESS = process.env.LIVE_HARNESS
  || path.resolve(__dirname, "../../../../../ableton-live-test-harness/harness");
const { connect } = require(path.join(HARNESS, "live.js"));
const { float } = require(path.join(HARNESS, "osc.js"));
const { readWav } = require(path.join(HARNESS, "wav.js"));
const { settledFile } = require(path.join(HARNESS, "audio.js"));
const { maxMessages } = require(path.join(HARNESS, "log.js"));
const { parseWavCues } = require(path.join(__dirname, "../../cuesampler.js"));

const DEVICE_DIR = path.resolve(__dirname, "../..");
const KEEP = process.argv.includes("--keep");
const DEVICE_NAME = "CueSampler";
const DEVICE_TRACK = "cuesampler-under-test";
const RECORD_TRACK = "cuesampler-record";
const BEATS = 4;
const TEMPO = 120;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// On Windows Live keeps the recorded WAV locked (EBUSY on read) until the Arrangement clip
// is removed; settle, then retry reads briefly in case the lock is released asynchronously.
async function readWavWithRetry(file, timeoutMs = 8000) {
  const deadline = Date.now() + timeoutMs;
  let lastError = null;
  while (Date.now() < deadline) {
    try {
      await settledFile(file, { timeoutMs: 1000, stableMs: 150 });
      return readWav(file);
    } catch (error) {
      lastError = error;
      const code = error.code || (error.cause && error.cause.code);
      if (code !== "EBUSY" && code !== "EPERM" && !/busy|locked/i.test(error.message)) throw error;
      await sleep(150);
    }
  }
  throw lastError || new Error(`could not read ${file}`);
}

function latestDevBuild(dir) {
  const builds = fs.readdirSync(dir)
    .filter((name) => /^CueSampler \d+\.\d+\.\d+\.\d+\.amxd$/.test(name))
    .sort((a, b) => {
      const ka = a.match(/\d+/g).map(Number), kb = b.match(/\d+/g).map(Number);
      return ka.map((v, i) => v - kb[i]).find((d) => d !== 0) || 0;
    });
  if (!builds.length) throw new Error(`No dev build in ${dir}: run "python devices\\CueSampler\\build_device.py --dev" first`);
  return builds[builds.length - 1];
}

// ---- audio helpers (channel 0, times in seconds relative to detected onset) ----

function rms(samples, sr, onset, t0, t1) {
  const a = Math.max(0, Math.round((onset + t0) * sr));
  const b = Math.min(samples.length, Math.round((onset + t1) * sr));
  if (b <= a) return 0;
  let sum = 0;
  for (let i = a; i < b; i++) sum += samples[i] * samples[i];
  return Math.sqrt(sum / (b - a));
}

function findOnset(samples, sr, threshold = 0.002) {
  const win = Math.max(1, Math.round(sr * 0.002));
  for (let i = 0; i + win <= samples.length; i += win) {
    let sum = 0;
    for (let j = i; j < i + win; j++) sum += samples[j] * samples[j];
    if (Math.sqrt(sum / win) > threshold) return i / sr;
  }
  return -1;
}

function goertzel(samples, sr, onset, t0, t1, freq) {
  const a = Math.max(0, Math.round((onset + t0) * sr));
  const b = Math.min(samples.length, Math.round((onset + t1) * sr));
  const n = b - a;
  if (n <= 0) return 0;
  const w = 2 * Math.PI * freq / sr;
  const c = 2 * Math.cos(w);
  let s1 = 0, s2 = 0;
  for (let i = a; i < b; i++) {
    const s = samples[i] + c * s1 - s2;
    s2 = s1; s1 = s;
  }
  return Math.sqrt(Math.max(0, s1 * s1 + s2 * s2 - c * s1 * s2)) / n;
}

const dominant = (samples, sr, onset, t0, t1, fa, fb) => {
  const a = goertzel(samples, sr, onset, t0, t1, fa);
  const b = goertzel(samples, sr, onset, t0, t1, fb);
  return { a, b, ok: a > 2 * b && a > 0.002 };
};

// ---- cases ----

// Live's LOM exposes the long names set in build_device.py param_valueof (Cue Mode, Cue Pitch, ...).
const ALL_PARAMS = {
  "Cue Mode": 0, "Cue Reverse": 0, "Cue Pitch": 0, "Cue Fade In": 0, "Cue Fade Out": 0,
  "Cue Warp": 0, "Cue Warp Beats": 0, Gain: 1, "Test Edit": 0,
  "Pitch Algorithm": 0, "Pitch Quality": 0,
};

const CASES = [
  {
    name: "Trigger plays whole cue1 at 440 Hz despite short note",
    fixture: 1,
    settings: {},
    expect(a) {
      const tone = dominant(a.ch0, a.sr, a.onset, 0.20, 0.45, 440, 880);
      return {
        ok: tone.ok && rms(a.ch0, a.sr, a.onset, 0.62, 0.85) > 0.05,
        detail: `rms(mid)=${rms(a.ch0, a.sr, a.onset, 0.2, 0.45).toFixed(3)} rms(0.7s)=${rms(a.ch0, a.sr, a.onset, 0.62, 0.85).toFixed(3)} 440/880=${tone.a.toFixed(3)}/${tone.b.toFixed(3)}`,
      };
    },
  },
  {
    name: "Gate stops on note-off (Fade Out 0)",
    fixture: 1,
    settings: { "Cue Mode": 1, "Cue Fade Out": 0 },
    expect(a) {
      const early = rms(a.ch0, a.sr, a.onset, 0.02, 0.10);
      const late = rms(a.ch0, a.sr, a.onset, 0.38, 0.80);
      return { ok: early > 0.05 && late < 0.01, detail: `early=${early.toFixed(3)} late=${late.toFixed(3)}` };
    },
  },
  {
    name: "Gate release uses Fade Out as release time (400 ms)",
    fixture: 1,
    settings: { "Cue Mode": 1, "Cue Fade Out": 400 },
    expect(a) {
      const early = rms(a.ch0, a.sr, a.onset, 0.02, 0.10);
      const releasing = rms(a.ch0, a.sr, a.onset, 0.25, 0.38);
      const late = rms(a.ch0, a.sr, a.onset, 0.72, 0.95);
      return {
        ok: early > 0.05 && releasing > 0.02 && late < 0.01,
        detail: `early=${early.toFixed(3)} releasing=${releasing.toFixed(3)} late=${late.toFixed(3)}`,
      };
    },
  },
  {
    name: "Pitch +12 st doubles frequency (440 -> 880 Hz) and halves duration",
    fixture: 1,
    settings: { "Cue Pitch": 12 },
    expect(a) {
      const tone = dominant(a.ch0, a.sr, a.onset, 0.08, 0.32, 880, 440);
      const late = rms(a.ch0, a.sr, a.onset, 0.68, 0.90);
      return {
        ok: tone.ok && tone.a > 0.05 && late < 0.01,
        detail: `880/440=${tone.a.toFixed(3)}/${tone.b.toFixed(3)} late=${late.toFixed(3)}`,
      };
    },
  },
  {
    name: "Reverse plays two_tones backwards (880 Hz then 440 Hz)",
    fixture: 2,
    settings: { "Cue Reverse": 1 },
    expect(a) {
      const first = dominant(a.ch0, a.sr, a.onset, 0.08, 0.36, 880, 440);
      const second = dominant(a.ch0, a.sr, a.onset, 0.62, 0.90, 440, 880);
      return {
        ok: first.ok && second.ok,
        detail: `early 880/440=${first.a.toFixed(3)}/${first.b.toFixed(3)} late 440/880=${second.a.toFixed(3)}/${second.b.toFixed(3)}`,
      };
    },
  },
  {
    name: "Warp 1 beat at 120 BPM squeezes 1 s cue into 0.5 s (varispeed 2x)",
    fixture: 2,
    settings: { "Cue Warp": 1, "Cue Warp Beats": 1 },
    expect(a) {
      // rate 2: 440 -> 880 Hz for the first half (0..0.25 s), 880 -> 1760 Hz for the second
      const first = dominant(a.ch0, a.sr, a.onset, 0.05, 0.19, 880, 440);
      const second = dominant(a.ch0, a.sr, a.onset, 0.29, 0.43, 1760, 880);
      const late = rms(a.ch0, a.sr, a.onset, 0.68, 0.90);
      return {
        ok: first.ok && second.ok && late < 0.01,
        detail: `first 880/440=${first.a.toFixed(3)}/${first.b.toFixed(3)} second 1760/880=${second.a.toFixed(3)}/${second.b.toFixed(3)} late=${late.toFixed(3)}`,
      };
    },
  },
  {
    name: "Fade In 300 ms makes the start quieter than the body",
    fixture: 1,
    settings: { "Cue Fade In": 300 },
    expect(a) {
      const early = rms(a.ch0, a.sr, a.onset, 0.02, 0.10);
      const late = rms(a.ch0, a.sr, a.onset, 0.45, 0.62);
      return { ok: late > 0.05 && early < 0.55 * late, detail: `early=${early.toFixed(3)} late=${late.toFixed(3)} ratio=${(early / late).toFixed(2)}` };
    },
  },
  {
    name: "Fade Out 300 ms ramps the end down",
    fixture: 1,
    settings: { "Cue Fade Out": 300 },
    expect(a) {
      const early = rms(a.ch0, a.sr, a.onset, 0.22, 0.42);
      const late = rms(a.ch0, a.sr, a.onset, 0.82, 0.96);
      return { ok: early > 0.05 && late < 0.55 * early, detail: `early=${early.toFixed(3)} late=${late.toFixed(3)} ratio=${(late / early).toFixed(2)}` };
    },
  },
  {
    // two-tones.wav -> split at 500 ms (new right region), select left (cue 1), delete it:
    // the right region [500,1000] becomes cue 1 (note 60) and plays only 880 Hz for 0.5 s.
    name: "Split then delete left region: remaining 880 Hz region becomes cue 1 (note 60)",
    fixture: 2,
    steps: [{ edit: 1 }, { select: 1 }, { edit: 2 }],
    expect(a) {
      const tone = dominant(a.ch0, a.sr, a.onset, 0.05, 0.30, 880, 440);
      const late = rms(a.ch0, a.sr, a.onset, 0.62, 0.85);
      return {
        ok: tone.ok && late < 0.01,
        detail: `880/440=${tone.a.toFixed(3)}/${tone.b.toFixed(3)} late=${late.toFixed(3)}`,
      };
    },
  },
  {
    // two-tones.wav -> split at 500 ms, then merge at the shared boundary: one full
    // 1 s region again (440 Hz then 880 Hz) on note 60.
    name: "Split then merge at shared boundary restores full 440->880 Hz cue",
    fixture: 2,
    steps: [{ edit: 1 }, { edit: 3 }],
    expect(a) {
      const first = dominant(a.ch0, a.sr, a.onset, 0.08, 0.32, 440, 880);
      const second = dominant(a.ch0, a.sr, a.onset, 0.62, 0.90, 880, 440);
      return {
        ok: first.ok && second.ok,
        detail: `early 440/880=${first.a.toFixed(3)}/${first.b.toFixed(3)} late 880/440=${second.a.toFixed(3)}/${second.b.toFixed(3)}`,
      };
    },
  },
  {
    // ramp.wav (fixture 3 is unused by other cases): Test Edit 4 renames cue 1 with
    // extra spaces + Polish chars; node normalizes to "Refren — żółć" and rewrites WAV.
    name: "Rename selected region: normalized label saved in temp WAV labl/ltxt",
    fixture: 3,
    steps: [{ edit: 4 }],
    afterSteps() {
      const tempWav = path.join(os.tmpdir(), "cuesampler-dev-fixtures", "ramp.wav");
      const parsed = parseWavCues(tempWav);
      if (parsed.cues.length !== 1) throw new Error(`expected 1 cue in temp WAV, got ${parsed.cues.length}`);
      if (parsed.cues[0].label !== "Refren — żółć") {
        throw new Error(`temp WAV label = ${JSON.stringify(parsed.cues[0].label)}`);
      }
      if (parsed.cues[0].startSample !== 0 || parsed.cues[0].endSample !== parsed.totalFrames) {
        throw new Error("rename changed cue geometry");
      }
    },
    expect(a) {
      const late = rms(a.ch0, a.sr, a.onset, 0.55, 0.90);
      return { ok: late > 0.05, detail: `late rms=${late.toFixed(3)}` };
    },
  },
  {
    // One region (cue 1 of tones.wav) with two pitch variants [0, +12]: Test Edit 5
    // adds variant 2 (selected), Cue Pitch 12 sets that selected variant; region pads
    // stay C3 (cue 1) / C#3 (cue 2); variant selector keys for 2 regions start at C4
    // (C4 = variant 1, C#4 = note 73 = variant 2). Clip holds C#4 modifier from beat 0
    // to 0.75 and presses region pad C3 at beat 0.25 (modifier-first). Releasing the
    // modifier key at beat 0.75 (while the 0.5 s varispeed note is playing? cue ends
    // at beat 1.25) must not stop the triggered note.
    name: "Pitch variant 2: held C#4 selector + C3 pad plays cue 1 at +12 st (880 Hz, 0.5 s)",
    fixture: 1,
    notes: [
      { pitch: 73, start: 0, duration: 0.75, velocity: 100, mute: false },
      { pitch: 60, start: 0.25, duration: 0.25, velocity: 100, mute: false },
    ],
    steps: [{ edit: 5 }],
    settings: { "Cue Pitch": 12 },
    expect(a) {
      const tone = dominant(a.ch0, a.sr, a.onset, 0.08, 0.30, 880, 440);
      const late = rms(a.ch0, a.sr, a.onset, 0.62, 0.85);
      return {
        ok: tone.ok && tone.a > 0.05 && late < 0.01,
        detail: `880/440=${tone.a.toFixed(3)}/${tone.b.toFixed(3)} late=${late.toFixed(3)}`,
      };
    },
  },
  {
    // Same two-variant cue, but no selector key held: C3 must still play variant 1
    // (440 Hz, varispeed rate 1 -> full 1 s cue; late energy present).
    name: "Same 2-variant cue without modifier: C3 pad plays variant 1 (440 Hz, 1 s)",
    fixture: 1,
    steps: [{ edit: 5 }],
    settings: { "Cue Pitch": 12 },
    expect(a) {
      const tone = dominant(a.ch0, a.sr, a.onset, 0.08, 0.32, 440, 880);
      const late = rms(a.ch0, a.sr, a.onset, 0.55, 0.85);
      return {
        ok: tone.ok && tone.a > 0.05 && late > 0.05,
        detail: `440/880=${tone.a.toFixed(3)}/${tone.b.toFixed(3)} late=${late.toFixed(3)}`,
      };
    },
  },
  {
    // Global pitch algorithm = pitchshift~ (1): +12 st doubles the frequency of the
    // whole 1 s cue (440->880, 880->1760) without halving its duration (unlike varispeed).
    name: "Pitchshift~ +12 st doubles frequency without shortening the 1 s cue (quality best)",
    fixture: 2,
    settings: { "Pitch Algorithm": 1, "Cue Pitch": 12, "Pitch Quality": 3 },
    expect(a) {
      const first = dominant(a.ch0, a.sr, a.onset, 0.08, 0.32, 880, 440);
      const second = dominant(a.ch0, a.sr, a.onset, 0.62, 0.90, 1760, 880);
      const late = rms(a.ch0, a.sr, a.onset, 0.62, 0.90);
      return {
        ok: first.ok && second.ok && late > 0.03,
        detail: `early 880/440=${first.a.toFixed(3)}/${first.b.toFixed(3)} late 1760/880=${second.a.toFixed(3)}/${second.b.toFixed(3)} rms=${late.toFixed(3)}`,
      };
    },
  },
];

// ---- Live driving ----

async function main() {
  const build = latestDevBuild(DEVICE_DIR);
  const live = await connect({ timeout: 5000 });
  const startedAt = Date.now();
  let failed = 0;
  let deviceTrack, recordTrack, firstTrack;
  let oldTempo = null;
  let device, params;
  let paramList = [];
  const recordings = []; // { testCase, file } | { testCase, error }

  const indexOf = (name) => {
    const i = params.get(name);
    if (i === undefined) {
      throw new Error(`${DEVICE_NAME} has no parameter "${name}". Parameters: ${paramList.join(", ")}`);
    }
    return i;
  };
  const set = (name, value) => live.setParameter(deviceTrack, device, indexOf(name), float(value));

  async function selectCue(n) {
    // reset to 0 first: setting a parameter to its current value emits nothing
    set("Test Select", 0);
    await live.sync();
    await sleep(30);
    const sinceSelect = Date.now();
    set("Test Select", n);
    await live.sync();
    await live.waitForHook("status", {
      since: sinceSelect, timeoutMs: 4000,
      match: (h) => String(h.args[0]).startsWith(`cue ${n}/`),
    });
  }

  // dev-only Test Edit command (see cuesampler.js): 1 split, 2 delete selected, 3 merge, 4 rename
  async function runEdit(value) {
    set("Test Edit", 0);
    await live.sync();
    await sleep(30);
    const sinceEdit = Date.now();
    set("Test Edit", value);
    await live.sync();
    await live.waitForHook("status", {
      since: sinceEdit, timeoutMs: 6000,
      match: (h) => String(h.args[0]) === "saved",
    });
    await sleep(50);
  }

  let setupError = null;
  try {
    // Must have the dev build visible in exactly one Places folder.
    const places = await live.query("/live/browser/get/places_with", build);
    if (!places.length) {
      throw new Error(`${build} isn't in Live Places: add "${DEVICE_DIR}" with Live quit: node "${path.join(HARNESS, "add-place.js")}" "${DEVICE_DIR}"`);
    }
    if (places.length > 1) throw new Error(`${build} is in several Places folders: ${places.join(", ")}`);

    await live.openHooks();
    oldTempo = await live.get("song", "tempo");
    live.set("song", "tempo", float(TEMPO));
    await live.deleteTracks([DEVICE_TRACK, RECORD_TRACK], 0);
    await live.sync();
    firstTrack = await live.get("song", "num_tracks");
    deviceTrack = await live.createMidiTrack(DEVICE_TRACK);
    recordTrack = await live.createAudioTrack(RECORD_TRACK);
    device = await live.loadDevice(deviceTrack, "*", build);
    // Loading an instrument auto-arms its MIDI track in Live; recordArrangement refuses
    // when a track outside `tracks` is armed, so disarm the device track explicitly.
    live.set("track", "arm", deviceTrack, 0);
    await live.sync();
    params = await live.parameterIndices(deviceTrack, device);
    paramList = [...params.keys()];
    console.log(`Loaded ${build} on track ${deviceTrack}`);

    await live.setInputRouting(recordTrack, DEVICE_TRACK, "Post FX");

    // Replace the trigger note clip per case (default: short C3 pad press).
    async function setTriggerClip(notes) {
      await live.deleteArrangementClips(deviceTrack);
      if (await live.get("clip_slot", "has_clip", deviceTrack, 0)) {
        live.send("/live/track/delete_clip", deviceTrack, 0);
        await live.sync();
      }
      await live.placeClip(deviceTrack, notes, BEATS);
      await live.sync();
    }
    const DEFAULT_NOTES = [{ pitch: 60, start: 0, duration: 0.25, velocity: 100, mute: false }];

    // Phase 1: record one take per case (files can't be read yet: see readWavWithRetry note).
    for (const testCase of CASES) {
      try {
        // Reset selected cue attributes, load fixture, select cue 1.
        for (const [name, value] of Object.entries(ALL_PARAMS)) set(name, value);
        await live.sync();
        await sleep(40);

        set("Test Fixture", 0);
        await live.sync();
        await sleep(30);
        const sinceFixture = Date.now();
        set("Test Fixture", testCase.fixture);
        await live.sync();
        const fixtureHook = await live.waitForHook("status", {
          since: sinceFixture, timeoutMs: 8000,
          match: (h) => /^(ready -|error:)/.test(String(h.args[0])),
        });
        const fixtureText = String(fixtureHook.args[0]);
        if (!/^ready -/.test(fixtureText)) throw new Error(`fixture load failed: ${fixtureText}`);

        // reset selection to 0 first: setting Test Select to its current value emits nothing
        await selectCue(1);

        for (const step of (testCase.steps || [])) {
          if (step.select !== undefined) await selectCue(step.select);
          if (step.edit !== undefined) await runEdit(step.edit);
        }
        if (testCase.afterSteps) testCase.afterSteps();

        for (const [name, value] of Object.entries(testCase.settings || {})) set(name, value);
        await live.sync();
        await sleep(100);

        await setTriggerClip(testCase.notes || DEFAULT_NOTES);
        await live.deleteArrangementClips(recordTrack);
        live.set("track", "arm", deviceTrack, 0);
        live.set("track", "arm", recordTrack, 1);
        await live.sync();
        await live.recordArrangement({ start: 0, length: BEATS, tracks: [recordTrack] });
        live.set("track", "arm", recordTrack, 0);
        await live.sync();

        const files = await live.arrangementAudioFiles(recordTrack);
        if (!files.length) throw new Error("no recorded audio clip on record track");
        recordings.push({ testCase, file: files[files.length - 1].file });
      } catch (error) {
        recordings.push({ testCase, error });
      }
    }
  } catch (error) {
    setupError = error;
  } finally {
    try {
      if (oldTempo !== null) live.set("song", "tempo", float(oldTempo));
      if (recordTrack !== undefined) live.set("track", "arm", recordTrack, 0);
      await live.sync();
      // Deleting the record track makes Live close the take's WAV handle on Windows
      // (before that every read fails with EBUSY, even after deleting the Arrangement clip).
      if (firstTrack !== undefined) await live.deleteTracks([DEVICE_TRACK, RECORD_TRACK], firstTrack);
      await live.sync();
    } finally {
      live.close();
    }
  }
  if (setupError) throw setupError;

  // Phase 2: now the takes are unlocked; settle and analyse them.
  for (const rec of recordings) {
    if (rec.error) {
      failed++;
      console.log(`FAIL ${rec.testCase.name}: ${rec.error.message}`);
      continue;
    }
    try {
      const wav = await readWavWithRetry(rec.file);
      const ch0 = wav.channels[0];
      const onset = findOnset(ch0, wav.sampleRate);
      if (onset < 0) throw new Error("no audio onset detected in recording");
      const verdict = rec.testCase.expect({ ch0, sr: wav.sampleRate, onset });
      console.log(`${verdict.ok ? "PASS" : "FAIL"} ${rec.testCase.name}  [${verdict.detail}]`);
      if (!verdict.ok) failed++;
      if (KEEP) {
        const dir = path.join(os.tmpdir(), "cuesampler-live-recordings");
        fs.mkdirSync(dir, { recursive: true });
        const dest = path.join(dir, rec.testCase.name.replace(/\W+/g, "-").toLowerCase() + ".wav");
        fs.copyFileSync(rec.file, dest);
        console.log(`     recording: ${dest}`);
      }
    } catch (error) {
      failed++;
      console.log(`FAIL ${rec.testCase.name}: ${error.message}`);
    }
  }

  // Guard against Max/jsui/node errors logged by Live during the run.
  await sleep(200);
  const messages = await maxMessages({ since: startedAt });
  const bad = messages.filter((m) => m.level === "error"
    && /mfl_device|jsui|cuesampler|cueview|CueSampler/i.test(m.text));
  if (bad.length) {
    failed++;
    console.log(`FAIL Max log has ${bad.length} CueSampler-related errors since the run started:`);
    for (const m of bad.slice(0, 10)) console.log(`     ${m.at} ${m.text}`);
  } else {
    console.log(`PASS Max log has no CueSampler-related errors (${messages.length} Max messages checked)`);
  }

  console.log(`\n${failed === 0 ? "ALL CASES PASSED" : `${failed} CASE(S) FAILED`}`);
  if (failed) process.exitCode = 1;
}

main().catch((error) => {
  console.error(error.stack || error.message);
  process.exitCode = 1;
});
