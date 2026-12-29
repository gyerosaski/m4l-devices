# Reverse engineering wzorca VST Neumixturtrautonium — kluczowe ustalenia

**Dokument:** `devices/ReMixturTrautonium/docs/reverse_engineering_vst.md`  
**Dotyczy:** wtyczki **Neumixturtrautonium** (Rick Jelliffe, 2005; SynthEdit 1.x, VST 2, 32-bit) —
wzorca architektury i parametrów dla ReMixturTrautonium.  
**Zakres:** scalone najważniejsze wyniki etapów A i B. Pełne raporty i dane źródłowe znajdują się
w [`../analysis/stageA_report.md`](../analysis/stageA_report.md),
[`../analysis/stageB_report.md`](../analysis/stageB_report.md) oraz
[`../analysis/sem_findings.json`](../analysis/sem_findings.json).

> **Clean-room.** Analiza służyła wyłącznie do odtworzenia architektury, zakresów parametrów,
> zachowania algorytmów i danych presetowych. Urządzenie `ReMixturTrautonium` nie zawiera kodu
> ani zasobów binarnych wtyczki. Świadome różnice i decyzje projektowe opisuje
> [`../README.md`](../README.md). `UD-REVERB.SEM` został pominięty decyzją o usunięciu pogłosu
> z urządzenia.
>
> **Stan wdrożenia:** notki „W urządzeniu” poniżej opisują stan **v1.2** (po Etapach 1–3:
> oscylatory i barwa, filtry SVF 2× oversampling z limiterem i trybami, MPE per głos, zegar
> ADSR z Live, zewnętrzna modulacja FS); ustalenia o samym wzorcu VST (2005) są historyczne
> i niezmienione. Changelog: [`changelog_v1.2.md`](changelog_v1.2.md).

---

## 1. Metoda i źródła analizy

- **Etap A — graf SynthEdit 1.x.** Zdekodowany dokument `SE1_decoded.bin` (poza repozytorium,
  w `%TEMP%\opencode\neumixturt`) przetworzono skryptami
  [`../analysis/se1_walk.py`](../analysis/se1_walk.py) i
  [`../analysis/se1_netlist.py`](../analysis/se1_netlist.py). Wynikiem są
  [`se1_netlist.json`](../analysis/se1_netlist.json),
  [`se1_netlist.txt`](../analysis/se1_netlist.txt),
  [`se1_module_params.json`](../analysis/se1_module_params.json),
  [`se1_control_presets.json`](../analysis/se1_control_presets.json),
  [`se1_patchmanager.json`](../analysis/se1_patchmanager.json) i
  [`se1_patch_names.json`](../analysis/se1_patch_names.json).
- **Tabele pinów wbudowanych modułów** odczytano z kodu rejestracji modułów w sekcji `.rdata`
  `Neumixturtrautonium.dll`.
- **Etap B — deasemblacja SEM i DLL** (capstone 32-bit, x87, bez symboli; pliki `.SEP` 32-bit PE):
  `RJ_SWARF.SEP`, `RJ_TEMPER.SEP`, `CLOCK2.SEP`, `MIDICONTROLMEISTER_A.SEP`,
  `MIDICONTROLMEISTER_B.SEP`; z DLL prześledzono m.in. `Oscillator`, `SV Filter`, `ADSR`, `X-Mix`,
  `Delay2` oraz piny `Pan`, `VCA`, `Level Adj`, `Clipper`. Adresy w raportach są podane jako
  **RVA** w obrazie danego modułu (`VA − 0x10000000`).
- **Ograniczenia metody:** patrz sekcja 7. Nie wykonywano odsłuchów porównawczych wtyczki.

---

## 2. Etap A — graf SE1 i architektura wtyczki

### 2.1. Skala i model połączeń

- **3779 uchwytów**, **2605 gniazd (plugów)**, **751 linii `CLine2`**, **135 modułów `CUG`**,
  **0 nierozwiązanych referencji**.
- **751 linii** dzieli się na **735 sygnałowych** i **16 niesygnałowych** (listy, właściwości GUI,
  nazwy bitmap, pozycje animacji).
- **446 sieci** o rozkładzie rozmiarów:
  `2:360, 3:19, 4:33, 5:5, 6:19, 7:2, 9:1, 15:1, 21:2, 22:1, 25:1, 48:1, 115:1`.
- **1267 gniazd izolowanych** to statyczne parametry konfiguracyjne.
- Najważniejsze sieci globalne:
  - **N0001 (115 gniazd)** — szyna wysokości (`pitch bus`),
  - **N0002 (48)** — szyna bramki/obwiedni (`gate/wake`),
  - **N0003 (25)** — wspólne wejście ośmiu filtrów SV (wyjścia pięciu `WaveShaperów` + aux),
  - **N0004 (22)** — wybór aktywnego banku (Voltage To List → przełączniki).

Zasady semantyki przyjęte przy odtwarzaniu netlisty:

- pary `CPlugIO2` (`u64=0` ↔ `u64=1`) to jedno fizyczne gniazdo (pin kontenera ↔ lustrzany pin
  `IO Mod` wewnątrz kontenera);
- kontenery mają własne piny, a ich `CUG: IO Mod` piny lustrzane, dzięki czemu hierarchia
  Main → NeuMixtukTrautonium → … → kanały 1–4 jest przenikalna;
- w SynthEdit 1.x **wyjścia podłączone do tej samej sieci sumują się** (np. N0001 zbiera Tuner,
  Temper, wibrato, slider Aux, stałe 3 V i −5 V; N0005/N0006 to wspólne szyny L/P z czterech `Pan`);
- dla modułów legacy `Switch (Many->1)` / `Switch (1->Many)` obowiązuje konwencja
  `CPlugNameable` (nazwane wejścia/wyjścia).

### 2.2. Tor główny

**Cztery kanały subharmoniczne + oscylator pomocniczy:**

1. **Kanał:** **Oscillator** (P2=1 → Saw; dla kanałów P1=5, P7=5, P8=1, P9=1)
   → **RJ_Swarf** (P0 audio, P1 wake/gate z N0002, P2 pitch z N0001)
   → **Ctl_WaveShape** (P0 in, P1 out)
   → wspólna szyna **N0003** (`WaveShaper.P1` jest bezpośrednio w N0003).
2. **Aux**: `aUX Oscillator` (P0 z N0001, P2=1 Saw, P8=0, P9=1) → `RJ_Swarf #2174`
   → `WaveShaper #2172` (N0139) → **Level Adj #2107** (P0 = aux WaveShaper,
   P1 = slider `Input 2` = Aux Mix 0…8 V, w presecie 0 **7,26 V**) → N0003.
3. **Dwa SV Filter na kanał** (wszystkie osiem filtrów zasilane z N0003):
   - filtr 1 (P0 = N0003, P1 = cutoff N0055, P2 = Resonance) → wyjście **Hi Pass (P4)**
     → wejście P0 filtra 2;
   - filtr 2 (P1 = ten sam cutoff, P2 = Resonance) → wyjście **Band Pass (P5)** → `Pan.P0`.
   - **Cutoff obu filtrów:** `clamp(Pitch_slider + Follow/Formant, 1…8,5) − 0,5 V` (stała
     `Pitch = −0,5`). W trybie Follow przełącznik podaje szynę pitch N0001, w Formant — 0 V.
     Slider `Pitch` ma zakres −1…9 V i jest offsetsem cutoffu (Follow) albo stałą częstotliwością
     (Formant).
   - **Uwaga o kanale 1:** w grafie tylko filtr `#2461` dostaje `Resonance` z suwaka; P2 filtra
     `#2564` jest podłączone do sieci Volume/Clipper. Urządzenie nie kopiuje tej anomalii —
     wszystkie kanały mają spójny rezonans.
4. **Wysokość kanału:** 3 przełączniki `Switch (Many->1)` wybierają z 20 stałych
   `log2(1..20)` (0; 1; 1,58496; 2; …; 4,32193). Comba `Choice` wybierają dzielnik w banku
   I/II/III, `Switch #2517` wybiera aktywny bank na podstawie N0004 (P1 = `log2(n)`), wynik trafia
   do `Subtract #2531.Input2`, a `Oscillator.Pitch = Pitch_bus − log2(n) − 1 V`
   (stała `Input 2 = −1`). Przy 1 V/okt odpowiada to `f = f0 / (2·n)`; urządzenie używa wprost
   `f_kanał = f0 / (2·dzielnik)`.
5. **Nachbar (kanał 4):** 3 suwaki `Output` 0…−0,2 V = **0…−240 ct** (1 V/okt), wybierane bankiem
   przez `Switch #3732`, sumowane z `log2(n)` przed odjęciem.
6. **Pan i głośność:** `Pan` (6 pinów: Input, Pan, Left Out, Right Out, Volume, Fade Law):
   - pan −5 V (lewo) … +5 V (prawo),
   - `Volume = Volume_slider + clamp(Pitch_slider + Follow/Formant − osc_pitch, 0…4)`
     przez `Clipper #2558`,
   - P5 Fade Law = 1,
   - wyjścia P2/P3 → wspólne szyny **N0005 (L)** i **N0006 (R)**.

**Wibrato:**

- `lfOscillator` z P6 Freq Scale = 1 (1 V/kHz): suwak `Pitch` 0,002…0,008 V daje **2…8 Hz**;
  P2=0 (Sine), P8 Gibbs = 0.
- → `Level Adj #2117` (P1 = `Vib depth` 0…0,05 V)
- → `Level Adj #2170` (P1 = obwiednia `ADSR #2142`: Attack/Release z suwaków 0…12,
  Decay 5, Sustain 10, Overall 10, Gate = N0002).
- Wyjście jest sumowane na szynie wysokości N0001.

**Temperament i strojenie:**

- `MidiToCV.Pitch` → `RJ_Temper.P0` oraz bezpośrednio na N0001; `RJ_Temper.P14` (korekta)
  wraca na N0001.
- 12 comb `Root`, `IIb`, `II`, `IIIb`, `III`, `IV`, `Vb`, `V`, `VIb`, `VI`, `VIb` (duplikat
  etykiety), `VII` w `Scaling Container #829` → P2…P13.
- `Tuner`: `Switch Octave #715` (combo `Octave #781`, stałe −1/0/+1) → N0001;
  `Slider Fine #790` ±0,08333 V = **±100 ct** → N0001.
- Stałe na N0001: `Fixed Values #1249` (`Input = 3`, `filter bias = −5`); slider
  `Aux Pitch #2083` 0…0,01 V (0…12 ct) — w grafie wpina się w całą szynę pitch (urządzenie
  świadomie detunuje nim tylko oscylator pomocniczy).

**Aux Frequenz:** 0…0,01 V (0…12 ct). W grafie wtyczki leci na N0001 (całą szynę pitch);
w urządzeniu `Aux Frequenz` zmienia tylko `f_aux = f0·2^(Frequenz/1200)`.

### 2.3. Głos, obwiednie i ekspresja

- **MidiToCV #674** (11 pinów): MIDI In, Channel (−1), Bend Range (12), Gate, Pitch, Velocity,
  Aftertouch, Mono Mode (0), Retrigger (1), Portamento Time, Mono Note Priority (3 = Last;
  enum Off, Low, High, Last).
- **ADSR #1251 (główny, 7 pinów: Gate, Attack, Decay, Sustain, Release, Overall Level, Out):**
  - Attack/Decay/Release z suwaków;
  - Sustain ← #1372 + `Level Adj #1333` (Aftertouch CV × slider `Aftertouch`)
    + `Level Adj #1346` (Controllers P9 × slider `Modulation`);
  - Release ← #1360 + `Multiply #1311` (release × przełącznik `Release`/`Damp`);
  - Overall Level ← `Multiply #1431`: P0 = `Level Adj #1359` (Velocity CV × slider `Velocity`)
    + stałe 5 V; P1 = slider `Volume` 0…1,2;
  - P6 (Out) → `X-Mix #1227.P0`.
- **ADSR #1814 (drugi, bramkowy):** A0, D5, S10, R0, Overall 10 → `Level Adj #1813.P0`
  (P1 = N0045: velocity × volume × 5) → `X-Mix #1227.P1`.
- **X-Mix #1227:** Mix ← slider `GateOrADSRMix` **−2…+5 V**; wyjście P3 → N0002 razem z Gate
  z MidiToCV. N0002 steruje VCA #2067/#2069 (P1), `RJ_Swarf` (P1), `ADSR #2142` Gate,
  `ADSR #721` Gate i `AND Gate #1833`.
- **ADSR #721 (top-level):** A0, D0,05, S0, R0,05, Gate = N0002 → P6 → `Voice Combiner #727.P1`;
  P0 → `Multiply #728` (P1 = stała `release release = −0,8`) → `Switch #734 Damp` →
  N0009 → `Multiply #1311`, czyli wpływ na Release głównego ADSR.
- **AND Gate #1833** (P0 Output → Gate ADSR #1251 i #1814; wejścia: `BPM Clock V2 #1820.P0`,
  gate N0002, wolne) + `BPM Clock V2 #1820` + slider `Input #1835` (10…0) — bramkowanie
  ADSR rytmicznym zegarem.
- **Ścieżka ekspresji:** `Multiply #1444` (P0 = N0045, P1 = slider `Expression` 0…1) ma
  **niepodłączone P2** — tor martwy. Podobnie `Level Adj #1408` (`Release Mod`) ma
  niepodłączone P2; jedyny aktywny wpływ na Release to gałąź `Damp` z ADSR #721.

### 2.4. Wyjście, pogłos i pitch shifter w grafie

- **N0005/N0006** (suma Panów L/R) → `VCA #2067` (L) i `VCA #2069` (R), Volume z N0002
  → `UD-Reverb` P0/P1.
- **UD-Reverb** (`CPlugin`, 11 pinów): 0 In L, 1 In R, 2 Out L, 3 Out R, 4 Spare, 5 Size,
  6 Width, 7 Damp, 8 Reverb Mix, 9–10 konfiguracja. **Pominięty w analizie i usunięty
  z urządzenia** (decyzja projektowa).
- Za `UD-Reverb` (P2/P3) w grafie siedzi rozbudowany tor `Delay2`/`1 Pole HP`/`X-Mix`, a nie
  prosty pogłos kombinatoryczny:
  - `Delay2 #1052/#1797` (P3 = 1,0 s, P4 = 0/1, P5 = 0, P1 ← slider `Modulation` 0…10),
  - `1 Pole HP #1753/#1755` (P1 ← pusty slider `#1773` 1…4,4),
  - pętla `Delay2 #1727/#1731/#1743/#1747` (P3 = 0,1 s, P4 = 1) i `X-Mix #1735/#1741`
    (Mix ← `Oscillator #1618.P3`, Fade Law 0),
  - `X-Mix #1757/#1771` miesza ścieżkę mokrą z wyjściem reverbu (`Mix` ← slider `Mix` −5…+5)
    → wyjście kontenera `Ouput Container` do top-level `IO Mod` (L/R).
- **„Pitch Shifter” (`Container #1470`, w `Ouput Container`)** — zbudowany z:
  - 4× `Delay2` (P3 = 0,1 s, P4 = 1, P5 = 0) w dwóch parach `Ideal Ramp #1564` i `#1672`;
  - modulacja czasu opóźnień P1 (N0010) z `Multiply #1740/#1722`,
  - `Oscillator #1598/#1710` (Triangle) sterowane przez `Divide #1597/#1709`
    (P0 = N0007, P1 = slider `Input 2`),
  - `Level Adj #1723/#1724` (P1 = `Amount` 0…10,06),
  - `Oscillator #1618` (Triangle; P5 = `Phase Mod` 0…10; P7=10) → `Divide #1639` (P1=2),
    `Comparator #1737` (A=10, B=0) → `Multiply #1671/#1722`, `Divide #1669` (do kHz) → N0007,
  - `X-Mix #1735/#1741` (Fade Law 0) i `X-Mix #1757/#1771`.
  - **Ważne:** to nie jest frequency shifter Sali (SSB). To delayowy efekt wysokościowy
    z rampami i crossfade; w grafie widać też podejrzane okablowanie (np. obie linie pary
    mają ten sam sygnał i modulację, `Comparator #1737` porównuje stałe 10 V i 0 V, P1 pierwszej
    rampy jest niepodłączone). Szczegółowa analiza i różnica wobec SSB:
    [`analiza_mixturtrautonium.md`](analiza_mixturtrautonium.md), sekcja 4.5.
  - **W urządzeniu v1.1** zastąpiony rzeczywistym frequency shifterem SSB (para kwadraturowa
    I/Q all-pass); patrz [`plan_frequency_shifter_ssb.md`](plan_frequency_shifter_ssb.md)
    i [`../analysis/fs_design.md`](../analysis/fs_design.md).

### 2.5. Banki, selektory i MIDI

- **Banki:** 3 zestawy po 20 wartości `log2(1..20)`; combo `Choice` w kanałach wybierają
  wpis w banku; **N0004** (z `Voltage To List #2071`) wybiera aktywny bank.
- **`Switch (1->Many) #2072`** (Choice = N0004) steruje 3× `Ctl_LED` (LED banków); P1 jest
  podłączone do stałej 10 (LED).
- **MIDI:** `Midi to CV #674` + `Controllers #1304` (P0 MIDI In z N0008; P3/P4 z comb
  `Type #1312`/`#1422`; P8 → `Voltage To List #2071` → N0004; P9 → `Level Adj #1346`;
  P10 → `Level Adj #1408` z `Release Mod`; P11 wolne).
- **`Patch Select #693`** → MidiToCV P0 / Controllers P0; **`MIDI Automator #688`**
  z `MIDI ControlMeister A/B`; szczegóły w sekcji 3.4.
- **Piny wbudowane potwierdzone w DLL:** tabela w
  [`stageA_report.md`](../analysis/stageA_report.md), sekcja A.2 (Oscillator, SV Filter, ADSR,
  Delay2, X-Mix, Multiply/Subtract/Divide, Clipper, Comparator, Pan, 1 Pole HP, Level Adj,
  VCA, Voice Combiner, Voltage To List, Controllers, Midi to CV, Fixed Values, WaveShaper,
  RJ_Temper, RJ_Swarf, UD-Reverb, BPM Clock V2, MIDI ControlMeister, Ctl_Slider, Ctl_Combo,
  Switch).

### 2.6. Presety i dane odzyskane z wtyczki

- **128 nazw presetów** (`se1_patch_names.json`, `se1_patchmanager.json`). Pierwsze 16:
  Morton, Josef, Ryuichi, Zippy, N-S_strings_I, N-S_strings2_II, N-S_strange_I,
  N-S_sadStrings_I, N-S_organ_I, N-S_far theremin_II, N-S_metallo, N-S_cello_III, Telstar,
  deMille, Velvet Bassoon, Plucked. Od pozycji 16 w nazwach występują kopie/placeholdery
  (`(Copy …)` / `Patch N`).
- **87 kontrolek** w `se1_control_presets.json` (51 sliderów + 36 comb): 47 sliderów i 24 comba
  mają 128-wartościowe tablice `vals`; 4 slidery (`Portamento Time`, 2× `Input 2`, `Phase Mod`)
  i 12 comb temperamentu mają po 1 wartości. W tablicach **pierwsze 16 wpisów jest zróżnicowane**,
  kolejne bloki po 16 są stałe — stąd decyzja o wczytaniu tylko presetów 0–15.
- **5 banków WaveShapera** po 128 wpisów: w każdym banku pierwsze **8 wpisów** zawiera tę samą
  krzywą `(-5.0,-3.7)(-3.8,-3.5)(-2.5,-3.2)(-1.1,-2.8)(0.0,-2.5)(1.1,-1.7)(1.9,-0.6)(2.8,0.7)(3.4,2.0)(4.0,4.0)(5.0,5.0)`,
  pozostałe są puste. **W v1.2** ta krzywa (11 punktów) jest używana w torze audio po
  RJ_Swarf, po odjęciu wartości w zerze i normalizacji do `[−0,2…1,25]`, mieszana z sygnałem
  przez `Drive`; wybór jednego z 5 banków presetowych nie jest implementowany (banki mają
  identyczną krzywą w pierwszych 8 wpisach).
- **`Patch Mem - List B`**: 128×u16; pierwsze 16 wpisów niezerowych:
  `3,3,3,3,2,3,3,3,3,3,1,3,2,3,2,3`; reszta zerowa.
- **Konwersja do urządzenia:** [`../factory_presets.json`](../factory_presets.json) zawiera
  16 presetów fabrycznych zmapowanych na parametry Live (menu `Preset`); 16–127 są ignorowane
  świadomie.

---

## 3. Etap B — deasemblacja SEM i modułów DLL

Analizowane pliki `.SEP` (32-bit PE, MSVC CRT, x87, bez symboli):

| Plik | Rozmiar | Export | Moduł |
|---|---:|---|---|
| `RJ_SWARF.SEP` | 45 056 B | `getModuleProperties` RVA 0x1930, `makeModule` RVA 0x1960 | `RJ_Swarf` / „Swarf” (Rick Jelliffe, 2004) |
| `RJ_TEMPER.SEP` | 49 152 B | `getModuleProperties` RVA 0x1ce0, `makeModule` RVA 0x1d10 | `RJ_Temper` / „Temper” |
| `CLOCK2.SEP` | 73 728 B | `getModuleProperties` RVA 0x2980, `makeModule` RVA 0x29d0 | `Synthedit BPM Clock V2` (Jeff M) |
| `MIDICONTROLMEISTER_A.SEP` | 53 248 B | `main` RVA 0x1f00 | `dehaupt MIDI ControlMeister_A` V1.1.1 |
| `MIDICONTROLMEISTER_B.SEP` | 57 344 B | `main` RVA 0x22e0 | `dehaupt MIDI ControlMeister_B` V1.1.1 |
| `UD-REVERB.SEM` | 73 728 B | — | **pominięty** (pogłos usunięty z urządzenia) |

### 3.1. `RJ_SWARF.SEP` — algorytm DSP

Piny: 0 `Input`, 1 `Wake`, 2 `Pitch`, 3 `Output`. `Wake` jest **nieużywany w DSP** (mimo
podłączenia do N0002). Kod DSP: RVA `0x1000`–`0x10a0` (wrapper `0x10b0` co jakiś czas wysyła
zdarzenie `0x0a`, prawdopodobnie sleep/denormal — bez wpływu na próbki); stan `prev` w
`[obj+0x6c]`, brak resetu na bramce.

Pseudokod (dosłownie z instrukcji x87; stałe 0.5, 0.6, 5.0, 2.0, 1.0):

```
x    = Input[n]            # audio
ctrl = Pitch[n]            # napięcie Pitch (1 V/okt)
if ctrl < 0.5:
    out = x
elif ctrl <= 0.6:
    t = (0.6 - ctrl) * 5.0          # 0.5 .. 0.0
    out = (1 - t) * x + t * prev    # crossfade: średnia -> czysty input
else:
    out = (x + prev) * 0.5           # średnia z poprzednią próbką
prev = x
```

- Dla typowego Pitch (≈1–9 V) jest to **dwupunktowy filtr uśredniający**
  `Out[n] = (In[n] + In[n−1]) / 2` — transmitancja `0,5·(1 + z⁻¹)`, tłumienie do zera przy
  Nyquista. Poniżej 0,5 V czysty przelot, 0,5–0,6 V liniowa interpolacja (z nieciągłością przy
  0,6 V).
- **W urządzeniu:** zaimplementowany w `gen_core.genexpr` po każdym z 5 oscylatorów.

### 3.2. `RJ_TEMPER.SEP` — piny, tabele i algorytm

15 pinów (RVA rejestracji `0x1430`, jump table `0x1660`):

| Tag | Pin | Typ / zakres |
|---|---|---|
| 0 | `Input` | float (pitch z Midi to CV) |
| 1 | `Post Input` | float (dodawany do wyjścia) |
| 2 | `Root` | int; enum `A=0, Ab=1, G=2, F#=3, F=4, E=5, Eb=6, D=7, Db=8, C=9, B=10, Bb=11` |
| 3 | `IIb` | int, range −20…20 |
| 4 | `II` | int, range −15…10 |
| 5 | `IIIb` | int, range −15…20 |
| 6 | `III` | int, range −15…10 |
| 7 | `IV` | int, range −8…8 |
| 8 | `Vb` | int, range −20…20 |
| 9 | `V` | int, range −8…8 |
| 10 | `VIb` | int, range −20…20 |
| 11 | `VI` | int, range −20…10 |
| 12 | `VIb` (duplikat etykiety) | int, range −10…20 |
| 13 | `VII` | int, range −20…20 |
| 14 | `Output` | float |

Kod DSP: RVA `0x1000`–`0x12a8`; stałe: `−20.0` (sentinel), `10.0`, `0.08341667`, `24.0`,
`1024.0`. Pseudokod:

```
if Input == -20.0:                    # sentinel "brak nuty"
    Output = previous_output           # (na starcie 0)
else:
    v   = Input * 10.0
    fl  = floor(v)
    fr  = v - fl
    n   = trunc(fr * 24.0 + 2 * Root)   # Root = int16 z P2
    n   = n mod 24                      # 0..23
    deg = -1
    if n in [1,2]:    deg = IIb
    elif n in [3,4]:  deg = II
    elif n in [5,6]:  deg = IIIb
    elif n in [7,8]:  deg = III
    elif n in [9,10]: deg = IV
    elif n in [11,12]:deg = Vb
    elif n in [13,14]:deg = V
    elif n in [15,16]:deg = VIb
    elif n in [17,18]:deg = VI
    elif n in [19,20]:deg = VIb2
    elif n in [21,22]:deg = VII
    # n == 0 lub 23 -> brak korekty
    corr = (deg == -1 ? 0 : deg * 0.08341667 / 1024.0)   # wolty
    Output = corr + Post_Input + Input
    previous_output = Output
```

Wnioski z deasemblacji:

- Oryginał **nie jest gładkim temperamentem centowym**: stopień zależy od
  `frac(Input·10)·24` (periodyczne co 0,1 V = 1,2 półtonu przy 1 V/okt), a nie od wysokości
  nuty w sposób ciągły.
- Dla dokładnych półtonów (1/12 V) krok `n` wynosi `20 mod 24 = −4`, więc osiągalna jest tylko
  **połowa pól** (parzystość zależy od `2·Root`). To wygląda na błąd/nieudane proporcje
  oryginalnego modułu (autor: „Free. Permission granted to use this. No warranty…”).
- Skala korekty: `deg · 0.08341667 / 1024` V ≈ **0,0978 centa na jednostkę**; przy zakresach
  ±20 maksymalna korekta to **≈ ±1,95 centa**.
- `Post Input` (P1) w grafie jest niepodłączony (0 V). Piny P2…P13 to wartości int z comb,
  a nie napięcia audio.
- **Decyzja:** nie portować wadliwego `RJ_Temper` 1:1; urządzenie ma autorski, ciągły
  temperament centowy (Root + 11 stopni ±50 ct + 7 presetów). Różnica opisana w README.

### 3.3. `CLOCK2.SEP` — `Synthedit BPM Clock V2`

Piny (RVA `0x10e0`, jump table `0x1190`):

| Tag | Pin | Kierunek |
|---|---|---|
| 0 | `Pulse Out` | wyjście (pulsy zegara) |
| 1 | `Bar Start` | wyjście (początek taktu) |
| 2 | `Tempo Out` | wyjście (napięcie tempa) |
| 3 | `Transport Run` | wyjście (stan transportu) |
| 4 | `Pulse Divide` | wejście int; enum `64, 32, 24, 16, 12, 8, 6, 4, 3, 2, 1` |

DSP (RVA `0x11b0`+): zegar zsynchronizowany z hostem/tempo, liczniki w `+0xb4` (podział pulsu)
i `+0xb8` (takt), `Pulse Out`/`Bar Start` jako krótkie pulsy (stała 0.5), `Tempo Out` z
sample rate `[obj+0x3c]`. W grafie: `Pulse Out` → wejście `AND Gate #1833` (razem z gate bus)
→ Gate `ADSR #1251` i `ADSR #1814`; `Pulse Divide` (P4) ← combo `Pulse Divide #1824`
(w grafie wartość 4).

**W urządzeniu (v1.2):** zamiast pełnego `BPM Clock V2` + `AND Gate` jest uproszczony
**Zegar ADSR z Live** (`clkdiv` na stronie Gra: `Wył.`, `1/4`, `1/8`, `1/16`, `1/32`, `1/64`,
domyślnie `Wył.`): `plugphasor~` podaje fazę beatu (0…1) do `gen~` (`in 2`), z której
powstaje puls 50% (1, 2, 4, 8 lub 16 pulsów na beat), a efektywny gate głównego ADSR to
gate nuty AND puls. Drugi ADSR bramkowy, wibrato i `Gate/ADSR Mix` nadal używają gate nuty.
`Bar Start`, `Tempo Out`, `Transport Run` i dowolny `Pulse Divide 64…1` nie są używane;
przy zatrzymanym transporcie lub `Wył.` ADSR działa jak w v1.1. MIDI learn
(`MIDI ControlMeister A/B` + `SE MIDI Automator`) nadal nie jest wdrożony — zastępują go
Live MIDI Map oraz źródła S/R i `FS Mod`.

### 3.4. `MIDI ControlMeister A / B`

To komplet MIDI-learn do `SE MIDI Automator` (V1.1.1 dehaupt), nie moduł DSP.

**MIDICONTROLMEISTER_A** — piny:

| Tag | Pin | Uwagi |
|---|---|---|
| 0 | `MIDI In` | wejście MIDI |
| 1 | `Channel` | enum `ALL, 1..16` |
| 2 | `MIDI Out` | wyjście do `MIDI Automator.MIDI In` |
| 3 | `ID` (txt) | unikalny identyfikator VST (w grafie `" 123456789"`) |
| 4 | `Instance` | int `range: 0,99` (w grafie 0) |

**MIDICONTROLMEISTER_B** — piny:

| Tag | Pin | Uwagi |
|---|---|---|
| 0 | `MIDI In` | wejście MIDI |
| 1 | `MIDI Automator In` | z `MIDI Automator.MIDI Out` |
| 2 | `Learn` | wejście/wyjście trybu nauki (w grafie slider `Learn #1034`) |
| 3 | `Reset All` | czyści wszystkie przypisania |
| 4 | `Status` | LED trybu nauki (w grafie `Ctl_LED #1047`) |
| 5 | `ID` (txt) | jak w A (`" 123456789"`) |
| 6 | `Instance` | int `range: 0,99` (w grafie 0) |

Działanie (z łańcuchów pomocy modułu i połączeń w grafie): A stoi między źródłem MIDI
a `MIDI Automator.MIDI In`; B podłącza się do `MIDI Automator.MIDI Out` i otrzymuje to samo
MIDI In. Para komunikuje się przez wspólny plik `%s\%s\MIDIControllers.txt` (pamięć przypisań).
Nauka: naciśnij Learn (Status/LED świeci), porusz kontrolką w SE, porusz zewnętrznym
kontrolerem MIDI — przypisanie zostaje zapisane, LED gaśnie; ponowne Learn wychodzi bez zmian;
Reset All czyści mapę.

**W urządzeniu:** brak wewnętrznego MIDI learn i matrycy kontrolerów; używaj Live MIDI Map
oraz źródeł S/R i pokręteł Aftertouch/Modulacja. Sztywne mapowania: CC1 → Bank + źródło S/R,
CC2/4/11/16–19 → źródła S/R.

### 3.5. Moduły wbudowane w DLL

#### Oscillator (rejestracja pinów RVA `0xadf70`–`0xaf2a0`, vtable `0x15088c`)

10 pinów:

| Tag | Pin | Domyślna / znaczenie |
|---|---|---|
| 0 | `Pitch` | 5; 1 V/okt, 5 V = Middle A |
| 1 | `Pulse Width` | 5; −10…+10 V = 0…100% |
| 2 | `Waveform` | 1: 0 Sine, 1 Saw, 2 Ramp, 3 Triangle, 4 Pulse, 5 White Noise, 6 Pink Noise |
| 3 | `Audio Out` | wyjście |
| 4 | `Sync` | 0; −5…+5 V |
| 5 | `Phase Mod` | 0; −5…+5 V |
| 6 | `Freq Scale` | 0: 0 = 1 V/okt, 1 = 1 V/kHz |
| 7 | `PM Depth` | 5 |
| 8 | `Smooth Peaks` / Gibbs | 1 |
| 9 | `Sync X-Fade` / Anti-Alias | 1 |

- Dyspozytor kerneli (RVA ~`0xad1f0`–`0xad430`) wybiera jeden z **~16 wyspecjalizowanych
  kerneli procesu** (RVA `0xab550`…`0xacff0`) w zależności od Waveform, anti-alias/sync x-fade,
  Pulse Width, Phase Mod, Freq Scale i trybu.
- **Noise:** osobne kernele — White Noise RVA `0xaafc0` (LCG `seed = seed*0x19660D + 0x3C6EF35F`,
  uniform `[0,1)` z mantysy `&0x7FFFFF | 0x3F800000`, bufor szumu w `[obj+0x128]`),
  Pink Noise RVA `0xab020`.
- **Pulse:** dla Waveform=4 osobna ścieżka liczy szerokość impulsu z `Pulse Width` (clamp)
  i indeks tabeli (RVA `0xad219`).
- **Stałe/charakter:** Pitch 1 V/okt z tabelą lookup, klampy zakresów, `Smooth Peaks` (Gibbs)
  i `Sync X-Fade` (anti-alias) jako przełączniki kerneli, `Phase Mod` + `PM Depth`
  (FM w stylu Yamahy), `Freq Scale` 1 V/kHz.
- **W urządzeniu (v1.2, Etap 1):** przebiegi Saw (domyślny, piła rosnąca) / Sine / Ramp /
  Triangle / Pulse per kanał i aux, `Pulse Width` 0–100% (dom. 50%, clamp 2–98%) i `PM Depth`
  0–100% (dom. 0%) per oscylator, wspólny `Phase Mod` 0–8× (dom. 2×, PM w stylu Yamahy)
  z własnym akumulatorem modulatora; Saw/Ramp/Pulse mają polyBLEP, Triangle polyBLAMP,
  zmiana przebiegu przechodzi przez slew, a PW/PM/Drive są wygładzane 8 ms. `Freq Scale`
  pozostaje 1 V/okt. **Nadal nieimplementowane:** Sync, Freq Scale 1 V/kHz, Smooth
  Peaks/Gibbs, przebiegi White/Pink Noise, tabele lookup i oryginalne kernele DLL; anti-alias
  jest 1. rzędu (bez oversamplingu oscylatorów). Świadome ograniczenie opisane w README.

#### SV Filter (rejestracja pinów RVA `0x89400`…, vtable `0x14dcb4`)

- Piny (8): 0 `Signal`, 1 `Pitch / Cutoff` (5; 1 V/okt), 2 `Resonance` (5), 3 `Low Pass`,
  4 `Hi Pass`, 5 `Band Pass`, 6 `Band Reject`, 7 `Freq Scale` (0).
- Dyspozytor (RVA `0x89030`) przy zmianie parametrów przelicza współczynniki
  (`0x88f30` dla Pitch/Freq Scale, `0x885b0`/`0x88600` dla Resonance — z tabelą
  „Resonance Limit” indeksowaną `(int)((2−2r)·(−512))`), wybiera kernel zależnie od ustawień
  (RVA `0x88260`, `0x88410`, `0x886c0`, `0x88a70`).
- **Kernel `0x886c0` (odczytany w całości):** filtr zmiennych stanu z **2 integratorami**
  (stany `[obj+0x90]`, `[obj+0x94]`), wszystkie **4 wyjścia liczone równolegle** (LP/HP/BP/BR;
  bufory `+0xc4/+0xc8/+0xcc/+0xd0`), wejście `+0xb8`, Pitch `+0xbc`, Resonance `+0xc0`.
  - Pitch: jeśli `< 0 V` — gałąź `440·2^(pitch·10−5)` (formuła z `pow`), dla `≥ 0 V` — odczyt
    z **tabeli cutoff 512 wpisów** i interpolacja liniowa; potem mnożenie przez `2π/sr`
    i clamp przez limit rezonansu.
  - Resonance: wejście clampowane do `[0, 0.9992]`, tabela „resonance limit” daje
    współczynnik tłumienia; wartość clampowana do `min(g, limit)`.
  - Pętla: `s2 = s2 + g·s1`; `out1 = s2`; `x = input − A·s1 − s2`; `s1' = s1 + g·x`;
    `out2 = s1'`; `out3 = x`; `out4 = x + s2`; dodawane `1e-18` (denormal); zejście `fldcw`
    (precyzja x87).
- **W urządzeniu (v1.2, Etap 2):** 2× SVF TPT na kanał na wspólnej szynie N0003, domyślnie
  HP → BP, opcjonalnie LP (4-pole: SVF1 LP rezonansowy → SVF2 LP Butterworth, 24 dB/okt),
  BR lub Bypass (`ft1…ft4`, menu `Typ` w panelu „Typ filtra” na stronie Filtry; wagi trybów
  crossfadowane 10 ms). Clean-room, **bez tabeli cutoffu 512 wpisów, tabeli limitu rezonansu
  i kerneli DLL**: cutoff pozostał kalibrowanym 1 V/okt w postaci domkniętej
  `f = 440·2^(cv−5)·2^(mslide−0,5)` z clampem `clamp(Pitch+Tryb·ton, 1…8,5)−0,5 V`
  (analityczny odpowiednik tabeli 1 V/okt; clamp 20 Hz…0,45·sr, prewarp `tan(π·fc/(2·sr))`),
  rezonans kalibrowany `Q = 0,7071·2^(5,567r+0,577r⁶)` z miękkim ogranicznikiem stanów
  4. rzędu (`v/(1+(v/L)^4)^(1/4)`, limity `L = 6·√Q` dla BP i `8·√Q` dla LP), bezpiecznym
  ogonem samooscylacji tylko przy `fr > ~9,67 V` (`β = 0,05·smoothstep((r−0,994)/0,006)`;
  presety mają `fr ≤ 9,63 V`, więc β=0). Sekcje SVF obu głosów pracują przy `2·sr`
  z interpolacją i wspólną decymą **halfband 17-tap** (Kaiser β=7; opóźnienie 8 próbek,
  0,181 ms @44,1 kHz), wygładzaniem 10 ms cutoffu/rezonansu/trybu i DC blockerem 5 Hz na
  sumie głosów przed frequency shifterem. Kanał 1 ma w oryginale anomalię rezonansu
  (patrz 2.2); urządzenie jej nie kopiuje.

#### ADSR (rejestracja pinów, vtable `0x153274`, dyspozytor `0xcbbb0`)

- Piny (7): 0 `Gate` (1; >0 V trigger), 1 `Attack` (0; 0 V = najszybszy, 10 V = najwolniejszy),
  2 `Decay` (5), 3 `Sustain` (7; poziom 0…10 V), 4 `Release` (4), 5 `Overall Level` (10),
  6 `Signal Out`.
- Dyspozytor `0xcbbb0` wybiera jeden z **4 kerneli** (`0xca280`, `0xca340`, `0xca3b0`,
  `0xca440`) zależnie od stanów `word [obj+0x150]` i `[obj+0x104]`; do tego harmonogram
  zdarzeń (bufor `0xca690`/`0xca230`, liczniki `[obj+0x130]/[obj+0x134]`). Kernel `0xca3b0`
  konwertuje bufory float→int16 z clampem do `[−1, 1]` (stałe 15.0 i ±0x3f7fbe77), czyli część
  toru pracuje w **16-bitowym buforze stałoprzecinkowym**.
- W grafie 4 instancje: `#1251` (główny), `#1814` (stały A0 D5 S10 R0), `#2142` (obwiednia
  wibrata A/R 0…12, D5 S10), `#721` (top-level A0 D0,05 S0 R0,05).
- **W urządzeniu:** jeden ADSR na głos w float + drugi ADSR bramkowy (A0 D5 S10 R0) i miks
  `Gate/ADSR` (liniowy, bez trzech praw fade X-Mix); parametry UI w %→ms (nieliniowe), brak
  `Overall Level` jako wejścia ADSR i schedulera zdarzeń. W v1.2 główny ADSR jest bramkowany
  gate'em nuty AND opcjonalnym pulsem zegara z Live (`Zegar ADSR`: `plugphasor~` → `in 2`,
  podziały 1/4…1/64, puls 50%; drugi ADSR bramkowy, wibrato i `Gate/ADSR` pozostają na gate
  nuty); przy `Wył.` lub zatrzymanym transporcie działa jak w v1.1. Zakresy napięciowe 0…10 V
  z oryginału nie są 1:1 przeniesione.

#### X-Mix (vtable `0x14cb04`, dyspozytor `0x762d0`)

- Piny (5): 0 `Input A`, 1 `Input B`, 2 `Mix` (0; +5 V = A … −5 V = B), 3 `Signal Out` (5),
  4 `Fade Law` (1: 0 Equal Intensity, 1 Equal Power +3 dB, 2 Sqr Root).
- Dyspozytor przy zmianie `Mix`/`Fade Law` przelicza współczynniki (`0x100b1690`, `0x100b1740`),
  wybiera prawo i jeden z **4 kerneli** (m.in. `0x75e90` = liniowa kombinacja
  `out = A·wA + B·wB`; `0x75f70`/`0x76070` = nieliniowe prawa z clampem).
- **W urządzeniu:** nie ma osobnego modułu X-Mix; `Gate/ADSR` w `gen_core.genexpr` jest
  miksem liniowym (bez praw fade i clampów napięciowych). `Pan` w urządzeniu ma równe moce.

#### Delay2 (6 pinów, moduł wbudowany/legacy „Delay2”)

- Piny (6): 0 `Signal In`, 1 `Modulation` (10; 0…10 V), 2 `Signal Out`,
  3 `Delay Time (secs)` („1.0”; max 10 s), 4 `Interpolate Output` (0), 5 `Feedback` (0; 0…10).
- Wariant 0…10 V jest użyty w grafie (6 instancji): m.in. w Pitch Shifterze
  `#1727/#1731/#1743/#1747` z P3=0,1 s, P4=1, P5=0 oraz w torze po UD-Reverb
  `#1052/#1797` z P3=1,0 s, P4=0/1.
- **W urządzeniu:** brak modułu Delay2. Pitch shifter z v1.0 (2 okna Hanna 45 ms) został
  w v1.1 zastąpiony frequency shifterem SSB, a tor Delay2 po pogłosie zniknął razem z decyzją
  o usunięciu reverbu.

#### Pozostałe piny wbudowane (potwierdzone, bez pełnej deasemblacji)

- `Pan` (6 pinów): Input, Pan, Left Out, Right Out, Volume, Fade Law — 3 prawa fade,
  Volume 0…10 V (10 V = pełna głośność); w kanale 1 dodatkowo wejście Volume modulowane przez
  Clipper. Urządzenie ma `Pan` −100…+100 i równe moce.
- `Level Adj` (3), `VCA` (4), `Clipper` (4), `Multiply/Subtract/Divide` (3), `Fixed Values`:
  piny i rola potwierdzone w etapie A; w urządzeniu odpowiedniki arytmetyczne są w `genexpr`
  (bez wejść modulacyjnych/limitów napięciowych).
- `Controllers` (12), `Voltage To List` (2): rola w etapie A; w urządzeniu brak matrycy
  kontrolerów i wyboru typu przez combo.
- `Oscillator` warianty `U` (bezpośrednie wyjście z pinów) i `1 V/kHz`: tylko oryginał.

---

## 4. Zbiorcze zestawienie: ustalenie → stan w ReMixturTrautonium v1.2

| Obszar | Wzorzec VST (ustalenie z etapów A/B) | ReMixturTrautonium v1.2 (z uwzględnieniem v1.1) |
|---|---|---|
| Kanały / banki | 4 kanały × 3 banki, dzielniki 1…20 przez `log2(n)`, wybór banku N0004 | 4 kanały × 3 banki, menu I/II/III + `Bank`/CC1 |
| Wysokość kanału | `Pitch_bus − log2(n) − 1 V` (przy 1 V/okt `f0/(2n)`) | `f_kanał = f0/(2·dzielnik)` — wiernie |
| Nachbar (kanał 4) | 3 suwaki 0…−0,2 V = 0…−240 ct, wybór banku | 3 gałki 0…−240 ct na kanał 4, per bank |
| Aux Frequenz | 0…0,01 V (0…12 ct) wpięte w całą szynę pitch | tylko oscylator aux — świadoma różnica |
| Aux Mix | slider 0…8 V (preset 0: 7,26 V) | 0…8 V, domyślnie 7,26 V |
| Tor kanału | `Oscillator → RJ_Swarf → Ctl_WaveShape → wspólna szyna N0003` | `Oscylator → RJ_Swarf → WaveShaper (Drive) → saturacja Analog → DC blocker 5 Hz → wspólna szyna` (v1.2) |
| RJ_Swarf | `(in+prev)/2` dla Pitch > 0,6 V; bypass < 0,5 V; blend 0,5–0,6 V; Wake nieużywany | wdrożony po każdym z 5 oscylatorów |
| Filtry | 2× SV Filter na kanał: HP → BP → Pan, wspólna szyna, Pitch/Rezonans/Follow, cutoff `clamp(Pitch+Follow, 1…8,5)−0,5 V` | 2× SVF TPT/kanał na wspólnej szynie, Pitch/Rezonans/Follow; v1.2 (Etap 2): cutoff `440·2^(cv−5)` (1 V/okt), kalibrowane `Q(r)`, limiter 4. rzędu i bezpieczna samooscylacja, 2× oversampling halfband 17-tap, wygładzanie 10 ms, tryby HP→BP/LP/BR/Bypass (`ft1…ft4`), DC blocker 5 Hz; bez tabel/kerneli DLL |
| Oscylator | 7 przebiegów + szumy, PW, Sync, PM/PM Depth, Freq Scale, Gibbs, Anti-Alias, ~16 kerneli | v1.2: Saw/Sine/Ramp/Triangle/Pulse per kanał/aux, PW, Phase Mod 0–8× + PM Depth per oscylator, polyBLEP/polyBLAMP, slew; brak Sync, Freq Scale 1 V/kHz, Gibbs, szumów White/Pink, tabel lookup i oversamplingu oscylatorów |
| ADSR | #1251 + #1814 + X-Mix `GateOrADSRMix` −2…+5 V; Aftertouch/Modulacja → Sustain | ADSR + drugi ADSR bramkowy + miks liniowy Gate/ADSR; Aftertouch/Modulacja → Sustain; skala %→ms; główny ADSR bramkowany opcjonalnie zegarem Live (v1.2) |
| Wibrato | lfOscillator 2…8 Hz (Freq Scale 1 V/kHz), depth 0…0,05 V, obwiednia ADSR #2142 | 2…8 Hz, 0–100 ct, atak/release 0–12 s (%), 3 presety |
| Temperament | `RJ_Temper`: kwantyzowany, wadliwy (≈ ±2 ct, bug parzystości pól) | autorski, ciągły, ±50 ct na stopień + 7 presetów; nie portowano błędu |
| Zegar / retrigger | `BPM Clock V2` + `AND Gate` → ADSR | v1.2: uproszczony `Zegar ADSR` z Live (`plugphasor~` → `in 2`, podziały 1/4…1/64, puls 50% AND gate nuty, tylko główny ADSR); brak Bar Start/Tempo Out/Transport Run i `Pulse Divide 64…1`; Retrigger w Legato bez zmian |
| MIDI learn | `MIDI ControlMeister A/B` + `MIDI Automator`, `MIDIControllers.txt` | brak; Live MIDI Map + źródła S/R i CC1→Bank |
| Presety | 128 nazw, 16 zróżnicowanych; 5 krzywych WaveShapera; ListB | 16 presetów fabrycznych w menu; 16–127 pominięte; w v1.2 pierwsza krzywa WaveShapera używana w torze (bez wyboru banków); nowe parametry v1.2 poza presetami |
| Pitch Shifter | 4× Delay2 + 2× Ideal Ramp + X-Mix (delayowy, nie SSB) | zastąpiony frequency shifterem SSB (I/Q all-pass) w v1.1; w v1.2 dodana zewnętrzna modulacja `FS Mod`/`Źr. FS Mod` (globalna, dodawana do Δf) |
| Pogłos | UD-Reverb (Size/Width/Damp/Reverb Mix) + sieć Delay2/HP/X-Mix | usunięty całkowicie (decyzja); `UD-REVERB.SEM` pominięty |
| Głosy / MPE | MidiToCV: Mono Mode, Retrigger, Portamento, priority Off/Low/High/Last, Bend Range 12 | 2 głosy, tryby Polifonia 2/Legato/Mono, priorytet, Retrigger; v1.2: MPE per głos (kanały 2–16: bend/press/slide per głos; kanał 1 MIDI legacy/globalny) |

---

## 5. Pliki i odniesienia

| Plik | Zawartość |
|---|---|
| [`../analysis/stageA_report.md`](../analysis/stageA_report.md) | pełny raport etapu A: netlista, piny, architektura, porównanie „wzorzec vs device v0.9” |
| [`../analysis/stageB_report.md`](../analysis/stageB_report.md) | pełny raport etapu B: deasemblacja SEM, moduły DLL, różnice, ograniczenia |
| [`../analysis/sem_findings.json`](../analysis/sem_findings.json) | adresy RVA, tabele i wyniki deasemblacji |
| [`../analysis/se1_netlist.json`](../analysis/se1_netlist.json) / `.txt` | wszystkie 751 linii, 446 sieci, moduły i piny |
| [`../analysis/se1_module_params.json`](../analysis/se1_module_params.json) | baza pinów modułów (nazwa, domyślna, zakres) |
| [`../analysis/se1_control_presets.json`](../analysis/se1_control_presets.json) | kontrolki i tablice wartości 128 presetów |
| [`../analysis/se1_patchmanager.json`](../analysis/se1_patchmanager.json) | nazwy presetów, 5 banków WaveShapera, `Patch Mem - List B` |
| [`../analysis/se1_walk.py`](../analysis/se1_walk.py), [`se1_netlist.py`](../analysis/se1_netlist.py) | odtwarzalny parser SE1 i generator netlisty |
| [`../factory_presets.json`](../factory_presets.json) | 16 presetów fabrycznych zmapowanych na parametry urządzenia |
| [`../README.md`](../README.md) | aktualny opis urządzenia, parametry, weryfikacja i ograniczenia |

---

## 6. Świadome różnice względem wzorca VST (podsumowanie)

1. **WaveShaper uproszczony** — używana jest pierwsza krzywa z VST (11 punktów,
   znormalizowana do `[−0,2…1,25]`, zero przy 0) mieszana przez `Drive`; brak wyboru 5 banków
   presetowych i oryginalnego kernela.
2. **Oscillator rozszerzony, ale nie 1:1** — Saw/Sine/Ramp/Triangle/Pulse, PW, Phase Mod
   (autorski stosunek 0–8×) + PM Depth per kanał/aux, polyBLEP/polyBLAMP, slew; brak Sync,
   Freq Scale 1 V/kHz, Gibbs/Smooth Peaks, szumów White/Pink, tabel lookup i oversamplingu
   (anti-alias 1. rzędu).
3. **SV Filter na wzorach** — 2× SVF TPT/kanał (domyślnie HP → BP, opcjonalnie LP 4-pole /
   BR / Bypass przez `ft1…ft4`) i wejścia Pitch/Rezonans/Follow są zgodne topologicznie,
   ale bez 512-wpisowej tabeli cutoffu, tabeli limitu rezonansu i 4 kerneli DLL. v1.2 dodaje
   kalibrowane `Q(r) = 0,7071·2^(5,567r+0,577r⁶)`, miękki limiter stanów 4. rzędu z bezpieczną
   samooscylacją (`fr > ~9,67 V`), 2× oversampling halfband 17-tap, wygładzanie 10 ms, DC
   blocker 5 Hz na sumie głosów i tryby per kanał; cutoff pozostaje 1 V/okt (`440·2^(cv−5)`).
4. **Temperament autorski** — zamiast wadliwego, kwantyzowanego `RJ_Temper`.
5. **Aux Frequenz** — tylko oscylator pomocniczy, nie cała szyna pitch.
6. **Kanał 1** — bez anomalii rezonansu z oryginalnego grafu.
7. **Zegar ADSR uproszczony** — v1.2 ma `Zegar ADSR` z Live (`plugphasor~`, podziały 1/4…1/64,
   puls 50% AND gate nuty, tylko główny ADSR) zamiast pełnego `BPM Clock V2` + `AND Gate`
   (brak `Bar Start`, `Tempo Out`, `Transport Run`, `Pulse Divide 64…1`).
8. **Brak MIDI learn / matrycy kontrolerów** — używane są Live MIDI Map, źródła S/R i `FS Mod`.
9. **Frequency shifter SSB zamiast pitch shiftera** — inny efekt niż oryginalny blok Delay2/X-Mix;
   w v1.2 z opcjonalną globalną modulacją zewnętrzną `FS Mod` (0–1000 Hz, źródła MPE/S/R/CC).
10. **Pogłos usunięty** — `UD-Reverb` pominięty.
11. **Tylko 2 głosy; MPE per głos w kanałach 2–16** — w v1.2 bend/press/slide per głos,
    kanał 1 MIDI pozostaje legacy/globalny; parametry barwy (banki, filtry, oscylatory, FS)
    wspólne dla obu głosów.
12. **Tylko 16 presetów fabrycznych** — 16–127 pominięte; temperament, typy kontrolerów,
    frequency shifter, typ filtra, zegar ADSR i FS Mod oraz nowe parametry v1.2
    (`wave*`, `pw*`, `pmd*`, `pm`, `wdrive`, `analog`, `noise`, `ft1…ft4`, `clkdiv`, `fsmod`,
    `fsmodsrc`) nie są częścią danych presetowych.
13. **Czasy w %→ms** — ADSR i wibrato nie używają dosłownej skali napięciowej 0…10 V wzorca.
14. **Nowe parametry v1.2** — oscylatory (menu, PW, PM Depth, Phase Mod), barwa (Drive,
    Analog, Noise), typ filtra (`ft1…ft4`), zegar ADSR (`clkdiv`) i modulacja FS
    (`fsmod`, `fsmodsrc`) są dodatkowymi kontrolkami Live; urządzenie ma 109 kontrolek
    (70 diali + 37 menu + 1 toggle + 1 tab).

---

## 7. Ograniczenia analizy (czego nie udało się w pełni rozłożyć)

- **`Delay2`:** nie udało się wiarygodnie wytropić kernełu procesu w DLL (fabryka
  `0x10128cf6` to wrapper na obiekt `SE` w `.data`); różnice opisano na podstawie rejestracji
  pinów, stałych DLL i użycia w grafie.
- **`Oscillator`:** prześledzona rejestracja, dyspozytor kerneli, kernele szumu i puls; same
  kernele przebiegów (`0xab550…0xacff0`, ~16 wariantów) opisano funkcjonalnie (7 przebiegów,
  parametry, wybór kerneli), bez analizy linia po linii.
- **`X-Mix`:** prześledzony dyspozytor i współczynniki liniowe; dwa nieliniowe kernele
  (`0x75f70`, `0x76070`) tylko zarysowane (clamp + prawo fade).
- **`ADSR`:** dyspozytor 4 kerneli, scheduler i konwersja int16; pełny wykres czasów 0…10 V
  wymaga dalszej analizy `0xca230`/`0xca690` i jednego z kerneli.
- **`UD-Reverb`:** świadomie pominięty (decyzja o usunięciu pogłosu z urządzenia).
- **Graf SE1:** semantyka „wiele wyjść na jednej sieci = suma” jest przyjęta z SynthEdit 1.x;
  część pinów oznaczonych `(*)` (Level Adj, VCA, Voice Combiner, Voltage To List, Controllers,
  RJ_*, UD-Reverb, BPM Clock, MIDI ControlMeister, WaveShaper, Ctl_Slider/Combo) nie ma jawnych
  łańcuchów nazw w DLL — nazwy wynikają z połączeń. Dla `RJ_*` i `UD-Reverb` źródłem była
  deasemblacja SEM.
- Wszystkie adresy w raportach są RVA w obrazie modułu (`VA − 0x10000000`).
