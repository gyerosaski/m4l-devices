# ReMixturTrautonium (v1.1)

**ReMixturTrautonium to nowy instrument Max for Live** (`.amxd`, chunk `iiii`) zbudowany na
ideach i rozwiązaniach zaczerpniętych z trzech grup źródeł:

- **historycznego Mixturtrautonium Oskara Sali** (1948–1952) — zasada master + cztery
  subharmoniczne, mixture/banki podziałów, rezonatory formantowe, oscylator pomocniczy;
- **wtyczki Neumixturtrautonium** (Rick Jelliffe, 2005; SynthEdit 1.x, VST 2, 32-bit) —
  architektura syntezy, zakresy parametrów, presety fabryczne, analiza grafu i DLL
  (etapy A i B; zob. [`docs/reverse_engineering_vst.md`](docs/reverse_engineering_vst.md)
  oraz raporty w `analysis/`);
- **innych źródeł** — m.in. frequency shifter SSB Sali (1965), opracowania muzealne
  i techniczne o Trautonium/Mixturtrautonium oraz autorskie rozwiązania dostosowane
  do Live 12 (Osmose MPE, Touché, CC, temperamenty, tryby gry, modulacje S/R).

**Nie jest kopią, portem ani wierną reimplementacją 1:1 żadnego z tych źródeł.**
Świadomie wybiera, upraszcza, rozwija i zmienia ich elementy, a część funkcji (m.in.
temperamenty, S/R, MPE, presety wibrata, frequency shifter SSB) jest autorska. Kod DSP
(`gen~`/genexpr) i UI (`jsui`/mgraphics) napisano od zera na podstawie analizy wzorca;
urządzenie nie zawiera kodu ani zasobów binarnych wtyczki.

> **Terminologia w dalszej części dokumentu:** „wzorzec VST” lub „wtyczka” oznacza
> Neumixturtrautonium (2005), a „oryginał historyczny” — Mixturtrautonium Sali.
> Określenia „oryginalny”/„oryginału” przy parametrach i presetach odnoszą się do
> wzorca VST 2005, chyba że wyraźnie wskazano inaczej; nie oznaczają celu
> odwzorowania 1:1.

## Co zawiera v1.1 (etap C + frequency shifter SSB)

- **Bez pogłosu** — pogłos usunięty z DSP, UI i listy parametrów (decyzja projektowa);
  `UD-REVERB.SEM` pominięty w analizie.
- **Filtry za wzorcem VST (2× SV Filter na kanał)** — filtr 2: Hi Pass → wejście
  filtra 1; filtr 1: Band Pass → `Pan`; wspólna szyna wejściowa (suma 4 oscylatorów
  subharmonicznych + aux). Sterowanie za wzorcem VST: **Pitch** −1…9 V (1 V/okt), **Rezonans**
  0…9,7 V, **Tryb** Formant/Follow. Wzór cutoffu (autorski, nie kopia tabel DLL):
  `clamp(Pitch + Follow·ton, 1…8,5) − 0,5 V`, `f = 440·2^(cv−5)·2^(mslide−0,5)`;
  Formant = stały cutoff, Follow = cutoff podąża za tonem.
- **RJ_Swarf** — po każdym oscylatorze (4 kanały + aux) półpróbkowy averager
  `(in[n]+in[n−1])/2` dla Pitch>0,6 V (0,5–0,6 V blend, <0,5 V przelot), zgodnie z analizą wzorca.
- **Wysokość kanałów za wzorcem VST**: `f_kanał = f0 / (2·dzielnik)` (stała −1 V z grafu),
  oscylator pomocniczy `f_aux = f0·2^(Frequenz/1200)` i **Aux Mix** 0…8 V (domyślnie 7,26 V).
- **Nachbar** — kanał 4, 3 banki, zakres **0…−240 ct** (suwaki wzorca VST 0…−0,2 V), sumowany
  z `log2(dzielnika)` przed odjęciem.
- **Wibrato** — 2–8 Hz (6,0 Hz), głębokość 0–100 ct, Atak/Release 0–12 s, preset I/II/III.
- **Obwiednia** — ADSR z 5 suwakami oraz **drugi ADSR bramkowy** (A0, D5, S10, R0) i suwak
  **Gate/ADSR Mix** (`GateOrADSRMix` −2…+5 V, X-Mix liniowy); **Aftertouch** i **Modulation**
  (0…10 V) dodają do Sustain (razem z S/R); Velocity skaluje głośność.
- **Strojenie i gra** — `Transp.` ±24 st, **Fine ±100 ct**, **Portamento 0…10 V** (→ 0–2 s),
  **Oktawa** −1/0/+1 (Tuner), **Tryb gry** (Polifonia 2 / Legato / Mono), **Priorytet mono**
  Off/Low/High/Last, **Retrigger** w Legato. Zostajemy przy 2 głosach.
- **Frequency shifter SSB** (zamiast dawnego pitch shiftera Delay+rampy+X-Mix) — para
  kwadraturowa I/Q z 6+6 sekcjami all-pass na kanał, modulator `I·cos − Q·sin`, LPF
  wejściowy 15 kHz (2-pole), HP 15 Hz na mokrej ścieżce, LFO swobodnie biegnący i miks
  liniowy. Parametry: **Shift** −5000…+3000 Hz, **Fine** −100…+100 Hz, **Mix** 0…100%
  (0% = O/sucho, 50% = O+U, 100% = U/przesunięty), **Mod.** 0…500 Hz, **Rate**
  0,05…10 Hz. Tabele all-pass dla 44,1/48/88,2/96/192 kHz (dla innych temp wybierana
  najbliższa); tłumienie niepożądanej wstęgi ≥ 43 dB w 80 Hz–16 kHz i ≥ 56 dB w 30–80 Hz
  (44,1 kHz), latencja toru mokrego ~0,35 ms przy 1 kHz; `Mix=0%` nie dodaje latencji.
  **Breaking change:** stare parametry `psamt`/`psmix`/`psmod`/`pspm`/`psfreq` usunięte
  bez mapowania; stare sesje `.als` tracą ustawienia pitch shiftera, a shifter startuje
  w bypassie (Mix 0%).
- **16 fabrycznych presetów wtyczki Neumixturtrautonium** (Morton, Josef, Ryuichi, Zippy, N-S_strings_I,
  N-S_strings2_II, N-S_strange_I, N-S_sadStrings_I, N-S_organ_I, N-S_far theremin_II,
  N-S_metallo, N-S_cello_III, Telstar, deMille, Velvet Bassoon, Plucked) — dane z
  `analysis/se1_control_presets.json` i `se1_patchmanager.json`; menu `Preset` wczytuje
  dzielniki 3 banków, Pitch/Rezonans/Pan/Mix kanałów, Nachbar, Aux, wibrato, ADSR,
  ekspresję, master i poziom. Presety 16–127 zignorowane (decyzja). Frequency shifter nie
  ma pól w presetach — po wczytaniu presetu pozostaje w bieżącym stanie (domyślnie bypass).
- **Zachowane z v0.9**: 2 głosy i tryby gry, temperament (Root + 11 stopni ±50 ct + 7 presetów),
  modulacje S/R (S Mod/R Mod, źródła Osmose/Touché/CC/velocity), Osmose bend/press/slide,
  banki I/II/III (menu + CC1), 2 głosy, polskie Info View na każdej kontrolce.

### Taby (5 stron)

`Strona` (`live.tab`): **Miks** (kanały, Nachbar, Pomocniczy, Strojenie, Wibrato,
Obwiednia, Frequency shifter, Wyjście, Stan, Bank), **Filtry** (4 panele: Pitch, Rezonans,
Tryb Follow/Formant), **Gra** (Tryb gry, Oktawa, Priorytet mono, Retrigger + opis),
**Strój** (11 gałek temperamentu, Root, Preset stroju, Preset fabryczny 16),
**S/R** (S Mod/R Mod + źródła, Aftertouch, Modulacja, Gate/ADSR Mix + opis).

### Parametry Live (83 kontrolki: 55 diali + 26 menu + 1 toggle + 1 tab; 84 z `Device On`)

| Grupa | Parametry |
|---|---|
| Kanał 1–4 (banki) | `K1..K4 Podz I`, `K1..K4 Podz II`, `K1..K4 Podz III` (menu `1:1`…`1:20`) |
| Kanał 1–4 (miks) | `K1..K4 Mix` (0–100%), `K1..K4 Pan` (−100…100) |
| Filtry 1–4 | `K1..K4 Pitch` (−1…9 V), `K1..K4 Rezon.` (0…9,7 V), `K1..K4 Tryb` (`Formant`/`Follow`) |
| Nachbar | `Nachbar I`, `Nachbar II`, `Nachbar III` (−240…0 ct) |
| Oscylator pomocniczy | `Aux Frequenz` (0–12 ct, 4,8), `Aux Mix` (0–8 V, 7,26) |
| Strojenie | `Transp.` (±24 st), `Fine` (±100 ct), `Portam.` (0–10 V) |
| Wibrato | `Wibrato` (0–100 ct), `Wibr. tempo` (2–8 Hz), `Wibr. atak`, `Wibr. rel.` (0–100%), `Wibr. preset` (I/II/III) |
| Obwiednia | `Atak`, `Decay`, `Sustain`, `Release`, `Velocity` (0–100%) |
| Frequency shifter | `Frequency Shifter Shift` (`Shift`, −5000…+3000 Hz), `Frequency Shifter Fine` (`Fine`, −100…+100 Hz), `Frequency Shifter Mix` (`Mix`, 0–100%), `Frequency Shifter LFO Depth` (`Mod.`, 0–500 Hz), `Frequency Shifter LFO Rate` (`Rate`, 0,05–10 Hz) |
| Wyjście / Bank | `Poziom` (0–100%), `Bank` (I/II/III) |
| Gra | `Tryb gry` (Polifonia 2/Legato/Mono), `Oktawa` (−1/0/+1), `Priorytet` (Off/Low/High/Last), `Retrigger` (toggle) |
| Temperament / Presety | `T I`…`T XI` (±50 ct), `Root` (C…B), `Preset stroju` (7), `Preset` (16 fabrycznych) |
| S/R i ekspresja | `S Mod`, `R Mod` (0–100%), `Źr. S Mod`, `Źr. R Mod` (12 źródeł), `Aftertouch` (0–10 V), `Modulacja` (0–10 V), `Gate/ADSR` (−2…+5 V) |
| Strona | `Strona` (tab: Miks/Filtry/Gra/Stroj/S/R) |

Wszystkie kontrolki mają polskie `annotation_name` + `annotation` (Info View), brak `hint`;
`live.dial` mają jawne `needlemode` 1/2 i `dialcolor=akcent`, `fgdialcolor=#4c4c4c`.

## Pliki

| Plik | Opis |
|---|---|
| `build_device.py` | generator `.amxd`/`.maxpat` (Python 3, bez zależności) |
| `gen_core.genexpr` | kod DSP: 2 głosy, 4 kanały + aux, RJ_Swarf, 2× SVF/kanał, ADSR + gate mix, frequency shifter SSB (I/Q all-pass) |
| `remixturtrautonium_ui.js` | panel `jsui` (mgraphics): tło, panele, podpisy, wartości, 5 stron |
| `osmose_mpe.js` | parser MIDI: bend/pressure/CC74 aktywnej nuty + CC1/2/4/11/16–19 |
| `poly_voices.js` | alokacja 2 głosów, Legato/Mono, priorytet mono, Retrigger |
| `factory_presets.json` | 16 fabrycznych presetów (mapowanie na parametry device) |
| `ReMixturTrautonium.amxd` / `ReMixturTrautonium.maxpat` | produkty buildu |
| `docs/reverse_engineering_vst.md` | scalone kluczowe ustalenia reverse engineeringu wzorca VST (etapy A i B): graf SE1, architektura, algorytmy `RJ_Swarf`/`RJ_Temper`/`CLOCK2`, MIDI learn, moduły DLL, dane presetowe, mapa różnic |
| `docs/przeplyw_sygnalu.html` | **interaktywne diagramy przepływu sygnału** (samodzielna strona HTML/SVG/JS, offline): ReMixturTrautonium v1.1, wtyczka Neumixturtrautonium (VST 2005) i fizyczne Mixturtrautonium Sali — klikalne bloki i połączenia, śledzenie tras, warstwy, opisy źródeł oraz symulator częstotliwości/cutoffów |
| `docs/analiza_mixturtrautonium.md` | analiza porównawcza: historyczne Mixturtrautonium Sali a ReMixturTrautonium (opis v0.9 z zaznaczonymi zmianami v1.1; pełny stan v1.1 — README) |
| `docs/plan_frequency_shifter_ssb.md` | plan wdrożenia i kryteria frequency shiftera SSB |
| `screenshots/01_live_device.png` … `05_sr.png` | zrzuty stron z v0.9 (do odświeżenia; brak panelu `Frequency shifter`) |
| `analysis/` | etap A: netlista SE1, piny modułów, dane presetowe; etap B: raport deasemblacji SEM, `sem_findings.json`; `fs_reference.py` + `fs_design.md`: model referencyjny i wyniki frequency shiftera SSB |

Przebudowa:

```powershell
python D:\repozytoria\m4l-devices\devices\ReMixturTrautonium\build_device.py
```

Po buildzie skopiuj `ReMixturTrautonium.amxd`, `remixturtrautonium_ui.js`, `osmose_mpe.js`,
`poly_voices.js` (oraz opcjonalnie `factory_presets.json`) do
`Documents\Ableton\User Library\Presets\Instruments\Max Instrument\ReMixturTrautonium\`.

## Interaktywne diagramy przepływu sygnału

Otwórz [`docs/przeplyw_sygnalu.html`](docs/przeplyw_sygnalu.html) w przeglądarce (plik jest samodzielny, działa offline, bez zależności zewnętrznych). Strona ma trzy zakładki:

- **01 · ReMixturTrautonium v1.1** — pełny tor urządzenia: MIDI/MPE/CC → `poly_voices.js`/`osmose_mpe.js` → `gen~` (pitch i temperament, master, 4 kanały + aux z `RJ_Swarf`, wspólna szyna, 2× SVF na kanał, miks/pan, ADSR + bramka, suma głosów) → frequency shifter SSB (LPF, para I/Q, modulator z LFO, HP, miks O/U/O+U) → wyjście stereo;
- **02 · Neumixturtrautonium (VST 2005)** — rekonstrukcja grafu SE1: N0001 (szyna wysokości), N0002 (bramka/obwiednia), N0003 (wspólna szyna filtrów), N0004 (banki), oscylatory DLL → `RJ_Swarf` → `WaveShaper` → 2× SV Filter → `Pan` → `VCA` → `UD-Reverb` → `Delay2`/HP/„Pitch Shifter” → wyjście, a także `RJ_Temper`, wibrato, `BPM Clock V2`, `MIDI ControlMeister` i tory martwe;
- **03 · Mixturtrautonium Sali (1948–1952)** — tor jednego bandmanualu (×2 niezależnie): master na tyratronie → synchronizacja z patentu Sali → 4 generatory subharmoniczne `f/n` → poziomy → wspólna suma (także `Neben-Oszillator` i szum) → 4 filtry formantowe BP/LP → `Kanal-Verstärker` (nacisk) → `Summen-Verstärker` (pedał) → wyjście, plus `Schlagwerk`, metronom/`Abklinggerät` i zewnętrzny `Tonumsetzer TU1` (frequency shifter, 1965).

Kliknięcie bloku lub linii podświetla trasę w górę i w dół strumienia i pokazuje w panelu obok rolę, wzory, różnice wobec innych warstw oraz linki do plików źródłowych. Przełączniki warstw ukrywają sterowanie, dodatki lub tor martwy; przyciski powiększenia i „Dopasuj” zmieniają skalę diagramu. Symulator pod diagramem liczy na żywo częstotliwości (master, kanały, Aux, Nachbar) i cutoffy filtrów (dla urządzenia; wg wzorów z `gen_core.genexpr`) albo wartości poglądowe dla VST i instrumentu fizycznego; **nie generuje dźwięku**.

## Instalacja i użycie

1. W Live: Browser → User Library → Presets → Instruments → Max Instrument → ReMixturTrautonium;
   przeciągnij na ścieżkę **MIDI**.
2. Graj nutami MIDI. Menu `I`, `II`, `III` w panelach kanałów ustawiają dzielniki w trzech
   bankach; `Bank` (lub CC1) wybiera bank. `Nachbar` obniża kanał 4 o 0…−240 ct w banku.
3. Strona **Filtry**: `Pitch` w woltach (1 V/okt), `Rezonans` w woltach, `Tryb` Follow/Formant.
4. Strona **Gra**: tryb gry, Oktawa, Priorytet mono, Retrigger.
5. Strona **Strój**: `Preset` (16 fabrycznych) lub `Preset stroju` (temperamenty) + Root/gałki.
6. Strona **S/R**: S Mod / R Mod + źródła (Osmose, Touché, CC), Aftertouch/Modulacja/GateADSR.
7. Osmose: podłącz portem 1 (play), w Live MIDI From = Osmose Port 1; w Osmose preset „mpe”
   (lub legacy single-channel). Patch ma `is_mpe = 1`.
8. Touché: standalone wysyła CC16–CC19 (dostępne jako źródła S/R).
9. Menu presetów (`Preset`, `Preset stroju`, `Wibr. preset`) mają wpis `—` (indeks 0) jako stan
   początkowy i pokazują nazwę wybranego presetu. Wyjście menu jest bramkowane przez 100 ms
   po starcie urządzenia (`thisdevice → delay 100 → message 1 → gate`), więc wczytanie projektu
   nie nadpisuje wykręconych parametrów presetem (np. „Morton”). Ponowny wybór tego samego
   presetu wymaga zmiany pozycji menu (jak w każdym `live.menu`).

## Weryfikacja v1.1

- `python build_device.py`: walidacja OK — **55 diali + 26 menu + 1 toggle + 1 tab = 83
  kontrolki** (83 parametry Live + `Device On` = 84), polskie adnotacje, `needlemode`/kolory,
  spójność patchlines, 16× komunikaty presetów, brak `psamt`/`psmix`/`psmod`/`pspm`/`psfreq`
  w parametrach, `genexpr` i presetach, obecność nowych 5 parametrów.
- `python analysis/fs_reference.py`: **ALL PASS** — testy referencyjne DSP dla 44,1/48/88,2/
  96/192 kHz: tłumienie niepożądanej wstęgi 43–50 dB w 80 Hz–16 kHz i 56–59 dB w 30–80 Hz,
  testy 1 kHz ±200 Hz, odbicia −1200 Hz, 200+400 Hz → 600+800 Hz, Fine/clamp, Mix 0/50/100%,
  brak DC, LFO, headroom. Szczegóły i tabele: `analysis/fs_design.md`.
- Live 12.4.17 (Windows): testy urządzenia (ładowanie, widoczność i zapis parametrów `fshift`,
  `ffine`, `fmix`, `fmod`, `frate`, wczytanie presetów 0–15, UI 100%/125%, FFT na wyjściu,
  automatyzacja, pomiar latencji) oznaczono jako **ręczne do wykonania** — poniżej lista
  kontrolna; wcześniejsze testy v1.0 (84 parametry, brak błędów kompilacji `gen~`/`js`)
  dotyczyły poprzedniego toru pitch shiftera. Skrypt referencyjny oraz walidacja builda
  przeszły bez błędów.

### Ręczna lista kontrolna w Live (v1.1)

1. Wczytaj `ReMixturTrautonium.amxd` w Live 12 i sprawdź 84 parametry (w tym 5 z `Frequency Shifter`).
2. Wczytaj kolejno presety 0–15: brak błędów, frequency shifter pozostaje w bypassie.
3. Strona **Miks**: tytuł `Frequency shifter`, podpisy `Shift/Fine/Mix/Mod./Rate`, wartości
   mieszczą się w 230 px przy 100% i 125%.
4. Audio: 1 kHz + Shift +200 Hz → prążek 1,2 kHz (Mix 100%); Shift −200 Hz → 800 Hz;
   Mix 0% identyfikacja sucha; automatyzacja Shift/Mix bez trzasków; brak DC.
5. Pomiar latencji mokrej ścieżki (impuls) i potwierdzenie 0 dodatkowej latencji przy Mix 0%.

## Znane ograniczenia v1.1 / co pozostało

- **Oscillator**: nadal tylko piła polyBLEP (bez menu waveform/PW/Sync/Phase Mod/PM Depth/
  Gibbs/Anti-Alias i szumów ze wzorca VST). Flagi z etapu B opisane, nie wszystkie wdrożone.
- **SV Filter**: 2× SVF/kanał i wejścia Pitch/Resonance/Follow ze wzorca VST są wdrożone, ale
  zamiast tabel 512-wpisów i tabeli limitu rezonansu stosuję wzór `440·2^(cv−5)` oraz
  `Q = 0,5·100^r` — bez wiernego kopiowania kerneli DLL.
- **WaveShaper (Ctl_WaveShape)** z grafu nie jest zastosowany w torze audio (pominięty;
  krzywa presetowa z `CPatchManager` nie jest nakładana).
- **Frequency shifter SSB**: para all-pass 6+6 sekcji zamiast podwójnej heterodynacji z
  filtrem kwarcowym; dokładność fazy 90° i tłumienie wstęgi spełniają kryteria w
  30 Hz–16 kHz, a poniżej 30 Hz błąd rośnie. Opóźnienie grupowe rośnie na niskich
  częstotliwościach (Hilbert: ~8,5 ms przy 30 Hz, ~3,8 ms przy 80 Hz, ~0,34 ms przy 1 kHz).
  Wspierane sample rate: 44,1/48/88,2/96/192 kHz (dla innych wybierana najbliższa tabela).
  **Breaking change:** parametry `psamt`, `psmix`, `psmod`, `pspm`, `psfreq` usunięte bez
  migracji na `fshift`/`ffine`/`fmix`/`fmod`/`frate`; stare sesje `.als` wymagają ponownego
  ustawienia efektu. Modulacja zewnętrzna (MPE/CC) frequency shiftera nie jest wdrożona —
  dostępny jest tylko wewnętrzny LFO.
- **Presety**: pierwsze 16 fabrycznych; 16–127 zignorowane. Temperament, typy kontrolerów
  i frequency shifter nie są częścią danych presetowych (zostają bieżące; shifter domyślnie
  w bypassie). Pola starego pitch shiftera usunięto z presetów.
- **MIDI learn / matryca kontrolerów** (`MIDI ControlMeister A/B`, wybór typu kontrolera):
  brak wewnętrznego learn — używaj Live MIDI Map; źródła S/R i Aftertouch/Modulacja są
  wybierane menu.
- **BPM Clock V2 / retrigger zegarowy**: odłożony (decyzja); ADSR bramkowany wyłącznie nutą
  (plus Retrigger w Legato).
- **MPE per głos**: bend/pressure/slide dotyczą aktywnej nuty i są wspólne dla 2 głosów
  (brak niezależnego bendu per głos przy dwóch trzymanych klawiszach).
- **Aux Frequenz** detunuje tylko oscylator pomocniczy (w grafie wzorca VST suwak wpięty
  był w całą szynę pitch — świadoma różnica).
- **Kanał 1 – kwirk wzorca VST**: graf wtyczki ma P2 filtra #2564 podłączone do sieci
  Volume/Clipper; w device wszystkie kanały mają spójny rezonans (nie kopiuję błędu).
- **Postać czasów**: ADSR i wibrato używają skal procentowych→ms (jak w v0.9), a nie
  dosłownych napięć 0…10 V z firmware wzorca VST; Portamento ma skalę 0…10 V → 0–2 s.
- **Screenshots** w `screenshots/` pochodzą z v0.9 — do odświeżenia po testach UI w Live
  (w tym zrzut strony **Miks** z panelem `Frequency shifter`).
- **Pogłos**: usunięty z urządzenia (decyzja); nie ma `UD-Reverb` ani Delay2 w torze pogłosu.

## Reverse engineering wzorca VST (etapy A/B)

Scalone kluczowe ustalenia z analizy wtyczki Neumixturtrautonium znajdują się w
[`docs/reverse_engineering_vst.md`](docs/reverse_engineering_vst.md). Pełne raporty i dane
źródłowe: `analysis/stageA_report.md`, `analysis/stageB_report.md`, `analysis/sem_findings.json`
oraz pliki `analysis/se1_*.json` / `analysis/se1_*.py`.

Najważniejsze ustalenia:

- **Graf SE1 (etap A):** 3779 uchwytów, 2605 gniazd, 751 linii (735 sygnałowych + 16 GUI),
  135 modułów `CUG`, 446 sieci, 0 nierozwiązanych referencji. Największe sieci: N0001 (115,
  szyna wysokości), N0002 (48, gate/obwiednia), N0003 (25, wspólne wejście 8 filtrów SV),
  N0004 (22, wybór banku). Wyjścia wielu modułów na jednej sieci sumują się.
- **Tor główny wzorca:** 4 kanały subharmoniczne + aux → `Oscillator → RJ_Swarf →
  Ctl_WaveShape → wspólna szyna N0003` → 2× SV Filter na kanał (filtr 1 Hi Pass → filtr 2
  Band Pass → `Pan`). Cutoff: `clamp(Pitch + Follow/Formant, 1…8,5) − 0,5 V`. Wysokość kanału:
  `Pitch_bus − log2(n) − 1 V` (przy 1 V/okt `f0/(2n)`), Nachbar 0…−240 ct per bank, Aux Mix
  0…8 V (domyślnie 7,26 V). `Aux Frequenz` 0…12 ct jest w oryginale wpięty w całą szynę pitch
  (w urządzeniu świadomie tylko w oscylator pomocniczy).
- **Głos i ekspresja:** `MidiToCV` (Bend Range 12, Mono Mode, Retrigger, Portamento, priorytet
  Off/Low/High/Last), ADSR #1251 + drugi ADSR bramkowy #1814 + X-Mix `GateOrADSRMix`
  −2…+5 V; Aftertouch i Modulacja dodają do Sustain; Velocity i Volume skalują Overall Level;
  wibrato 2…8 Hz z obwiednią ADSR; `Expression` i `Release Mod` mają w grafie martwe,
  niepodłączone wejścia. `BPM Clock V2` + `AND Gate` bramkują ADSR zegarem (w urządzeniu
  odłożone).
- **RJ_Swarf (etap B):** dla Pitch > 0,6 V dwupunktowy averager
  `(in+prev)/2`; < 0,5 V przelot; 0,5–0,6 V crossfade; pin `Wake` nieużywany w DSP, brak resetu
  na bramce. Wdrożony w urządzeniu po każdym z 5 oscylatorów.
- **RJ_Temper (etap B):** kwantyzowany indeks z `frac(Input·10)·24 + 2·Root`, korekta
  `deg·0.08341667/1024` V (≈ 0,098 ct/jednostkę, maks. ≈ ±2 ct), błąd parzystości pól; sentinel
  −20 V. Nie portowany 1:1 — urządzenie ma autorski, ciągły temperament centowy.
- **CLOCK2 / MIDI learn (etap B):** `Synthedit BPM Clock V2` (`Pulse Out`, `Bar Start`,
  `Tempo Out`, `Transport Run`, `Pulse Divide` 64…1) → AND Gate → ADSR; `MIDI ControlMeister
  A/B` + `SE MIDI Automator` to learn CC z zapisem do `%s\%s\MIDIControllers.txt`. Oba
  mechanizmy nie są wdrożone (Live MIDI Map i źródła S/R zastępują learn; clock odłożony).
- **Moduły wbudowane DLL (etap B):** `Oscillator` — 10 pinów, 7 przebiegów + szumy, PW, Sync,
  Phase Mod/PM Depth, Freq Scale, Gibbs, Anti-Alias, ~16 kerneli; `SV Filter` — 8 pinów,
  4 wyjścia LP/HP/BP/BR, 2 integratory, tabela cutoffu 512 wpisów, tabela limitu rezonansu,
  4 kernele; `ADSR` — 7 pinów, 4 kernele, scheduler, bufor int16; `X-Mix` — 5 pinów, 3 prawa
  fade; `Delay2` — 6 pinów, opóźnienie do 10 s, użyty w pitch shifterze i torze po pogłosie.
- **Pitch shifter i pogłos (etap A):** „Pitch Shifter” w VST to 4× `Delay2` + 2× `Ideal Ramp`
  + X-Mix (delayowy, nie frequency shifter Sali; w grafie widoczne podejrzane połączenia);
  w v1.1 zastąpiony frequency shifterem SSB. `UD-Reverb` (Size/Width/Damp/Reverb Mix) wraz
  z siecią Delay2/1-Pole-HP/X-Mix pominięty; pogłos usunięty z urządzenia.
- **Presety:** 128 nazw, 87 kontrolek (pierwsze 16 wpisów tablic zróżnicowane, dalsze bloki
  stałe), 5 banków WaveShapera (pierwsze 8 wpisów każdego z tą samą krzywą), `Patch Mem - List B`
  (pierwsze 16 niezerowe). Urządzenie używa presetów 0–15 (`factory_presets.json`).
