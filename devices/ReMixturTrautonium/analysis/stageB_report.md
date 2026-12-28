# ReMixturTrautonium — etap B: deasemblacja SEM i modułów wbudowanych (różnice)

Zakres etapu B zgodnie z ustaleniem: **tylko analiza i lista różnic, bez implementacji zmian
w urządzeniu**. `UD-REVERB.SEM` **pominięty** (pogłos zostanie usunięty z urządzenia).

> **Uwaga projektowa (v1.1):** porównania „device v0.9” w tym raporcie odnoszą się do stanu
> sprzed wdrożenia etapu C. Aktualny stan (m.in. `RJ_Swarf`, 2× SV Filter/kanał na wspólnej
> szynie, ADSR + drugi ADSR bramkowy + `Gate/ADSR`, 16 presetów, frequency shifter SSB zamiast
> pitch shiftera, usunięty pogłos) i mapę różnic wobec wzorca VST opisują
> [`../docs/reverse_engineering_vst.md`](../docs/reverse_engineering_vst.md) oraz
> [`../README.md`](../README.md). Ustalenia techniczne z tego raportu pozostają bez zmian.

Analizowane pliki (32-bit PE, MSVC CRT, x87, bez symboli — capstone 32-bit):

| Plik | Rozmiar | Export | Moduł |
|---|---|---|---|
| `RJ_SWARF.SEP` | 45 056 B | `getModuleProperties` RVA 0x1930, `makeModule` RVA 0x1960 | `RJ_Swarf` / „Swarf” (Rick Jelliffe, 2004) |
| `RJ_TEMPER.SEP` | 49 152 B | `getModuleProperties` RVA 0x1ce0, `makeModule` RVA 0x1d10 | `RJ_Temper` / „Temper” |
| `CLOCK2.SEP` | 73 728 B | `getModuleProperties` RVA 0x2980, `makeModule` RVA 0x29d0 | `Synthedit BPM Clock V2` (Jeff M) |
| `MIDICONTROLMEISTER_A.SEP` | 53 248 B | `main` RVA 0x1f00 | `dehaupt MIDI ControlMeister_A` V1.1.1 |
| `MIDICONTROLMEISTER_B.SEP` | 57 344 B | `main` RVA 0x22e0 | `dehaupt MIDI ControlMeister_B` V1.1.1 |
| `UD-REVERB.SEM` | 73 728 B | — | **pominięty** (reverb do usunięcia) |

Dodatkowo prześledzone procedury modułów wbudowanych w `Neumixturtrautonium.dll`
(fabryki, vtable, dyspozytory i kernele procesu): `Oscillator`, `SV Filter`, `ADSR`, `X-Mix`,
`Delay2`, `CLOCK2` (wbudowany odpowiednik), oraz piny `Pan`, `VCA`, `Level Adj`, `Clipper`.
Pełne adresy RVA funkcji i tabele pinów są w `analysis/sem_findings.json`.

---

## 1. RJ_SWARF.SEP — pełny algorytm DSP

**Rejestracja pinów** (funkcja rejestracji pinów RVA 0x1230, skok po `tag` 0..3):

| Tag | Pin | Offset w obiekcie | Kierunek | Uwaga |
|---|---|---|---|---|
| 0 | `Input` | `+0x58` | wejście | audio z `Oscillator.Audio Out` |
| 1 | `Wake` | `+0x5c` | wejście | **nieużywany w DSP** (tylko pin) |
| 2 | `Pitch` | `+0x60` | wejście | steruje algorytmem (patrz niżej) |
| 3 | `Output` | `+0x64` | wyjście | do `Ctl_WaveShape.P0` |

**Kod DSP**: RVA `0x1000`–`0x10a0` (wywoływany przez wrapper RVA `0x10b0`, który dodatkowo
co jakiś czas wysyła zdarzenie `0x0a` — przypuszczalnie „sleep/denormal”; bez wpływu na
próbki). Stan w `[obj+0x6c]` = poprzednia próbka wejścia `prev`. Brak resetu na bramce.

Pseudokod (dosłownie z instrukcji x87; stałe: `0.5`, `0.6`, `5.0`, `2.0`, `1.0`):

```
x    = Input[n]            # audio
ctrl = Pitch[n]            # napięcie Pitch (1 V/okt)
if ctrl < 0.5:
    out = x
elif ctrl <= 0.6:
    t = (0.6 - ctrl) * 5.0          # 0.5 .. 0.0
    out = (1 - t) * x + t * prev    # crossfade: średnia -> czysty input
else:                                # ctrl > 0.6
    out = (x + prev) * 0.5           # średnia z poprzednią próbką
prev = x
```

- Dla typowego napięcia Pitch (≈1–9 V, tj. `> 0.6`) algorytm redukuje się do
  **dwupunktowego filtra uśredniającego** `Out[n] = (In[n] + In[n−1]) / 2`
  (1 zero, transmitancja `0.5·(1 + z⁻¹)`, tłumienie do 0 przy Nyquista).
- Poniżej 0.5 V — czysty przelot; 0.5–0.6 V — interpolacja liniowa (z nieciągłością przy 0.6 V).
- **Wake nie wpływa na dźwięk** (mimo podłączenia w grafie do `N0002`).

**Różnica względem device v0.9**: w urządzeniu **nie ma tego stopnia**. Sygnał z oscylatora
(polyBLEP saw) idzie bezpośrednio do rezonatorów; oryginał zawsze przepuszcza przez
`RJ_Swarf` (w typowym zakresie półpróbkowe uśrednianie — łagodniejszy, ciemniejszy ton i
mniejsza energia aliasów wysokich harmonicznych). `Wake` w oryginale jest martwym pinem,
więc nie ma czego odtwarzać z bramki.

---

## 2. RJ_TEMPER.SEP — piny, tabele i algorytm

**Rejestracja pinów** (RVA 0x1430, jump table 0x1660; 15 pinów):

| Tag | Pin | Offset | Typ / zakres (z DLL) |
|---|---|---|---|
| 0 | `Input` | `+0x58` | wejście float (pitch z Midi to CV) |
| 1 | `Post Input` | `+0x5c` | wejście float (dodawane do wyjścia) |
| 2 | `Root` | `+0x60` | int; enum `A=0,Ab=1,G=2,F#=3,F=4,E=5,Eb=6,D=7,Db=8,C=9,B=10,Bb=11` |
| 3 | `IIb` | `+0x62` | int, `range -20,20` |
| 4 | `II` | `+0x64` | int, `range -15,10` |
| 5 | `IIIb` | `+0x66` | int, `range -15,20` |
| 6 | `III` | `+0x68` | int, `range -15,10` |
| 7 | `IV` | `+0x6a` | int, `range -8,8` |
| 8 | `Vb` | `+0x6c` | int, `range -20,20` |
| 9 | `V` | `+0x6e` | int, `range -8,8` |
| 10 | `VIb` | `+0x70` | int, `range -20,20` |
| 11 | `VI` | `+0x72` | int, `range -20,10` |
| 12 | `VIb` (duplikat etykiety) | `+0x74` | int, `range -10,20` |
| 13 | `VII` | `+0x76` | int, `range -20,20` |
| 14 | `Output` | `+0x78` | wyjście float |

W grafie: P0 ← `MidiToCV.Pitch`; P1 niepodłączone; P2…P13 ← combo `Root`, `IIb`…`VII`
(12 szt. w `Scaling Container#829`); P14 `Output` → szyna pitch `N0001`.
Uwaga: `Root` w grafie ma wartość 7 (`D`), a combo степени mają pojedyncze wartości
(aktualny stan): IIb=1, II=0, IIIb=0, III=0, IV=−1, Vb=0, V=1, VIb=0, VI=0, VIb=−1, VII=0.

**Kod DSP**: RVA `0x1000`–`0x12a8`; stałe: `-20.0` (sentinel), `10.0`, `0.08341667`,
`24.0`, `1024.0`. Pseudokod:

```
if Input == -20.0:                    # sentinel "brak nuty"
    Output = previous_output           # (na starcie 0)
else:
    v   = Input * 10.0
    fl  = floor(v)
    fr  = v - fl
    n   = trunc(fr * 24.0 + 2 * Root)   # Root = int16 z P2
    n   = n mod 24                       # reszta 0..23 (dzielnik 24)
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

**Co z tego wynika (różnice i uwagi):**

- Oryginał **nie jest** gładkim temperamentem centowym: wybór stopnia zależy od
  `frac(Input*10)*24` (periodyczne co 0.1 V = 1,2 półtonu przy 1 V/okt), a nie od
  wysokości nuty w sposób ciągły. Dla dokładnych półtonów (1/12 V) krok `n` wynosi
  `20 mod 24 = −4`, więc osiągalna jest tylko **połowa pól** (parzystość zależy od `2*Root`:
  dla parzystego Root dostępne są n ≡ 0 mod 4 → co najwyżej 5 pól + bypass; dla nieparzystego
  — n ≡ 2 mod 4 → 6 pól). To wygląda na błąd/nieudane proporcje w oryginalnym module (autor:
  „Free. Permission granted to use this. No warranty…”).
- Skala korekty: `deg * 0.08341667 / 1024` V = **≈ 0,0978 centa na jednostkę**; przy
  zakresach ±20 maksymalna korekta to **≈ ±1,95 centa** (jeśli pola dostają surowe wartości
  int z zakresów). Nawet pomijając kwantyzację, oryginalny `RJ_Temper` daje bardzo małe
  odchyłki.
- `Post Input` jest po prostu dodawany do wyjścia razem z `Input` (w grafie P1 wisi, więc 0 V).
- Piny `P2…P13` to **wartości int** (combo), nie napięcia audio; `Root` 0..11, pozostałe
  zakresy z tabeli wyżej.

**Różnica względem device v0.9**: nasz device ma świadomy, „poprawny” temperament
(11 stopni w centach ±50 ct z interpolacją liniową, Root C…B, 7 presetów) — jest to
**znacznie bardziej użyteczny i przewidywalny model** niż oryginalny, wadliwy
`RJ_Temper`. Różnice do wypisania bez implementacji:

| Cecha | Oryginał `RJ_Temper` | Device v0.9 |
|---|---|---|
| Liczba stopni | 11 pól + 1 bypass (n=0/23); etykiety IIb…VII, Root jako enum | 11 stopni I…XI + Root 12-TET |
| Rozdzielczość wejścia | `frac(Input*10)*24` → kwantyzacja 5 centów; tylko co drugie pole dla półtonów | ciągła interpolacja centowa między półtonami |
| Zakres korekty | ≈ ±0,98…±1,95 ct (zależnie od pola) | ±50 ct na stopień; presety do ±27 ct |
| SkalaRoot | `+2*Root` w indeksie `n` (enum malejący A=0…Bb=11) | Root C…B, 12-TET, offset od rootu |
| Presety | brak presetów w module (tylko combo bieżące w SE1) | 7 presetów (12-TET, Pitagoras, 1/4, JI, Werckmeister, Kirnberger, Maqam Rast) |

**Wniosek:** nie portować `RJ_Temper` 1:1; zostawić obecny temperament (lub ewentualnie
dodać opcję „oryginalny RJ_Temper (bug)” tylko jako ciekawostkę).

---

## 3. CLOCK2.SEP — `Synthedit BPM Clock V2`

**Piny** (RVA 0x10e0, jump table 0x1190; 5 pinów):

| Tag | Pin | Offset | Kierunek |
|---|---|---|---|
| 0 | `Pulse Out` | `+0x6c` | wyjście (pulsy zegara) |
| 1 | `Bar Start` | `+0x80` | wyjście (znacznik początku taktu) |
| 2 | `Tempo Out` | `+0x58` | wyjście (napięcie tempa) |
| 3 | `Transport Run` | `+0x94` | wyjście (stan transportu) |
| 4 | `Pulse Divide` | `+0xc0` | wejście int; enum `64=64,32=32,24=24,16=16,12=12,8=8,6=6,4=4,3=3,2=2,1=1` |

**DSP** (RVA `0x11b0`+): zegar zsynchronizowany z hostem/tempo, liczniki w `+0xb4`
(podział pulsu) i `+0xb8` (takt), `Pulse Out`/`Bar Start` generowane jako krótkie pulsy
(stała 0.5), `Tempo Out` z sample rate `[obj+0x3c]`. W grafie: `Pulse Out` (P0) → wejście
`AND Gate#1833` (razem z gate bus) i slider `Input#1835`; wyjście AND Gate'a → `ADSR#1251`
i `ADSR#1814` Gate. `Pulse Divide` (P4) ← combo `Pulse Divide#1824` (w grafie wartość 4).

**Różnica względem device v0.9**: w urządzeniu **nie ma** host-tempo clocka, `Pulse Divide`,
`Bar Start`, `Tempo Out`, `Transport Run` ani bramkowania `ADSR` przez `AND Gate` z pulsem
zegara. ADSR startuje wyłącznie od bramki nuty (plus Legato/Mono); oryginał może
retriggerować obwiednię rytmicznie z podziałem tempa (gdy bramka jest aktywna). Brak
odpowiednika w UI/`genexpr`; dla pełnej zgodności trzeba by dodać zegar synchronizowany
z `live` tempo (lub MIDI clock) i opcjonalny retrigger ADSR.

---

## 4. MIDI ControlMeister A / B (`.SEP`)

To nie moduły DSP, ale komplet MIDI-learn do `SE MIDI Automator` (opis w `.rdata` modułów,
V1.1.1 dehaupt):

**MIDICONTROLMEISTER_A** — piny:

| Tag | Pin | Uwagi |
|---|---|---|
| 0 | `MIDI In` | wejście MIDI |
| 1 | `Channel` | enum `ALL,1..16` |
| 2 | `MIDI Out` | wyjście do `MIDI Automator.MIDI In` |
| 3 | `ID` (txt) | unikalny identyfikator VST (w grafie `" 123456789"`) |
| 4 | `Instance` | int `range:0,99` (w grafie `0`) |

**MIDICONTROLMEISTER_B** — piny:

| Tag | Pin | Uwagi |
|---|---|---|
| 0 | `MIDI In` | wejście MIDI |
| 1 | `MIDI Automator In` | z `MIDI Automator.MIDI Out` |
| 2 | `Learn` | przycisk wejścia/wyjścia z trybu nauki (w grafie slider `Learn#1034`) |
| 3 | `Reset All` | czyści wszystkie przypisania |
| 4 | `Status` | LED zapala się w trybie nauki (w grafie `Ctl_LED#1047`) |
| 5 | `ID` (txt) | jak w A (`" 123456789"`) |
| 6 | `Instance` | `range:0,99` (w grafie `0`) |

**Działanie (z łańcuchów pomocy w module i połączeń w grafie):** A musi stać między
źródłem MIDI a `MIDI Automator.MIDI In`; B podłącza się do `MIDI Automator.MIDI Out` i
otrzymuje to samo MIDI In. Para komunikuje się przez wspólny plik
`%s\%s\MIDIControllers.txt` (pamięć przypisań). Nauka: naciśnij Learn (Status/LED świeci),
porusz kontrolką w SE, porusz zewnętrznym kontrolerem MIDI — przypisanie zapisane, LED
gaśnie; ponowne Learn wychodzi bez zmian; Reset All czyści mapę. W grafie:
`Ctl_PatchSel#693`, `MIDI Automator#688`, `Controllers#1304`, `Ctl_LED#1047`,
`Slider Learn#1034` oraz sliders `Aftertouch/Modulation/Velocity/...` w `Ouput Container`.

**Różnica względem device v0.9**: brak wewnętrznego MIDI learn i mapowania
kontrolerów na parametry urządzenia (Live MIDI Map działa zewnętrznie, a my mamy tylko
sztywne mapowania CC1→Bank i CC2/4/11/16–19→S/R). Oryginał pozwalał nauczyć dowolny CC
(przez ControlMeister + MIDI Automator) dla każdej kontrolki SE (suwaki Aftertouch,
Modulation, Velocity, Release Mod, Expression, itd.) i zapisać to w pliku
`MIDIControllers.txt`.

---

## 5. Moduły wbudowane w DLL — co udało się ustalić

### 5.1. Oscillator (rejestracja pinów RVA 0xadf70–0xaf2a0, vtable 0x15088c)

- **Piny (10)** potwierdzone tabelą z DLL (nazwa, domyślna, enum):
  `0 Pitch (5, 1V/okt, 5V=Middle A)`, `1 Pulse Width (5, −10…+10V = 0…100%)`,
  `2 Waveform (1: 0 Sine, 1 Saw, 2 Ramp, 3 Triangle, 4 Pulse, 5 White Noise, 6 Pink Noise)`,
  `3 Audio Out`, `4 Sync (0, −5…+5V)`, `5 Phase Mod (0, −5…+5V)`,
  `6 Freq Scale (0: 0=1V/oct, 1=1V/kHz)`, `7 PM Depth (5)`, `8 Smooth Peaks/Gibbs (1)`,
  `9 Sync X-Fade/Anti-Alias (1)`.
- **Dyspozytor kerneli** (RVA ~0xad1f0–0xad430): przy zmianie parametrów wybiera jeden z
  ~16 wyspecjalizowanych kerneli procesu (RVA `0xab550…0xacff0`), zależnie od Waveform,
  stanu anti-alias/sync x-fade, Pulse Width, Phase Mod, Freq Scale i trybu.
- **Noise**: osobne kernele — White Noise RVA `0xaafc0` (LCG `seed = seed*0x19660D + 0x3C6EF35F`,
  uniform `[0,1)` z mantysy `&0x7FFFFF | 0x3F800000`, bufor szumu w `[obj+0x128]`),
  Pink Noise RVA `0xab020`.
- **Pulse**: dla Waveform=4 (Pulse) osobna ścieżka liczy szerokość impulsu z
  `Pulse Width` (clamp) i indeks tabeli (RVA 0xad219).
- **Stałe/charakter**: Pitch w 1V/okt z tabelą lookup (`osc pitch lookup` w DLL), klampy
  zakresów, `Smooth Peaks` (Gibbs) i `Sync X-Fade` (anti-alias) jako przełączniki kerneli,
  `Phase Mod` + `PM Depth` (FM w stylu Yamahy), `Freq Scale` 1V/kHz.
- **Różnica vs device**: device ma **tylko piłę polyBLEP** (`f0 / dzielnik`) z
  `f0 = 440·2^((pitch−69+tpo)/12)` liczoną `pow()` per próbka. Brak: 7 przebiegów
  (w tym szumy biało/różowe), Pulse Width, Sync, Phase Mod/PM Depth, Freq Scale 1V/kHz,
  Smooth Peaks/Gibbs, Sync X-Fade/anti-alias, tabeli lookupowej i doboru kerneli.

### 5.2. SV Filter (rejestracja pinów RVA 0x89400…, vtable 0x14dcb4, kernele 0x88260/0x88410/0x886c0/0x88a70)

- **Piny (8)**: `0 Signal`, `1 Pitch (5; 1V/okt)`, `2 Resonance (5)`, `3 Low Pass`,
  `4 Hi Pass`, `5 Band Pass`, `6 Band Reject`, `7 Freq Scale (0)`.
- **Dyspozytor** (RVA 0x89030): na zmianę parametrów przelicza współczynniki
  (`0x88f30` dla Pitch/Freq Scale, `0x885b0`/`0x88600` dla Resonance — z tabelą
  „Resonance Limit” indeksowaną `(int)((2−2r)·(−512))`), wybiera kernel zależnie od
  ustawień (`0x886c0`, `0x88a70`, `0x88260`, `0x88410`).
- **Kernel 0x886c0 (odczytany w całości)**: filtr zmiennych stanu z **2 integratorami**
  (stany w `[obj+0x90]` i `[obj+0x94]`), wszystkie **4 wyjścia liczone równolegle**
  (Low Pass, High Pass, Band Pass, Band Reject — bufory `+0xc4/+0xc8/+0xcc/+0xd0`),
  wejście `+0xb8`, Pitch `+0xbc`, Resonance `+0xc0`.
  - Pitch: jeśli < 0 V — gałąź `440·2^(pitch·10−5)` (formuła z `pow`), dla ≥ 0 V —
    odczyt z **tabeli cutoff 512 wpisów** i interpolacja liniowa; potem mnożenie przez
    `2π/sr` i clamp przez limit rezonansu.
  - Resonance: wejście clampowane do `[0, 0.9992]`, tabela „resonance limit” daje
    współczynnik tłumienia; wartość clampowana do `min(g, limit)`.
  - Pętla: nowy `s2 = s2 + g·s1`; `out1 = s2`; `x = input − A·s1 − s2`;
    `s1' = s1 + g·x`; `out2 = s1'`; `out3 = x`; `out4 = x + s2`; dodawane `1e-18`
    (denormal); zejście `fldcw` (precyzja x87).
- **Różnica vs device**: device ma **jeden rezonator TPT SVF per kanał, tylko wyjście
  Band Pass**; częstotliwość z `cf` w kHz (`fk = cf·1000·(f0/440)^fol·2^(mslide−0,5)`),
  Q liniowo 0,5…24,5 z `q 0–100%`. Oryginał: 4 wyjścia (LP/HP/BP/BR), wejście Pitch w
  1 V/okt z tabelą cutoffu i możliwością 1 V/kHz, rezonans 0..0.9992 z tabelą limitu,
  4 kernele jakości, modulacja cutoffu per próbka (audio-rate), 2 integratory.
  Brak w device: LP/HP/BR, wejście „Freq Scale”, tabela cutoffu, limit rezonansu,
  legalne 1 V/okt; obecny model `cf` w kHz jest uproszczeniem.

### 5.3. ADSR (rejestracja pinów, vtable 0x153274, dyspozytor 0xcbbb0)

- **Piny (7)**: `0 Gate (1; >0 V trigger)`, `1 Attack (0; 0V=fastest, 10V=slowest)`,
  `2 Decay (5)`, `3 Sustain (7; poziom 0…10V)`, `4 Release (4)`, `5 Overall Level (10)`,
  `6 Signal Out`.
- **Dyspozytor 0xcbbb0** wybiera jeden z 4 kerneli (`0xca280`, `0xca340`, `0xca3b0`,
  `0xca440`) zależnie od stanów `word [obj+0x150]` i `[obj+0x104]`; do tego
  harmonogram zdarzeń (bufor `0xca690`/`0xca230`, liczniki `[obj+0x130]/[obj+0x134]`).
  Kernel `0xca3b0` konwertuje bufory float→int16 z clampem do `[−1, 1]` (`0x41700000`=15.0,
  `±0x3f7fbe77`), czyli część toru pracuje w **stałoprzecinkowym buforze 16-bit**.
- ADSR-y w grafie: `#1251` (główny, parametry z suwaków), `#1814` (stały: A0 D5 S10 R0),
  `#2142` (obwiednia wibrata: A/R 0…12, D5 S10), `#721` (top-level, A0 D0.05 S0 R0.05).
  Sygnał `#1251.P6` i `#1814.P6` (przez LevelAdj) mieszane w `X-Mix#1227`.
- **Różnica vs device**: device ma **jeden ADSR na głos** w float, parametry UI w %→ms
  (nieliniowe), Sustain % (0–100), brak `Overall Level` jako wejścia ADSR; brak drugiego
  ADSR (#1814) i miksu `GateOrADSRMix`; brak zegarowego bramkowania AND-em i zdarzeń
  scheduling; oryginał ma zakresy napięciowe 0…10 V (0 = najszybszy) i 4 kernele/kowersję
  int16. Attack/Decay/Release w device są inne niż oryginalne 0…10 V.

### 5.4. X-Mix (vtable 0x14cb04, dyspozytor 0x762d0, kernele 0x75e90/0x75f70/0x76070)

- Piny (5): `0 Input A`, `1 Input B`, `2 Mix (0; +5V=A … −5V=B)`, `3 Signal Out (5)`,
  `4 Fade Law (1: 0 Equal Intensity, 1 Equal Power +3dB, 2 Sqr Root)`.
- Dyspozytor przy zmianie `Mix`/`Fade Law` przelicza współczynniki (`0x100b1690`,
  `0x100b1740`), wybiera prawo i jeden z 4 kerneli (m.in. `0x75e90` = liniowa kombinacja
  `out = A·wA + B·wB`; `0x75f70`/`0x76070` = nieliniowe prawa z clampem).
- **Różnica vs device**: urządzenie nie ma modułu X-Mix ani suwaka
  `GateOrADSRMix`; nie ma trzech praw fade (Equal Intensity/Equal Power/Sqr Root),
  wejścia `Mix` −5…+5 V, clampów ani 4 wariantów kerneli. W device miksowanie jest
  zaszyte w `genexpr` (mnożenie/pan o równej mocy — odpowiednik „Equal Power” tylko dla Pan).

### 5.5. Delay2 (piny 6, moduł wbudowany/legacy „Delay2”)

- Piny (6): `0 Signal In`, `1 Modulation (10; 0…10V)`, `2 Signal Out`,
  `3 Delay Time (secs) („1.0”; max 10 s)`, `4 Interpolate Output (0)`, `5 Feedback (0; 0…10)`.
- Wariant 0…10 V (unipolar) jest tym użytym w grafie (6 instancji; m.in. w Pitch Shifter
  `#1727/#1731/#1743/#1747` z P3=0,1 s, P4=1, P5=0; oraz w torze po UD-Reverb
  `#1052/#1797` z P3=1.0 s, P4=0/1).
- **Różnica vs device**: urządzenie nie ma modułu Delay2 (linii opóźniającej do 10 s z
  modulacją czasu 0…10 V, interpolacją i sprzężeniem 0…10). Pitch shifter w device to
  dwa okna Hanna 45 ms + filtr LP; oryginał buduje przesuwnik na 4× Delay2 + rampach
  i X-Mix (bez pętli delay 1 s w urządzeniu). Tor Delay2 po pogłosie znika razem z
  decyzją o usunięciu reverbu.

### 5.6. Pozostałe piny wbudowane (potwierdzone, bez pełnej deasemblacji)

- `Pan` (6): Input, Pan, Left Out, Right Out, Volume, Fade Law — device ma odpowiednik
  (`Pan` −100…100, mix równe moce); oryginał ma 3 prawa fade i Volume 0…10 V (10 V = pełna
  głośność), plus dodatkowe wejście Volume modulowane w kanale 1 przez Clipper (patrz etap A).
- `Level Adj` (3), `VCA` (4), `Clipper` (4), `Multiply/Subtract/Divide` (3), `Fix Values`:
  piny i rola potwierdzone w etapie A; w device nie ma osobnych modułów — odpowiedniki
  arytmetyczne są w `genexpr`, bez wejść modulacyjnych/limitów napięciowych.
- `Controllers` (12), `Voltage To List` (2): rola w etapie A; device nie ma matrycy
  kontrolerów ani wyboru typu przez combo.
- `Oscillator` warianty `U` (bezpośrednie wyjście z pinów) i `1V/kHz`: tylko oryginał.

---

## 6. Zbiorcza tabela różnic (etap B)

| Obszar | Oryginał (deasemblacja) | Device v0.9 | Do zrobienia w kolejnym kroku |
|---|---|---|---|
| `RJ_Swarf` | `(in+prev)/2` dla Pitch>0.6V; bypass <0.5V; blend 0.5–0.6V; Wake nieużywany | brak stopnia | dodać półpróbkowe uśrednianie za oscylatorem (jeśli chcemy zgodności brzmienia) — **implementacja w etapie C** |
| `RJ_Temper` | kwantyzowany indeks z `frac(Input*10)*24 + 2*Root`, 11 pól int, korekta `deg·0.08341667/1024` V (≈±2 ct), bug parzystości pól, sentinel −20 V | 11 stopni ±50 ct, interpolacja, 7 presetów, Root 12-TET | zostawić obecny; ewentualnie udokumentować „oryginalny RJ_Temper jest wadliwy”, nie portować |
| `Oscillator` | 7 przebiegów + noise, Pulse Width, Sync, Phase Mod/PM Depth, Freq Scale 1V/oct/1V/kHz, Gibbs, Anti-Alias, tabela lookup, ~16 kerneli | tylko saw polyBLEP | dodać waveform/PW/anti-alias (etap C); pełne portowanie kerneli nieuzasadnione |
| `SV Filter` | 4 wyjścia LP/HP/BP/BR, 2 integratory, Pitch 1V/okt z tabelą 512, Resonance 0…0.9992 z tabelą limitu, 4 kernele, Freq Scale | 1× TPT bandpass/kanał, `cf` kHz + `fol`, Q 0.5…24.5 | dodać 2. filtr/kanał i wyjścia; rozważyć wejście 1V/okt i limit rezonansu |
| `ADSR` | 0…10 V (A/D/R: 0=najszybszy), Sustain 0…10 V, Overall Level, 4 kernele + int16 + scheduler; 4 instancje w grafie, drugi ADSR#1814 + X-Mix Gate/ADSR | 1 ADSR/głos, %→ms, brak Overall Level, brak 2. ADSR/miksu | dodać Overall Level, drugi ADSR + GateOrADSRMix, ewentualnie skala 0…10 V |
| `X-Mix` | 3 prawa fade, 4 kernele, Mix −5…+5 V, clampy | brak modułu | dodać X-Mix (lub równoważnik) + GateOrADSRMix |
| `Delay2` | linia do 10 s, Modulation 0…10 V, Interpolate Output, Feedback 0…10; 6 instancji (pitch shifter + sieć po reverbie) | brak; pitch shifter = 2 okna Hanna 45 ms | przeprojektować pitch shifter na Delay2+rampy lub zostawić jako świadome uproszczenie |
| `BPM Clock V2` | Pulse Out/Bar Start/Tempo Out/Transport Run/Pulse Divide 64..1; w grafie Pulse Out AND gate → retrigger ADSR | brak | dodać opcjonalny clock retrigger (Live tempo/MIDI clock) |
| `MIDI ControlMeister A/B` | MIDI learn CC→SE MIDI Automator, plik `MIDIControllers.txt`, Learn/Reset All/Status/LED | brak (tylko Live MIDI map + sztywne CC1→Bank, CC2/4/11/16–19→S/R) | MIDI learn/matryca kontrolerów (etap C) |
| `UD-Reverb` | **pominięty** (decyzja: reverb wylatuje z urządzenia) | obecny własny pogłos kombinatoryczny | **usunąć pogłos z device** (etap C) |

## 7. Ograniczenia analizy / czego nie udało się w pełni rozłożyć

- `Delay2`: nie udało się wiarygodnie wytropić kernełu procesu w DLL (fabryka
  `0x10128cf6` to wrapper na obiekt `SE` w `.data`); różnice opisane na podstawie
  rejestracji pinów, stałych DLL i użycia w grafie.
- `Oscillator`: prześledzona rejestracja, dyspozytor kerneli, kernele szumu i puls;
  same kernele przebiegów (`0xab550…0xacff0`, ~16 wariantów) są duże (x87 + tabele) —
  opisane funkcjonalnie (7 przebiegów, parametry, wybór kerneli), bez linia-po-linii.
- `X-Mix`: prześledzony dyspozytor i współczynniki liniowe; dwa nieliniowe kernele
  (`0x75f70`, `0x76070`) tylko zarysowane (clamp + prawo fade).
- `ADSR`: dyspozytor 4 kerneli, scheduler, konwersja int16; pełny wykres czasów
  (0…10 V) wymaga dalszej analizy `0xca230/0xca690` i jednego z kerneli.
- `UD-Reverb` — świadomie pominięty.
- Wszystkie adresy podane jako RVA w obrazie modułu (`VA − 0x10000000`).

**Brak zmian w kodzie urządzenia** (`build_device.py`, `gen_core.genexpr`, `*.js`, `.amxd`)
— etap B jest wyłącznie analityczny, zgodnie z ustaleniem „nie implementuj, wypisuj różnice”.
