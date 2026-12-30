# Analiza MIDI Philipa Glassa — podstawa nowych kształtów (`Shape`)

Analiza objęła pięć transkrypcji z albumu *Philip Glass Solo Piano* (1989) ze źródłowego katalogu:

`C:\Users\gyero\Music\Philip Glass\[1989] Philip Glass - Philip Glass Solo Piano\MIDI\`

Pliki źródłowe nie były modyfikowane. Analiza była jednorazowa (skrypt w pythonie z `pretty_midi`), a jej wyniki trafiły wyłącznie do dokumentacji urządzenia.

## Metoda

- Oryginalne pliki `.mid` z dettato (jedna ścieżka `piano`, program 0), z metadanymi tempa i metrum z `tempo_report.json`.
- Ataki (onset groups) scalano, jeśli kolejna nuta zaczynała się w ciągu **45 ms** od pierwszej nuty grupy; tak powstały „ataki” (pojedyncze nuty lub współbrzmienia).
- „Górna linia” = najwyższa nuta ataku, „dolna linia” = najniższa nuta ataku.
- **Trill** = ciągły fragment co najmniej 4 ataków naprzemiennie na dwóch różnych wysokościach.
- **±3/4/5** = zmiana wysokości o tercję małą/wielką lub kwartę (typowy ruch między sąsiednimi składnikami akordu).
- **±7** = zmiana o kwintę (częsty ruch basu).
- **`top[k] = top[k+2]`** = odsetek pozycji, na których górna linia wraca do wysokości sprzed dwóch ataków (oznaka pulsacji dwudźwiękowej).
- **Naprzemienność multi↔single** = odsetek par sąsiednich ataków, w których jeden jest współbrzmieniem, a drugi pojedynczą nutą.

## Wyniki

| Utwór | BPM / metrum | Nuty / ataki | Ataki wielonutowe | Naprzemienność multi↔single | Górna linia: ±3/4/5 | Dolna linia: ±7 | Ataki w trillach | Górna linia: `top[k]=top[k+2]` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Metamorphosis One | 117,0 / 4/4 | 1570 / 943 | 23% | 29% | 74% | 6% | 76% | 79% |
| Metamorphosis Two | 104,0 / 4/4 | 2821 / 2251 | 19% | 38% | 82% | 3% | 44% | 50% |
| Metamorphosis Three | 145,0 / 6/8 | 3222 / 1549 | 57% | 78% | 58% | 68% | 40% | 55% |
| Metamorphosis Four | 142,0 / 4/4 | 5194 / 2313 | 65% | 55% | 48% | 42% | 47% | 48% |
| Metamorphosis Five | 120,0 / 4/4 | 1413 / 900 | 22% | 30% | 76% | 6% | 74% | 78% |

Dodatkowe obserwacje:

- **One / Five** — ten sam materiał harmoniczny i fakturalny (Em–G–Cmaj7–C7, potem C7♭5): akordy trzymane, następnie bas pedałowy i puls na sąsiednich stopniach (G–B, ±4 półtonu). W górnej linii 74–76% ataków należy do czystych trilli, a 78–79% wraca do wysokości sprzed dwóch ataków.
- **Two** — górna linia porusza się prawie wyłącznie o ±3/4/5 półtonu (82%), z przewagą tercji małej (±3: łącznie ok. 48% zmian). Początkowe A–C (±3) to trill; w szybszych ogniwach pojawiają się trójstopniowe fale sąsiedztwa (`x, y, z, y` — 44% czteroatakowych okien).
- **Three / Four** — dominuje faktura współbrzmień: 57% / 65% ataków to wielodźwięki, a 78% / 55% par ataków naprzemiennie łączy współbrzmienie z pojedynczą nutą. Otwarcia są dosłownie dwuelementowymi pętlami: Three `[D+F] ↔ A` (37× `57` i 34× `[50,53]` w pierwszych 16,7 s), Four `[C+Eb] ↔ G` (17× `[48,51]` i 16× `55` w pierwszych 8 s). W dolnej linii odpowiednio 68% / 42% zmian to ±7 półtonu (bas ↔ kwinta).
- **Four** ma też gęste bloki akordowe w środkowej części (kilka nut w górnym głosie na przemian z parą basową), co uzasadnia górny blok do 3 nut w `Block`.

## Mapowanie na kształty urządzenia

Indeksy dotyczą aktywnych stopni drabiny `0…A−1`; `A=1` zawsze daje `[0]`, a `A=2` redukuje kształty skupione do naprzemiennego `0, 1`.

| ID | Shape | Reguła | Co pokrywa w nagraniach | Okres |
|---:|---|---|---|---:|
| 0–5 | `Up`, `Down`, `UpDown`, `DownUp`, `OutIn`, `InOut` | bez zmian | kontury ogólne (pełna drabina) | `A` lub `2A−2` |
| 6 | `Trill` | `c = floor((A−1)/2)`; `c, c+1` | puls G–B w One/Five, A–C w Two, trille górnych głosów wszystkich części | 2 |
| 7 | `Wave` | `c = clamp(floor(A/2), 1, A−2)`; `c−1, c, c+1, c` | trójstopniowe fale sąsiedztwa w Two i łukowe komórki Four | 4 (dla `A>2`) |
| 8 | `Rock` | `c = floor((A−1)/2)`; `0, c, c+1, c` | bas pedałowy + górny trill w jednym głosie (One/Five/Two); jednonutowe uproszczenie `[D+F]↔A` / `[C+Eb]↔G` | 4 (dla `A>2`) |
| 9 | `Pedal` | zawsze `0` | trzymany bas/pedał (One/Five/Two); z wolnym `Rate` i `Gate 200%` daje długi dźwięk bazowy | 1 |
| 10 | `Fifth` | `0, min(2, A−1)` | ruch basu root ↔ kwinta (Three/Four; w trójdźwięku stopień 2 to kwinta) | 2 |
| 11 | `Block` | parzyste: dolna para `[0,1]`; nieparzyste: górny blok `[u…A−1]`, `u = max(2, A−3)` (do 3 nut) | dosłowna faktura otwarć Three (`[D+F]↔A`) i Four (`[C+Eb]↔G`) dla `A=3`; w większych drabinach para basowa ↔ górne trio | 2 |

### Przykłady dla `A=4` i `A=6`

| Shape | `A=4` | `A=6` |
|---|---|---|
| `Trill` | 1, 2, 1, 2 | 2, 3, 2, 3 |
| `Wave` | 1, 2, 3, 2 | 2, 3, 4, 3 |
| `Rock` | 0, 1, 2, 1 | 0, 2, 3, 2 |
| `Pedal` | 0, 0, 0, 0 | 0, 0, 0, 0 |
| `Fifth` | 0, 2, 0, 2 | 0, 2, 0, 2 |
| `Block` | `[0+1]`, `[2+3]` | `[0+1]`, `[3+4+5]` |

`Block` dla mniejszych drabin: `A=1` → `[0]`; `A=2` → `[0]`, `[1]`; `A=3` → `[0+1]`, `[2]`; `A=5` → `[0+1]`, `[2+3+4]`. Dla `A=12` górny blok to `[9+10+11]` (nigdy więcej niż 3 nuty).

## Ograniczenia analizy

- Transkrypcje dettato zawierają rubato i pojedyncze ślady (np. pojedyncze nuty zdetektowane w miejscach wybrzmień); statystyki są mocnym wskazaniem wzorca, a nie dokładnym zapisem nutowym.
- Drabina w urządzeniu pochodzi z trzymanego akordu, a nie z transkrypcji, więc te same kształty mogą brzmieć inaczej przy innych voicingach.
- `Trill`, `Wave`, `Rock`, `Pedal` i `Fifth` celowo używają wybranych stopni drabiny (np. `Trill` tylko pary środkowej), a `Block` przy `A>5` pomija stopnie między dolną parą a górnym blokiem. To świadoma cecha kształtu, opisana w Info View i README.
