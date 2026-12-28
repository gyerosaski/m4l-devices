# NeuTrautonium

Instrument Max for Live (`.amxd`, chunk `iiii`) — clean-room reimplementacja wtyczki
**Neumixturtrautonium** (Rick Jelliffe, 2005; SynthEdit 1.x, VST 2, 32-bit) oparta na
reverse engineeringu oryginalnego DLL. Kod DSP i UI napisany od zera w `gen~` (genexpr)
i `jsui` (mgraphics); nie zawiera kodu ani zasobów binarnych oryginału.

## Skąd wzięła się architektura

Z oryginalnego `Neumixturtrautonium.dll` odzyskano i zdekodowano zasób `SE1/165`
(prosty XOR `0x83` z rekordami 1/3-bajtowymi), a z niego m.in.:

- 6 wbudowanych modułów: `RJ_SWARF.SEP`, `CLOCK2.SEP`, `UD-REVERB.SEM`,
  `MIDICONTROLMEISTER_A/B.SEP`, `RJ_TEMPER.SEP`,
- strony pomocy wtyczki (opis trautonium, mixturtrautonium i samej wtyczki),
- strony interfejsu (bitmapy PNG): `mixture` (auxiliary + kanał 1–4 + nachbar, vibrato,
  frequenz/f/q/pan/mix/a/r), `output` (perkussiv, reverb, pitch shifter), `tuning`
  (portamento, transpose, tune, temperament/root, voicing), `master` (banki I/II/III,
  ton f/q, mixtur mix/pan),
- inwentarz schematu (m.in. 20× Oscillator, 16× SV Filter, 10× RJ_Swarf, 10× Waveshaper,
  12× Delay2, 8× ADSR, 10× X-Mix, 12× Pan) oraz nazwy presetów.

Najważniejsze ustalenia z pomocy, modułów i materiałów z epoki (KVR 2.06.2005, archiwalna
strona produktu):

> „subharmonic synthesis: a high level pulse is sent to four tone generators which each
> divide the pulses from 1 to 20 and generate sawtooths”; „the four divider controls were
> duplicated into three banks selectively by a foot switch: these allow different harmonics
> to be selected during performance”; „There are three banks of settings for the tuning of
> the Sub-Harmonic Oscillators. The MIDI modulation wheel is used to select the bank used.”

Archiwalna strona autora (2007) opisuje też kanał 4: „channel 1–4 each have audio
oscillators, adjustable to various fixed intervals according to the requirements of
sub-harmonic synthesis, **channel 4 also allows adjustable tuning to 'neighbouring'
tones**”. W interfejsie z DLL odpowiada za to wiersz `nachbar` w kolumnach banków I/II/III
na stronie master i panel `Nachbar (kanał 4)` (w starym UI trzy gałki przy kanale 4).

## Co robi ten device (v0.9 – 2 głosy, legato, temperament, modulacje S/R z Osmose/Touché, taby)

Jeden `gen~` z kodem `gen_core.genexpr` (32-bit float, stereo):

1. **Dwa głosy + tryby gry (strona Gra)** — `js poly_voices.js` odbiera nuty z `midiparse`
   i alokuje je do dwóch niezależnych głosów w `gen~` (`v1pitch/v1vel/v1gate/v1trig`,
   `v2pitch/v2vel/v2gate/v2trig`). Każdy głos ma własne 4 oscylatory subharmoniczne,
   oscylator pomocniczy, 4 filtry SVF, obwiednię ADSR, wibrato z obwiednią i portamento.
   Menu **`Tryb gry`**:
   - **Polifonia 2** (domyślny): dwie nuty brzmią jednocześnie; trzecia nuta przejmuje
     najstarszy głos (voice stealing); każda nuta ma własny atak.
   - **Legato**: jeden głos; nakładana nuta (grana bez puszczania poprzedniej) zmienia
     tylko wysokość (płynnie przez Portamento), bez ponownego ataku obwiedni ani wibrata;
     puszczenie nuty wraca do ostatnio trzymanego klawisza.
   - **Mono**: jeden głos z ponownym atakiem przy każdej nowej nucie.
   Zmiana trybu gasi aktywne głosy. Panel „Stan” pokazuje ostatnią nutę i stan bramki.
2. **Strojenie** — `pitch` z MIDI + transpozycja (semitory) + tune (centy) + portamento (glide).
3. **Temperament z presetami (strona Strój)** — 11 odchyłek `T I`…`T XI` w centach
   (−50…+50 ct) względem stroju równomiernego, menu `Root` (C…B) i menu `Preset stroju`.
   Odchyłki są liczone od rootu i powtarzają się co oktawę („short scale”); w `genexpr`
   dla każdego głosu wyznaczana jest odchyłka stopnia z liniową interpolacją między
   sąsiednimi półtonami (działa płynnie z portamento). Presety (root = C):
   `Równomierny (12-TET)`, `Pitagorejski`, `Średniotonowy 1/4`, `Just intonation (C)`,
   `Werckmeister III`, `Kirnberger III`, `Maqam Rast (ćwierćtony)`; wybór presetu ustawia
   root i wszystkie 11 gałek.
4. **Banki I/II/III podziałów** — każdy z 4 kanałów ma **trzy** nastawy dzielnika
   (`1:1`…`1:20`), osobne dla banku I, II i III. Aktywny bank wybiera `genexpr` na
   podstawie parametru `bank` (0/1/2). Domyślnie:

   | Kanał | Bank I | Bank II | Bank III |
   |---|---|---|---|
   | 1 | 1:1 | 1:1 | 1:2 |
   | 2 | 1:2 | 1:3 | 1:3 |
   | 3 | 1:3 | 1:4 | 1:5 |
   | 4 | 1:4 | 1:6 | 1:8 |

   **Przełączanie banku jak w oryginale:** kółko modulacji MIDI (**CC1**) wybiera bank
   zakresem obrotu — `0–42` → Bank I, `43–85` → Bank II, `86–127` → Bank III
   (`midiparse` → wyjście kontrolerów → `route 1` → `expr int(value / 42.6667)` → menu
   `Bank`). Można też wybrać bank ręcznie menu **Bank** (parametr Live, automatyzowalny).
5. **4 kanały subharmoniczne** — falosie piłokształtne z korekcją polyBLEP o częstotliwości
   `f0 / dzielnik` aktywnego banku.
6. **Nachbar (kanał 4)** — dodatkowe strojenie oscylatora kanału 4 do tonów sąsiednich:
   `f4 = f0 / dzielnik × 2^(nb / 1200)`, gdzie `nb` to przesunięcie w centach
   (−100…+100 ct) zależne od aktywnego banku (`Nachbar I/II/III`). Zero oznacza dokładny
   podział subharmoniczny, a ±100 ct sięga sąsiedniego półtonu. Rezonator kanału 4
   (key-following `fk4 = f4 × Rezonans`) podąża za przestrojonym oscylatorem; kanał 4
   zachowuje własne Q, Mix i Pan.
7. **Wibrato automatyczne** — LFO `vbrate` 2–8 Hz (domyślnie 6,0 Hz — wartość startowa 0,006
   z oryginalnego slidera lfOscillator), głębokość
   `Wibrato` 0–100 ct, obwiednia głębokości z **Atakiem** i **Release** 0–12 s
   (`Wibr. atak` / `Wibr. rel.` w procentach: `12000·(x/100)² ms`). Po note-on faza LFO
   jest zerowana, a głębokość narasta od 0 przez Atak („opóźnione wejście”); po puszczeniu
   nuty wygasa przez Release. Menu `Wibr. preset` (I/II/III) wczytuje wartości do czterech
   gałek wibrata:

   | Preset | Wibrato (ct) | Tempo (Hz) | Atak (%) | Release (%) |
   |---|---|---|---|---|
   | I (delikatne) | 15 | 6,0 | 25 | 20 |
   | II (śpiewne) | 35 | 5,8 | 32 | 25 |
   | III (dramatyczne) | 60 | 6,5 | 40 | 32 |

8. **Ręczny bend i ekspresja Osmose (wariant B / MPE)** — `js osmose_mpe.js` parsuje
   surowe bajty z `midiin` i śledzi kanał aktywnej nuty (filtr głosu): wyjście 0 = pitch bend
   (−1…+1), 1 = channel pressure (0…1, MPE Press), 2 = CC74 (MPE Slide/Timbre, 0…1);
   wyjścia 3…10 to CC1, CC2, CC4, CC11 i CC16–CC19 (Mod Wheel, Breath, Foot, Expression,
   osie Touché) z dowolnego kanału.
   - bend → `bendct = mb × 4800` (stały zakres MPE ±48 półtonów; wygładzenie 1-pole
     ~3 ms, ten sam wykładnik `f0` co wibrato automatyczne; zakres zgięcia ustawia się
     wyłącznie w Osmose — Ext MIDI → Sensitivity → Bending),
   - pressure → `pgain = 0,65 + 0,35 × mpress` (wzmocnienie wyjścia; 1 = pełny poziom),
   - CC74 → mnożnik częstotliwości filtrów `2^(mslide − 0,5)` (±½ oktawy).
   Bez wiadomości domyślnie `mpress = 1`, `mslide = 0,5` (neutralnie). W trybie MPE Osmose
   kanały są per nuta, więc bend/pressure/CC74 z innych trzymanych klawiszy są ignorowane;
   w trybie single-channel wszystko działa na kanale 1.
9. **Modulacje S/R (strona „S/R”)** — `S Mod` (`smod`, 0–100%) i `R Mod` (`rmod`, 0–100%)
   oraz źródła `Źr. S Mod` / `Źr. R Mod` wybierane z menu: `Wyłączony`,
   `Osmose Press (MPE)` (channel pressure aktywnej nuty), `Osmose Slide (CC74)`,
   `Velocity` (osobno dla każdego głosu, `vel/127`), `Mod Wheel (CC1)`, `Breath (CC2)`,
   `Foot pedal (CC4)`, `Expression (CC11)` oraz osie Touché: `Touché dół (CC16)`,
   `Touché góra (CC17)`, `Touché lewo (CC18)`, `Touché prawo (CC19)`.
   - `S Mod`: podnosi poziom Sustain — `sus_eff = sus + (smod/100) · src · (1 − sus)`;
     przy 100% pełne wychylenie źródła daje Sustain = 100%.
   - `R Mod`: wydłuża Release — `rel_eff = rel_ms · 2^((rmod/100) · src · 3)` (maks. 8×).
   Wartości źródeł są normalizowane do 0…1 i wygładzane 1-pole ~15 ms. `js osmose_mpe.js`
   przekazuje Press/Slide z aktywnego kanału Osmose (per nuta) oraz CC1/2/4/11/16–19
   z dowolnego kanału (Touché w trybie standalone domyślnie wysyła CC16–CC19).
   `Mod Wheel (CC1)` jednocześnie przełącza Bank (zgodnie z oryginałem) — do modulacji
   wygodniej użyć Breath, Expression, osi Touché albo Osmose.
10. **Oscylator pomocniczy (Frequenz)** — piła śledząca ton master z dostrojeniem
   `Frequenz`: `f_aux = f0 × 2^(auxdet / 1200)`, gdzie `auxdet` = `Aux Frequenz` 0–12 ct
   (domyślnie 4,8 ct; oryginalny slider „Pitch” 0–0,01 V przy 1 V/oktawę, start 0,004 V).
   Oscylator jest odsunięty od tonu podstawowego o kilka centów, co daje wolne dudnienie
   (beat) i efekt celesty; poziom `Aux Mix` (0–100%) podaje go do wszystkich rezonatorów
   (jak w oryginale).
11. **Filtry per kanał (strona „Filtry”)** — 4 rezonatory SVF (TPT state-variable bandpass),
   po jednym na kanał, każdy z niezależnymi:
   - **Częst. f** (`cf1..cf4`, 0,05–8,0 kHz; domyślnie 0,44 / 0,22 / 0,1467 / 0,11 kHz, czyli
     częstotliwość subharmoniczna kanału przy A4 w banku I),
   - **Q** (`q1..q4`, 0–100% → Q 0,5..24,5),
   - **Follow / Formant** (`fol1..fol4`, przełącznik `live.toggle`; domyślnie Follow ON).
   Częstotliwość środkowa filtra: `fk_n = cf_n × 1000 × (f0/440)^fol_n × 2^(mslide−0,5)` Hz.
   W trybie **Follow** (`fol=1`) filtr podąża za masterem (w A4 pokrywa się z `cf`, oktawę
   wyżej podwaja się); w trybie **Formant** (`fol=0`) cutoff jest stały i równy `cf`.
   (Wcześniejszy globalny `Rezonans` został usunięty — jego rolę przejęły per-kanałowe `cf`.)
12. **Mix i panorama** (równe moce, wspólne dla banków) + **obwiednia ADSR**
   (Atak/Decay/Sustain/Release) z czułością na velocity oraz modulacją S/R.
13. **Pogłos** — 4 kombinatory na stronę (długości w stylu Freeverb), tłumienie w pętli,
    sprzężenie od `Rozmiar`, miks `Pogłos` (0..100%).
14. **Pitch shifter** — dwa okna Hanna (45 ms) z przesuwnym wskaźnikiem odczytu, filtr
    dolnoprzepustowy, miks `Pitch mix`, przesunięcie `Shift` ±12 semitonów.
15. **Wyjście** — `Poziom` i bezpieczne ograniczenie ±0,98.

### Taby (strony)

Urządzenie ma pasek **`Strona`** (`live.tab`, parametr zapisywany w secie): **Miks** (domyślna),
**Filtry**, **Gra**, **Strój** i **S/R**. `live.tab` wysyła numer strony do `jsui` (`page N`,
rysowanie paneli) oraz przez `select 0 1 2 3 4` do `thispatcher` (`script show/hide <kontrolka>`),
który pokazuje/ukrywa kontrolki Live przypisane do strony. Na stronie **Miks** są: kanały
(dividery banków, Mix, Pan), Nachbar, Pomocniczy, Strojenie, Wibrato, Obwiednia, Pogłos,
Pitch shifter, Wyjście, Stan i Bank. Na stronie **Filtry** są 4 duże panele kanałów
z `Częst.`, `Q` i przełącznikiem `Tryb` (Follow/Formant). Na stronie **Gra** jest menu
`Tryb gry` (Polifonia 2 / Legato / Mono) oraz opis głosów i legato. Na stronie **Strój**
są menu `Root`, 11 gałek `T I`…`T XI` (centy) i menu `Preset stroju` z opisem presetów.
Na stronie **S/R** są gałki `S Mod` i `R Mod`, menu `Źr. S Mod` i `Źr. R Mod` oraz opis
źródeł Osmose/Touché i sposobu działania modulacji.

### Parametry Live (75 kontrolek: 51 diali + 19 menu + 4 toggle + 1 tab)

| Grupa | Parametry (shortname) |
|---|---|
| Kanał 1–4 | `K1 Podz I`, `K1 Podz II`, `K1 Podz III` (menu `1:1`…`1:20`), `K1 Mix`, `K1 Pan` … `K4 Pan` |
| Gra | `Tryb gry` (menu: `Polifonia 2`, `Legato`, `Mono`) |
| Temperament (Strój) | `Root` (menu: `C`…`B`), `T I`…`T XI` (−50…+50 ct), `Preset stroju` (menu 7 presetów) |
| Modulacje S/R | `S Mod`, `R Mod` (0–100%), `Źr. S Mod`, `Źr. R Mod` (menu: `Wyłączony`, `Osmose Press (MPE)`, `Osmose Slide (CC74)`, `Velocity`, `Mod Wheel (CC1)`, `Breath (CC2)`, `Foot pedal (CC4)`, `Expression (CC11)`, `Touché dół (CC16)`, `Touché góra (CC17)`, `Touché lewo (CC18)`, `Touché prawo (CC19)`) |
| Filtry kanałów 1–4 | `K1 Częst.` … `K4 Częst.` (0,05–8,0 kHz), `K1 Q` … `K4 Q` (0–100%), `K1 Follow` … `K4 Follow` (toggle: off = Formant, on = Follow) |
| Nachbar (kanał 4) | `Nachbar I`, `Nachbar II`, `Nachbar III` (−100…+100 ct, osobno dla banku I/II/III) |
| Oscylator pomocniczy | `Aux Frequenz` (0–12 ct, domyślnie 4,8 ct), `Aux Mix` (0–100%) |
| Strojenie | `Transp.` (±24 st), `Tune` (±50 ct), `Portam.` (0–100%) |
| Wibrato | `Wibrato` (0–100 ct), `Wibr. tempo` (2–8 Hz), `Wibr. atak` (0–100% → 0–12 s), `Wibr. rel.` (0–100% → 0–12 s), `Wibr. preset` (menu: `I`, `II`, `III`) |
| Obwiednia | `Atak`, `Decay`, `Sustain`, `Release` (0–100%), `Velocity` (0–100%) |
| Pogłos | `Pogłos` (0–100%), `Rozmiar` (0–100%) |
| Pitch shifter | `Shift` (±12 st), `Pitch mix` (0–100%) |
| Wyjście | `Poziom` (0–100%) |
| Bank | `Bank` (menu: `Bank I`, `Bank II`, `Bank III`) |
| Strona | `Strona` (tab: `Miks`, `Filtry`, `Gra`, `Strój`, `S/R`) |

Skale czasu (Portamento/Atak/Decay/Release oraz Wibr. atak/Wibr. rel.) są w procentach
0–100 (Live ogranicza zakresy `live.dial`, więc dłuższe czasy są wyrażone w procentach),
a `genexpr` i `jsui` przeliczają je nieliniowo na ms/s:
Portamento `2000·(x/100)² ms`, Atak `2000·(x/100)³ ms`, Decay `2000·(x/100)² ms`,
Release `5000·(x/100)^2,5 ms`, Wibrato Atak/Release `12000·(x/100)² ms` (wyświetlane
w ms lub s). Gałki są parametrami zmiennoprzecinkowymi (`parameter_type 0`), więc
np. `Wibr. tempo` = 5,8 Hz czy `Aux Frequenz` = 4,8 ct są przechowywane dokładnie.

Każdy `live.dial`, `live.menu`, `live.toggle` i `live.tab` ma polski tytuł i opis Info View
(`annotation_name` + `annotation`) oraz krótką nazwę automatyzacji (`parameter_longname`).
Tło, panele, nagłówki, podpisy i wartości (z jednostkami) rysuje `jsui`; kontrolki to
prawdziwe obiekty `live.*`, więc działają automatyzacja, MIDI mapping, Push i zapis w `.als`.

### Rysowanie łuków gałek (`needlemode`, kolory)

W Live 12.4 / Max 9.1 `live.dial` rysuje łuk wartości według atrybutu `needlemode`
(`0 = Automatic`, `1 = Unipolar`, `2 = Bipolar`). Bez jawnego ustawienia (tryb `Automatic`)
wypełnienie było rysowane błędnie — akcentem pokryty był cały pierścień poza odcinkiem
między 12:00 a igłą (np. 0% pokazywało pół pierścienia, a 50% cały pierścień). Dodatkowo
w tym runtime kolor łuku wartości to **`dialcolor`** (akcent), a kolor pozostałej części
pierścienia to **`fgdialcolor`** (ciemny tor `#4c4c4c`) — odwrotnie niż sugerują nazwy.
Dlatego `build_device.py` ustawia na każdej gałce:

- `needlemode = 1` (Unipolar: łuk od minimum do wartości) dla zakresów bez zera
  (0–100%, 0–12 ct, 2–8 Hz, 0,05–8 kHz) — 30 gałek,
- `needlemode = 2` (Bipolar: łuk od 12:00 do wartości) dla zakresów przechodzących przez
  zero (`Pan`, `Transp.`, `Tune`, `Shift`, `Nachbar`, `T I`…`T XI`) — 21 gałek,
- `dialcolor`/`activedialcolor` = kolor akcentu gałki, `fgdialcolor`/`activefgdialcolor` =
  `#4c4c4c` (tor pierścienia), igła `#d8d8d8`.

`validate()` w `build_device.py` pilnuje obu rzeczy (poprawnego `needlemode` względem
zakresu oraz właściwych par kolorów).

## Pliki

| Plik | Opis |
|---|---|
| `build_device.py` | generator patchera `.amxd`/`.maxpat` (Python 3, bez zależności) |
| `gen_core.genexpr` | kod DSP (`gen~` codebox) |
| `neutrautonium_ui.js` | panel `jsui` (mgraphics): tło, panele, podpisy, wartości, panel Stan |
| `osmose_mpe.js` | parser surowych bajtów MIDI: bend/pressure/CC74 aktywnej nuty Osmose (filtr kanału) + CC1/2/4/11/16–19 (Mod Wheel, Breath, Foot, Expression, osie Touché) |
| `poly_voices.js` | alokacja 2 głosów i tryby gry: Polifonia 2, Legato (bez retriggera), Mono |
| `NeuTrautonium.amxd` | produkt buildu (instrument Max for Live) |
| `NeuTrautonium.maxpat` | ten sam patcher do debugowania w Max |
| `screenshots/01_live_device.png` | zrzut strony **Miks** w Live 12 (kanały + Nachbar + Pomocniczy; Strojenie, Wibrato, Obwiednia, efekty, Osmose, Stan, Bank, Strona) |
| `screenshots/02_filtry.png` | zrzut strony **Filtry** w Live 12 (4 panele: Częst., Q, Follow/Formant) |
| `screenshots/03_gra.png` | zrzut strony **Gra** w Live 12 (menu Tryb gry + opis głosów i legato) |
| `screenshots/04_stroj.png` | zrzut strony **Strój** w Live 12 (Root, T I…T XI, Preset stroju) |
| `screenshots/05_sr.png` | zrzut strony **S/R** w Live 12 (S Mod, R Mod, źródła, opis Osmose/Touché) |
| `README.md` | ten plik |
| `analysis/stageA_report.md` | raport etapu A: netlista, piny modułów, architektura oryginału, tabela „oryginał vs device” |
| `analysis/se1_netlist.json`, `analysis/se1_netlist.txt` | pełna netlista SE1 (751 linii, 446 sieci, 271 modułów/kontrolek, piny z nazwami) |
| `analysis/se1_module_params.json` | baza pinów modułów wbudowanych (nazwa, domyślna, opis; `(*)` = wywnioskowane) |
| `analysis/se1_control_presets.json`, `analysis/se1_patchmanager.json`, `analysis/se1_patch_names.json` | dane presetowe odzyskane z SE1 (61 tablic `vals` × 128, krzywe WaveShapera, nazwy presetów) |

Przebudowa (z dowolnego katalogu):

```powershell
python D:\repozytoria\m4l-devices\devices\NeuTrautonium\build_device.py
```

## Instalacja i użycie w Live 12

1. Skopiuj `NeuTrautonium.amxd`, `neutrautonium_ui.js`, `osmose_mpe.js` oraz
   `poly_voices.js` do jednego folderu w
   `Documents\Ableton\User Library\Presets\Instruments\Max Instrument\NeuTrautonium\`
   (wszystkie `.js` muszą leżeć obok `.amxd`).
2. W Live: Browser → User Library → Presets → Instruments → Max Instrument →
   NeuTrautonium; przeciągnij na ścieżkę **MIDI**.
3. Graj nutami MIDI. W panelu każdego kanału menu `I`, `II`, `III` ustawiają dzielniki
   w trzech bankach; menu `Bank` (lub kółko modulacji CC1) wybiera aktywny bank.
   Panel `Nachbar (kanał 4)` dostraja oscylator kanału 4 w każdym z banków I/II/III
   (przesunięcie w centach); aktywna jest wartość z banku wybranego menu `Bank`.
   Panel „Stan” pokazuje ostatnią nutę, jej częstotliwość i stan bramki.
4. **Osmose (ręczne wibrato, MPE lub single-channel):** podłącz Osmose portem 1 (play)
   i wybierz w Live MIDI From = Osmose Port 1. W Osmose w External MIDI możesz użyć presetu
   **„mpe”** (w Live: Settings → MIDI → Osmose Port 1 → Track + MPE) albo presetu
   jednokanałowego (legacy). Patcher ma włączone `is_mpe` („Patch supports MPE” w
   Inspectorze Max for Live) — bez tego Live nie przekazuje do `midiin` per-nutowego
   pitch bendu ani CC74. `js osmose_mpe.js` filtruje bend/pressure/CC74 po kanale
   aktualnie granej nuty, więc w MPE ruch klawisza na boki działa per-nuta.
   - **Pitch bend (oś X)** ma stały zakres standardu MPE ±48 półtonów; zakres zgięcia
     klawiszy ustawia się wyłącznie w Osmose (Ext MIDI → Sensitivity → Bending), a urządzenie
     nie ma już osobnej kontrolki `Zgięcie`. Delikatne bujanie klawiszem daje wibrato;
     do gry tylko na ręcznym wibrato ustaw `Wibrato` = 0.
   - **Channel pressure** (oś nacisku Osmose) moduluje głośność w zakresie 65–100%.
   - **CC74** (oś Aftertouch/Timbre Osmose) przesuwa rezonans rezonatorów o ±½ oktawy.
   - **Touché:** podłącz przez USB i wybierz w Live MIDI From = Touché; w trybie standalone
     domyślnie wysyła CC16–CC19 (oś dół/góra/lewo/prawo), które są dostępne jako źródła S/R.
     Gdy Touché działa w Slave Mode z Lié, CC16–CC19 trafiają do Lié, a nie do Live.

5. **Tryb gry (strona Gra):** `Polifonia 2` (dwa głosy, domyślny), `Legato` (jeden głos,
   nakładane nuty bez ponownego ataku — używaj z `Portam.` na stronie Miks dla płynnych
   przejść) lub `Mono` (jeden głos, każda nuta z atakiem). W Legato/Mono puszczenie nuty
   wraca do ostatnio trzymanego klawisza.
6. **Temperament (strona Strój):** wybierz `Preset stroju` (np. Pitagorejski, Średniotonowy
   1/4, Just intonation, Werckmeister III, Kirnberger III, Maqam Rast), aby ustawić Root = C
   i odchyłki `T I`…`T XI`; potem możesz zmienić `Root` (C…B) lub ręcznie dostroić stopnie.
7. **Modulacje S/R (strona S/R):** wybierz źródło dla `S Mod` (np. `Osmose Press (MPE)`) i `R Mod`
   (np. `Touché góra (CC17)` lub `Velocity`), a potem ustaw czułość gałkami `S Mod` / `R Mod`.
   Przykład: `Sustain` = 20%, `S Mod` = 100%, `Źr. S Mod` = `Velocity` — mocniejsze nuty
   podtrzymują wyższy poziom; `R Mod` = 100% z `Osmose Press` wydłuża wybrzmienie po puszczeniu
   klawisza. Przy źródle `Wyłączony` lub bez wiadomości modulacja nie zmienia dźwięku.

Parametry zapisują się w secie `.als` i są widoczne w automatyzacji jako 75 parametrów
(plus `Device On`); brak ukrytych makr.

## Weryfikacja

- `python build_device.py`: walidacja patchera (spójność patchlines, 51 diali + 19 menu
  + 4 toggle + 1 tab = 75 kontrolek, polskie adnotacje, menu `parameter_type=2` z enum,
  12 menu dzielników przez `+ 1`, routing CC1 → `Bank`, `midiin` → `js osmose_mpe.js`
  (11 wyjść: 0/1/2 → `prepend mbend/mpress/mslide`, 1 → `mafter`, 2 → `mcc74`,
  3…10 → `mcc1/mcc2/mcc4/mcc11/mcc16..mcc19` → `gen~`), `midiparse` → `js
  poly_voices.js` (wyjście 0 → `gen~` z `v1pitch/v1vel/v1gate/v1trig/v2...`, wyjście 1
  → `jsui`), `playmode` → `prepend playmode` → `poly_voices.js`, preset wibrata
  `vibsel` → `select 0 1 2` → 12 message boxów → 4 gałki wibrata, preset stroju
  `tpreset` → `select 0..6` → `Root` + 11 gałek, taby: `live.tab` →
  `prepend page` → `jsui` i `page_select` (`select 0 1 2 3 4`) → 370 message boxów
  `script show/hide` → `thispatcher`, `gen~` param objects (`smod`, `rmod`, `smodsrc`,
  `rmodsrc`, `mafter`, `mcc1..mcc19`), `jsui` jako pierwszy box z
  `background`/`ignoreclick`, brak globalnego `resf`, obecność `cf1..cf4`,
  `fol1..fol4`, `q1..q4`, `v1pitch..v2trig` w `genexpr`).
- Łuki `live.dial` w Live 12.4.17 (Max 9.1.5, skala 100%): po ustawieniu `needlemode`
  i zamianie kolorów (`dialcolor` = akcent łuku wartości, `fgdialcolor` = tor) igła
  i wypełnienie pokrywają się z wartością. Sprawdzone na zrzucie strony Miks (pomiar kątowy
  pikseli + podgląd): `K1 Mix` 70% → akcent od 7:30 do igły (~1:50); `K1 Pan` −40
  (zakres ±100) → akcent od 10:00 do 12:00; `K2 Pan` +40 → akcent od 12:00 do igły;
  `Transp.` i `Tune` 0 (50% zakresu bipolarnego) → brak akcentu; `Portam.` 0% → brak
  akcentu; `Rozmiar` 50% → akcent od 7:30 do 12:00; `Głęb.` 15% / `Atak` 25% / `Pogłos`
  25% → akcent tylko od 7:30 do igły; `Poziom` 80% → akcent od 7:30 do ~3:00; `Nachbar`
  i `Shift` 0 → brak akcentu; `Aux Frequenz` 40% → akcent od 7:30 do igły. Zmiana
  parametrów przez Live API (`set_device_parameter`) od razu aktualizuje igłę, łuk i wartość
  `jsui`. Przed poprawką (bez `needlemode`, z zamienionymi kolorami) wszystkie 51 gałek
  miały odwrócone wypełnienie (akcent wszędzie poza odcinkiem 12:00–igła).
- `osmose_mpe.js`: test w Node na strumieniu MPE (note-on kanały 2/3, bend 14-bit,
  pressure, CC74, note-off) — bend/pressure/CC74 przechodzą tylko z aktywnego kanału,
  nowa nuta startuje od bend = 0; test CC (CC1/2/4/11/16–19 z różnych kanałów) —
  wyjścia 3…10 odbierają wartości niezależnie od kanału, a pressure z nieaktywnego
  kanału jest ignorowane.
- `poly_voices.js`: test w Node — Polifonia 2 (2 nuty → v1/v2; 3. nuta przejmuje
  najstarszy głos; note-off odpowiedniego głosu), Legato (pierwsza nuta: pitch+vel+gate+trig;
  nakładana: tylko pitch, bez gate/trig; puszczenie wraca do trzymanej nuty), Mono
  (każda nuta z trig; powrót do trzymanej nuty z trig), zmiana trybu gasi głosy.
- `skills/max-for-live-design-principles/scripts/audit_amxd.py`: **23/23 PASS**;
  75 parametrów, 75 kontrolek, 75/75 z polskimi adnotacjami.
- Live 12.4.17 (Windows, 125%): device ładuje się jako `MxDeviceInstrument` z **76
  parametrami** (75 + `Device On`); domyślne: `Tryb gry` = Polifonia 2, `Strona` = Miks,
  `Root` = C, `T I`…`T XI` = 0 ct, `Preset stroju` = Równomierny (12-TET),
  `K1..K4 Częst.` = 0,44 / 0,22 / 0,1467 / 0,11 kHz, `K1..K4 Follow` = on,
  `K1..K4 Q` = 50, `Wibrato` = 15 ct, `Wibr. tempo` = 6,0 Hz, `Wibr. preset` = I,
  `Aux Frequenz` = 4,8 ct, `Aux Mix` = 0, `S Mod` = 0, `R Mod` = 0,
  `Źr. S Mod` = `Wyłączony`, `Źr. R Mod` = `Wyłączony`.
- Uwaga przy kompilacji `genexpr`: zmienna `cg` musi być zainicjalizowana na najwyższym
  poziomie przed `if` (przypisanie tylko w gałęziach `if/else` powodowało „variable cg
  is not defined” i błąd kompilacji gen~); log Max (`MaxPlug.log`) potwierdził czysty
  kompilację po poprawce.
- Test 2 głosów w Live: A3 vel 110 → meter ≈ 0,7196; A3 + C4 jednocześnie → meter
  ≈ 0,7693 (oba głosy sumują się na wyjściu); `Tryb gry` = Legato → ≈ 0,7234 (jeden
  głos); `Tryb gry` = Mono → ≈ 0,7137; parametry `Tryb gry` i `Strona` odczytują się
  poprawnie. Brak sprzętowego Osmose w środowisku testowym — tor MPE zweryfikowany
  testem parsera i kompilacją `genexpr`.
- Temperament w Live: `Preset stroju` = 1 (Pitagorejski) ustawia `T I`…`T XI` =
  13,685 / 3,910 / −5,865 / 7,820 / −1,955 / 11,730 / 1,955 / 15,640 / 5,865 / −3,910 /
  9,775 ct (Root = C); preset 5 (Kirnberger III) ustawia −9,775 / −6,843 / −5,865 /
  −13,686 / −1,955 / −9,776 / −3,422 / −7,820 / −10,265 / −3,910 / −11,731 ct;
  preset 0 (Równomierny) zeruje wszystkie. Dźwięk z temperamentem: A3 vel 110 →
  meter ≈ 0,7238 (kompilacja `genexpr` bez błędów w `MaxPlug.log`).
- Modulacje S/R w Live (12.4.17): przy `Sustain` = 0% i A3 vel 110 `S Mod` = 0% daje
  meter 0, a `S Mod` = 100% ze źródłem `Velocity` podnosi poziom do meter ≈ 0,7096;
  to samo źródło `Osmose Press (MPE)` bez komunikatu pressure daje 0 (parametr `mafter`
  startuje od 0). `R Mod` = 100% ze źródłem `Velocity` przy `Release` = 100% daje
  po 11 s od uruchomienia klipu (nuta 2 s + wybrzmienie) meter ≈ 0,5054, a z `R Mod` = 0
  w tym samym momencie 0. Menu źródeł czytają się jako tekst (`Velocity`,
  `Osmose Press (MPE)`), kompilacja `genexpr` bez nowych błędów w `MaxPlug.log`.
  Brak sprzętowego Osmose/Touché w środowisku testowym — kanał CC16–CC19, Press i Slide
  zweryfikowano testem parsera w Node oraz kompilacją i audio-testem `genexpr`.
- Oscylator pomocniczy (`Frequenz`) w Live: `Aux Frequenz` = 4,8 ct, `Aux Mix` = 0% →
  A3 vel 110 daje meter ≈ 0,7004; `Aux Mix` = 100% przy 4,8 ct → ≈ 0,7281;
  `Aux Frequenz` = 12 ct (przy `Aux Mix` = 100%) → ≈ 0,7401; kompilacja `genexpr`
  bez błędów w `MaxPlug.log`. `Wibr. tempo` ma domyślnie 6,0 Hz (preset I również 6,0 Hz).
- Parser SE1 (etap 1–2): **134/134 moduły** (`0x829f`) i **50/50 sliderów** (`0x82ff`,
  `se1_sliders.json`) sparsowane z `SE1_decoded.bin`. Slidery potwierdzają układ
  oryginału: kanały 1–4 mają tylko `Pitch` (−1…9), `Pan` (−5…5), `Volume` (0…10) i
  `Resonance` (0…9,7); pojedynczy zestaw wibrata (`Pitch` 0,002…0,008, `Vib depth`
  0…0,05, `Attack` 0…12, `Release` 0…12) i pojedynczy `Pitch` oscylatora pomocniczego
  (0…0,01) są wspólne (kontener 16), a w kontenerze 11 są slidery modulacji
  (`Aftertouch`, `Modulation`, `Velocity`, `Attack/Decay/Sustain/Release`, `Release Mod`,
  `Volume`, `Expression`, `Amount`). **Nie ma per-kanałowych `a`, `r`, `frequenz`** —
  te pokrętła dotyczą wyłącznie wibrata i oscylatora pomocniczego.
- Parser SE1 (etap 3 — pełny): emulator readera (`se1_reader_emu.py` / `se1_walk.py`)
  przeszedł cały dokument od offsetu `0x36ac31` do EOF (`0x39b7b2`): **3779 uchwytów,
  751 obiektów `CLine2`, 135 modułów `CUG`, 0 nierozwiązanych referencji**. Mechanizm
  slotów: klasa definiowana `ff ff <ver> <len> <nazwa>` dostaje deskryptor w slocie N
  (ID `0x8000|N`, np. `0x803a` CContainer, `0x803c` CPlugFeature, `0x8040` CPlugIO2,
  `0x8042` CPlug2, `0x804e` CLine2, `0x8077` CPlugFeature4, `0x807e` CPlugFeature3,
  `0x8081` CPlugFeature2, `0x808e` CPlugNameable, `0x829f` CUG, `0x82db` CPlugin2,
  `0x82ff` Ctl_Slider, `0x830c` Ctl_Combo, `0x887b` Ctl_WaveShape), a instancja w N+1;
  referencje `<0x8000` to indeksy tej samej tablicy. `CPatchManager` zawiera listę
  128 nazw presetów (`se1_patch_names.json`: m.in. `Morton`, `Josef`, `Ryuichi`, `Zippy`,
  `N-S_strings_I`, `Telstar`, `deMille`, `Velvet Bassoon`, `Plucked`, potem `Patch 1..128`)
  oraz 5 prototypów `WaveShaper` (po 128 krzywych) i `Patch Mem - List B`.
- Z dokumentu wyciągnięto **6 osadzonych modułów SEM** (`sem/`): `RJ_SWARF.SEP`,
  `CLOCK2.SEP`, `UD-REVERB.SEM`, `MIDICONTROLMEISTER_B.SEP`,
  `MIDICONTROLMEISTER_A.SEP`, `RJ_TEMPER.SEP` (do dalszej deasemblacji). W grafie
  potwierdzono obecność: `CPlugin2 RJ_Temper`, 5× `CPlugin2 RJ_Swarf`, 5×
  `Ctl_WaveShape`, `Synthedit BPM Clock V2`; moduły `CUG`: 26× IO Mod, 24× Fixed Values,
  11× Oscillator, 10× Level Adj, 8× SV Filter, 8× Subtract, 8× Clipper, 7× Multiply,
  6× Delay2, 5× X-Mix, 4× ADSR, 4× Divide, 4× Pan, 2× 1 Pole HP, 2× VCA, po 1× Midi to CV,
  Voice Combiner, Controllers, Comparator, AND Gate, Voltage To List.
- **Etap A (analiza semantyczna grafu) — zakończony**: `se1_netlist.py` buduje netlistę
  z pełnego grafu: **751 linii = 735 sygnałowych + 16 GUI/właściwości**, **446 sieci**,
  0 nierozwiązanych końców; 5 największych sieci to szyna pitch `N0001` (115 gniazd),
  gate/wake `N0002` (48), wejście filtrów `N0003` (25), wybór banku `N0004` (22),
  szyny L/R `N0005`/`N0006` (po 21). Z kodu rejestracji modułów w DLL odczytano nazwy,
  wartości domyślne i zakresy pinów modułów wbudowanych (Oscillator 10 pinów, SV Filter 8,
  ADSR 7, Delay2 6, X-Mix 5, Pan 6, Clipper/1 Pole HP 4, Level Adj/Multiply/Subtract/Divide
  3, Comparator/Midi to CV itd.) i porównano z device. Wnioski i tabela „oryginał vs
  device” są w `analysis/stageA_report.md`, dane w `analysis/se1_netlist.{json,txt}`,
  `analysis/se1_module_params.json`, `analysis/se1_control_presets.json`,
  `analysis/se1_patchmanager.json`. Najważniejsze ustalenia: oryginał ma **2 SV Filter na
  kanał** (Hi Pass → Band Pass) i **wspólną szynę N0003** dla wszystkich kanałów + aux;
  tor kanału to `Oscillator → RJ_Swarf → Ctl_WaveShape → SVF → Pan`; **Nachbar** to
  3 suwaki 0…−0,2 V (0…−240 ct) wybierane bankiem i sumowane z `log2(dzielnika)` tylko
  w kanale 4; **Aux Frequenz** (0…0,01 V = 0…12 ct) jest w grafie wpięty w całą szynę
  pitch; **Sustain/Overall/Release** ADSR są sumą sliderów i modulacji (Aftertouch,
  Controllers→Modulation, Velocity, Multiply release, stałe 5 V); **pierwsze 16 presetów**
  ma pełne dane w `vals` 47 sliderów i 24 combo + krzywe WaveShapera w `CPatchManager`.
- Taby w Live: `Strona` = 0 (Miks), 1 (Filtry), 2 (Gra), 3 (Strój), 4 (S/R) — `jsui` rysuje
  właściwe panele, a `thispatcher` ukrywa/pokazuje kontrolki strony; 5 zakładek mieści się
  w pasku (zrzuty odświeżone: `01_live_device.png`, `02_filtry.png`, `03_gra.png`,
  `04_stroj.png`, `05_sr.png`).
- Ścieżka testowa, klip i transport zostały posprzątane (sesja: 4 ścieżki, stopped).

## Znane ograniczenia v0.9 (do dalszych etapów)

- **Temperament** — zaimplementowany (Root + 11 stopni w centach + 7 presetów). Presety
  są autorskim wyborem standardowych wartości (root = C); Maqam Rast to uproszczona
  skala ćwierćtonowa. Odchyłki są interpolowane liniowo między sąsiednimi półtonami
  (płynne glissando), a nie pobierane z oryginalnego `RJ_TEMPER.SEP` (deasemblacja
  modułu pozostaje w planach).

- **2 głosy + tryby gry** — zaimplementowane (Polifonia 2, Legato, Mono). Każdy głos ma
  własne generatory, filtry, ADSR, wibrato (z osobną obwiednią i fazą LFO) i portamento;
  bend Osmose (`mbend`) i ekspresja (`mpress`, `mslide`) są wspólne dla obu głosów.
  Brakuje pozostałych opcji voicing z oryginału (`monophonic priority`, `polyphonic
  dampfen`, 4-głosowość z wtyczki) i per-głosowego bendu MPE przy grze dwoma palcami.

- **Filtry per kanał** — zaimplementowane (`cf`, `q`, Follow/Formant) jako 1 SVF bandpass
  na kanał; **etap A wykazał**, że oryginał ma **2 SV Filter na kanał** (filtr 2: Hi Pass →
  wejście filtra 1; filtr 1: Band Pass → Pan), wspólną szynę wejściową `N0003` (wyjścia
  5 WaveShaperów + aux), cutoff `clamp(Pitch_slider + Follow/Formant, 1…8,5) − 0,5`
  (Follow dodaje szynę pitch, Formant 0 V) oraz że w kanale 1 `Resonance` filtra #2564
  jest podłączony do sieci Volume/Clipper (kanały 2–4 mają oba P2 na sliderze Resonance).
  Obecny model Follow (`cf·f0/440`) jest uproszczeniem — do korekty w etapie C/B.
- **Ręczny bend / Osmose** — `js osmose_mpe.js` filtruje bend/pressure/CC74 po kanale
  aktywnej nuty; przy dwóch trzymanych klawiszach bend dotyczy tylko ostatniej nuty,
  a moduluje oba głosy. Zakres pitch bendu jest stały (±48 półtonów, standard MPE) i
  ustawia się go wyłącznie w Osmose. Mapowanie channel pressure → głośność (65–100%) i CC74 →
  mnożnik filtrów (±½ oktawy) jest autorskie.
- **Wibrato automatyczne** — zaimplementowane (2–8 Hz, domyślnie 6,0 Hz, Atak/Release
  0–12 s, presety I/II/III), ale wartości trzech presetów i skala `Vib depth` (0–0,05)
  są interpretacją: oryginał nie dokumentuje, co dokładnie robiły przyciski I/II/III.
  `Wibr. tempo` odpowiada oryginalnemu `frequenz` wibrata (slider „Pitch” 0,002–0,008 V
  przy 1 V/kHz = 2–8 Hz), a `Wibr. atak`/`Wibr. rel.` — pokrętłom `a`/`r` z panelu vibrato.
- **Oscylator pomocniczy (Frequenz)** — zaimplementowany jako detune względem tonu master:
  `Aux Frequenz` 0–12 ct (domyślnie 4,8 ct). Etap A potwierdził slider „Pitch” 0–0,01 V
  (preset 0 = 0,004 V = 4,8 ct), ale w grafie jego wyjście jest dołączone do wspólnej
  szyny pitch `N0001` (razem z Tuner/Temper/wibrato/stałymi 3 V i −5 V), więc podnosi
  wszystkie oscylatory, nie tylko aux. Device stosuje detune tylko do aux (zgodnie z opisem
  „auxiliary oscillator with detuning for celeste effects”) — świadoma różnica do decyzji.
- **Nachbar** — etap A: kanał 4 ma 3 suwaki `Output` o zakresie **0…−0,2 V (0…−240 ct,
  tylko w dół)**, wybierane aktywnym bankiem (`Switch#3732`, P0 = N0004) i sumowane z
  `log2(dzielnika)` przed odjęciem w `Subtract#3746`; preset 0 ma wartości 0. W device
  przyjęto ciągłe ±100 ct wokół podziału kanału 4 — do zmiany zakresu/znaku w etapie C.
- **Strona mixture: `a`, `r`, `frequenz`** — zweryfikowane parserem SE1 (50 sliderów):
  w oryginale `a`/`r`/`frequenz` występują **tylko raz**, w panelu vibrato (wspólne),
  a `frequenz` aux dotyczy tylko oscylatora pomocniczego. Kanały 1–4 mają wyłącznie
  `Pitch` (f), `Resonance` (q), `Pan` i `Volume` (mix) — nie ma per-kanałowego `a`, `r`
  ani `frequenz`. Nasze odwzorowanie (`Wibr. tempo`, `Wibr. atak`, `Wibr. rel.`,
  `Aux Frequenz`, `K1..K4 Częst./Q/Mix/Pan`) zgadza się z tym układem. Różnica: oryginał
  ma jeden wspólny LFO/obwiednię wibrata, a u nas każdy głos ma własną fazę/obwiednię.
- **Modulacje S/R** — zaimplementowane (S Mod podnosi Sustain do 100%, R Mod wydłuża
  Release do 8×; źródła: Osmose Press/Slide, Velocity, CC1/2/4/11, osie Touché CC16–CC19).
  Zakresy i charakter modulacji są interpretacją pomocy oryginału („MIDI controllers can
  also adjust the sustain and release of notes”): przyjęto wartości jednobiegunowe 0…1,
  a `S Mod`/`R Mod` działają na oba głosy (Velocity osobno per głos). Osie Touché są
  traktowane jako cztery niezależne źródła 0…1 (domyślne CC16–CC19 w trybie standalone);
  przy pracy z Lié w Slave Mode CC16–CC19 trafiają do Lié, więc trzeba użyć presetów
  hardware/CV lub innych CC. `Mod Wheel (CC1)` jednocześnie przełącza Bank.
- **Pogłos** to własna implementacja kombinatoryczna, nie UD‑Reverb 1.3.5 z oryginału;
  **pitch shifter** to uproszczony przesuwnik granularny, nie oryginalny algorytm.
- **Bank 128 presetów** i oryginalne strony UI (bitmapy) nie są odtworzone; UI jest w
  stylu natywnych urządzeń Live 12. Etap A odzyskał jednak **dane presetowe**:
  `analysis/se1_control_presets.json` (47 sliderów + 24 combo z 128-wartościowymi
  tablicami; pierwsze 16 wpisów zróżnicowane) oraz `analysis/se1_patchmanager.json`
  (128 nazw, 5 banków krzywych WaveShapera, `Patch Mem - List B`).
- **Graf połączeń oryginału** — etap A zakończony: pełna netlista i mapa pinów w
  `analysis/` (`se1_netlist.json/.txt`, `se1_module_params.json`, raport
  `stageA_report.md`). Brakujące elementy brzmienia względem oryginału: `RJ_Swarf`,
  `Ctl_WaveShape` (waveshaper per kanał), 2. SV Filter, drugi ADSR + miks
  `GateOrADSRMix`, wierny `UD-Reverb` i oryginalny pitch shifter (4× Delay2 + rampy).

## Dalsze kroki (kolejność wg wartości)

1. Etap B — deasemblacja SEM: `RJ_SWARF.SEP` (tor Osc→Swarf→WaveShaper), `RJ_TEMPER.SEP`
   (tabela 12 stopni), `UD-REVERB.SEM` (Size/Width/Damp/Mix), `CLOCK2.SEP`,
   `MIDICONTROLMEISTER_A/B.SEP`; moduły wbudowane `Oscillator`, `SV Filter`, `Delay2`,
   `X-Mix` (wzory i pin `Freq Scale`, wyjścia LP/HP/BP/BR).
2. Etap C — funkcje: 2× SV Filter/kanał i wspólna szyna `N0003`; drugi ADSR + GateOrADSRMix;
   Nachbar 0…−240 ct per bank; Aux Mix 0…8 V (domyślnie 7,26 V); Octave −1/0/+1 i Fine
   ±100 ct; `Mono Note Priority`/`Retrigger`/damp + per-głosowy bend MPE.
3. Etap C — pogłos z `Width`/`Damp` i oryginalny pitch shifter; bank presetów z
   odzyskanych `vals` (presety 0…15) i krzywych WaveShapera; MIDI learn / matryca
   kontrolerów (Aftertouch, Modulation, Velocity, Release Mod, Expression).
4. Etap D — testy w Live 12.4.17, zrzuty, audyt `audit_amxd.py`, README.
