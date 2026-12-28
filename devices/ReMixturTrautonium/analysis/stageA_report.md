# ReMixturTrautonium — etap A: analiza semantyczna grafu SE1

Etap A planu („analiza sparsowanego grafu SE1”) jest zakończony. Ten raport podsumowuje
ustalenia z dokumentu `SE1_decoded.bin` (parser `se1_walk.py` → pełny graf) oraz z tabel
parametrów modułów wbudowanych odczytanych z kodu rejestracji modułów w
`Neumixturtrautonium.dll` (sekcja `.rdata`).

> **Uwaga projektowa (v1.1):** ustalenia poniżej dotyczą historycznego VST i pozostają bez
> zmian. Decyzją projektową „Pitch Shifter” z VST został zastąpiony w urządzeniu
> frequency shifterem SSB (para kwadraturowa I/Q) — patrz
> [`../docs/plan_frequency_shifter_ssb.md`](../docs/plan_frequency_shifter_ssb.md) oraz
> [`fs_design.md`](fs_design.md).

Pliki wynikowe w `analysis/`:

| Plik | Zawartość |
|---|---|
| `se1_netlist.json` | wszystkie 751 linii (klasyfikacja + net), 446 sieci z terminalami (pin = tag + nazwa + właściciel), 271 modułów/kontrolek z opisem pinów |
| `se1_netlist.txt` | czytelna wersja netlisty: 56 najważniejszych sieci globalnych, 16 linii niesygnałowych, moduły per kontener |
| `se1_module_params.json` | baza pinów modułów: nazwa, wartość domyślna, opis (z DLL; `(*)` = nazwa wywnioskowana z połączeń) |
| `se1_control_presets.json` | 51 sliderów + 36 combo: nazwa, ścieżka, min/max, `vals` (128 wartości per preset tam, gdzie zapisane) |
| `se1_patchmanager.json` | 128 nazw presetów, 5 banków krzywych WaveShaper (128 wpisów każdy), tablica `Patch Mem - List B` |
| `se1_patch_names.json` | lista 128 nazw presetów |
| `se1_walk.py`, `se1_netlist.py` | odtwarzalny parser dokumentu SE1 i generator netlisty (wymaga `SE1_decoded.bin` w `%TEMP%\opencode\neumixturt`) |

---

## A.1. Model połączeń (netlista)

### Wyniki ilościowe

- **3779 uchwytów**, **2605 gniazd (plugów)**, **751 linii `CLine2`**, **135 modułów `CUG`**, 0 nierozwiązanych referencji.
- **751 linii** dzieli się na:
  - **735 linii sygnałowych** — oba końce to `CPlug2` / `CPlugIO2` / `CPlugNameable`; wchodzą do sieci,
  - **16 linii niesygnałowych** (GUI/właściwości/listy) — wykluczone z sieci i wypisane w sekcji 2 `se1_netlist.txt`:
    - 4× linki list (`List Entry2`/`Increment2`/`List To Bools`/`Patch Mem List`),
    - 4× linie właściwości „Controls on Parent” (`CPlugFeature4`→`CPlugFeature`),
    - 1× `Patch Mem List In` → `IO Mod List Out`,
    - 1× `CPlugIO2 List Out` → `CPlugFeature2 List` (sterowanie listą List To Bools),
    - 4× nazwa pliku bitmapy (`Filename` → `Image`),
    - 2× pozycja animacji (`Image` → `Float To Bool`/`Increment2`) i 2× `Float To Bool` → `Increment2`.
- **446 sieci**: rozkład rozmiarów `2:360, 3:19, 4:33, 5:5, 6:19, 7:2, 9:1, 15:1, 21:2, 22:1, 25:1, 48:1, 115:1`.
  - największa sieć **N0001 (115 gniazd)** to szyna wysokości (`pitch bus`),
  - **N0002 (48)** to szyna bramki/envelope (`gate/wake`),
  - **N0003 (25)** to wspólne wejście 8 filtrów SV (wyjścia 5 WaveShaperów + aux),
  - **N0004 (22)** to wybór aktywnego banku (Voltage To List → 5 przełączników).
- **1267 gniazd izolowanych** to statyczne parametry konfiguracyjne (niepodłączone `CPlug2`).

### Zasady wyprowadzenia netlisty

1. `CPlugIO2` występują parami `obj60` (strona `u64=0` ↔ `u64=1`); para to jedno fizyczne gniazdo (pin kontenera ↔ pin `IO Mod` wewnątrz kontenera). Pary są zwierane.
2. `CLine2` łączy dwa gniazda; wszystkie linie sygnałowe są zwierane unią zbiorów.
3. Kontenery `CContainer` mają własne piny w `items`; ich wewnętrzny `CUG: IO Mod` ma piny lustrzane (pary `obj60`), a linie w kontenerze łączą pin lustrzany z modułami. Dzięki temu hierarchia (Main → NeuMixtukTrautonium → … → channel 1–4) jest w pełni przenikalna bez specjalnych przypadków.
4. `CPlug2` w module to gniazdo o indeksie `tag`; `name` to wartość domyślna/aktualna (dla wejść) albo wartość domyślna wyjścia (np. `P2='5'` wyjścia `Pan`), a połączenia to linie w `items`.
5. `CPlugNameable` to nazwane gniazda modułów legacy: wejścia `Switch (Many->1)` (np. `Damp`, `Release`, `Follow`, `Formant`, `1..20`), wyjścia `Fixed Values` (`nazwa = wartość`) oraz `Switch (1->Many)` (`Signal in`).
6. Zgodnie z semantyką SynthEdit 1.x wiele **wyjść** podłączonych do tej samej sieci **sumuje się** (dlatego `N0001` ma wielu „nadawców”: Tuner, Temper, wibrato, slider Aux, stałe 3 V i −5 V; `N0005`/`N0006` to wspólne szyny lewego/prawego kanału miksowane z 4 `Pan`).

Kryterium akceptacji: **751/751 linii ma przypisane oba końce i klasy**; 735 sygnałowych ma nadany identyfikator sieci, 16 niesygnałowych ma jawny opis. Brak „sierot”.

---

## A.2. Piny modułów wbudowanych (tag → nazwa, domyślna, zakres)

Nazwy i opisy pochodzą z kodu rejestracji modułów w DLL (łańcuchy `name`/`default`/`description`/`range` przekazywane do konstruktora gniazda); wartości domyślne w grafie zgadzają się z nimi co do tagu (np. `ADSR` 0..6 = Gate 1, Attack 0, Decay 5, Sustain 7, Release 4, Overall Level 10, Signal Out 0).

| Moduł (CUG) | Tagi (gniazda) |
|---|---|
| **Oscillator** (10) | 0 Pitch (5; 1 V/okt, 5 V = Middle A), 1 Pulse Width (5; −10…+10 V = 0…100%), 2 Waveform (1; 0 Sine, 1 Saw, 2 Ramp, 3 Triangle, 4 Pulse, 5 White Noise, 6 Pink Noise), 3 Audio Out, 4 Sync (0; −5…+5), 5 Phase Mod (0), 6 Freq Scale (0; 0 = 1 V/oct, 1 = 1 V/kHz), 7 PM Depth (5), 8 Smooth Peaks / Gibbs (1), 9 Sync X-Fade / Anti Alias (1) |
| **SV Filter** (8) | 0 Signal (in), 1 Pitch / Cutoff (5; 1 V/okt), 2 Resonance (5), 3 Low Pass (out), 4 Hi Pass (out), 5 Band Pass (out), 6 Band Reject (out), 7 Freq Scale (0) |
| **ADSR** (7) | 0 Gate (1), 1 Attack (0; 0 = najszybszy, 10 = najwolniejszy), 2 Decay (5), 3 Sustain (7; poziom 0…10 V), 4 Release (4), 5 Overall Level (10), 6 Signal Out |
| **Delay2** (6) | 0 Signal In, 1 Modulation (10; 0…10 V), 2 Signal Out, 3 Delay Time (s) („1.0”; max 10 s), 4 Interpolate Output (0), 5 Feedback (0; 0…10) — w grafie wszystkie 6 szt. mają wariant 0…10 V i P3 = `.1` lub `1.0`, P4 = 0/1 |
| **X-Mix** (5) | 0 Input A, 1 Input B, 2 Mix (0; +5 V = A … −5 V = B), 3 Signal Out, 4 Fade Law (1; 0 Equal Intensity, 1 Equal Power +3 dB, 2 Sqr Root) |
| **Multiply** (3) | 0 Input 1 (8), 1 Input 2 (8), 2 Output — `Out = In1 × In2` |
| **Subtract** (3) | 0 Input 1 (8), 1 Input 2 (8), 2 Output — `Out = In1 − In2` |
| **Divide** (3) | 0 Input 1 (8), 1 Input 2 (8), 2 Output — `Out = In1 / In2` |
| **Clipper** (4) | 0 Signal In, 1 Hi Limit (5), 2 Lo Limit (−2), 3 Signal Out |
| **Comparator** (5) | 0 Input A (8), 1 Input B (8), 2 Output, 3 Hi Out Val (5), 4 Lo Out Val (−5) |
| **Pan** (6) | 0 Input, 1 Pan (0; −5 V lewo … +5 V prawo), 2 Left Out (5), 3 Right Out (5), 4 Volume (8; 10 V = pełna głośność), 5 Fade Law (1) |
| **1 Pole HP** (4) | 0 Signal, 1 Pitch (5), 2 Output, 3 Freq Scale (0) |
| **Level Adj** (3) | `(*)` 0 Signal In (8), 1 Level (8), 2 Signal Out — potwierdzone na wszystkich 10 instancjach (np. Velocity CV × slider Velocity; LFO × Vib depth; aux × Input 2; vibrato × obwiednia ADSR) |
| **VCA** (4) | `(*)` 0 Input, 1 Volume, 2 Output, 3 Fade Law (1) |
| **Voice Combiner** (2) | `(*)` 0 Signal Out, 1 Signal In |
| **Voltage To List** (2) | `(*)` 0 Voltage In (z Controllers P8), 1 List Out |
| **Controllers** (12) | `(*)` 0 MIDI In, 1 Channel (−1), 2 Count/Type (1), 3 Type A (z combo Type#1312), 4 Type B (z combo Type#1422), 5..7 konfiguracja, 8 → Voltage To List, 9 Modulation Out, 10 Release Mod Out, 11 konfiguracja |
| **Midi to CV** (11) | 0 MIDI In, 1 Channel (−1), 2 Bend Range (12), 3 Gate, 4 Pitch, 5 Velocity, 6 Aftertouch, 7 Mono Mode (0), 8 Retrigger (1), 9 Portamento Time, 10 Mono Note Priority (3 = Last; enum Off, Low, High, Last) |
| **Fixed Values** | tag 0, nazwane wyjścia stałych; wartości w polu `name` np. `1=0`, `2=1`, `3=1.5849…`, `Spare Value=0` |
| **WaveShaper** (`Ctl_WaveShape`, 3) | `(*)` 0 Signal In (z `RJ_Swarf` P3), 1 Signal Out (do szyny filtrów / `Level Adj#2107`), 2 nieużywane |
| **RJ_Temper** (15) | `(*)` 0 Pitch In (z Midi to CV P4), 1 niepodłączone, 2 Root, 3 IIb, 4 II, 5 IIIb, 6 III, 7 IV, 8 Vb, 9 V, 10 VIb, 11 VI, 12 VIb (duplikat etykiety; prawdopodobnie VIIb), 13 VII — wszystkie z combo; 14 Pitch Correction Out (sumowane na szynę N0001) |
| **RJ_Swarf** (4) | `(*)` 0 Audio In (z Oscillator Audio Out), 1 Wake/Gate (z N0002), 2 Pitch (z N0001), 3 Out (do WaveShaper P0) |
| **UD-Reverb** (`CPlugin`, 11) | `(*)` 0 In L, 1 In R, 2 Out L, 3 Out R, 4 Spare, 5 Size, 6 Width, 7 Damp, 8 Reverb Mix (z suwaków), 9–10 konfiguracja |
| **BPM Clock V2** (`CPlugin2`, 5) | `(*)` 0 Clock Out, 1–3 niepodłączone, 4 Pulse Divide (z combo #1824) |
| **MIDI ControlMeister A/B** | `(*)` A: 0 MIDI In, 2 MIDI Out → MidiAutomator P1; B: 0 MIDI In, 1 MIDI Out, 2 Learn In (z slider Learn#1034), 4 LED Out → Ctl_LED#1047 |
| **Ctl_Slider** (12) | 6 Value Out, 7 Min / Lo Value, 8 Max / Hi Value, 9 Appearance, 10 Show Readout?, 11 Show Title?; 0–5 konfiguracja |
| **Ctl_Combo** (9) | 6 Value Out (indeks), 7–8 konfiguracja; 0–5 konfiguracja |
| **Switch (Many->1)** (`CSwitch`) | `CPlug2` tag 0 = Choice (selector), tag 1 = Output; `CPlugNameable` tag 2 = nazwane wejścia (np. Damp/Release/Follow/Formant/1..20/Output w #2517) |
| **Switch (1->Many)** | tag 0 = Choice, tag 1 = Output? (w #2072 P1 → Fixed Values LED), nazwane `Signal in` = wyjścia do LED-ów kanałów |

### Zakresy suwaków i combo (z grafu)

| Grupa | Kontrolki (zakres / liczba wartości per preset) |
|---|---|
| Kanał 1–4 | `Pitch` −1…9 V; `Pan` −5…5 V; `Volume` 0…10 V; `Resonance` 0…9,7 V; 3× `Choice` (dzielnik: indeks 0…19 → 1…20) + `Choice` Follow/Formant (0/1) |
| Kanał 4 (Nachbar) | 3× `Output` 0…−0,2 V (0…−240 ct przy 1 V/okt), wybierane bankiem przez `Switch#3732` i sumowane z log2(dzielnika) w `Subtract#3746` |
| Aux (`Container#1847`) | `Pitch` 0…0,01 V (0…12 ct), `Input 2` (Aux Mix) 0…8 V |
| Wibrato | `Pitch` (tempo) 0,002…0,008 V przy Freq Scale = 1 (1 V/kHz) → 2…8 Hz; `Vib depth` 0…0,05 V; `Attack` 0…12; `Release` 0…12 (obwiednia wibrata ADSR#2142) |
| ADSR / ekspresja | `Attack`, `Decay`, `Sustain`, `Release`, `Velocity`, `Aftertouch`, `Modulation`, `Release Mod` 0…10 V; `Volume` 0…1,2; `Expression` 0…1 |
| Pogłos / Delay | `Size` 0…10, `Width` 0…10, `Damp` 0…10, `Reverb Mix` −5…5; w pętli: `Mix` −5…5, `Modulation` 0…10, pusty suwak #1773 (1…4,4), `GateOrADSRMix` −2…5, `Input` 10…0 |
| Pitch Shifter | `Amount` 0…10,06; `Phase Mod` 0…10 (pojedyncza wartość); 2× `Input 2` 0…10 (pojedyncze wartości); `Mix` −5…5 |
| Master / Tuner | `Octave` combo (wartości −1/0/+1), `Fine` −0,08333…+0,08333 V (±100 ct), `Portamento Time` 0…10 (pojedyncza wartość), `Mono Mode`, `Retrigger`, `Mono Note Priority` combo |
| Temperament | 12 combo (`Root`, `IIb`, `II`, `IIIb`, `III`, `IV`, `Vb`, `V`, `VIb`, `VI`, `VIb`, `VII`) — pojedyncze wartości (nie per preset) |
| Presety | 47 sliderów + 24 combo mają 128-wartościowe tablice `vals`; 4 slidery (`Portamento Time`, 2× `Input 2`, `Phase Mod`) i 12 combo temperamentu mają 1 wartość. W tablicach pierwsze 16 wpisów jest zróżnicowane, pozostałe bloki po 16 są stałe (do zbadania w etapie presetów). |

---

## A.3. Architektura oryginału odtworzona z netlisty

### Tor główny

- **4 kanały subharmoniczne** (`mix page/channel 1..4`) — każdy ma:
  - `Oscillator` (P2 = 1 → Saw; domyślnie P1=5, P7=5, P8=1, P9=1) → `RJ_Swarf` (P0 audio, P1 wake/gate N0002, P2 pitch N0001) → `Ctl_WaveShape` (P0 in, P1 out) → bezpośrednio wspólna szyna **N0003** (przez `WaveShaper.P1`; `Level Adj#2107` z Aux Mix dotyczy tylko ścieżki aux — patrz niżej);
  - **dwa SV Filter**: `SV Filter` (filtr 1: P0 = N0003, P1 = cutoff N0055, P2 = Resonance, P4 Hi Pass → P0 filtra 2; filtr 2: P5 Band Pass → `Pan` P0). Cutoff obu filtrów: `clamp(Pitch_slider + Follow/Formant, 1…8,5) − 0,5` (Fixed Value `Pitch=-0.5`); w trybie Follow switch podaje szynę pitch N0001, w Formant 0 V. `Pitch_slider` (−1…9 V) jest więc offsetsem cutoffu w Follow albo stałą częstotliwością Formant. `Resonance` slider → P2 filtrów (w kanale 1 tylko filtr#2461; patrz rozbieżności).
  - **podział**: 3 przełączniki `Switch (Many->1)` po 20 wejść z `Fixed Values` = `log2(1..20)` (0, 1, 1,58496, 2, …, 4,32193); combos `Choice` wybierają dzielnik w banku I/II/III; `Switch#2517` wybiera aktywny bank (P0 = globalna szyna Choice N0004; P1 = log2(n)), wynik idzie do `Subtract#2531.Input2`; `Oscillator.Pitch = Pitch_bus − log2(n) − 1 V` (Fixed Value `Input 2=-1`); kanał 4 dodatkowo sumuje Nachbar (0…−0,2 V) przed odjęciem;
  - kanał 4: 3 suwaki Nachbar `Output` (0…−0,2 V) i `Switch#3732` (Choice z N0004);
  - `Pan`: P0 z BP filtra 2, P1 z slidera Pan, P2/P3 → wspólne szyny N0005 (L) / N0006 (R), P4 Volume = `Volume_slider + clamp(Pitch_slider + Follow/Formant − osc_pitch, 0…4)` (Clipper#2558), P5 Fade Law (1).
- **Aux**: `aUX Oscillator` (P0 = N0001, P2=1 Saw, P8=0, P9=1) → `RJ_Swarf#2174` (P1 gate, P2 pitch) → `WaveShaper#2172` → `Level Adj#2107` (P1 = slider `Input 2` 0…8 V = Aux Mix) → N0003.
- **Wibrato**: `lfOscillator` (P0 = slider `Pitch` 0,002…0,008 V, P6 Freq Scale = 1 → 2…8 Hz; P2=0 Sine) → `Level Adj#2117` (P1 = `Vib depth` 0…0,05) → `Level Adj#2170` (P1 = obwiednia `ADSR#2142`: Attack slider 0…12, Decay 5, Sustain 10, Release slider 0…12, Overall 10, Gate = gate bus N0002) → P2 sumowane na N0001 (wibrato modulowane obwiednią).
- **Temperament/RJ_Temper**: `MidiToCV.Pitch` (P4) → `RJ_Temper.P0` (i jednocześnie na N0001); `RJ_Temper.P14` (korekta) → N0001. Combo `Root`, `IIb`…`VII` (12 szt. w `Scaling Container#829`) → P2…P13.
- **Tuner/Octave**: `Switch Octave#715` (combo `Octave#781`, Fixed Values −1/0/+1) → P1 N0001; `Slider Fine#790` (±0,08333 V = ±100 ct) → N0001.
- **Stałe na N0001**: `Fixed Values#1249`: `Input=3` i `filter bias=-5`; slider Aux `Pitch#2083` (0…0,01 V) także na N0001 (patrz rozbieżności).
- **Głos/obwiednia**: `MidiToCV#674` (Gate P3 → N0002; Pitch P4 → N0001; Velocity P5; Aftertouch P6; Mono/Priority/Retrigger/Portamento z combo/slidera Master) →:
  - `ADSR#1251` (Attack←#1396, Decay←#1384, Sustain←#1372 + LevelAdj#1333 [Aftertouch CV×slider] + LevelAdj#1346 [Controllers P9 × Modulation slider], Release←#1360 + Multiply#1311 [release×switch unity/zero], Overall Level←Multiply#1431 [P0 = LevelAdj#1359 (Velocity CV×slider) + Fixed 5 V, P1 = Volume slider 0…1,2], Signal Out P6 → X-Mix#1227.P0);
  - `ADSR#1814` (Attack 0, Decay 5, Sustain 10, Release 0, Overall 10) → LevelAdj#1813.P0; P1 = N0045 (velocity×volume×5); P2 → X-Mix#1227.P1;
  - `X-Mix#1227` (Mix←slider GateOrADSRMix −2…5) → P3 → N0002 (razem z Gate z MidiToCV); N0002 steruje VCA#2067/2069 P1, Swarf P1, ADSR#2142 Gate, ADSR#721 Gate, AND Gate;
  - `AND Gate#1833` (P0 Output → ADSR#1251.P0 i ADSR#1814.P0; wejścia tag 1: BPM Clock P0, gate N0002, wolne) + `BPM Clock V2#1820` (Pulse Divide z combo #1824) + slider `Input#1835` (10…0);
  - `ADSR#721` (top-level, A0 D0,05 S0 R0,05) Gate N0002 → P6 → `Voice Combiner#727` P1; P0 → Multiply#728.P0 (P1 = Fixed `release release=-0.8`) → P2 → Switch#734 `Damp`; Switch#734 (`Release`=Fixed 0, P0 Choice←combo #947) → P1 = N0009 → Multiply#1311.P1 i `unity` (oddziałuje na Release ADSR#1251).
  - `Multiply#1444` (P0 = N0045, P1 = slider Expression 0…1, P2 niepodłączone).
- **Miks i wyjście**: N0005/N0006 (suma Pan L/R z 4 kanałów) → `VCA#2067` (L) i `VCA#2069` (R), Volume VCA ← N0002 → P2 → `UD-Reverb` P0/P1. `UD-Reverb` P2/P3 (Out L/R) → `Delay2#1052/#1797` (P0; P1 Modulation←slider Modulation 0…10; P3 = 1.0 s; P4 = 0/1; P5=0) → `1 Pole HP#1753/#1755` (P1 ← pusty slider #1773 1…4,4) → pętla `Delay2#1727/1731/1743/1747` (P3=0,1 s, P4=1) i `X-Mix#1735/1741` (Mix←Oscillator#1618 P3; Fade Law 0) → `X-Mix#1757/1771` (P0 = X-Mix#1735/1741 P3, P1 = Reverb P2/P3, P2 = Mix←slider Mix −5…5) → P3 = wyjście kontenera `Ouput Container` do top-level `IO Mod` wyjść `1` (L) i `2` (R). Jest to rozbudowany sieciowy procesor Delay2/1-Pole-HP/X-Mix, nie prosty pogłos kombinatoryczny.

### Pitch Shifter (`Container 1470`, w `Ouput Container`)

- 4× `Delay2` (dwa w `Ideal Ramp#1564`, dwa w `Ideal Ramp#1672`, P3=0,1 s, P4=1) z modulacją czasu opóźnienia P1 (N0010) z `Multiply#1740/1722`, sterowane przez `Oscillator#1598/#1710` (P2=3 Triangle, P0 z `Divide#1597/#1709`: P0=N0007, P1=slider Input 2), `Level Adj#1723/#1724` (P1=Amount slider 0…10,06), `Oscillator#1618` (Triangle, P5 Phase Mod slider, P7=10) → `Divide#1639` (P1=2), `Comparator#1737` (A=Fixed 10, B=Fixed 0) → `Multiply#1671/1722`, `Divide#1669 to kHz` (P1=1000) → N0007 do `Oscillator#1618/1606/1689` i `1 Pole HP` P1, `X-Mix#1735/1741` z Fade Law 0. Wejścia audio z Reverb/Delay i wyjścia do `X-Mix#1757/1771`.

### Sterowanie MIDI / dodatki

- `Midi to CV#674` + `Controllers#1304` (P0 MIDI In z N0008; P3/P4 z combo `Type#1312`/`#1422`; P8 → `Voltage To List#2071` → N0004; P9 → `Level Adj#1346`; P10 → `Level Adj#1408` z `Release Mod` slider; P11 wolne).
- `dehaupt MIDI ControlMeister_A#1026` (P0 MIDI In, P2 → MidiAutomator#688.P1), `_B#1030` (P0 MIDI In, P1 → MidiAutomator.P2 i PatchSelect#693.P2, P2 ← slider `Learn#1034`, P4 → `Ctl_LED#1047`).
- `Patch Select#693` (P1 → MidiToCV P0/Controllers P0), `MIDI Automator#688`.
- `Switch (1->Many)#2072` (P0 Choice = N0004, P1 = Fixed 7? `LED=10`) z 3 wyjściami `Signal in` → 3× `Ctl_LED` w mix page (LED banków).

### Role modułów custom / SEM

| Moduł | Rola w grafie |
|---|---|
| **RJ_Temper** (`CPlugin2`, 1 szt.) | Korekcja wysokości: P0 z MidiToCV Pitch, 12 combo skali (Root…VII) na P2…P13, wyjście P14 dodawane do szyny N0001. Nasz device: 11 stopni + Root; wartości tabeli i skala combo wymagają deasemblacji `RJ_TEMPER.SEP` (etap B). |
| **RJ_Swarf** (`CPlugin2`, 5 szt.: 4 kanały + aux) | Pierwszy stopień po oscylatorze (przed WaveShaperem): P0 = audio z Oscillator P3, P1 = gate/wake N0002, P2 = pitch N0001, P3 = wyjście do WaveShaper P0. Funkcja algorytmu do deasemblacji `RJ_SWARF.SEP` (etap B); w naszym device brak odpowiednika. |
| **Ctl_WaveShape** („Waveshaper”, 5 szt.) | Inline waveshaper + kontrolka: P0 in z RJ_Swarf, P1 out (aux → LevelAdj#2107.P0; kanały → N0003 = wejście wszystkich 8 SVF), P2 nieużywane. Krzywe per preset (5 banków po 128) w `CPatchManager`. |
| **CPatchManager** | 128 nazw presetów (Morton, Josef, Ryuichi, Zippy, N-S_*, Telstar, deMille, Velvet Bassoon, Plucked, dalej kopie/Patch N), 5× WaveShaper (128 krzywych; pierwsze 8 wpisów = `(-5.0,-3.7)(-3.8,-3.5)…(5.0,5.0)`, reszta pusta) + `Patch Mem - List B` (128×u16, pierwsze 16 niezerowe: 3,3,3,3,2,3,3,3,3,3,1,3,2,3,2,3). |
| **UD-Reverb** (`CPlugin`, 1 szt.) | P0/P1 In, P2/P3 Out, P5 Size, P6 Width, P7 Damp, P8 Reverb Mix; algorytm w `UD-REVERB.SEM` (etap B). |
| **BPM Clock V2** (`CPlugin2`) | Clock → `AND Gate#1833` (retrigger ADSR); P4 Pulse Divide z combo. |
| **MIDI ControlMeister A/B** | MIDI learn/controller; `_B` z suwakiem Learn i LED. |

---

## A.4. Porównanie „oryginał vs device v0.9” (rozbieżności)

| Obszar | Oryginał (graf/DLL) | Device v0.9 | Wniosek |
|---|---|---|---|
| Liczba kanałów / banki | 4 kanały × 3 banki (combo 0–19 → log2(1..20)); domyślne wpisy presetów np. preset 0: k1 8/16/16, k2 6/12/12, k3 15/14/3, k4 13/8/8 | 4 kanały × 3 banki `1:1…1:20`; domyślne 1/1/2, 2/3/3, 3/4/5, 4/6/8 | zakres i mechanizm zgodne; wartości domyślne i presetowe do uzupełnienia z `vals` |
| Wzór wysokości kanału | `pitch = bus − log2(n) − 1 V` (stała `Input 2=-1`) | `f = f0 / dzielnik` (brak jawnego −1 oktawy) | sprawdzić w etapie B/C, czy stała −1 V jest kalibracją (5 V = Middle A) czy strojeniem oktawy |
| Nachbar (kanał 4) | 3 suwaki `Output` 0…−0,2 V (0…−240 ct, tylko w dół), wybierane bankiem, sumowane z log2(n) przed Subtract | 3 gałki −100…+100 ct, tylko kanał 4, poza log2 | zmienić zakres/znak na 0…−240 ct wzgl. oryginału (lub zostawić jako świadome rozszerzenie — opisać) |
| Aux Frequenz | slider 0…0,01 V (0…12 ct) wpięty w szynę N0001 — w grafie podnosi całą szynę pitch (wszystkie kanały + aux), nie tylko aux | `auxdet` 0…12 ct tylko dla oscylatora aux (`f_aux = f0·2^(det/1200)`) | w grafie prawdopodobnie błąd/cecha oryginału; nasze zachowanie zgodne z opisem „Frequenz” aux — udokumentować świadomą różnicę |
| Aux Mix | `Input 2` slider 0…8 V, preset 0 = 7,26 V (~91%) | `auxmix` 0–100%, init 0% | zmienić/default i skalę (0–8 V → %) |
| Oscylator | 10 pinów; P2 Waveform 0…6 (domyślnie 1 Saw); P1 Pulse Width −10…+10 V; P4 Sync; P5 Phase Mod; P6 Freq Scale; P7 PM Depth; P8 Gibbs; P9 Anti Alias | saw + polyBLEP; brak Sync/Phase Mod/PM Depth/Pulse/Gibbs/Anti-Alias i wyboru waveform | dodać min. wybór waveform i parametry z DLL; reszta wg etapu B |
| Swarf + WaveShaper | każdy kanał i aux: Osc → RJ_Swarf → Ctl_WaveShape → SVF; krzywa WaveShapera per preset | brak; sygnał z oscylatora prosto do SVF | dodać etap B (deasemblacja `RJ_SWARF.SEP` + WaveShaper); to duża różnica brzmieniowa |
| Filtry SV | 2 SVF kanał: filtr 2 (P4 Hi Pass) → filtr 1 (P5 Band Pass) → Pan; P1 cutoff = clamp(Pitch_slider + Follow/Formant, 1…8,5) − 0,5; P0 wejście z N0003 (wszystkie kanały razem + aux); Resonance P2 z slidera; w kanale 1 P2 filtra #2564 podłączone do sieci Volume/Clipper (rozbieżność wzgl. kanałów 2–4) | 1 SVF bandpass/kanał, f w kHz z `cf` i `fol`, Q z `q`; sygnał każdego kanału osobno z własnego oscylatora; brak 2. filtru i wspólnej szyny N0003 | duża różnica topologyczna: do decyzji w etapie C (2 SVF na kanał, wspólna szyna z aux, tryb Follow/Formant zrealizować jak oryginał: Pitch slider + clamp, albo zostawić obecne uproszczenie) |
| Follow/Formant | combo 0/1; Follow: do cutoffu dodawana szyna pitch; Formant: stałe napięcie z Pitch slider; w kanale 1 combo preset0 = 0, kanał 2 = 1 | toggle `fol` (1 = Follow) z `cf` w kHz; Follow = `cf·(f0/440)` | zgodne funkcjonalnie; wartości domyślne do ustalenia |
| ADSR | 7 pinów: Gate, Attack (0 najszybszy…10 najwolniejszy), Decay (5), Sustain (7; poziom 0…10 V), Release (4), Overall Level (10), Out; drugi ADSR#1814 (A0 D5 S10 R0) do mieszania Gate/ADSR | 1 ADSR: Atak/Decay/Sustain/Release w % → ms (nieliniowo), brak drugiego ADSR i miksu GateOrADSRMix | dodać drugi ADSR / GateOrADSRMix w etapie C |
| Modulacje S/R | Aftertouch×slider→Sustain; Modulation (Controllers)×slider→Sustain; Velocity×slider→Overall Level; Release Mod×Controllers (LevelAdj#1408 P2 niepodłączone = tor martwy); stałe 5 V Overall Level; Volume slider 0…1,2; Expression (mnożnik martwy) | S/R: S Mod/R Mod z 12 źródeł (Osmose/Touché/CC/vel) → Sustain/Release; Velocity w %; brak Aftertouch/Modulation na Sustain, brak Volume/Expression/Pressure 0,65–0,35× | zostawić S/R jako rozszerzenie, ale dodać oryginalne pokrętła Aftertouch/Modulation/Release Mod/Velocity (mapowanie na CC/Osmose) |
| Wibrato | lfOscillator 0,002…0,008 V @ 1 V/kHz = 2…8 Hz; Vib depth 0…0,05; ADSR#2142 (A/R 0…12, D5 S10) bramkuje przez LevelAdj; P8 Gibbs=0; wynik na N0001 | vbrate 2–8 Hz (6,0), głębokość 0–100 ct, atak/release 0–12 s (%, kwadrat), obwiednia + reset fazy; na `f0` | zgodne co do idei; brak Gibbs/dokładnego ADSR i skali 0…0,05 V |
| Temperament | 12 combo (`Root`, `IIb`…`VII`) → RJ_Temper; 1P14 korekta na N0001 | 11 gałek ±50 ct + Root + 7 presetów (12-TET, Pitagoras, 1/4, JI, Werckmeister, Kirnberger, Maqam Rast) | wartości i skala combo do odczytu z `RJ_TEMPER.SEP` (etap B) |
| Tuner / strojenie | Octave −1/0/+1; Fine ±0,08333 V = ±100 ct; brak transpozycji ±24 st (tylko oktawa) i brak tune w sekcji głównej (Fine w Master) | `Transp.` ±24 st, `Tune` ±50 ct, `Portam.` 0–100% (0–2 s), brak Octave combo i wyboru priorytetu mono | dodać Octave −1/0/+1 i Fine ±100 ct; Portamento 0…10 V (czas do ustalenia) |
| Voicing | MidiToCV: Mono Mode, Retrigger, Portamento, Mono Note Priority (Off/Low/High/Last), Bend Range 12 | 2 głosy, tryby Polifonia 2/Legato/Mono, priorytetu/retriggera brak; brak per-głosowego MPE bend | etap C: priorytety, retrigger, damp; per-głosowy bend MPE |
| Pogłos | UD-Reverb (Size, Width, Damp, Reverb Mix) + Delay2/1-Pole HP/X-Mix sieć; 4 parametry suwakowe; wyjście P2/P3 przez Delay2/HP do X-Mix | 4 kombinatory styl. Freeverb, `Pogłos` 0–100%, `Rozmiar` 0–100%, brak Width/Damp | dodać Width/Damp; w etapie B odtworzyć UD-Reverb z SEM |
| Pitch Shifter | 4 Delay2 + 2 Ideal Ramp (Osc/Divided/Comparator/Multiply/X-Mix), sterowanie Amount/Phase Mod/Mix/Modulation/… (efekt oparty na przesuwnych rampach, nie semitonowy shift) | dwa okna Hanna 45 ms, shift ±12 st, miks `Pitch mix` 0–100% | przeprojektować wg oryginału (etap B/C) lub opisać jako świadome uproszczenie |
| Prezety | 128 nazw + per-preset `vals` dla 47 sliderów i 24 combo + 5 krzywych WaveShapera + ListB (pierwsze 16 wpisów zróżnicowane) | 7 presetów temperamentu; brak banku 128 presetów | etap C: odtworzyć preset 0…15 z `se1_control_presets.json` i `se1_patchmanager.json` (dane są w dokumencie!) |
| MIDI learn | MIDI ControlMeister A/B + Learn slider + LED + MIDI Automator + Patch Select + Controllers (Typy) | brak; CC1→Bank, CC2/4/11/16–19→S/R | etap C: matryca/learn |

---

## A.5. Co dalej (etap B i C — skonkretyzowane)

1. **Etap B (SEM + DLL)**:
   - `RJ_TEMPER.SEP` — tabela odchyłek 12 stopni (combo `Root`…`VII`) i wzór P14; zastąpić autorskie presety dokładnymi;
   - `RJ_SWARF.SEP` — algorytm P0/P1/P2→P3 (wejście audio, gate, pitch); odtworzyć w `gen_core.genexpr`;
   - `UD-REVERB.SEM` — Size/Width/Damp/Reverb Mix + P2/P3; dodać Width/Damp i wierny algorytm;
   - `Ctl_WaveShape` (z DLL) — odczyt krzywej z CPatchManagera (`(-5.0,-3.7)…(5.0,5.0)`) i implementacja waveshapera między Swarfa i filtrami;
   - `MIDICONTROLMEISTER_A/B.SEP` i `CLOCK2.SEP` — logika learn/retrigger;
   - wbudowane `Oscillator` (waveform, sync, phase mod, Gibbs/Anti-Alias), `SV Filter` (4 wyjścia, 1 V/okt), `Delay2`, `X-Mix`, `ADSR`, `Pan`, `Level Adj`, `VCA`.
2. **Etap C (funkcje)**:
   - Voicing: `Mono Note Priority`, `Monophonic priority`, `Retrigger`, `polyphonic dampfen`, per-głosowy bend MPE;
   - Filtry: decyzja o 2× SVF na kanał i wspólnej szynie N0003 (albo jawne udokumentowanie uproszczenia); poprawka okablowania Resonance kanału 1 (original ma tam Volume/Clipper na P2 filtra #2564);
   - Nachbar: zakres 0…−0,2 V (0…−240 ct) per bank zamiast ±100 ct; Aux Mix 0…8 V (domyślnie 7,26 V);
   - Prezety: odtworzyć preset 0…15 z `se1_control_presets.json` (pierwsze 16 wpisów) i `se1_patchmanager.json` (krzywe WaveShapera); sprawdzić znaczenie bloków 16–127;
   - MIDI learn / matryca kontrolerów.

---

## A.6. Ryzyka i niejasności

- Piny oznaczone `(*)` (Level Adj, VCA, Voice Combiner, Voltage To List, Controllers, RJ_*, UD-Reverb, BPM Clock, MIDI ControlMeister, WaveShaper, Ctl_Slider/Combo) nie mają jawnych łańcuchów nazw w DLL — nazwy wynikają z połączeń (opisane w `se1_module_params.json`); dla RJ_* i UD-Reverb ostatecznym źródłem będzie deasemblacja SEM (etap B).
- Semantyka „wiele wyjść na jednej sieci = suma” jest przyjęta z SynthEdit 1.x; tłumaczy to N0001 (pitch bus) i N0005/6 (suma Panów), ale wzory napięciowe (np. stałe 3 V i −5 V na N0001, zakres Pitch slidera −1…9 V) należy zweryfikować w etapie B na SEM/DLL.
- `AND Gate#1833` ma trzy gniazda z tagiem 1 (P1) — moduł legacy bez tabeli nazw; przyjęto P0 = Output, tag 1 = wejścia (BPM clock, gate, wolne).
- `CPlug2` w `Switch (Many->1)` ma tag 1 jako wyjście, a wejścia są `CPlugNameable` (tag 2) — to nie jest błąd, tylko konwencja modułu legacy.
- Wartości 128-presetowe: w tablicach `vals` tylko pierwsze 16 wpisów jest zróżnicowane, kolejne bloki po 16 są stałe — interpretacja (16 presetów fabrycznych + kopie/placeholdery) do potwierdzenia w etapie presetów.
