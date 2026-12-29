# Plan implementacji: frequency shifter SSB zamiast pitch shiftera

**Dokument:** `devices/ReMixturTrautonium/docs/plan_frequency_shifter_ssb.md`  
**Data:** 2026-12-28 (plan), weryfikacja i wydanie: 2026-12-29  
**Status:** wdrożone w v1.1; checklisty w §6 wypełnione (testy audio w Live wykonane 2026-12-29); otwarty tylko bezpośredni zrzut UI przy 125%. **Notka v1.2 (Etap 3):** dodano opcjonalną zewnętrzną modulację frequency shiftera — `FS Mod` (0–1000 Hz) + `Źr. FS Mod` na stronie S/R (Osmose Press/Slide, Mod Wheel, Breath, Foot pedal, Expression, CC16–CC19; bez Velocity); wartość źródła × FS Mod jest dodawana do `Shift`/Δf (globalnie, przed clampem −5000…+3000 Hz). Plan bazowego toru SSB i wyniki pomiarów w `analysis/fs_design.md` pozostają bez zmian; 125% nadal otwarte.  
**Dotyczy:** ReMixturTrautonium v1.0 → v1.1 (`gen_core.genexpr`, `build_device.py`, `remixturtrautonium_ui.js`, `factory_presets.json`); notka v1.2 dotyczy `fsmod`/`fsmodsrc` (`build_device.py`, `remixturtrautonium_ui.js`, `gen_core.genexpr`, presety bez zmian)

---

## 1. Cel i zakres

Zastąpić obecny wbudowany **Pitch shifter** (tor Delay + rampy + X-Mix, parametry `psamt`, `psmix`, `psmod`, `pspm`, `psfreq`) **prawdziwym frequency shifterem SSB** — czyli przesuwnikiem widma o stałą wartość w hercach, działającym na zasadzie jednowstęgowej modulacji z parą kwadraturową (I/Q). Inspiracją jest zewnętrzny frequency shifter Oskara Sali („Tonumsetzer TU1”, 1965), ale implementacja ma być czysto cyfrowa, stabilna i przewidywalna w `gen~`.

**W zakresie:**

- nowy tor DSP w `gen_core.genexpr`: para kwadraturowa (90°), modulator SSB, zakres −5…+3 kHz, fine, LFO, miks suchy/wet;
- nowe 5 kontrolek Live i ich polskie Info View; zachowanie układu panelu i liczby parametrów (83 kontrolki);
- usunięcie starego pitch shiftera z DSP, parametrów, UI i danych presetowych;
- testy referencyjne DSP, walidacja builda, dokumentacja i aktualizacja README.

**Poza zakresem:**

- emulacja lampowego podwójnego heterodynowania z filtrem kwarcowym (to sprzętowe urządzenie zewnętrzne, nie blok VST);
- odtwarzanie „Pitch Shiftera” z VST Neumixturtrautonium;
- zmiany w rdzeniu syntezy (głosy, subharmoniczne, filtry SVF, obwiednie, S/R, MPE);
- menu trybu O/U/O+U — odpowiadają mu wartości `Mix`: 0% / 50% / 100% (patrz sekcja 4);
- dodatkowe źródła modulacji poza LFO (MPE/CC na Shift można dodać w przyszłości). *(v1.2: dodano opcjonalną modulację zewnętrzną `FS Mod`/`Źr. FS Mod` — patrz notka w nagłówku; nadal tylko do Δf/Shift, globalnie, bez Velocity.)*

---

## 2. Stan wyjściowy (v1.0)

| Element | Obecnie w repo | Co trzeba zmienić |
|---|---|---|
| DSP | `gen_core.genexpr`: sekcja `// --- 6. Pitch shifter` (2 tany opóźnienia na kanał, rampy, Hann crossfade, X-Mix), `History psph`, `History psmph`, `Delay psdL(8192)`, `Delay psdR(8192)` | usunąć całą sekcję i nieużywane stany/opóźnienia; wstawić tor SSB |
| Parametry | `build_device.py`: `ROW2_DEFS` — `psamt`, `psmix`, `psmod`, `pspm`, `psfreq`; `DIAL_R2` — pozycje 708, 752, 796, 840, 884 | zastąpić 5 nowymi parametrami na tych samych pozycjach |
| UI | `remixturtrautonium_ui.js`: panel „Pitch shifter” (230 px, 5 diali), domyślne `P`, `ACC`, `CAP`, `fmt`, `KEYS_R2`, funkcje `psamt()`…`psfreq()` | zmienić tytuł, podpisy, formatowanie, wartości domyślne i funkcje setterów |
| Presety | `factory_presets.json`: 16 presetów zawiera pola `psamt`, `psmix`, `psmod`, `pspm`, `psfreq` | usunąć te pola ze wszystkich 16 presetów; nowy shifter startuje z wartości domyślnych (bypass) |
| Walidacja | `build_device.py`: `validate()` sprawdza obecność `ps*`, brak `pshift` itd.; komunikat `sanity OK` wspomina pitch shifter | sprawdzać nowe klucze i brak `ps*`; zaktualizować komunikat i liczniki (jeśli się zmienią) |
| Dokumentacja | `README.md` v1.0, `docs/analiza_mixturtrautonium.md` §4.5, `analysis/stageA_report.md` | zaktualizować README i linki; analiza historyczna zostaje, z odsyłaczem do tego planu |

Liczba kontrolek pozostaje **83** (55 diali + 26 menu + 1 toggle + 1 tab), o ile plan nie zostanie zmieniony w trakcie implementacji.

---

## 3. Wybrana architektura DSP

### 3.1. Schemat blokowy

```
Lmix ──► [LPF wej. ~15 kHz] ──► [sieć 90°: gałąź I] ──────────────► I_L ─┐
   │                              [sieć 90°: gałąź Q] ──────────────► Q_L ─┤
   │                                                                       ├─► wet_L = I_L·cos φ − Q_L·sin φ
   │                              ... analogicznie R ...                  │
   └──────────────────────────────────────────────────────────────► dry ──┴─► Lf = dry·(1−mix) + wet·mix
                                                                                       │
                                                                                       ▼
                                                                            Poziom 0–100% ×1,2 → clip ±0,98
```

- **Wejście:** `Lmix`/`Rmix` z sekcji 5 `gen_core.genexpr` (suma dwóch głosów po `pgain`), przed `Poziom`.
- **Filtr wejściowy:** 2-pole low-pass ok. 15 kHz (odpowiednik ograniczenia pasma 15 kHz w oryginalnym frequency shifterze Sali); cutoff ograniczony do `0,45·sr`. Cel: mniej aliasingu przy dodatnim przesunięciu i bliższy oryginałowi zakres wejściowy. Dla częstotliwości próbkowania 44,1/48 kHz cutoff 15 kHz; przy 88,2/96/192 kHz można pozostać przy 15 kHz (decyzja do potwierdzenia w testach; opcjonalnie 16–18 kHz).
- **Para kwadraturowa I/Q (Hilbert):** dla każdego kanału (L, R) dwie gałęzie **all-pass** o jednakowym module (|H|=1), zaprojektowane tak, by różnica faz między gałęziami wynosiła ok. 90° w paśmie 20 Hz–16 kHz. Gałąź A daje `I`, gałąź B daje `Q ≈ H{I}`. Nie jest potrzebne opóźnienie wyrównujące gałęzie (obie mają płaski moduł; wspólna faza i wspólne opóźnienie grupowe nie psują tłumienia wstęgi, jeśli różnica faz jest 90°).
- **Oscylator zespolony:** akumulator fazy `fsph` (`0…1`): `fsph += f_eff / sr`, zawijany przez `fsph = fsph − floor(fsph)` (działa też dla ujemnych `f_eff`). `c = cos(2π·fsph)`, `s = sin(2π·fsph)`.
- **Wyjście SSB:** `wet = I·c − Q·s` (górna wstęga dla dodatniego `f_eff`). Znak `−`/`+` oraz ewentualna korekta znaku `Q` zostaną ustalone w prototypie (test +200 Hz ma dać +200 Hz, nie −200 Hz). Dla ujemnego `f_eff` składowe poniżej 0 Hz naturalnie „odbijają się” (jak w oryginale) — bez dodatkowej logiki.
- **Efektywne przesunięcie:**

  \[
  f_{\text{eff}}(t) = \operatorname{clamp}\left(f_{\text{shift}} + f_{\text{fine}} + f_{\text{mod}}\cdot \sin(2\pi \phi_{\text{lfo}}),\ -5000,\ +3000\right)\ \text{Hz}
  \]

  `f_eff` jest wygładzane filtrem 1-pole (~5–10 ms), żeby zmiana parametrów i LFO nie powodowały trzasków; faza `fsph` pozostaje ciągła.
- **Miks:** liniowy `Lf = dry·(1 − mix) + wet·mix`; `Mix=0%` = czysty sygnał suchy (identyczność z v1.0, zero latencji), `Mix=50%` = O+U, `Mix=100%` = tylko sygnał przesunięty (U). `mix` również wygładzany (~5 ms), żeby automatyzacja nie trzaskała. Ścieżka sucha nie jest opóźniana (brak sztucznego wyrównania; przy Mix<100% występuje naturalna interferencja fazowa O+U, jak w oryginale).
- **Stereo:** przesunięcie `f_eff` i faza `fsph` wspólne dla L/R (spójny obraz stereo); niezależne pary filtrów I/Q dla L i R, wspólne `fsph`/LFO.

### 3.2. Dlaczego taka metoda

| Wariant | Zalety | Wady | Decyzja |
|---|---|---|---|
| **All-pass I/Q (90° phase-difference network)** | mała latencja, mało stanów, niski koszt CPU, naturalne odbicie przy Δf<0, łatwe w `genexpr` | dokładność fazy 90° na skrajnie niskich częstotliwościach (20–50 Hz) wymaga starannego projektu i większej liczby sekcji | **wybrany jako podstawowy** |
| FIR Hilbert (np. 1023–4095 tapów) + dopasowane opóźnienie | bardzo dobre tłumienie wstęgi, przewidywalne | duża latencja (ok. 20–45 ms), duży koszt CPU i rozmiar kodu w `genexpr` | wariant zapasowy, tylko jeśli all-pass nie spełni kryteriów na dole pasma |
| Przesuwnik w domenie FFT (`pfft~`) | proste przesuwanie binów | rozdzielczość binowa, latencja FFT, overlap-add, poza `genexpr` | odrzucony |
| Delay + rampy (obecny pitch shifter) | — | to **pitch shifting**, nie frequency shifting; inne widmo i artefakty okienkowe | odrzucony(usuwany) |
| Podwójna heterodynacja z filtrem kwarcowym | najbliższa oryginałowi sprzętowemu | filtr jednowstęgowy wąskopasmowy w `gen~` jest trudny i kosztowny; nie daje przewagi nad I/Q | poza zakresem |

### 3.3. Docelowe parametry jakości

- Tłumienie niepożądanej wstęgi (carrier/sideband suppression) przy `Mix=100%`:
  - **≥ 30 dB** w pasmie 80 Hz–16 kHz (cel: ≥ 35 dB),
  - **≥ 20 dB** w pasmie 30–80 Hz,
  - dopuszczalne chwilowe pogorszenie poniżej 30 Hz (składowe subharmoniczne i tak są tam rzadkie).
- Błąd różnicy fazy 90°: ≤ 3° w 80 Hz–16 kHz, ≤ 8° w 30–80 Hz (orientacyjnie; wynika z powyższych progów).
- Latencja toru mokrego (all-pass + ew. LPF): cel **≤ 2 ms**; maks. 3 ms. Ścieżka sucha (`Mix=0%`) **0 dodatkowej latencji**.
- Brak usłyszalnych trzasków przy zmianie `Shift`, `Fine`, `Mix`, `Mod`, `Rate` i przy automatyzacji Live.
- Brak istotnego DC/leak carrier na wyjściu mokrym; w razie potrzeby dodać 1-pole HP 10–15 Hz tylko na ścieżce mokrej.
- Wspierane sample rate: **44,1 / 48 / 88,2 / 96 kHz** (opcjonalnie 192 kHz). Dla każdego tempa osobna tabela współczynników all-pass; nieznane tempo → najbliższa tabela + ostrzeżenie w README (lub jawny błąd walidacji builda).

---

## 4. Parametry i UI

Zachowujemy 5 diali w istniejącym panelu (pozycje `DIAL_R2`: 708, 752, 796, 840, 884; szerokość 230 px), zmieniając tylko nazwy, zakresy, domyślne wartości, formatowanie i opis.

| Klucz | Caption na panelu | Live longname / shortname | Zakres | Domyślnie | Format UI | Funkcja |
|---|---|---|---|---|---|---|
| `fshift` | `Shift` | Frequency Shifter Shift / `Shift` | −5000…+3000 Hz | 0 Hz | znak + liczba całkowita Hz (`+0 Hz`, `−5000 Hz`) | zgrubne Δf — zakres oryginału Sali (−5…+3 kHz) |
| `ffine` | `Fine` | Frequency Shifter Fine / `Fine` | −100…+100 Hz | 0 Hz | znak + 1 miejsce dziesiętne (`+0,0 Hz`) | dostrojenie „noniuszem” (odpowiednik przekładni 1:30/1:1000); suma z `Shift` jest ograniczana do −5000…+3000 Hz |
| `fmix` | `Mix` | Frequency Shifter Mix / `Mix` | 0…100% | 0% | `0%…100%` | 0% = oryginał (O), 50% = O+U, 100% = tylko przesunięty (U); liniowo |
| `fmod` | `Mod.` | Frequency Shifter LFO Depth / `Mod.` | 0…500 Hz | 0 Hz | liczba całkowita Hz | głębokość LFO modulującego Δf; 0 = brak modulacji (wierność oryginałowi) |
| `frate` | `Rate` | Frequency Shifter LFO Rate / `Rate` | 0,05…10 Hz | 0,5 Hz | 2 miejsca dziesiętne Hz | częstotliwość LFO (swobodnie biegnącego) |

- **Panel:** tytuł `Frequency shifter`; podpisy `Shift`, `Fine`, `Mix`, `Mod.`, `Rate`; akcent `C_SILVER` (jak dotychczas dla sekcji efektów); `needlemode` wyliczany automatycznie z zakresu (`fshift`/`ffine` bipolarne, pozostałe unipolarne).
- **Info View (polskie `annotation_name` + `annotation`):** każdy parametr musi opisywać:
  - `Shift`: zakres −5000…+3000 Hz, że dodatnie przesuwa w górę, ujemne w dół i poniżej 0 Hz następuje odbicie widma;
  - `Fine`: precyzyjne dostrojenie w Hz; małe wartości dają wolne dudnienia;
  - `Mix`: 0% sucho, 50% O+U, 100% tylko sygnał przesunięty;
  - `Mod.` / `Rate`: LFO zmieniające Shift (ruchome widmo); 0 Hz = statyczne Δf.
- **Domyślne wartości = bypass:** `Shift=0`, `Fine=0`, `Mix=0%`, `Mod.=0`, `Rate=0,5 Hz` — po wczytaniu device i presetów fabrycznych brzmienie ma być identyczne jak w v1.0 (przy wyłączonym starym pitch shifterze; stare ustawienia `ps*` z presetów są usuwane — patrz sekcja 5).
- **Liczba parametrów:** 5 diali zastępuje 5 diali → nadal **83 kontrolki**; jeśli w trakcie implementacji okaże się, że potrzebny jest dodatkowy parametr (np. osobny przełącznik O/U/O+U), trzeba zaktualizować liczniki w `build_device.py`, `README.md`, audycie i testach.
- **Layout:** bez zmian w `PANELS_R2`/`DIAL_R2`/`KEYS_R2` (tylko podmiana kluczy i tytułu); sprawdzić, czy napis „Frequency shifter” i wartości (`−5000 Hz`, `+100,0 Hz`) mieszczą się w 230 px przy 125% skali.

---

## 5. Zmiany w plikach

### 5.1. `devices/ReMixturTrautonium/gen_core.genexpr`

1. Usunąć z nagłówka/sekcji 0: `History psph`, `History psmph`, `Delay psdL(8192)`, `Delay psdR(8192)`.
2. Usunąć sekcję `// --- 6. Pitch shifter` (całość: `psph`, `psmph`, `Wps`, `dl1/dl2`, `wps1/wps2`, `psdL/psdR`, `wetw`, `Lf/Rf`).
3. Dodać sekcję `// --- 6. Frequency shifter SSB`:
   - stałe/tabele współczynników all-pass dla 44,1/48/88,2/96/192 kHz (wybór po `samplerate`; w `genexpr` można użyć `if/else` po `samplerate` lub osobnych stałych);
   - `History` dla stanów wszystkich sekcji all-pass L/R, akumulatorów fazy `fsph`, `fslfo`, stanów LPF, wygładzania `f_eff` i `mix`;
   - implementacja sekcji all-pass (transposed direct form II lub direct form I) dla dwóch gałęzi na kanał;
   - wejściowy LPF 2-pole;
   - obliczenie `f_eff`, wygładzenie, akumulacja fazy, `cos/sin`, `wet_L/R = I·cos − Q·sin`;
   - wygładzony `mix`, `Lf/Rf = dry·(1−mix) + wet·mix`;
   - nie zmieniać sekcji 7 (`Poziom` ×1,2 → `clip ±0,98`).
4. Zaktualizować nagłówek pliku („frequency shifter SSB” zamiast „pitch shifter w układzie Delay + rampy + X-Mix”).
5. **Uwaga na kompilację `genexpr`:** wszystkie zmienne muszą być zadeklarowane/nadane przed użyciem w gałęziach `if`; unikać nazw kolidujących z istniejącymi (`fr1`, `retrig`, itp.); nie używać `samplerate~` ani nowszych API (ograniczenia z root README).

### 5.2. `devices/ReMixturTrautonium/build_device.py`

1. `DIAL_R2`: zamienić klucze `psamt`, `psmix`, `psmod`, `pspm`, `psfreq` na `fshift`, `ffine`, `fmix`, `fmod`, `frate` na tych samych pozycjach (708, 752, 796, 840, 884).
2. `ROW2_DEFS`: zastąpić 5 wpisów nowymi definicjami z tabeli w sekcji 4 (long/short, min/max, init, fmt, title, body). Dodać nowe formaty w `fmt` (np. `hz_signed`, `hz_signed1`, `pct`, `hz_int`, `hz2`).
3. `validate()`:
   - zamienić pętlę po `("psamt", "psmix", "psmod", "pspm", "psfreq")` na nowe klucze;
   - dodać nowe klucze do listy „gone” (stare `ps*` nie mogą występować w `PARAMS`, `genexpr` ani presetach);
   - zaktualizować asercje dot. `needlemode`/kolorów, jeśli pojawią się nowe formaty;
   - zaktualizować komunikat `sanity OK` i opis patchera (`description`).
4. `FACTORY_FILE` / ładowanie presetów: upewnić się, że brak `ps*` w JSON nie wywołuje błędów; jeśli presety mają jawnie ustawiać shifter w bypassie, można dodać nowe klucze z wartościami domyślnymi (decyzja: **nie dodawać** — brak wpisu zostawia bieżący stan, a start jest bypassem).
5. `build_device.py` buduje `.maxpat`/`.amxd` — po zmianach uruchomić `python build_device.py` i sprawdzić walidację.

### 5.3. `devices/ReMixturTrautonium/remixturtrautonium_ui.js`

1. `P`: usunąć `psamt`, `psmix`, `psmod`, `pspm`, `psfreq`; dodać `fshift: 0`, `ffine: 0`, `fmix: 0`, `fmod: 0`, `frate: 0.5`.
2. `ACC`: przypisać `C_SILVER` nowym kluczom.
3. `CAP`: `fshift: "Shift"`, `ffine: "Fine"`, `fmix: "Mix"`, `fmod: "Mod."`, `frate: "Rate"`.
4. `fmt()`:
   - `fshift`: znak + `Math.round(v)` + `" Hz"` (dla 0: `"0 Hz"`);
   - `ffine`: znak + `toFixed(1)` + `" Hz"`;
   - `fmix`: `Math.round(v) + "%"`;
   - `fmod`: `Math.round(v) + " Hz"`;
   - `frate`: `v.toFixed(2) + " Hz"`.
5. `PANELS_R2`: tytuł panelu `Frequency shifter` (szerokość 230 px bez zmian).
6. `KEYS_R2`: podmienić 5 kluczy.
7. Funkcje setterów na końcu (dawniej `psamt()`…`psfreq()`): `function fshift(v) { setParam("fshift", v); }` itd.
8. Sprawdzić wszystkie wystąpienia `ps*` i `Pitch shifter` w pliku (`grep`); UI nie może odwoływać się do usuniętych parametrów.

### 5.4. `devices/ReMixturTrautonium/factory_presets.json`

- Usunąć `psamt`, `psmix`, `psmod`, `pspm`, `psfreq` z każdego z 16 obiektów (80 wpisów).
- Nie mapować starych wartości na nowe (to inny efekt); po wczytaniu presetu fabrycznego frequency shifter pozostaje w bieżącym stanie (domyślnie bypass).
- Po edycji sprawdzić JSON (walidacja `build_device.py` przejdzie przez wszystkie klucze presetów).

### 5.5. `README.md` i dokumentacja

- `README.md`: zaktualizować nagłówek wersji (np. v1.1), sekcję „Co zawiera”, tabelę parametrów, listę plików, sekcję weryfikacji i znane ograniczenia; opisać nowe 5 parametrów i sposób użycia (Shift/Fine/Mix/Mod/Rate), wspierane sample rate, latencję, brak migracji starych `ps*`.
- `docs/analiza_mixturtrautonium.md`: w §4.5 dodać odsyłacz do tego planu; zaktualizować ewentualne wzmianki o pitch shifterze w podsumowaniu, jeśli staną się nieaktualne po wdrożeniu.
- `analysis/stageA_report.md` / `README.md` analizy historycznej: nie zmieniać ustaleń o VST; jedynie dopisać, że decyzją projektową zastąpiono „Pitch Shifter” z VST frequency shifterem SSB.
- `screenshots/`: po wdrożeniu odświeżyć zrzut strony **Miks** (panel Frequency shifter).

---

## 6. Etapy implementacji

### Etap 0 — zamrożenie specyfikacji (ten dokument)

- [x] Zaakceptować 5 parametrów, zakresy, domyślne wartości i kryteria jakości z sekcji 3.3–4.
- [x] Potwierdzić, że usuwamy `ps*` bez mapowania na nowe parametry (świadomy breaking change dla setów v1.0).

### Etap 1 — prototyp referencyjny i projekt sieci 90°

- [x] Napisać skrypt referencyjny w Pythonie (np. `devices/ReMixturTrautonium/analysis/fs_reference.py`, nieładowany do urządzenia):
  - model all-pass I/Q, modulator `I·cos − Q·sin`, LPF, wygładzanie, LFO;
  - generator współczynników all-pass dla 44,1/48/88,2/96/192 kHz (optymalizacja różnicy fazy do 90° w 20 Hz–16 kHz; minimalizacja błędu w pasmie 30 Hz–16 kHz);
  - testy: sinus 1 kHz + 200 Hz → 1,2 kHz (niepożądana wstęga ≤ −30 dB), −200 Hz → 800 Hz; odbicie: 1 kHz przy −1200 Hz → 200 Hz i 400 Hz → 800 Hz; 200/400 Hz + 400 Hz → 600/800 Hz; brak DC; pomiar opóźnienia grupowego.
- [x] Wybrać liczbę sekcji all-pass (punkt startowy: 6–8 sekcji 2. rzędu na gałąź) i zamrozić tabele współczynników. — 6 sekcji na gałąź; tabele w `genexpr` i `fs_reference.py`.
- [x] **Decision gate:** jeśli dla 44,1/48 kHz nie da się osiągnąć ≥ 30 dB w 80 Hz–16 kHz i ≥ 20 dB w 30–80 Hz przy ≤ 3 ms latencji — zwiększyć liczbę sekcji; jeśli nadal nie spełnia, wrócić do wariantu FIR (N≈2047+) i zaktualizować sekcję 3.2/3.3 przed implementacją w `genexpr`. — spełnione: 44,1 kHz 43,0 dB / 56,3 dB, 0,341 ms @ 1 kHz.
- [x] Zapisać zmierzone wartości (tłumienie wstęgi, latencja, błąd fazy) w tym dokumencie lub w `analysis/fs_design.md`. — w `analysis/fs_design.md`.

### Etap 2 — implementacja w `gen_core.genexpr`

- [x] Usunąć stary tor pitch shiftera i nieużywane `History`/`Delay`.
- [x] Dodać stałe/tabele all-pass, stan filtrów L/R, akumulatory fazy, LPF wejściowy, wygładzanie `f_eff`/`mix`, LFO.
- [x] Zaimplementować all-pass w transposed direct form II (lub innej stabilnej formie) i modulator SSB.
- [x] Dodać parametry `fshift`, `ffine`, `fmix`, `fmod`, `frate` (nazwy muszą odpowiadać `build_device.py`).
- [x] Sprawdzić kompilację `genexpr` w Max (log `MaxPlug.log` czysty; brak błędów typu „variable not defined”). — potwierdzone w Live 12.4.17 po wczytaniu finalnego buildu (2026-12-29); w logu brak błędów `gen~`/JS, tylko standardowe ostrzeżenie o projekcie bez nazwy.
- [x] Sanity-check w `genexpr`: `Mix=0` → `Lf=Lmix`, `Rf=Rmix` (identyczność sucha); `fshift=0, ffine=0, fmod=0` → `wet = I*1 - Q*0` (bez nieoczekiwanego przesunięcia). — potwierdzone testami referencyjnymi (`Mix=0 dry identity`, `Mix=100`, `Mix=50`).

### Etap 3 — integracja parametrów, UI, presetów i build

- [x] Zaktualizować `build_device.py` (`DIAL_R2`, `ROW2_DEFS`, formaty, `validate()`, opis, komunikat).
- [x] Zaktualizować `remixturtrautonium_ui.js` (`P`, `ACC`, `CAP`, `fmt`, panel, `KEYS_R2`, settery).
- [x] Usunąć `ps*` z `factory_presets.json`.
- [x] `python devices\ReMixturTrautonium\build_device.py` — walidacja i build `.amxd`/`.maxpat`.
- [x] Uruchomić audyt urządzenia (jeśli dostępny `audit_amxd.py`) — potwierdzić 83 parametry, 83 kontrolki, 83/83 polskie adnotacje; sprawdzić, że brak `ps*` w parametrach i presetach. — 25/25 PASS.
- [x] Sprawdzić brak martwych odwołań: `rg -n "psamt|psmix|psmod|pspm|psfreq|Pitch shifter" devices/ReMixturTrautonium` (poza wpisami historycznymi w `analysis/` i opisie planu/README o zmianie). — pozostały tylko asercje walidacyjne w `build_device.py`.

### Etap 4 — weryfikacja

**4.1. Testy DSP (obowiązkowe, bez Live):**

- [x] Model referencyjny z Etapu 1 zgadza się z implementacją `genexpr` (te same znaki, zakresy, tłumienie wstęgi w granicach tolerancji). — `check_genexpr_sync` + 52 testy referencyjne PASS; bez renderu audio z Live/Max.
- [x] `Mix=0%` → sygnał suchy identyczny (brak zmian poziomu i fazy); `Mix=100%` → tylko SSB; `Mix=50%` → obecne obie wstęgi.
- [x] `Shift=+200 Hz`: prążek 1 kHz → 1,2 kHz; `Shift=−200 Hz` → 800 Hz; tłumienie niepożądanej wstęgi wg 3.3.
- [x] Odbicie: `Shift=−1200 Hz`, wejście 1 kHz → 200 Hz; wejście 400 Hz → 800 Hz (kolejność składowych odwrócona).
- [x] Przykład historyczny: 200 Hz + 400 Hz, `Shift=+400 Hz` → 600 Hz + 800 Hz (stosunek 3:4).
- [x] `Fine=+10 Hz` przy `Shift=0` → 1010 Hz (dla 1 kHz); `Shift=+3000` + `Fine=+100` → clamp do +3000 Hz (lub zdefiniowany limit).
- [x] `Mod=100 Hz`, `Rate=1 Hz` → chwilowe Δf oscyluje wokół `Shift`; brak trzasków na przejściach przez 0 Hz. — model LFO z ciągłą fazą; bez testu odsłuchowego w Live.
- [x] Brak DC / leak carrier; sprawdzić headroom przy `Mix=50%` (O+U) i ewentualnie skalowanie/limiter. — DC < 1e-10, peak 0,996.
- [x] Testy dla 44,1 / 48 / 88,2 / 96 kHz (jeśli środowisko pozwala; przynajmniej symulacja referencyjna dla tych temp). — dodatkowo 192 kHz.

**4.2. Testy urządzenia / Live:**

- [x] Device ładuje się w Live 12; parametry `fshift`, `ffine`, `fmix`, `fmod`, `frate` są widoczne i zapisują się w `.als`. — Live 12.4.17: 84 parametry, `Shift/Fine/Mix/Mod./Rate` widoczne i zapisywalne przez Live API (bez zapisu sesji `.als` użytkownika).
- [x] Presety fabryczne 0–15 wczytują się bez błędów i nie odwołują się do usuniętych parametrów. — w menu `Preset` to wartości 1–16; wszystkie wczytane, frequency shifter pozostał w stanie testowym, `MaxPlug.log` bez błędów.
- [ ] UI: panel „Frequency shifter” mieści tytuł, podpisy i wartości przy 100% i 125%; łuki `live.dial` i kolory działają. — 100% zweryfikowane wizualnie (odświeżone zrzuty 1285×222); 125%: układ w stałych współrzędnych logicznych 1260×162 skaluje się jednolicie, brak bezpośredniego zrzutu przy 125% (wymaga zmiany skalowania Windows/restartu Live).
- [x] Testy audio w Live (jeśli nadal nie są objęte zakazem z etapu C — w przeciwnym razie oznaczyć jako ręczne do wykonania): FFT na wyjściu dla kilku ustawień; brak trzasków przy automatyzacji; CPU w normie. — wykonane 2026-12-29 po zdjęciu zakazu: 1000 Hz +200 Hz → 1200 Hz (1000 Hz −98,9 dB), −200 Hz → 800 Hz (1000 Hz −108,3 dB), Mix 50% obie wstęgi, Mix 0% identyczne z dry, DC < 5e-6, brak trzasków przy zmianach Mix/Shift (max |Δpróbki| 0,02042 vs 0,02045 sucho), CPU bez mierzalnego wzrostu.
- [x] Pomiar latencji toru mokrego (impuls) i potwierdzenie, że `Mix=0%` nie dodaje latencji. — pomiar fazy w Live (250–2000 Hz): 0,406 ms, zgodny z modelem 0,406 ms w tym pasmie (0,341 ms @ 1 kHz); `Mix=0%` bez dodatkowego opóźnienia.

### Etap 5 — dokumentacja i wydanie

- [x] Zaktualizować `README.md` (wersja, parametry, użycie, ograniczenia, wspierane sample rate, latencja, migracja setów).
- [x] Zaktualizować `docs/analiza_mixturtrautonium.md` (link do planu i wzmianka o wdrożeniu, jeśli nastąpi).
- [x] Odświeżyć zrzut strony **Miks**. — odświeżono wszystkie 5 stron (01–05), 2026-12-29.
- [x] Wpisać wyniki pomiarów (tłumienie wstęgi, latencja, błąd fazy) do tego planu lub `analysis/fs_design.md`.
- [x] Oznaczyć wersję jako v1.1 (lub kolejną) i odnotować breaking change: usunięcie `ps*` i brak migracji starych ustawień pitch shiftera.

---

## 7. Kryteria akceptacji (Definition of Done)

1. **Funkcjonalnie:** urządzenie ma 5 nowych parametrów (`fshift`, `ffine`, `fmix`, `fmod`, `frate`) z polskimi adnotacjami; starych `ps*` nie ma w parametrach, UI, `genexpr` ani presetach.
2. **DSP:** dla `Mix=100%` i `Shift=+200 Hz` (1 kHz) tłumienie niepożądanej wstęgi wynosi ≥ 30 dB w 80 Hz–16 kHz i ≥ 20 dB w 30–80 Hz; znaki/orientacja i odbicie przy Δf<0 są zgodne z referencją; `Mix=0%` daje sygnał suchy bez zmian i bez dodatkowej latencji.
3. **Stabilność:** brak trzasków przy zmianie parametrów i automatyzacji; brak DC; brak przekroczeń/klipowania ponad normalny poziom wyjścia (po `clip ±0,98`).
4. **Build i audyt:** `build_device.py` przechodzi walidację; 83 kontrolki (lub zaktualizowana, spójna liczba) i 83/83 adnotacje; audyt Live/Max przechodzi.
5. **Presety:** 16 fabrycznych presetów ładuje się bez błędów; frequency shifter startuje w bypassie.
6. **Dokumentacja:** README, plan i odsyłacze w `docs/` są aktualne; znany breaking change opisany.

---

## 8. Ryzyka i środki zaradcze

| Ryzyko | Skutek | Środek |
|---|---|---|
| Niedostateczne tłumienie wstęgi przy 20–50 Hz (subharmoniczne) | „przeciek” oryginalnego widma, mniej czysty efekt | projekt sieci all-pass zoptymalizowany pod 30 Hz–16 kHz; więcej sekcji; ewentualny wariant FIR lub akceptacja ≥ 20 dB w 30–80 Hz |
| Latencja all-pass większa niż zakładana | opóźnienie gry przy `Mix>0` | pomiar w Etapie 1; limit 2–3 ms; równoległe ścieżki suchej bez opóźnienia; decyzja o FIR tylko świadoma |
| Aliasing przy dodatnim Shift (składowe > Nyquist) | fałszywe składowe | wejściowy LPF 15 kHz (jak w oryginale), zakres Shift do +3 kHz, testy dla 44,1 kHz |
| Brak wsparcia dla nietypowego sample rate | złe przesunięcie/phase | tabele dla 44,1/48/88,2/96/192 kHz; fallback + dokumentacja |
| Headroom przy O+U (Mix=50%) | przesterowanie / clip | test poziomów, ewentualne 0,7× na wet lub zależne od Mix; zachować `clip ±0,98` |
| Zniekształcenia przy szybkiej automatyzacji Shift/Mix | trzaski | wygładzanie `f_eff` i `mix` (5–10 ms), ciągła faza akumulatora |
| Brak testów audio w Live (ograniczenie procesu) | brak odsłuchu w DAW przed wydaniem | obowiązkowy model referencyjny + kompilacja + testy parametrów; testy audio oznaczyć jako ręczne do wykonania |
| Stare sesje `.als` i presety z `ps*` | utrata ustawień pitch shiftera, brak mapowania | świadomy breaking change w README; nie mapować na nowe parametry; nowe domyślne = bypass |
| Rozjazd numeracji/opisów w `build_device.py`, UI, README | błędy walidacji/UI | checklista z sekcji 5 + `rg` po starych i nowych kluczach; audyt po buildzie |

---

## 9. Odniesienia

- [`analiza_mixturtrautonium.md`](analiza_mixturtrautonium.md) — §4.5: porównanie frequency shiftera Sali z „Pitch Shifterem” w VST Neumixturtrautonium; §4.4: sugestie dalszych prac.
- Peter Donhauser, *Oskar Sala als Instrumentenbauer. Ein Leben für das Trautonium*, Deutsches Museum Studies 11, 2022 — rozdz. 8.5 i aneks A1.1 (frequency shifter Sali: podwójna heterodynacja, filtr kwarcowy, zakres −5…+3 kHz).
- `devices/ReMixturTrautonium/gen_core.genexpr` — tor frequency shiftera SSB (sekcja 6: para I/Q all-pass) i sekcja wyjścia (sekcja 7).
- `devices/ReMixturTrautonium/build_device.py` — definicje parametrów, `DIAL_R2`, `ROW2_DEFS`, walidacja, presety fabryczne.
- `devices/ReMixturTrautonium/remixturtrautonium_ui.js` — panel R2, formatowanie wartości, settery.
- `devices/ReMixturTrautonium/README.md` — v1.2 (wcześniej v1.1), parametry, weryfikacja i ograniczenia.
