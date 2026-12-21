# CueSampler — in-Live checks (Windows)

`cuesampler-check.js` records CueSampler's audio (Post FX) in Ableton Live and asserts
frequency / timing / level behaviour through the real device. It uses the Windows-portable
fork of the harness:
`D:\repozytoria\ableton-live-test-harness` (https://github.com/gyerosaski/ableton-live-test-harness,
see its `docs/windows.md`).

## One-time setup

1. Install the Remote Script and enable it in Live (quit Live first):

   ```powershell
   cd D:\repozytoria\ableton-live-test-harness
   node harness/install-remote-win32.js
   ```

   Start Live → **Settings → Link, Tempo & MIDI** → one Control Surface slot = **AbletonOSC**,
   Input/Output = None. Check: `node harness/doctor.js` (or at least `cli.js ping`).

2. Add the CueSampler folder to Live Places (with Live quit):

   ```powershell
   node D:\repozytoria\ableton-live-test-harness\harness\add-place.js D:\repozytoria\m4l-devices\devices\CueSampler
   ```

3. Build the dev variant (adds hidden Live parameters `TestFixture`, `TestSelect`, `TestEdit`
   and the UDP test hook; release `CueSampler.amxd` stays untouched):

   ```powershell
   python devices\CueSampler\build_device.py --dev
   ```

   It writes `CueSampler YYYY.MM.DD.N.amxd` next to `cuesampler.js` (needed so Max finds the
   JS); dev builds are gitignored.

4. Fixtures (`tones.wav`, `two-tones.wav`, `ramp.wav`) are committed; regenerate with:

   ```powershell
   node devices\CueSampler\tests\live\fixtures\make_fixtures.js
   ```

## Run

Live open on any disposable set (the check creates `cuesampler-under-test` +
`cuesampler-record`, replaces the trigger clip per case, records Post FX into the audio track
for 4 beats at 120 BPM, then deletes them; no audio is monitored — Main is irrelevant).

```powershell
python tools\test_live.py CueSampler
# or
$env:LIVE_HARNESS="D:\repozytoria\ableton-live-test-harness\harness"
node devices\CueSampler\tests\live\cuesampler-check.js
```

Flags: `--keep` kopiuje nagrania do `%TEMP%\cuesampler-live-recordings` do wglądu.

Uwagi Windows (zweryfikowane na Live 12.4.17):

- Załadowanie instrumentu M4L automatycznie uzbraja jego track MIDI — check rozbraja go
  przed `recordArrangement`.
- Live blokuje plik nagrania (`EBUSY`) aż do usunięcia tracku nagrywającego, dlatego check
  najpierw nagrywa wszystkie przypadki, potem usuwa tracki i dopiero czyta/analizuje WAV-y.
- LOM zwraca **long names** parametrów (`Cue Mode`, `Test Fixture`, ...), nie krótkie nazwy.
- `plugsync~` 6. outlet w Live 12.4.17 zwraca BPM bezpośrednio (nie samples/beat jak w
  referencji) — `cuesampler.js` wykrywa oba warianty; tempo jest cyklicznie odświeżane
  (`speedlim 1000`), niezależnie od tego czy transport gra.
- Dev build kopiuje fixture'y do `%TEMP%\cuesampler-dev-fixtures` przed załadowaniem, żeby
  edycje regionów w testach (`Test Edit`: 1 = split, 2 = delete selected, 3 = merge,
  4 = rename selected to `Refren — żółć`, 5 = append & select pitch variant, 6 = remove
  selected pitch variant) nie modyfikowały plików w repo.
- Warianty w testach: domyślny trigger clip to krótka nuta 60 (C3); przypadki wariantów
  podmieniają klip na trzymany klawisz wariantu (np. 73 = `C#4`, wariant 2 dla N ≤ 12) +
  nutę regionu (60) z opóźnieniem, bo modyfikator działa tylko „wciśnięty przed padem”.
  Klip jest usuwany i tworzony od nowa dla każdego przypadku (`/live/track/delete_clip` +
  `placeClip`).

## Cases

| Case | Assertion (recording, channel 0) |
|---|---|
| Trigger | short note still plays whole cue1 (440 Hz, energy at 0.7 s) |
| Gate, Fade Out 0 | energy stops right after note-off (125 ms) |
| Gate, Fade Out 400 | release tail audible during release; silent after ~525 ms + tolerance |
| Pitch +12 st | frequency doubles (440→880 Hz) and duration halves (0.5 s) — varispeed |
| Pitch variant 2 (`Test Edit 5`, `Cue Pitch` 12; clip holds C#4 = 73, then C3 pad at 0.25 beat) | the same cue 1 plays at +12 st (880 Hz, 0.5 s); the held modifier key never produces sound; releasing it at 0.75 beat does not stop the note; region pads stay C3/C#3 |
| 2-variant cue without modifier (same setup, default clip: C3 only) | still plays variant 1 (440 Hz, full 1 s; late energy present) — a plain pad is always variant 1 |
| Pitchshift~ +12 st (`Pitch Algorithm` = 1, `Pitch Quality` = best) | frequency doubles for the whole 1 s cue (440→880 then 880→1760 Hz), no shortening; energy still present late; `quality best` message accepted without Max errors |
| Reverse (`two-tones.wav`) | 880 Hz first, then 440 Hz |
| Warp, 1 beat @ 120 BPM | 1 s cue squeezed to 0.5 s (varispeed 2×: 440→880, 880→1760 Hz) |
| Fade In 300 ms | first 100 ms clearly quieter than body |
| Fade Out 300 ms | last part clearly quieter than body |
| Split + delete left (`two-tones.wav`) | after split at 500 ms and deleting cue 1, the remaining right region becomes cue 1 (note 60) and plays only 880 Hz for 0.5 s |
| Split + merge boundary (`two-tones.wav`) | merging at the shared 500 ms boundary restores one 1 s cue (440 Hz then 880 Hz) on note 60 |
| Rename selected region (`ramp.wav`) | `Test Edit 4` normalizes the typed label to `Refren — żółć`, writes it to the temp WAV `labl`/`ltxt` (verified by parsing it), keeps cue geometry and playback energy |
| Log guard | no new `error` Max messages mentioning jsui/cuesampler/cueview/mfl_device |

## Not covered here

- Saving/reopening the project (`pattrstorage` state) — needs save/reopen automation, which
  is macOS-only in the upstream harness.
- POP-OUT window / inspector clicks / visual layout — needs GUI automation (macOS-only
  `device-ui.js` upstream). The test hook calls `selectCue()` directly instead of clicking
  the waveform, and `Test Edit` calls the same core helpers as double-click add/split/merge,
  DEL, rename and pitch-variant add/remove (it does not exercise jsui `ondblclick`, the
  editable `textedit` name fields, the `SET`/`SET NAME`/`DEL`/`DELETE CUE`/`PITCH PADS`
  buttons, or the cursor hit-testing).
- Numpad variant modifiers (`[key]`/`[keyup]`) — M4L only receives computer keystrokes while
  the device or POP-OUT patcher window has keyboard focus, so the test drives the MIDI variant
  block instead (note 73 in the trigger clip). Check the numpad by hand after clicking the
  device: hold 1..9/0/./+ (NumLock on) and press a MIDI/keyboard region pad; POP-OUT has its
  own `pop-key`/`pop-keyup` for when the detached window is focused.

Strukturę edycji regionów (split, scalanie, usuwanie, limity, zmiana nazwy, roundtrip WAV
i stanu projektu) sprawdza też `test_cuesampler.js` (headless).
