#!/usr/bin/env node
"use strict";

// Generates deterministic WAV fixtures for the in-Live CueSampler checks (cue chunks written
// with cuesampler.js writeWavCues). Run:  node devices/CueSampler/tests/live/fixtures/make_fixtures.js
//
//  tones.wav      cue1 "toneA" 1.0 s 440 Hz; cue2 "toneB" 1.0 s 880 Hz
//  two-tones.wav  cue1 "two_tones" 1.0 s: first 0.5 s 440 Hz, then 0.5 s 880 Hz
//  ramp.wav       cue1 "ramp" 1.0 s 440 Hz, amplitude linearly ramps 0.01 -> 0.50

const fs = require("node:fs");
const path = require("node:path");
const { writeWavCues } = require("../../../cuesampler.js");

const SR = 44100;
const AMP = 0.35;

function writeWav(file, seconds, sampleAt) {
    const frames = Math.round(SR * seconds);
    const data = Buffer.alloc(frames * 4);
    for (let i = 0; i < frames; i++) {
        const v = Math.max(-1, Math.min(1, sampleAt(i / SR, i)));
        const s = Math.round(v * 32767);
        data.writeInt16LE(s, i * 4);
        data.writeInt16LE(s, i * 4 + 2);
    }
    const hdr = Buffer.alloc(44);
    hdr.write("RIFF", 0, "ascii");
    hdr.writeUInt32LE(36 + data.length, 4);
    hdr.write("WAVE", 8, "ascii");
    hdr.write("fmt ", 12, "ascii");
    hdr.writeUInt32LE(16, 16);
    hdr.writeUInt16LE(1, 20); // PCM
    hdr.writeUInt16LE(2, 22); // stereo
    hdr.writeUInt32LE(SR, 24);
    hdr.writeUInt32LE(SR * 4, 28);
    hdr.writeUInt16LE(4, 32);
    hdr.writeUInt16LE(16, 34);
    hdr.write("data", 36, "ascii");
    hdr.writeUInt32LE(data.length, 40);
    fs.writeFileSync(file, Buffer.concat([hdr, data]));
}

const sine = (freq, amp = AMP) => (t) => amp * Math.sin(2 * Math.PI * freq * t);

function main() {
    const here = __dirname;
    const oneSec = SR;

    // tones.wav: two one-second cues, different pitches
    {
        const file = path.join(here, "tones.wav");
        writeWav(file, 2, (t) => (t < 1 ? sine(440)(t) : sine(880)(t)));
        writeWavCues(file, [
            { label: "toneA", startSample: 0, endSample: oneSec },
            { label: "toneB", startSample: oneSec, endSample: 2 * oneSec },
        ]);
        console.log("wrote", file);
    }

    // two-tones.wav: one cue, 440 Hz then 880 Hz (direction detectable)
    {
        const file = path.join(here, "two-tones.wav");
        writeWav(file, 1, (t) => (t < 0.5 ? sine(440)(t) : sine(880)(t)));
        writeWavCues(file, [{ label: "two_tones", startSample: 0, endSample: oneSec }]);
        console.log("wrote", file);
    }

    // ramp.wav: one cue, quiet to loud
    {
        const file = path.join(here, "ramp.wav");
        const dur = 1.0;
        writeWav(file, dur, (t) => (0.01 + 0.49 * (t / dur)) * Math.sin(2 * Math.PI * 440 * t));
        writeWavCues(file, [{ label: "ramp", startSample: 0, endSample: oneSec }]);
        console.log("wrote", file);
    }
}

main();
