# m4l-devices — repozytorium device'ów Max for Live

Kolekcja urządzeń Max for Live (Ableton Live 12 Suite). Każdy device to samodzielny,
wersjonowany folder pod `devices/`, z własnym generatorem patchera, testami (jeśli jest
logika Node) i dokumentacją.

## Struktura

```
m4l-devices/
├─ README.md                         # ten plik: konwencje i szybki start
├─ .gitignore
├─ devices/
│  └─ CueSampler/                    # jeden device = jeden folder
│     ├─ CueSampler.amxd             # urządzenie (produkt buildu)
│     ├─ CueSampler.maxpat           # ten sam patcher do debugowania w Max (produkt buildu)
│     ├─ build_device.py             # generator .amxd/.maxpat z kodu (Python 3)
│     ├─ cuesampler.js               # Node for Max (logika, parsowanie, zapis WAV, stan)
│     ├─ cueview.js                  # jsui/mgraphics (waveform, regiony, playhead)
│     ├─ cuesampler_ui.js            # jsui/mgraphics (tło Drift, podpisy, wartości, lista cue POP-OUT)
│     ├─ test_cuesampler.js          # testy headless logiki Node (node test_cuesampler.js)
│     ├─ tests/live/                 # testy w Ableton Live (harness fork na Windows)
│     │  ├─ cuesampler-check.js      # nagrywa audio Post FX i sprawdza Trigger/Gate/Fade/Reverse/Pitch/Pitchshift~
│     │  ├─ README.md                # wymagania, instalacja Remote Script, uruchomienie
│     │  └─ fixtures/                # deterministiczne WAV + make_fixtures.js
│     └─ README.md                   # dokumentacja device'a: funkcje, użycie, komunikaty
├─ prototypes/
│  └─ ThemeTile/                     # style tile: native-first + theme-following v8ui hero (nie device produkcyjny)
│     ├─ build_theme_tile.py         # generator .amxd/.maxpat + --install do User Library
│     ├─ theme_tile_hero.js          # v8ui/mgraphics: wykres filtru czytający dynamiczne kolory Live
│     ├─ ThemeTile.amxd / .maxpat    # produkt buildu
│     ├─ screenshots/                # dark.png, light.png, infoview.png (dowód z Live 12.4.17)
│     └─ README.md
├─ tools/
│  ├─ build_all.py                   # buduje wszystkie devices/*/build_device.py
│  ├─ test_all.py                    # uruchamia wszystkie devices/*/test_*.js
│  └─ test_live.py                   # uruchamia devices/*/tests/live/*-check.js w działającym Live
```

Testy w Live korzystają z forka harnessu:
`D:\repozytoria\ableton-live-test-harness` → https://github.com/gyerosaski/ableton-live-test-harness
(patrz `docs/windows.md` w forku). Dev buildy: `python devices\CueSampler\build_device.py --dev`
(`CueSampler YYYY.MM.DD.N.amxd`, ignorowane w gicie).

Przyszłe wspólne moduły (jeśli będą potrzebne) trafiają do `shared/python/` lub
`shared/js/`. Pamiętaj: pliki `node.script`/`jsui` ładowane przez Live **muszą leżeć
w tym samym folderze co `.amxd`** — więc device ma być samowystarczalny, a wspólny kod
albo się importuje/dołącza przy buildzie, albo jest duplikowany świadomie.

## Devices

| Device | Opis | Dokumentacja |
|---|---|---|
| **CueSampler** | Instrument M4L: gra cue pointy z chunków `cue ` + `LIST(adtl)` WAV padami MIDI lub klikiem po waveformie; edycja granic z zapisem do WAV; inspektor cue (Trigger/Gate, Fade In/Out, Reverse, Pitch, Pitch alg, Quality, Gain) w stylu natywnych urządzeń Live 12; parametry Live z podpowiedziami w Info View + okno POP-OUT. | [devices/CueSampler/README.md](devices/CueSampler/README.md) |
| **Metamorphosis** | MIDI Effect M4L: arpeggiator inspirowany procesami addytywnymi i fazowymi Philipa Glassa — drabina z akordu, dodawanie/odejmowanie aktywnych nut (Start→Target co Evolve Bars), dwa głosy A/B i dryf fazy B (Drift Steps co Drift Bars); 22 parametry Live z polskimi adnotacjami Info View (`annotation_name` + `annotation`), `Rate Mode` (Straight/Triplet/Dotted) i 12 kształtów `Shape` dla każdego głosu — w tym wielodźwiękowy `Block` — dodanych na podstawie analizy nagrań *Metamorphosis*. UI w stylu natywnych urządzeń Live 12. 12 natywnych presetów `.adv` (`01 Pulse Trill`…`12 Glass Finale`) w `presets/` z generatorem `build_presets.py` i testem. Interaktywna dokumentacja z symulatorem, kalkulatorem kroku i podglądami procesu, konturów, dryfu i rytmu: [devices/Metamorphosis/docs/index.html](devices/Metamorphosis/docs/index.html); analiza MIDI: [devices/Metamorphosis/docs/analiza_midi_glass.md](devices/Metamorphosis/docs/analiza_midi_glass.md). | [devices/Metamorphosis/README.md](devices/Metamorphosis/README.md) |
| **ReMixturTrautonium** | Instrument M4L: nowy instrument subharmoniczny w `gen~` bazujący na oryginalnym Mixturtrautonium Oskara Sali, wtyczce Neumixturtrautonium (SynthEdit, 2005) i innych źródłach (m.in. frequency shifter SSB Sali, Osmose MPE/Touché, temperamenty); nie jest kopią 1:1 żadnego z nich — świadomie upraszcza i rozwija wzorce. Synteza subharmoniczna (4 kanały + oscylator pomocniczy z detune Frequenz 0–12 ct), 2 głosy z trybami Polifonia 2 / Legato / Mono, 3 banki podziałów I/II/III przełączane kółkiem modulacji CC1 lub menu Bank, Nachbar (dodatkowe strojenie kanału 4 w centach per bank), wibrato automatyczne 2–8 Hz z obwiednią Atak/Release i presetami I/II/III, Osmose MPE per głos (bend/press/slide per głos, kanał 1 MIDI legacy), modulacje S/R (Sustain/Release z Osmose Press/Slide, Velocity, CC1/2/4/11 i osi Touché CC16–CC19), 2× SVF na kanał na wspólnej szynie 2× oversampling (Pitch, Rezonans z kalibrowanym Q(r), limiter i bezpieczna samooscylacja, tryby HP→BP/LP/BR/Bypass, wygładzanie 10 ms) + RJ_Swarf, temperament (Root + 11 stopni w centach + presety: Pitagorejski, Średniotonowy 1/4, Just intonation, Werckmeister III, Kirnberger III, Maqam Rast), v1.2: oscylatory per kanał/aux Saw/Sine/Ramp/Triangle/Pulse (polyBLEP/polyBLAMP, Pulse Width, Phase Mod + PM Depth, slew), charakter analogowy (dryf, saturacja, szum tła), WaveShaper z odzyskanej krzywej + Drive, zegar ADSR z Live (1/4…1/64), zewnętrzna modulacja FS Mod, taby Miks/Filtry/Gra/Stroj/S-R/Oscyl, obwiednia ADSR, frequency shifter SSB (Shift/Fine/Mix/Mod./Rate); 109 kontrolek Live (70 diali + 37 menu + 1 toggle + 1 tab) z polskimi adnotacjami Info View, 16 presetów fabrycznych. Interaktywne diagramy przepływu sygnału (urządzenie, wzorzec VST, instrument fizyczny): [devices/ReMixturTrautonium/docs/przeplyw_sygnalu.html](devices/ReMixturTrautonium/docs/przeplyw_sygnalu.html). | [devices/ReMixturTrautonium/README.md](devices/ReMixturTrautonium/README.md) |

## Prototypy i kierunek UI

- **[prototypes/ThemeTile](prototypes/ThemeTile/README.md)** — działający w Live 12.4.17 style tile nowego kierunku:
  natywne kontrolki `live.*` z natywnymi etykietami/wartościami/jednostkami i motywem Live,
  plus jeden wykres `v8ui` czytający dynamiczne kolory (`max.getcolor`). Sprawdzone w motywie
  ciemnym i jasnym, z realnym klikiem, Info View i reakcją wykresu na parametry.
  To wzorzec dla kolejnych zmian UI (m.in. Metamorphosis, CueSampler, ReMixturTrautonium).

```powershell
python prototypes\ThemeTile\build_theme_tile.py --install
```

Zasady i checklisty dla nowych UI znajdują się w skillu `max-for-live-design-principles`
(`SKILL.md`, `references/theme-tokens-live12.md`, `layout-grammar.md`, `hero-v8ui.md`,
`review-protocol.md`) oraz w skrypcie `scripts/audit_amxd.py`:

```powershell
python "$env:USERPROFILE\.config\opencode\skills\max-for-live-design-principles\scripts\audit_amxd.py" prototypes\ThemeTile\ThemeTile.amxd --native-first
```

## Szybki start w Live

1. Live: **Places → Add Folder** i wskaż folder **konkretnego device'a**, np.
   `D:\repozytoria\m4l-devices\devices\CueSampler`.
   (Jeśli wcześniej dodałeś stary folder główny z plikami bezpośrednio w `m4l\`,
   usuń go/wskaż nową ścieżkę.)
2. Przeciągnij `CueSampler.amxd` z Browsera na ścieżkę **MIDI**.
3. Dalej wg [devices/CueSampler/README.md](devices/CueSampler/README.md) (dropfile, pady, inspektor).

Po zmianie `build_device.py` przebuduj device i przeciągnij `.amxd` z Browsera ponownie.
Po zmianie samego JS wystarczy nowa instancja device'a (np. duplikat Ctrl+D) lub reload
(przycisk RELOAD / `script reload` — szczegóły w README device'a).

## Build i testy

Wymagania: Python 3, Node.js (testy), Ableton Live 12 Suite (Max for Live + Node for Max).

```powershell
# wszystkie device'y
python tools/build_all.py

# tylko wybrane (nazwa folderu z devices/)
python tools/build_all.py CueSampler

# pojedynczy device bezpośrednio
cd devices\CueSampler
python build_device.py

# testy
python tools/test_all.py
python tools/test_all.py CueSampler
node devices\CueSampler\test_cuesampler.js
```

`build_all.py` uruchamia `build_device.py` z katalogu roboczego ustawionego na folder
device'a; generator zawsze pisze pliki obok siebie (`Path(__file__).resolve().parent`),
więc wynikiem są `.amxd`/`.maxpat` w `devices/<Nazwa>/`.

## Konwencja nowego device'a

1. Utwórz `devices/<Nazwa>/` (PascalCase, np. `devices/GrainLooper/`).
2. Pliki:
   - `<Nazwa>.amxd` + `<Nazwa>.maxpat` — generowane przez `build_device.py`,
   - `build_device.py` — źródło patchera (hardcoded JSON, pisze do `HERE`),
   - pliki JS (`*.js`) używane przez `node.script` / `jsui` — **w tym samym folderze**,
   - `test_<nazwa>.js` — testy headless, jeśli logika siedzi w Node (eksportuj czyste
     funkcje z głównego JS, jak w `cuesampler.js`); test uruchamiany przez `node`,
   - `README.md` — co robi, pliki, instalacja/użycie, komunikaty, znane ograniczenia.
3. `build_device.py`:
   - ścieżki tylko względem `Path(__file__).resolve().parent`, zero ścieżek absolutnych,
   - na końcu sensowna walidacja wygenerowanego patchera (numery outletów/inletów,
     duplikaty id, zagnieżdżone subpatchery — jak w CueSampler),
   - `python build_device.py` ma działać z dowolnego katalogu.
4. **Device view w Live ma stałą wysokość 169 px** (nie skaluje się i nie przewija się) —
   wszystko w prezentacji root patchera musi mieć `y + h <= 168`; większe UI umieszczaj
   w oknie pływającym (POP-OUT) zamiast pod spodem.
5. Pamiętaj o ograniczeniach runtime'u Maxa w Live:
   - `jsui`/`js` nie mają `String.padStart` ani nowszych API (formatuj ręcznie),
   - obiekt `samplerate~` nie istnieje (użyj np. `sig~ 1000` → `mstosamps~`),
   - w `loadbang`/`live.thisdevice` nie wysyłaj `front` do `thispatcher`, jeśli nie chcesz
     otwierać okna przy starcie urządzenia.
6. Unikaj kolizji nazw urządzeń/parametrów między device'ami; wewnątrz patchera
   `s`/`r` z prefiksem `#0` są bezpieczne dla wielu instancji.
5. Aktualizuj tabelę w tym README po dodaniu device'a.

## .gitignore

Ignorowane: `*.tmp`, `__pycache__/`, `*.pyc`, `.idea/`, `*.cues.json` (stary format
sidecara, już nieużywany przez CueSampler).
