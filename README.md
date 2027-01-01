# m4l-devices — repozytorium-hub device'ów Max for Live

Kolekcja urządzeń Max for Live (Ableton Live 12 Suite). Każdy device jest osobnym,
wersjonowanym repozytorium Git, a to repozytorium grupuje je jako **submoduły Git**
w folderze `devices/` i przechowuje wspólne narzędzia oraz prototypy.

## Struktura

```
m4l-devices/                          # hub: README, narzędzia, wskaźniki submodułów
├─ README.md                          # ten plik: konwencje i szybki start
├─ .gitignore
├─ .gitmodules                        # devices/<Nazwa> → ../<Nazwa>.git
├─ devices/
│  ├─ CueSampler/                     # submoduł → gyerosaski/CueSampler
│  ├─ Metamorphosis/                  # submoduł → gyerosaski/Metamorphosis
│  └─ ReMixturTrautonium/             # submoduł → gyerosaski/ReMixturTrautonium
├─ prototypes/
│  └─ ThemeTile/                      # style tile: native-first + theme-following v8ui hero (nie device produkcyjny)
│     ├─ build_theme_tile.py          # generator .amxd/.maxpat + --install do User Library
│     ├─ theme_tile_hero.js           # v8ui/mgraphics: wykres filtru czytający dynamiczne kolory Live
│     ├─ ThemeTile.amxd / .maxpat     # produkt buildu
│     ├─ screenshots/                 # dark.png, light.png, infoview.png (dowód z Live 12.4.17)
│     └─ README.md
├─ shared/
│  └─ js/
│     └─ live-ui/                      # wspólny UI kit dokumentacji (canvas/LCD/kontrolki DOM/zoom/font)
│        ├─ live-ui-theme.js           # paleta natywnych kontrolek Live 12 + LCD
│        ├─ live-ui-draw.js            # prymitywy Canvas 2D + drawDial/drawMenu/drawTab/drawToggle/...
│        ├─ live-ui-display.js         # LCD: well, siatka, nuty, playhead, stopka
│        ├─ live-ui-device.js          # LiveUI.Device (skalowanie, zoom, overlay, tooltip) + Tooltip
│        ├─ live-ui.css, fonts.css, fonts/  # style repliki + osadzony Roboto (Apache 2.0)
│        ├─ example.html, README.md    # minimalny przykład i API
│        └─ test_live_ui.js            # testy jednostkowe pakietu (Node)
├─ tools/
│  ├─ build_all.py                    # buduje wszystkie devices/*/build_device.py
│  ├─ test_all.py                     # shared/**/test_*.js + sync_live_ui --check + devices/*/test_*.js
│  ├─ sync_live_ui.py                 # kopiuje shared/js/live-ui do docs/vendor/live-ui w device'ach (+ --check)
│  └─ test_live.py                    # uruchamia devices/*/tests/live/*-check.js w działającym Live
```

Każde repozytorium device'a ma w katalogu głównym swoją zawartość (`<Nazwa>.amxd`,
`build_device.py`, JS, testy, dokumentację, `.gitignore`) i własną historię. Hub wskazuje
konkretny commit każdego submodułu, więc klon huba daje powtarzalny zestaw wersji.
Na GitHubie wpisy w `devices/` prowadzą do repozytoriów device'ów — ich zawartości nie
przegląda się w drzewie huba, wyszukiwanie kodu huba ich nie obejmuje, a ZIP huba nie
zawiera plików submodułów.

## Klonowanie i aktualizacja

```powershell
# nowy klon razem z device'ami
git clone --recurse-submodules https://github.com/gyerosaski/m4l-devices.git
cd m4l-devices

# istniejący klon bez pobranych submodułów
git submodule update --init --recursive

# opcjonalnie: submoduły aktualizują się przy pull/checkout
git config submodule.recurse true
```

Po sklonowaniu huba device'y leżą w `devices/<Nazwa>/` i można je budować oraz testować
z katalogu huba. Można też sklonować wyłącznie repozytorium wybranego device'a:

```powershell
git clone https://github.com/gyerosaski/CueSampler.git
```

Testy w Live korzystają z forka harnessu:
`D:\repozytoria\ableton-live-test-harness` → https://github.com/gyerosaski/ableton-live-test-harness
(patrz `docs/windows.md` w forku). Dev buildy: `python devices\CueSampler\build_device.py --dev`
(`CueSampler YYYY.MM.DD.N.amxd`, ignorowane w repo CueSamplera).

Wspólne moduły trafiają do `shared/python/` lub `shared/js/`. Pamiętaj: pliki
`node.script`/`jsui` ładowane przez Live **muszą leżeć w tym samym folderze co `.amxd`** —
więc device ma być samowystarczalny, a wspólny kod albo się importuje/dołącza przy buildzie,
albo jest duplikowany świadomie.

### `shared/js/live-ui/` — wspólny UI kit interaktywnej dokumentacji

Pakiet do replik paneli urządzeń Live 12 na Canvas 2D (paleta, `drawDial`, `drawMenu`,
`drawTab`, `drawToggle`, LCD: well/siatka/nuty/playhead/stopka, `LiveUI.Device` z
przezroczystymi kontrolkami DOM, zoomem, skalowaniem do szerokości wzorca i tooltipami
oraz `LiveUI.Tooltip`). Szczegóły API i przykład: [`shared/js/live-ui/README.md`](shared/js/live-ui/README.md).
Device'y są osobnymi repo, więc ich dokumentacja dostaje **vendored kopię** w
`docs/vendor/live-ui/` (działa offline i na GitHub Pages):

```powershell
python tools\sync_live_ui.py Metamorphosis   # shared/js/live-ui → devices/Metamorphosis/docs/vendor/live-ui
python tools\sync_live_ui.py --check         # kontrola rozjazdu (uruchamiana też przez tools/test_all.py)
```

Nowy konsument: dopisz wpis w `CONSUMERS` w `tools/sync_live_ui.py`, zsynchronizuj i dołącz
`vendor/live-ui/fonts.css`, `live-ui.css` oraz skrypty `live-ui-theme/draw/display/device.js`
w `docs/index.html`. W vendored kopii nie edytuj plików — zmieniaj `shared/js/live-ui/` i synchronizuj.

## Devices

| Device | Opis | Dokumentacja |
|---|---|---|
| **CueSampler** | Instrument M4L: gra cue pointy z chunków `cue ` + `LIST(adtl)` WAV padami MIDI lub klikiem po waveformie; edycja granic z zapisem do WAV; inspektor cue (Trigger/Gate, Fade In/Out, Reverse, Pitch, Pitch alg, Quality, Gain) w stylu natywnych urządzeń Live 12; parametry Live z podpowiedziami w Info View + okno POP-OUT. | [CueSampler/README.md](https://github.com/gyerosaski/CueSampler#readme) |
| **Metamorphosis** | MIDI Effect M4L: arpeggiator inspirowany procesami addytywnymi i fazowymi Philipa Glassa — drabina z akordu, dodawanie/odejmowanie aktywnych nut (Start→Target co Evolve Bars), dwa głosy A/B i dryf fazy B (Drift Steps co Drift Bars); 22 parametry Live z polskimi adnotacjami Info View (`annotation_name` + `annotation`), `Rate Mode` (Straight/Triplet/Dotted) i 12 kształtów `Shape` dla każdego głosu — w tym wielodźwiękowy `Block` — dodanych na podstawie analizy nagrań *Metamorphosis*. UI w stylu natywnych urządzeń Live 12. 12 natywnych presetów `.adv` (`01 Pulse Trill`…`12 Glass Finale`) w `presets/` z generatorem `build_presets.py` i testem. Interaktywna dokumentacja z symulatorem, kalkulatorem kroku i podglądami procesu, konturów, dryfu i rytmu: [docs/index.html](https://github.com/gyerosaski/Metamorphosis/blob/main/docs/index.html); analiza MIDI: [docs/analiza_midi_glass.md](https://github.com/gyerosaski/Metamorphosis/blob/main/docs/analiza_midi_glass.md). | [Metamorphosis/README.md](https://github.com/gyerosaski/Metamorphosis#readme) |
| **ReMixturTrautonium** | Instrument M4L: nowy instrument subharmoniczny w `gen~` bazujący na oryginalnym Mixturtrautonium Oskara Sali, wtyczce Neumixturtrautonium (SynthEdit, 2005) i innych źródłach (m.in. frequency shifter SSB Sali, Osmose MPE/Touché, temperamenty); nie jest kopią 1:1 żadnego z nich — świadomie upraszcza i rozwija wzorce. Synteza subharmoniczna (4 kanały + oscylator pomocniczy z detune Frequenz 0–12 ct), 2 głosy z trybami Polifonia 2 / Legato / Mono, 3 banki podziałów I/II/III przełączane kółkiem modulacji CC1 lub menu Bank, Nachbar (dodatkowe strojenie kanału 4 w centach per bank), wibrato automatyczne 2–8 Hz z obwiednią Atak/Release i presetami I/II/III, Osmose MPE per głos (bend/press/slide per głos, kanał 1 MIDI legacy), modulacje S/R (Sustain/Release z Osmose Press/Slide, Velocity, CC1/2/4/11 i osi Touché CC16–CC19), 2× SVF na kanał na wspólnej szynie 2× oversampling (Pitch, Rezonans z kalibrowanym Q(r), limiter i bezpieczna samooscylacja, tryby HP→BP/LP/BR/Bypass, wygładzanie 10 ms) + RJ_Swarf, temperament (Root + 11 stopni w centach + presety: Pitagorejski, Średniotonowy 1/4, Just intonation, Werckmeister III, Kirnberger III, Maqam Rast), v1.2: oscylatory per kanał/aux Saw/Sine/Ramp/Triangle/Pulse (polyBLEP/polyBLAMP, Pulse Width, Phase Mod + PM Depth, slew), charakter analogowy (dryf, saturacja, szum tła), WaveShaper z odzyskanej krzywej + Drive, zegar ADSR z Live (1/4…1/64), zewnętrzna modulacja FS Mod, taby Miks/Filtry/Gra/Stroj/S-R/Oscyl, obwiednia ADSR, frequency shifter SSB (Shift/Fine/Mix/Mod./Rate); 109 kontrolek Live (70 diali + 37 menu + 1 toggle + 1 tab) z polskimi adnotacjami Info View, 16 presetów fabrycznych. Interaktywne diagramy przepływu sygnału (urządzenie, wzorzec VST, instrument fizyczny): [docs/przeplyw_sygnalu.html](https://github.com/gyerosaski/ReMixturTrautonium/blob/main/docs/przeplyw_sygnalu.html). | [ReMixturTrautonium/README.md](https://github.com/gyerosaski/ReMixturTrautonium#readme) |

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
   `D:\repozytoria\m4l-devices\devices\CueSampler` (submoduł w hubie) albo katalog
   samodzielnego klonu repo `CueSampler`.
   (Jeśli wcześniej dodałeś stary folder główny z plikami bezpośrednio w `m4l\`,
   usuń go/wskaż nową ścieżkę.)
2. Przeciągnij `CueSampler.amxd` z Browsera na ścieżkę **MIDI**.
3. Dalej wg [CueSampler/README.md](https://github.com/gyerosaski/CueSampler#readme)
   (dropfile, pady, inspektor).

Po zmianie `build_device.py` przebuduj device i przeciągnij `.amxd` z Browsera ponownie.
Po zmianie samego JS wystarczy nowa instancja device'a (np. duplikat Ctrl+D) lub reload
(przycisk RELOAD / `script reload` — szczegóły w README device'a).

## Build i testy

Wymagania: Python 3, Node.js (testy), Ableton Live 12 Suite (Max for Live + Node for Max).
W hubie polecenia działają po zainicjowaniu submodułów; jeśli device'y nie są pobrane,
`tools/*.py` wypiszą podpowiedź `git submodule update --init --recursive`.

```powershell
# w hubie: wszystkie device'y
python tools/build_all.py

# tylko wybrane (nazwa folderu z devices/)
python tools/build_all.py CueSampler

# pojedynczy device w hubie
cd devices\CueSampler
python build_device.py

# lub w samodzielnym repo CueSampler
python build_device.py

# testy
python tools/test_all.py
python tools/test_all.py CueSampler
node devices\CueSampler\test_cuesampler.js
```

`build_all.py` uruchamia `build_device.py` z katalogu roboczego ustawionego na folder
device'a; generator zawsze pisze pliki obok siebie (`Path(__file__).resolve().parent`),
więc wynikiem są `.amxd`/`.maxpat` w katalogu device'a (w hubie `devices/<Nazwa>/`).

## Praca nad device'em

- Zmiany w urządzeniu rób w jego repozytorium: w hubie to katalog
  `devices/<Nazwa>/`, samodzielnie np. `git clone https://github.com/gyerosaski/CueSampler.git`.
- Najpierw commit i push w repo device'a, potem commit zaktualizowanego wskaźnika
  w hubie (`git add devices/<Nazwa>`). Hub nie może wskazywać commita, którego nie ma
  na zdalnym repo device'a.
- `git pull` w hubie z włączonym `submodule.recurse` pobiera też nowe commity device'ów;
  bez tej opcji użyj `git pull --recurse-submodules`.
- Każde repo device'a ma własne branche, tagi, PR-y i Releases. Wersjonuj device
  tagiem w jego repo; hub może być tagowany jako zestawienie konkretnych wersji.
- Zmiana wspólna dla kilku device'ów wymaga commitów w każdym z nich i aktualizacji
  wskaźników w hubie. Wspólne skrypty (`tools/`) i prototypy nadal zmieniasz tylko w hubie.

## Konwencja nowego device'a

1. Utwórz osobne repozytorium `gyerosaski/<Nazwa>` (PascalCase, np. `GrainLooper`)
   z zawartością device'a w katalogu głównym i wypchnij `main`.
2. Dodaj je jako submoduł w hubie pod `devices/<Nazwa>/`:

   ```powershell
   git submodule add -b main ../<Nazwa>.git devices/<Nazwa>
   ```

3. Pliki w repo device'a:
   - `<Nazwa>.amxd` + `<Nazwa>.maxpat` — generowane przez `build_device.py`,
   - `build_device.py` — źródło patchera (hardcoded JSON, pisze do `HERE`),
   - pliki JS (`*.js`) używane przez `node.script` / `jsui` — **w tym samym folderze**,
   - `test_<nazwa>.js` — testy headless, jeśli logika siedzi w Node (eksportuj czyste
     funkcje z głównego JS, jak w `cuesampler.js`); test uruchamiany przez `node`,
   - `.gitignore` — lokalne artefakty (buildy dev, logi, `__pycache__`),
   - `README.md` — co robi, pliki, instalacja/użycie, komunikaty, znane ograniczenia;
     w nagłówku link do repo i do tego huba.
4. `build_device.py`:
   - ścieżki tylko względem `Path(__file__).resolve().parent`, zero ścieżek absolutnych,
   - na końcu sensowna walidacja wygenerowanego patchera (numery outletów/inletów,
     duplikaty id, zagnieżdżone subpatchery — jak w CueSampler),
   - `python build_device.py` ma działać z dowolnego katalogu.
5. **Device view w Live ma stałą wysokość 169 px** (nie skaluje się i nie przewija się) —
   wszystko w prezentacji root patchera musi mieć `y + h <= 168`; większe UI umieszczaj
   w oknie pływającym (POP-OUT) zamiast pod spodem.
6. Pamiętaj o ograniczeniach runtime'u Maxa w Live:
   - `jsui`/`js` nie mają `String.padStart` ani nowszych API (formatuj ręcznie),
   - obiekt `samplerate~` nie istnieje (użyj np. `sig~ 1000` → `mstosamps~`),
   - w `loadbang`/`live.thisdevice` nie wysyłaj `front` do `thispatcher`, jeśli nie chcesz
     otwierać okna przy starcie urządzenia.
7. Unikaj kolizji nazw urządzeń/parametrów między device'ami; wewnątrz patchera
   `s`/`r` z prefiksem `#0` są bezpieczne dla wielu instancji.
8. Zaktualizuj tabelę w tym README i zacommituj w hubie wskaźnik nowego submodułu.

## .gitignore

Hub ignoruje tylko `*.tmp`, `__pycache__/`, `*.pyc` i `.idea/`. Reguły specyficzne dla
device'ów są w ich repozytoriach — np. CueSampler ignoruje buildy dev
(`CueSampler 2*.amxd` / `.maxpat`), logi `tests/live/logs/` i stary format sidecara
`*.cues.json`.
