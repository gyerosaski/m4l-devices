# Mixturtrautonium Oskara Sali a ReMixturTrautonium (Max for Live) — analiza porównawcza

**Dokument:** `devices/ReMixturTrautonium/docs/analiza_mixturtrautonium.md`  
**Data:** 2026-12-28  
**Data:** 2026-12-28 (dopiska v1.2: 2026-12-29)  
**Dotyczy:** ReMixturTrautonium v1.2 (sekcje 3.2–3.3 i część tabel 4.1–4.2 zachowują opis v0.9/v1.1 jako tło porównawcze, z krótkimi dopiskami o v1.2; aktualny stan parametrów i funkcji opisuje [`../README.md`](../README.md), zmiany v1.2 — [`changelog_v1.2.md`](changelog_v1.2.md), a kluczowe ustalenia reverse engineeringu wzorca VST — [`reverse_engineering_vst.md`](reverse_engineering_vst.md))  
**Zakres:** budowa i zasada działania historycznego Mixturtrautonium (1948–1952) oraz porównanie z naszym instrumentem Max for Live.

> **ReMixturTrautonium to nowy instrument, nie kopia 1:1.** Powstał jako autorska synteza rozwiązań zaczerpniętych z trzech grup źródeł: historycznego Mixturtrautonium Oskara Sali (1948–1952), wtyczki Neumixturtrautonium Ricka Jelliffe'a (2005) oraz innych źródeł — m.in. frequency shiftera SSB Sali, opracowań muzealnych i technicznych o Trautonium oraz nowoczesnych interfejsów (MPE Osmose, Touché, CC, temperamenty). Nie jest klonem, portem ani wierną reimplementacją żadnego z nich: świadomie upraszcza, zmienia i rozwija ich cechy. Poniższe porównania wyjaśniają pochodzenie poszczególnych rozwiązań i charakter różnic, a nie oceniają zgodności z jednym wzorcem.

---

## 1. Cel, poziomy odniesienia i metodyka

Pytanie „oryginalne Mixturtrautonium a nasz device” wymaga rozdzielenia warstw, z których każda wnosi coś innego do nowego instrumentu, ale żadna nie jest wzorcem do odwzorowania 1:1:

| Poziom | Co to jest | Rola w tym dokumencie |
|---|---|---|
| **Oryginał historyczny** | Mixturtrautonium Oskara Sali, zbudowane w latach 1948–1952, egzemplarz w Deutsches Museum Bonn (Inv. 2004-385), później rozszerzane przez Salę o Schlagwerk, szum i metronom | właściwy „oryginał historyczny”; jedno ze źródeł idei |
| **Wzorzec VST (2005)** | **Neumixturtrautonium** Ricka Jelliffe'a (SynthEdit 1.x, VST 2, 32-bit); architektura zdekodowana w `analysis/stageA_report.md`, algorytmy SEM i modułów DLL w `analysis/stageB_report.md`; zob. też [`reverse_engineering_vst.md`](reverse_engineering_vst.md) | jedno z głównych źródeł architektury i parametrów; wyjaśnia, skąd device ma część funkcji, których nie było w 1952 r. |
| **Inne źródła** | m.in. frequency shifter SSB Sali (1965), opracowania Deutsches Museum/Donhausera i Doepfera, nowoczesne sterowanie (Osmose MPE, Touché, CC), temperamenty i rozwiązania Live 12 | źródła inspiracji i funkcji dodatkowych; również nie są odwzorowywane 1:1 |
| **Nasz device** | **ReMixturTrautonium** — nowy instrument Max for Live (`gen~` + `jsui` + JS), 2 głosy, 6 stron, 109 kontrolek Live w v1.2 (83 w v1.1, 75 w v0.9) | oceniany instrument; celowo odmienny od każdego wzorca |

> **Uwaga terminologiczna:** w tym dokumencie „oryginał historyczny” oznacza instrument Sali z lat 1948–1952. Wtyczkę Neumixturtrautonium (2005) nazywamy „wzorcem VST” lub „wtyczką”; w starszych opisach i komentarzach kodu bywała ona roboczo nazywana „oryginałem”, ale nie jest celem odwzorowania 1:1. Rozróżnienie jest istotne np. dla wyboru banku kółkiem modulacji CC1: pochodzi on z warstwy VST, a historyczne Mixturtrautonium nie miało MIDI ani kółka modulacji.

**Metodyka.** Część historyczną opracowano na podstawie źródeł muzealnych i technicznych [1]–[6] (w tym monografii Deutsches Museum Studies 11 i patentu US 2 740 892). Część o device oparto na kodzie źródłowym i dokumentacji repo [7]: `gen_core.genexpr`, `build_device.py`, `poly_voices.js`, `osmose_mpe.js`, `README.md`, `analysis/stageA_report.md`, `analysis/stageB_report.md` oraz [`reverse_engineering_vst.md`](reverse_engineering_vst.md). Nie wykonywano odsłuchów porównawczych ani pomiarów brzmienia — porównanie dotyczy architektury, sterowania i funkcji.

**Źródła i ich ograniczenia.** Tam, gdzie źródła się różnią (zakres dzielników, opis egzemplarza z późniejszej repliki, terminologia VCA/obwiedni), zaznaczono to w sekcji 5.

---

## 2. Oryginalne Mixturtrautonium — budowa i zasada działania

### 2.1. Krótka historia i miejsce instrumentu

- **1930:** Friedrich Trautwein prezentuje w Berlinie Trautonium; przy publicznej prezentacji 30 czerwca 1930 r. grają m.in. Oskar Sala i Paul Hindemith [2]. Instrument nie ma klawiatury — ma metalową szynę (płytę) i strunę nawiniętą drutem rezystancyjnym [2][5].
- **1934/35:** Sala buduje Rundfunktrautonium (dwa manuale, dwa pedały); **1939/40:** Konzerttrautonium, z którym koncertuje w Europie [2][3].
- **1948–1952:** Sala buduje swój ostatni własny instrument — **Mixturtrautonium** [3][8]. Egzemplarz w zbiorach Deutsches Museum Bonn ma datowanie **1952**, wymiary **930 × 880 × 550 mm** i masę **106 kg** (metal, drewno, elementy elektroniczne) [1].
- **Koniec 1952:** publiczna prezentacja podczas prawykonania *Koncertu na Mixturtrautonium i wielką orkiestrę* Haralda Genzmera w Südwestfunk Baden-Baden [2].
- **Późniejsze rozszerzenia:** Sala dodaje elektroniczne **Schlagwerk** (perkusyjne układy wyzwalane), **generatory szumu**, elektryczny metronom i układy wybrzmiewania [2][3][8].
- **Zastosowanie:** najsłynniejsze to ptasie krzyki i efekty dźwiękowe w filmie Hitchcocka *Ptaki* (1963) [1][2]. Sala był przez większość życia jedynym wykonawcą na Trautonium [2].
- **1995:** Sala przekazuje Mixturtrautonium do Deutsches Museum Bonn jako stały depozyt [2]; dziś obiekt ma numer inwentarzowy **2004-385** [1].

### 2.2. Interfejs gry: dwa bandmanuale i dwa pedały

**Manuale (Bandmanuale).**

- Mixturtrautonium ma **dwa manuale** ułożone tarasowo (jak dwie klawiatury organowe) oraz **dwa pedały** — tak jak Konzerttrautonium [2][4][5].
- Każdy manual ma ok. **70 cm długości** i zakres ok. **3½ oktawy** [5]. Nie ma progów ani klawiszy; wysokość jest **ciągła**.
- Konstrukcja: **struna owinięta drutem rezystancyjnym** jest naprężona kilka centymetrów nad przewodzącą płytą metalową. Naciśnięcie struny palcem zamyka obwód między struną a płytą; napięcie na płycie zależy od **położenia punktu nacisku**, więc steruje wysokością dźwięku [2][5]. Patent Sali opisuje to jako „variable resistor consisting of a stretched resistance wire” nad uziemioną płytą [6].
- Płyta jest ruchoma w pionie (obraca się na łożyskach, wraca sprężynami). **Głębokość wciśnięcia** steruje głośnością — w położeniu spoczynkowym jest cisza, przy maksymalnym wciśnięciu pełny poziom [5].
- Nad struną znajduje się rząd **metalowych języczków** pokrytych skórą, przesuwnych na wspólnej osi. Służą jako podziałka interwałowa (np. C–D–G–A w każdej oktawie), można je też naciskać jak klawisze pomocnicze; przesunięcie całej osi transponuje je [5].
- W Mixturtrautonium Sala zastosował pod manualami **płynne rezystory (glicerynowe)** do bardzo precyzyjnej kontroli dynamiki, zwłaszcza w pianissimo; patent DE 1017448 dotyczy tego rozwiązania [3][4][5].

**Pedały.**

- **Ruch w przód/tył** pedału reguluje głośność całkowitą (sumującą) danego toru [3][4][5].
- **Ruch boczny (przechył w lewo/środek/prawo)** przełącza trzy zestawy ustawień subharmonicznych, czyli **trzy mixture**, niezależnie dla każdego manualu. Przełączniki boczne przy pedale uruchamiają przekaźniki [3][5].
- Przypisanie jest „skrzyżowane”: **lewy pedał** obsługuje prawą rękę i **górny manual**, a **prawy pedał** — lewą rękę i **dolny manual** [3].
- Oprócz tego instrument ma **specjalne przełączniki oktawowe**, które ustawiają tyratrony na subharmoniczne **1, 2, 4** albo **2, 4, 8**, albo **4, 8, 16** — pozwala to szybko zmienić oktawę bez modyfikowania trzech zapisanych mixture [3].
- Pedały również wykorzystują płynne rezystory (glicerynowe); ich ruch w przód/tył reguluje głośność, a ruch boczny służy do przełączania oktawy/mixture [3][4].

Każdy manual jest **jednogłosowy** (jedna grana wysokość podstawowa), ale jednocześnie generuje z tej nuty **do czterech subharmonicznych**, czyli akordową „mixture” [3][4]. Dwa manuale pozwalają więc na dwie niezależne linie jednocześnie — każda z własnym torem dźwiękowym, mixture, filtrami, barwą i pedałem [3][5].

### 2.3. Generacja subharmoniczna: master + cztery synchronizowane generatory na manual

To jest techniczne serce Mixturtrautonium.

**Master oscillator.**

- W każdym manualu znajduje się **oscylator główny** (master), zbudowany na **tyratronie** — gazowej lampie wyładowczej pracującej jako oscylator relaksacyjny, wytwarzający napięcie **piłokształtne** (sawtooth) [3][6].
- Wysokość masteru jest sterowana **manualem** (przez zmianę ujemnego napięcia siatki tyratronu, a więc przez położenie palca na strunie) [6].
- W Mixturtrautonium master nie jest już przełączany oktawowo jak w Konzerttrautonium — pracuje w ustalonym zakresie około 3½ oktawy; w źródłach podaje się np. zakres ok. 400 Hz–4,2 kHz (Sala: g1 = 392 Hz, C5 = 4186 Hz) [3][5].

**Cztery generatory subharmoniczne (Nebengeneratoren) na manual.**

- Do masteru dołączone są **cztery niezależne generatory subharmoniczne**, również oparte na tyratronach. Każdy z nich jest z nim **synchronizowany** i dzieli jego częstotliwość przez ustaloną liczbę całkowitą [3][4][5].
- Zależność jest czysto matematyczna:

  \[
  f_n = \frac{f_{\text{master}}}{n}, \qquad n \in \{1, 2, \ldots, 20\}
  \]

  (w późniejszej replice opisywanej przez Doepfera zakres nastawy to 1…24 [5]; patrz sekcja 5).
- **Subharmoniczna nie jest sinusoidą.** Wyjścia generatorów są **piłokształtne** (sawtooth-like) i zawierają pełne widmo harmoniczne (parzyste i nieparzyste), mimo że ich częstotliwość podstawowa jest podwielokrotnością masteru [4][5]. W późniejszej replice cyfrowej stosowano konwersję przebiegu prostokątnego na piłę [3][5].
- **Subharmoniczna seria jest lustrzanym odbiciem szeregu harmonicznego.** Przykładowo dla masteru c4 otrzymuje się: c3 (÷2), f2 (÷3), c2 (÷4), as1 (÷5), f1 (÷6), d1 (÷7), c1 (÷8)… — czyli szereg o charakterze molowym, w przeciwieństwie do harmonicznych dających szereg durowy (c–e–g) [5]. Interwały wynikające z podziału są **czyste** (całkowite stosunki częstotliwości), a nie temperowane [3][5].
- Każda z czterech subharmonicznych ma **własny regulator poziomu** (intensywności) i może być niezależnie kształtowana pod względem wysokości, barwy i głośności, a następnie z powrotem mieszana [3][4][5].

**Synchronizacja — patent Sali (klucz do konstrukcji).**

- Wcześniejsze instrumenty Sali miały problem z subharmonicznymi: wraz ze wzrostem wysokości dźwięku **amplituda piły z tyratronu malała**, przez co synchronizacja dzielonych oscylatorów traciła stabilność. Mixturtrautonium rozwiązało to układem opatentowanym w DE 917 470, FR 1 074 838 i US 2 740 892 [3][4][6].
- W obwodzie masteru znajduje się dodatkowa **lampa wzmacniająca (odwracająca fazę)**, której punkt pracy jest przesuwany przez napięcie z manualu (zależne od wysokości dźwięku). Dzięki temu wzmacniacz **kompensuje spadek amplitudy piły wraz ze wzrostem częstotliwości** i zmienia polaryzację zbocza tak, by synchronizacja kolejnego tyratronu była precyzyjna [3][6].
- Patent opisuje, że pozwala to utrzymać stały stosunek podziału w szerokim zakresie (w jednym z opisów do stosunków 1:16; Deutsches Museum podaje, że dzięki patentowi możliwe były podziały do 20) [3][6].
- W egzemplarzu historycznym były **cztery generatory subharmoniczne na każdy manual**; trzy zestawy ustawień (mixture) przełączano zmieniając parametry ich obwodów (oporniki/anody, kondensatory) za pomocą przełączników i przekaźników [3]. W późniejszej replice z lat 80. („Mixturtrautonium nach Oskar Sala”) zamiast tego zastosowano **12 cyfrowych dzielników** (4 na każdą z 3 mixture) z wyświetlaczami [3][5] — to już inna realizacja techniczna.

**Mixture.**

- **Mixture** to połączenie czterech subharmonicznych (czterech dzielników) dla jednej nuty [4][5].
- Dla każdego manualu dostępne są **trzy niezależne mixture** (lewa/środkowa/prawa pozycja pedału) [3][5].
- Przykład z partytury Sali: dźwięk d4 z podziałami 1:3, 1:4, 1:5 daje akord g2–d2–b1 o stosunku 20:15:12 [3].

### 2.4. Kształtowanie dźwięku: miks, filtry, Schlagwerk, szum i efekty

**Tor sygnału w jednym manualu (uproszczony).**

```
master (tyratron, piła)
   ├──► 4 generatory subharmoniczne (÷ n) ──► regulacja poziomu ───┐
   ├──► oscylator pomocniczy (Neben-Oszillator) ──────────────────┼──► wspólna suma
   └──► generator szumu (regulowany poziom; routing przez/poza filtry)
                                                                   ▼
        4 równoległe filtry formantowe BP/LP ──► wzmacniacz kanału ──► wzmacniacz sumujący ──► wyjście
```

**Oscylator pomocniczy (Neben-Oszillator) i szum.**

- Oprócz masteru i czterech subharmonicznych każdy manual ma **oscylator pomocniczy (Neben-Oszillator)**. Jego częstotliwość jest nastawiana **niezależnie od masteru**, co pozwala uzyskiwać dudnienia, efekty fazowe i vibrato oraz interwały niedostępne przez dzielniki [5].
- W Mixturtrautonium znajduje się też **generator szumu** o regulowanym poziomie; może być kierowany przez filtry formantowe albo ponad nie [3][5].

**Filtry formantowe.**

- Na każdy manual przypadają **cztery filtry formantowe** (łącznie 8 w instrumencie). Każdy z nich jest **przełączany między filtrem pasmowo-przepustowym (band pass) a dolnoprzepustowym (low pass)** [5].
- Dla każdego filtra niezależnie reguluje się **częstotliwość, dobroć (rezonans) oraz poziom wejściowy i wyjściowy**. Przy wysokich poziomach sygnał ulega przesterowaniu — Sala nazywał to „efektem trąbki” (*Trompeten-Effekt*) [5].
- Filtry włączane są **między wzmacniaczem kanału a wzmacniaczem sumującym**. Sposób łączenia filtrów z sumatorami ustala się zworkami na płytach za panelem rozdzielczym; nie da się tego zmieniać podczas gry [5].
- Ważne: w oryginale filtry nie są przypisane „jeden do jednej subharmonicznej”. Przed filtrami następuje **suma czterech subharmonicznych** (oraz oscylatora pomocniczego i ewentualnie szumu); dopiero ta wspólna suma wchodzi równolegle do czterech filtrów, a ich wyjścia są mieszane [3][5]. Filtr kształtuje więc widmo całego akordu subharmonicznego, a nie tylko jednego kanału.
- W oryginale nie ma syntezatorowej matrycy modulacji: filtry są nastawiane **ręcznie**, a nie sterowane napięciowo obwiedniami [3]. Wzmocnienie kanału i sumatora jest sterowane napięciem z manualu, pedału lub Schlagwerk [5].

**Wzmacniacze i dynamika.**

- **Wzmacniacz kanału (Kanal-Verstärker)** działa jak VCA: zwykle steruje nim **pionowe położenie manualu** (czyli nacisk), ale przełącznik trójpozycyjny pozwala wybrać sterowanie z **Schlagwerk 1** lub **Schlagwerk 2** [5].
- **Wzmacniacz sumujący (Summen-Verstärker)** to kolejny VCA sterowany **pionowym ruchem pedału** (jak pedał głośności) [5].
- Dzięki temu głośność jest wynikiem dwóch czynników: nacisku na manual (z płynnym rezystorem glicerynowym dla pianissima) i pozycji pedału [3][5].

**Schlagwerk („urządzenie uderzeniowe”) i dodatki perkusyjne.**

- Schlagwerk to zespół perkusyjny, który Sala dołączył do Mixturtrautonium i później rozbudowywał [2][3][8].
- Zawiera **dwa proste generatory obwiedni A/R (attack/release)**, które mogą pracować w dwóch trybach [5]:
  - **getriggert** — wyzwalane po przekroczeniu progu wciśnięcia manualu (odpowiednik Gate); sterują wtedy wzmacniaczem kanału jak obwiednia w syntezatorze,
  - **freilaufend** — pracujące jako **LFO** o regulowanej częstotliwości; ruch manualu nie ma wtedy wpływu na ich przebieg [5].
- Do Schlagwerk należą też: **elektryczny metronom** (przekaźnikowy okresowy przerywacz), **układ wybrzmiewania (Abklinggerät)** oraz **generator szumu** (zrealizowany na lampie z dodatnim sprzężeniem zwrotnym doprowadzonym do niestabilności) [3].
- Metronom Sali miał rozszerzone funkcje: okresowo przełączał częstotliwość na inny stopień podziału, wyzwalał układ wybrzmiewania i okresowo zwierał wyjście do masy, dając efekt podobny do mandoliny; poszczególne funkcje można było włączać gniazdami [3].

**Efekty zewnętrzne.**

- Sala używał zewnętrznego **frequency shiftera** (przesuwnika częstotliwości; w schemacie „Tonumsetzer TU1”), który nie jest tym samym co pitch shifter: dodaje do każdej składowej widma stałą wartość częstotliwości, zmieniając relacje interwałowe i barwę. Działał metodą podwójnej heterodynacji z filtrem kwarcowym: modulator pierścieniowy mieszał sygnał z nośną ultradźwiękową \(C\), filtr kwarcowy wybierał górną wstęgę boczną \(C+S\), a drugi modulator z nośną \(C_1\) (różniącą się o \(\Delta f\)) i filtr dolnoprzepustowy przenosiły sygnał z powrotem do pasma audio jako \(S+\Delta f\) (ze zwierciadlanym odbiciem składowych po przekroczeniu 0 Hz) [3]. Przykład: 200 Hz i 400 Hz po przesunięciu o +400 Hz dają 600 Hz i 800 Hz, czyli stosunek 3:4 (kwartę), a nie tercję (w monografii DM przykład opisano błędnie jako „tercja”) [3]. Konstrukcja wywodzi się z prac Hecka i Bürcka (SWF, 1953); egzemplarz Sali zbudowano w 1965 r. na zamówienie w firmie Dr. Kamphausen GmbH [3].
- Do efektów należały też **taśma, delay i pogłos** jako urządzenia zewnętrzne/studyjne; w późniejszych dekadach m.in. Ibanez HD 1000 (harmonic delay), Ibanez DMD 2000 (digital delay), VestaFire RVD 901 (digital reverb) [3][5].
- Sala używał też **wielościeżkowej taśmy** do nakładania warstw i budowania quasi-orkiestry [3].

### 2.5. Brzmienie i praktyka wykonawcza — podsumowanie

- **Addytywno-subtraktywna synteza:** addytywnie budowany jest akord z czterech pił subharmonicznych, subtraktywnie kształtowane jest jego widmo przez cztery równoległe filtry formantowe [3][5].
- **Jedna nuta = akord:** z jednego dźwięku podstawowego można uzyskać pełne współbrzmienia oparte na czystych stosunkach całkowitych; nie jest to polifonia niezależnych głosów, lecz „mixture” pochodna jednej wysokości [3][4].
- **Ciągłość i ekspresja:** brak progów pozwala na swobodne glissanda, wibrato ruchami palca i mikrotonowe niuanse; dynamika zależy od nacisku i płynnych rezystorów, a nie od velocity [2][5].
- **Dwa manuale:** pozwalają na dwie niezależne linie o różnych barwach i mixture — to istotna cecha wykonawcza odróżniająca oryginał od zwykłego dwugłosowego syntezatora [3][5].
- **Czysta intonacja:** gracz musi świadomie uwzględniać, że subharmoniczne dają interwały czyste, a nie temperowane [3][5].
- **Element szumu/nieokreśloności:** Sala opisał też efekt celowego zniesienia synchronizacji, w którym powstają nieharmoniczne, aperiodyczne sumy drgań przechodzące od dźwięków do szumu — wykorzystywane jako tła dźwiękowe [3].

---

## 3. ReMixturTrautonium (Max for Live) — co robi nasz device

### 3.1. Ogólna architektura

> **Stan opisu:** sekcje 3.2–3.3 opisują architekturę v0.9 jako tło porównawcze, z zaznaczonymi zmianami v1.1 i krótkimi dopiskami o v1.2. W v1.1 usunięto pogłos, zastąpiono delayowy pitch shifter frequency shifterem SSB (para kwadraturowa I/Q), wdrożono `RJ_Swarf`, 2× SV Filter/kanał na wspólnej szynie, 16 presetów fabrycznych i 83 kontrolki. **W v1.2** (Etapy 1–3) dodano oscylatory Saw/Sine/Ramp/Triangle/Pulse z PW i Phase Mod/PM Depth, barwę analogową i WaveShaper z Drive, filtry 2× SVF z 2× oversamplingiem, kalibrowanym Q(r), limiterem i trybami HP→BP/LP/BR/Bypass, MPE per głos (kanały 2–16), zegar ADSR z Live (1/4…1/64) i zewnętrzną modulację FS (109 kontrolek, 6 stron; 16 presetów bez zmian). Aktualny stan parametrów i funkcji opisuje [`../README.md`](../README.md), a ustalenia reverse engineeringu — [`reverse_engineering_vst.md`](reverse_engineering_vst.md).

- Instrument M4L (`.amxd`, chunk `iiii`) z jednym **`gen~`** zawierającym kod `gen_core.genexpr` (32-bit float, stereo) [7].
- **2 głosy** w jednym `gen~` (`v1*`, `v2*`) [7].
- Wejście nut: `midiparse` → `js poly_voices.js` → parametry `v1pitch/v1vel/v1gate/v1trig` i analogiczne `v2*` [7].
- Wejście MPE i kontrolerów: surowe bajty z `midiin` → `js osmose_mpe.js` → `mbend`, `mpress`, `mslide`, `mafter`, `mcc74`, `mcc1`, `mcc2`, `mcc4`, `mcc11`, `mcc16..mcc19` [7]. W v1.2 `osmose_mpe.js`/`poly_voices.js` przekazują też ekspresję per głos `v1bend/v1press/v1slide` i `v2bend/v2press/v2slide` (kanały 2–16 MPE; kanał 1 to master/legacy) [7].
- UI: `jsui`/mgraphics rysuje tło, panele, podpisy i wartości; kontrolki to prawdziwe obiekty `live.dial` / `live.menu` / `live.toggle` / `live.tab` [7].
- **Kontrolki Live:** w v1.2 **109 kontrolek** (70 diali, 37 menu, 1 toggle, 1 tab; plus `Device On` daje 110 parametrów); w v1.1 było 83 kontrolki (55 diali, 26 menu, 1 toggle, 1 tab; 84 parametry), a w v0.9 75 kontrolek (51 diali, 19 menu, 4 toggle, 1 tab) [7].
- **Sześć zakładek** w v1.2: **Miks**, **Filtry**, **Gra**, **Strój**, **S/R**, **Oscyl** (w v1.1 było pięć — bez Oscyl) [7].
- Brak pełnego banku 128 presetów VST (nie był odtwarzany 1:1); w v0.9 są 3 presety wibrata i 7 presetów stroju, a w v1.1 dodano 16 wybranych presetów fabrycznych (0–15; 16–127 pominięte decyzją); w v1.2 presety pozostały bez zmian (nowe pola nie są w nich zapisane — zostają w bieżącym stanie). Stan zapisuje się w secie `.als` [7].

### 3.2. Tor dźwięku jednego głosu (z `gen_core.genexpr`)

1. **Nuta MIDI i portamento.** `pitch` (MIDI) przechodzi przez portamento o czasie `2000·(x/100)² ms` (0–2 s) [7].
2. **Temperament i strojenie.** Dla części ułamkowej wysokości liczona jest interpolowana odchyłka stroju (Root + 11 stopni ±50 ct). Częstotliwość masteru:

   \[
   f_0 = 440 \cdot 2^{\frac{p - 69 + \frac{\text{temperament}}{100} + \text{transpose} + \frac{\text{tune}}{100} + \frac{\text{vibrato}}{100} + \frac{\text{bendct}}{100}}{12}}
   \]

   gdzie `vibrato` to chwilowa głębokość LFO w centach, a `bendct = mbend·4800` (MPE ±48 półtonów). W v1.2 bend jest per głos (`v1bend`/`v2bend` z kanału nuty MPE; kanał 1 MIDI daje globalny `mbend` — legacy), a do wysokości dochodzi też dryf `Analog` (±3,5 ct przy 100%) [7].
3. **Cztery subharmoniczne.** Dla każdego kanału \(n=1\ldots4\):

   \[
   f_n = \frac{f_0}{d_n}, \qquad d_n \in \{1,\ldots,20\}
   \]

   `d_n` pochodzi z aktywnego banku (I/II/III). Kanał 4 jest dodatkowo dostrajany (w v1.1 zakres 0…−240 ct, w v0.9 było ±100 ct):

   \[
   f_4 = \frac{f_0}{d_4} \cdot 2^{\text{Nachbar}/1200}, \qquad \text{Nachbar} \in [-240, 0]\ \text{ct}
   \]

   Każda fala jest **piłą z korekcją polyBLEP** (band-limited sawtooth); w v1.1 po każdym z 5 oscylatorów (4 kanały + aux) pracuje dodatkowo `RJ_Swarf` (dwupróbkowy averager dla Pitch > 0,6 V, przelot < 0,5 V, crossfade 0,5–0,6 V) [7]. **W v1.2** każdy z 5 oscylatorów ma wybór przebiegu Saw/Sine/Ramp/Triangle/Pulse (polyBLEP dla Saw/Ramp/Pulse, polyBLAMP dla Triangle), `PW` i `PM Depth` per oscylator oraz wspólny `Phase Mod` 0–8× (własny akumulator modulatora), slew przy zmianie przebiegu; po `RJ_Swarf` sygnał przechodzi przez WaveShaper (odzyskana krzywa znormalizowana do `[−0,2…1,25]`, `Drive` 0–100%), saturację `Analog` (Padé tanh) i DC blocker 5 Hz [7].
4. **Oscylator pomocniczy.** Piła o częstotliwości

   \[
   f_{\text{aux}} = f_0 \cdot 2^{\text{Aux Frequenz}/1200}, \qquad \text{Aux Frequenz} \in [0, 12]\ \text{ct}
   \]

   (domyślnie 4,8 ct). W v1.1 oscylator pomocniczy wchodzi na **wspólną szynę** wszystkich kanałów przez `Aux Mix` 0…8 V (domyślnie 7,26 V; w v0.9 był miksowany z każdym kanałem i domyślnie 0%) [7]. W v1.2 ma własne menu przebiegu oraz `PW` i `PM Depth` (jak kanały 1–4) [7].
5. **Filtry per kanał (v1.1; v1.2 — Etap 2).** Wszystkie kanały i aux wchodzą na **wspólną szynę N0003**; każdy kanał ma **2× SV Filter** (filtr 1: Hi Pass → filtr 2: Band Pass → `Pan`) [7]:

   \[
   c_v = \operatorname{clamp}(\text{Pitch} + \text{Follow}\cdot\text{ton}, 1\ldots 8{,}5) - 0{,}5,\qquad
   f = 440 \cdot 2^{c_v - 5} \cdot 2^{\text{MPE Slide}-0{,}5}\ \text{Hz}
   \]

   `Pitch` −1…9 V (1 V/okt), `Rezonans` 0…9,7 V, `Tryb` Formant/Follow; w v1.1 Q = 0,5·100^(r/9,7) (przybliżenie wzoru, bez tabel DLL wzorca). **W v1.2** rezonans to `Q(r) = 0,7071·2^(5,567r+0,577r⁶)` (r = clamp(fr/9,7, 0, 1)) z miękkim limiterem stanów 4. rzędu i bezpiecznym ogonem samooscylacji tylko przy `fr > ~9,67 V`; oba SVF pracują przy 2·sr (halfband 17-tap), cutoff i rezonans są wygładzane 10 ms, a menu `Typ` (`ft1…ft4`) wybiera `HP→BP` (dom.), `LP` (4-pole, 24 dB/okt), `BR` lub `Bypass`; na sumie głosów przed FS jest DC blocker 5 Hz. Cutoff pozostał 1 V/okt (`440·2^(cv−5)`), nadal bez tabel DLL. W v0.9 każdy kanał miał 1 SVF bandpass z `cf` 0,05–8,0 kHz, Q 0,5–24,5 i wzorem `cf·1000·(f0/440)^fol·2^(MPE Slide−0,5)` [7].
6. **Miks kanałów i głosu.** Każdy kanał ma `Mix` (0–100%) i `Pan` (–100…+100, równe moce); sumy kanałów tworzą lewy/prawy sygnał głosu. Głośność głosu = obwiednia ADSR × czułość na velocity × 0,10 [7]. W v1.2 główny ADSR może być bramkowany zegarem z Live (gate nuty AND puls 50%; podziały 1/4…1/64), a `Noise` dodaje niski szum tła po frequency shifterze [7].
7. **Suma głosów.** W v1.1 `L = (L1 + L2) · pgain`, gdzie `pgain = 0,65 + 0,35·mpress` (MPE Press; domyślnie 1) [7]. W v1.2 każdy głos ma własne `pgain1/2 = 0,65 + 0,35·v1presss/v2presss` (press per głos), po sumie działa DC blocker 5 Hz, a szum tła (`Noise`, biały LCG Park-Millera, L/R niezależne) jest dodawany po frequency shifterze, przed `Poziom` [7].
8. **Pogłos (tylko v0.9; usunięty w v1.1).** 4 kombinatory na stronę (długości w stylu Freeverb, przeliczane względem 44,1 kHz), sprzężenie zwrotne 0,70–0,94 zależne od `Rozmiar`, **stałe tłumienie 0,30**, mokry sygnał z `Pogłos` (0–100%); brak regulacji Width/Damp; sygnał wejściowy pogłosu to suma mono (L+R)/2 [7]. W v1.1 pogłos usunięto z DSP, UI i parametrów; `UD-Reverb` wzorca VST pominięto w analizie.
9. **Pitch shifter (tylko v0.9; zastąpiony w v1.1).** Dwa okna Hanna po 45 ms z przesuwanym wskaźnikiem odczytu, przesunięcie `Shift` ±12 półtonów, miks `Pitch mix` 0–100%, dolnoprzepustowy filtr na ścieżce przesuniętej [7]. W v1.1 działa **frequency shifter SSB** (para kwadratowa I/Q all-pass 6+6, modulator, LPF 15 kHz, HP 15 Hz, LFO, Mix 0/50/100%) z parametrami `Shift`/`Fine`/`Mix`/`Mod.`/`Rate`; szczegóły w [`plan_frequency_shifter_ssb.md`](plan_frequency_shifter_ssb.md) i [`../analysis/fs_design.md`](../analysis/fs_design.md). **W v1.2** doszła opcjonalna zewnętrzna modulacja `FS Mod` (0–1000 Hz) + menu `Źr. FS Mod` (Osmose Press/Slide, Mod Wheel, Breath, Foot pedal, Expression, CC16–CC19; bez Velocity) — wartość źródła × FS Mod jest dodawana do Δf/`Shift` (globalnie, przed clampem −5000…+3000 Hz); przy `FS Mod = 0` lub `Wyłączony` tor jest identyczny jak w v1.1 [7].
10. **Wyjście.** `Poziom` 0–100% × 1,2, ograniczenie ±0,98 [7].

### 3.3. Tryby gry, banki i modulacje

| Funkcja | Implementacja w ReMixturTrautonium |
|---|---|
| **Polifonia 2** (domyślna) | Dwa głosy; 3. nuta przejmuje najstarszy głos (voice stealing); każda nuta ma własny atak [7] |
| **Legato** | Jeden głos; nakładana nuta zmienia tylko wysokość (płynnie przez Portamento), bez ponownego ataku obwiedni ani wibrata; puszczenie wraca do ostatnio trzymanej nuty [7] |
| **Mono** | Jeden głos; każda nowa nuta z ponownym atakiem; puszczenie wraca do trzymanej nuty z retriggerem [7] |
| **Banki I/II/III** | 3 banki × 4 dzielniki `1:1…1:20`, **wspólne dla obu głosów**; domyślnie I: 1/2/3/4, II: 1/3/4/6, III: 2/3/5/8; wybór menu `Bank` lub CC1: 0–42 → I, 43–85 → II, 86–127 → III [7] |
| **Nachbar** | 3 gałki **0…−240 ct** (osobno dla banku I/II/III), działa tylko na kanał 4; w v0.9 było ±100 ct [7] |
| **Filtry** | **2× SVF na kanał** (8 na głos, 16 w instrumencie) na wspólnej szynie, tor Hi Pass → Band Pass → Pan; `Pitch` −1…9 V, `Rezonans` 0…9,7 V, `Tryb` Follow/Formant; CC74 przesuwa cutoff o ±½ oktawy. W v1.2: 2× oversampling (halfband 17-tap), `Q(r) = 0,7071·2^(5,567r+0,577r⁶)`, limiter 4. rzędu, bezpieczna samooscylacja przy `fr > ~9,67 V`, wygładzanie 10 ms, tryby `HP→BP`/`LP`/`BR`/`Bypass` per kanał (`ft1…ft4`) (w v0.9: 1 SVF bandpass/kanał) [7] |
| **Wibrato** | Automatyczne LFO sinusoidalne 2–8 Hz (domyślnie 6 Hz), głębokość 0–100 ct (domyślnie 15), obwiednia atak/release 0–12 s (domyślnie 25%/20% → odpowiednio 0,75 s/0,48 s), presety I/II/III; faza zerowana przy note-on/trig [7] |
| **Obwiednia** | ADSR per głos: Atak 0–2 s (`2000·(x/100)³ ms`), Decay 0–2 s (`2000·(x/100)² ms`), Sustain 0–100%, Release 0–5 s (`5000·(x/100)^2,5 ms`); czułość velocity 0–100% (domyślnie 60%); w v1.1 dodatkowo drugi ADSR bramkowy (A0 D5 S10 R0), miks `Gate/ADSR` (−2…+5 V) oraz Aftertouch/Modulacja dodające do Sustain [7]. W v1.2 menu `Zegar ADSR` (Wył./1/4…1/64) bramkuje główny ADSR pulsem 50% z fazy beatu Live (gate nuty AND puls; drugi ADSR, wibrato i Gate/ADSR nadal na gate nuty) [7] |
| **Modulacje S/R** | `S Mod` (0–100%) podnosi Sustain: `sus + amt·src·(1−sus)`; `R Mod` (0–100%) wydłuża Release maks. 8×: `rel·2^(amt·src·3)`; źródła: Osmose Press, Osmose Slide (CC74), Velocity (per głos), CC1, CC2, CC4, CC11, CC16–CC19 (Touché); domyślnie wyłączone [7] |
| **Temperament** | Root C…B, 11 odchyłek ±50 ct, presety: 12-TET, Pitagorejski, Średniotonowy 1/4, Just intonation (C), Werckmeister III, Kirnberger III, Maqam Rast (ćwierćtony); wartości autorskie — świadomie nie portują wadliwego, kwantyzowanego `RJ_Temper` z VST (zob. [`reverse_engineering_vst.md`](reverse_engineering_vst.md)) [7] |
| **MPE (Osmose)** | W v1.1 pitch bend ±48 st, channel pressure → wzmocnienie 65–100% i CC74 → mnożnik filtrów ±½ oktawy były wspólne dla obu głosów (parser filtruje ekspresję po kanale aktywnej nuty) [7]. W v1.2 **MPE per głos**: `poly_voices.js` przypisuje każdemu z 2 głosów kanał nuty i osobne `v1*/v2* bend/press/slide`; bend trafia do wysokości i filtrów (Follow), slide do cutoffów, press do gainu głosu. Kanał 1 MIDI pozostaje master/legacy (`mbend`/`mpress`/`mslide` — globalne), kanały 2–16 to kanały per-nutowe MPE [7] |
| **Efekty** | W v1.1: **frequency shifter SSB** (Shift −5000…+3000 Hz, Fine ±100 Hz, Mix 0–100%, Mod. 0–500 Hz, Rate 0,05–10 Hz) — globalny; pogłos i delayowy pitch shifter (v0.9) usunięte [7]. W v1.2 dodatkowo opcjonalna zewnętrzna modulacja `FS Mod` (0–1000 Hz) + `Źr. FS Mod` (Osmose Press/Slide, Mod Wheel, Breath, Foot pedal, Expression, CC16–CC19), dodawana do Δf/`Shift` [7] |

---

## 4. Porównanie: oryginał historyczny a ReMixturTrautonium

### 4.1. Tabela porównawcza

| Obszar | Oryginalne Mixturtrautonium (1948–1952, z późniejszymi rozszerzeniami) | ReMixturTrautonium v1.2 (Max for Live; w nawiasach stan v0.9/v1.1, jeśli istotny) | Ocena / charakter różnicy |
|---|---|---|---|
| **Postać fizyczna** | Analogowy instrument lampowo-mechaniczny: 2 bandmanuale, 2 pedały, ok. 106 kg, 930 × 880 × 550 mm, metal/drewno/elektronika [1][2][5] | Wtyczka M4L (`.amxd` + JS), 1 `gen~`, 2 głosy cyfrowe, 109 kontrolek Live / 110 parametrów w v1.2 (83 / 84 w v1.1) [7] | Inna natura; brak fizycznej mechaniki i lamp |
| **Sterowanie wysokością** | Ciągła struna rezystancyjna nad płytą; pozycja palca → napięcie; brak progów, swobodne glissando; ok. 3½ oktawy [2][5][6] | Nuty MIDI (półtony), `Portam.` 0–2 s, pitch bend MPE ±48 st, `Transp.`/`Tune` [7] | Oryginał ciągły i analogowy; device kwantyzuje do nut MIDI (poza portamento/bendem) |
| **Strojenie / temperament** | Czyste stosunki całkowite wynikające z podziału masteru; brak programowalnego temperamentu; gracz uwzględnia czystą intonację [3][5] | Mapping 12-TET + Root + 11 odchyłek ±50 ct + 7 presetów (autorskie, inspirowane `RJ_Temper` z VST) [7] | Rozszerzenie/odejście; historycznie nie było takich presetów |
| **Liczba niezależnych głosów** | Dwa manuale, każde monofoniczne, z **własnym** masterem, czterema subharmonicznymi, filtrami, wzmacniaczami i pedałem; można grać dwie niezależne linie o różnych barwach [3][5] | 2 głosy we wspólnym `gen~`; **wszystkie parametry brzmieniowe są wspólne**; per głos pitch/velocity/gate/faza/obwiednia/portamento, a od v1.2 także bend/press/slide z kanału nuty MPE (kanały 2–16; kanał 1 legacy/globalny) [7] | Pozornie 2 głosy, ale to **nie** dwa niezależne manuale: brak osobnych mixture, filtrów i barw dla głosów |
| **Master oscillator** | 1 na manual; tyratronowy oscylator relaksacyjny (piła), strojony ręcznie przez manual (napięciem siatki) [3][6] | Cyfrowy master per głos: `f0` z nuty MIDI + temperament + strojenie + wibrato + bend [7] | Zasada podobna (master → podziały), realizacja cyfrowa |
| **Generacja subharmonicznych** | 4 generatory na manual (tyratrony) synchronizowane z masterem patentowanym układem; wyjście piłokształtne; regulatory poziomu [3][4][6] | 4 kanały na głos: w v1.1 piła polyBLEP `f0/(2·d_n)` (w v0.9 `f0/d_n`) + `RJ_Swarf`; w v1.2 wybór Saw/Sine/Ramp/Triangle/Pulse (polyBLEP/polyBLAMP), PW, Phase Mod + PM Depth, slew, WaveShaper z Drive, saturacja Analog i dryf; brak synchronizacji analogowej, lamp i przesterowania [7] | Rdzeń matematyczny zachowany; brak analogowej charakterystyki i ograniczeń synchronizacji |
| **Zakres dzielnika** | Do 1:20 wg Deutsches Museum [3]; późniejsza replika 1:24 [5]; patent wspomina 1:16 w jednym z opisów [6] | `1:1…1:20` dla każdego z 4 kanałów × 3 banki [7] | Zgodne z historycznym 1:20; różnica względem późniejszej repliki |
| **Banki / mixture** | 3 niezależne zestawy na **każdy manual**, przełączane bocznym ruchem pedału (przekaźniki) [3][5] | 3 **globalne** banki I/II/III, wspólne dla obu głosów; wybór menu lub CC1 [7] | Uproszczenie: w device jest jeden bank na cały instrument, nie na manual |
| **Szybka zmiana oktawy** | Dedykowane przełączniki 1,2,4 / 2,4,8 / 4,8,16 bez zmiany mixture [3] | Brak dedykowanej funkcji; `Transp.` ±24 półtony [7] | Brak historycznego przełącznika; częściowo zastąpione transpozycją |
| **Poziom i panorama subharmonicznych** | Osobny poziom każdej subharmonicznej; miks sumowany; brak w źródłach panoramy per kanał [3][5] | `K1..K4 Mix` i `K1..K4 Pan` (równe moce) [7] | Pan stereo per kanał to rozszerzenie |
| **Nachbar (kanał 4)** | Brak udokumentowanego odpowiednika w historycznym Mixturtrautonium [3][5] | 3 gałki **0…−240 ct** per bank na kanał 4 (w v0.9 ±100 ct) [7] | Cecha z VST (w VST 0…−240 ct [7]); nie z 1952 r. |
| **Oscylator pomocniczy** | „Neben-Oszillator” o **niezależnej częstotliwości** względem masteru; dudnienia, phasing, vibrato, dodatkowe interwały [5] | `f0·2^(0…12 ct/1200)` wchodząca na wspólną szynę przez `Aux Mix` 0…8 V (domyślnie 7,26 V; w v0.9 0–100%, domyślnie 0%); od v1.2 własny wybór przebiegu, PW i PM Depth; tylko dostrojenie względem masteru [7] | Ograniczone: daje wolne dudnienie/celestę, ale nie niezależny ton |
| **Filtry — liczba i typ** | 4 filtry formantowe na manual (8 łącznie); każdy przełączany BP/LP; ręczna freq, Q, poziom wej./wyj., przesterowanie „trompeten” [5] | **2× SVF na kanał** (8 na głos, 16 w instrumencie): filtr 1 Hi Pass → filtr 2 Band Pass → Pan (w v1.1); `Pitch` −1…9 V (1 V/okt), `Rezonans` 0…9,7 V, `Tryb` Formant/Follow; cutoff `clamp(Pitch+Follow·ton, 1…8,5)−0,5 V`, `f=440·2^(cv−5)·2^(MPE Slide−0,5)`; w v1.2: 2× oversampling (halfband 17-tap), `Q(r)=0,7071·2^(5,567r+0,577r⁶)`, limiter stanów 4. rzędu, bezpieczna samooscylacja (`fr > ~9,67 V`), wygładzanie 10 ms, tryby `HP→BP`/`LP`/`BR`/`Bypass` per kanał (`ft1…ft4`); nadal brak przesterowania „trompeten” i tabel DLL (w v0.9: 1 SVF bandpass/kanał) [7] | Inny typ: są tryby LP/BR/Bypass i nieliniowy limiter, ale brak kontrolowanego przesterowania i tabel DLL; topologia zbliżona do wzorca VST, nie do historycznego oryginału |
| **Topologia filtrów** | Wspólna suma 4 subharmonicznych (+ aux/noise) wchodzi do 4 równoległych filtrów; wyjścia mieszane przez dystrybucję; dopiero potem summing amp [3][5] | **Wspólna szyna N0003**: 4 kanały + aux wchodzą razem do 8 SVF (2 na kanał, domyślnie Hi Pass → Band Pass → Pan; w v1.2 opcjonalnie LP 4-pole/BR/Bypass, 2× OS); po filtrach Mix/Pan i suma głosu [7] | Zbliżona do wzorca VST (wspólna szyna), ale inna niż historyczny oryginał (inne wyjścia, brak routingu szumu przez filtry) |
| **Sterowanie filtrami** | Ręczne ustawienia; brak key-follow i VCF; filtrów nie moduluje się obwiedniami [3][5] | `Follow` (cutoff zależny od tonu) lub `Formant` (stałe `Pitch`); MPE Slide ±½ oktawy [7] | Key-follow i MPE Slide to rozszerzenia |
| **Obwiednie / artykulacja** | Brak ADSR na głos; dynamika z nacisku manualu (płynny rezystor) + pedał; Schlagwerk: 2× A/R, tryb triggered lub free-running LFO sterujący wzmocnieniem kanału; brak velocity [3][5] | ADSR per głos (A/D 0–2 s, S 0–100%, R 0–5 s) + drugi ADSR bramkowy (A0 D5 S10 R0) i miks `Gate/ADSR` (−2…+5 V); Aftertouch/Modulacja → Sustain; czułość velocity, obwiednia wibrata; retrigger przy note-on; w v1.2 opcjonalny `Zegar ADSR` z Live (1/4…1/64, puls 50% AND gate nuty) bramkuje główny ADSR [7] | ADSR, velocity i zegar są syntezatorowe/VST-owe, nie historyczne |
| **Głośność / ekspresja** | Nacisk manualu → Kanal-Verstärker; pedał → Summen-Verstärker; płynne pianissimo; brak MIDI [2][3][5] | Velocity per nuta; MPE Press → gain 65–100% (w v1.2 per głos z kanału MPE, kanał 1 legacy/globalny); S/R Mod; CC4/CC11 tylko przez S/R; brak nacisku→barwy/przesterowania [7] | Brak fizycznego nacisku i pedału głośności; ekspresja uproszczona |
| **Szum, perkusja, metronom** | Wbudowany generator szumu (routowany przez/poza filtry); Schlagwerk z metronomem, układem wybrzmiewania i efektem mandolinowym; późniejsze rozszerzenia [2][3][5] | W v1.2 jest niski biały szum tła `Noise` (0–100%, LCG Park-Millera, po frequency shifterze, nieprzesterowany, nieprzepuszczany przez filtry); brak perkusji, metronomu, Schlagwerk i układu wybrzmiewania [7] | Częściowo: jest cyfrowy szum tła, brak routingu przez filtry i dodatków perkusyjnych |
| **Wibrato i portamento** | Wibrato naturalne ruchem palca; aux do dudnień; glissando/portamento z natury taśmy; brak parametru LFO vibrato [5] | Automatyczne vibrato (2–8 Hz, 0–100 ct, A/R 0–12 s, 3 presety) + `Portam.` 0–2 s + Legato [7] | Presety i LFO autorskie (VST/interpretacja), nie historyczny mechanizm |
| **Efekty** | Zewnętrzny **frequency shifter** (przesuwa składowe o stałą wartość) [3]; zewnętrzne delay/pogłos/taśma [3][5] | Wbudowany **frequency shifter SSB** (Shift −5000…+3000 Hz, Fine ±100 Hz, Mix 0–100%, Mod. 0–500 Hz, Rate 0,05–10 Hz; w v1.2 opcjonalny `FS Mod` 0–1000 Hz + źródło na S/R dodawane do Δf/Shift); pogłos i delayowy pitch shifter usunięte (w v0.9: pogłos 4-kombinatorowy + pitch shifter 2×Hann 45 ms ±12 st) [7] | Co do klasy efektu zgodne z ideą Sali (przesunięcie częstotliwości), ale realizacja cyfrowa I/Q all-pass, nie lampowy SSB; brak pogłosu |
| **Sterowanie / integracja** | Brak MIDI; mechanika i napięcia [2][5] | MIDI notes/CC/MPE, USB; automatyzacja parametrów Live; CC1 → Bank; brak MIDI learn [7] | Nowoczesna integracja; brak odpowiednika w oryginale |
| **Presety / pamięć** | Brak pamięci presetów i automatyzacji; wszystkie nastawy mechaniczne/ręczne; 3 mixture per manual [3] | 109 kontrolek Live w `.als` (83 w v1.1); 3 presety wibrata, 7 presetów stroju, **16 presetów fabrycznych VST** (0–15; 16–127 pominięte); w v1.2 nowe pola (oscylatory, barwa, typ filtra, zegar ADSR, FS Mod) nie są częścią presetów — zostają w bieżącym stanie; brak pełnego banku 128 [7] | Inna filozofia; wybór 16 presetów VST zamiast całego banku |
| **Warstwa VST (dla uczciwości)** | Historyczny oryginał nie miał VST; Neumixturtrautonium (2005) to 4 kanały × 3 banki, 2 głosy, 2 SVF/kanał na wspólnej szynie, tor Osc→Swarf→WaveShaper→SVF, Nachbar 0…−240 ct, Aux wpięty w szynę pitch, 128 presetów [7] | Device v1.2 ma 2 SVF/kanał na wspólnej szynie N0003 (2× OS, Q(r), limiter, tryby), `RJ_Swarf`, WaveShaper z pierwszej krzywej + Drive, oscylatory Saw/Sine/Ramp/Triangle/Pulse z PW/PM, Nachbar 0…−240 ct, Aux Frequenz tylko dla aux, MPE per głos, zegar ADSR z Live (1/4…1/64) i FS Mod, 16 presetów fabrycznych; **nadal brak** Sync, Freq Scale 1 V/kHz, Gibbs, szumów White/Pink, tabel DLL/kerneli, MIDI learn, pełnego `BPM Clock 64…1`, a frequency shifter SSB zastępuje pitch shifter; pogłos usunięty [7] | Device nie jest wierną kopią VST — świadomie czerpie z obu warstw, upraszcza i rozwija ich rozwiązania; kluczowe ustalenia i mapa różnic: [`reverse_engineering_vst.md`](reverse_engineering_vst.md) |

### 4.2. Bilans zgodności

| Obszar | Status względem oryginału historycznego (świadome różnice, nie ocena zgodności 1:1) | Uzasadnienie |
|---|---|---|
| **Rdzeń: 4 subharmoniczne z podziału masteru** | **zachowany** | 4 kanały, piła, dzielniki `1..20`, 3 banki [7] |
| **3 mixture i ich przełączanie** | **częściowo** | są 3 banki, ale globalne, nie per manual; przełączanie CC1/menu zamiast pedału [7] |
| **Dwumanuałowość i niezależność głosów** | **niezachowana** | 2 głosy o wspólnych parametrach brzmieniowych; brak podziału na niezależne manuale [7] |
| **Filtracja formantowa** | **uproszczona** | 2× SVF na kanał na wspólnej szynie, bliżej wzorca VST niż historycznego oryginału; w v1.2 są tryby HP→BP/LP 4-pole/BR/Bypass, 2× oversampling, kalibrowane Q(r) i limiter zamiast przesterowania „trompeten”; brak tabel DLL i routingu szumu przez filtry [7] |
| **Dynamika i ekspresja** | **uproszczona** | velocity + MPE Press (od v1.2 per głos, kanały 2–16) zamiast nacisku manualu i pedału; brak płynnego rezystora [7] |
| **Schlagwerk, szum, perkusja** | **częściowo** | w v1.2 jest niski biały szum tła `Noise` (po FS, bez routingu przez filtry); brak Schlagwerk, AR/LFO, metronomu i wybrzmiewania, brak szumu White/Pink z VST [7] |
| **Oscylator pomocniczy** | **uproszczony** | tylko detune 0–12 ct względem masteru; brak niezależnej nastawy częstotliwości [7] |
| **Efekty** | **inne** | wbudowany frequency shifter SSB (cyfrowy I/Q all-pass) zamiast zewnętrznego lampowego frequency shiftera i taśmy; pogłos usunięty [3][7] |
| **Temperament i presety** | **rozszerzenie** | 7 presetów stroju, 11 odchyłek, root — autorskie; 16 presetów fabrycznych z VST; historycznie brak [7] |
| **Interfejs i integracja** | **rozszerzenie** | M4L, MIDI, MPE per głos, automatyzacja, 109 kontrolek / 110 parametrów w v1.2 (83 / 84 w v1.1); historycznie brak [7] |
| **Mechanika i analogowość** | **brak** | software; synteza cyfrowa bez lamp i przesterowań lampowych; w v1.2 dodano cyfrowe modelowanie charakteru (dryf, saturacja Padé, szum tła) i nieliniowy limiter filtrów [7] |

### 4.3. Co z tego wynika dla brzmienia i gry

1. **Wspólna szyna filtrów to cecha zbliżająca do wzorca VST.** W oryginale historycznym wszystkie cztery subharmoniczne (plus aux i szum) mieszają się przed czterema równoległymi filtrami formantowymi (część z nich LP). Device również ma wspólną szynę N0003: sygnał wszystkich kanałów i aux wchodzi do 8 SVF (2 na kanał: domyślnie Hi Pass → Band Pass), więc każdy łańcuch filtrów widzi cały akord. W v1.2 doszły tryby LP (4-pole, 24 dB/okt), BR i Bypass (`ft1…ft4`), 2× oversampling z halfbandem 17-tap, kalibrowane Q(r), limiter stanów i bezpieczna samooscylacja; różnica względem historii polega nadal na braku kontrolowanego przesterowania „trompeten” i tabel DLL wzorca VST, a szum tła nie jest kierowany przez filtry (w oryginale częściowo przez/poza filtry).

2. **Brak dwóch niezależnych manuali.** „Polifonia 2” pozwala zagrać dwie nuty, ale obie korzystają z jednego zestawu mixture (banku), tych samych filtrów, obwiedni, wibrata i frequency shiftera. W oryginale można było mieć na górnym manualu inną mixture i inną barwę niż na dolnym, a pedały niezależnie przełączać i regulować głośność każdej ręki.

3. **Brak ciągłego gestu i nacisku.** Struna, płynny rezystor glicerynowy i pedał dają continuum wysokości, dynamiki i barwy, którego nie zastąpi velocity ani osie MPE. Device ma wprawdzie portamento, pitch bend i wibrato, ale pitch jest docelowo nutą MIDI; od v1.2 MPE Press steruje per głos głośnością (gainem, kanały 2–16), a nie barwą ani przesterowaniem.

4. **Inna artykulacja i inny „brud”.** Oryginał ma naturalne wybrzmienia, szum, przesterowanie filtrów w stylu trąbki, niedoskonałości lamp i synchronizacji; device jest cyfrowy, z ADSR per głos i velocity. W v1.2 względem oryginału historycznego doszedł cyfrowy szum tła (`Noise`), delikatny dryf i saturacja (`Analog`) oraz WaveShaper z `Drive`, a filtry mają nieliniowy limiter; nadal brakuje analogowego przesterowania lampowego i przesterowania filtrów, a względem wzorca VST nadal brakuje szumów White/Pink i części oscylatora (Sync, Freq Scale, Gibbs, tabele lookup).

5. **Efekty pełnią inną rolę.** Frequency shifter Sali przesuwa składowe widma o stałą wartość i zmienia relacje interwałowe. W v1.0 device miał zamiast tego delayowy pitch shifter (przesunięcie wysokości z zachowaniem w przybliżeniu relacji harmonicznych); w v1.1 zastąpiono go frequency shifterem SSB (para kwadraturowa I/Q), zgodnie z planem wdrożenia. Pogłos kombinatoryczny w v1.0 był autorską implementacją, a nie `UD-Reverb` z VST ani zewnętrznym pogłosem studyjnym Sali; w v1.1 został usunięty.

6. **Co device oddaje dobrze:** zasadę „jedna nuta → cztery subharmoniczne → akord”, piłokształtny charakter subharmonicznych, trzy zestawy podziałów, regulację poziomu każdego kanału oraz ideę kształtowania barwy rezonatorami. To sprawia, że device jest sensownym, nowym instrumentem w duchu subharmonicznej syntezy — nie jest przy tym wierną rekonstrukcją konstrukcji z 1952 r. ani kopią wtyczki z 2005 r.

### 4.4. Sugestie dalszych prac (opcjonalne; stan v1.2)

Jeśli priorytetem jest zbliżenie do oryginału historycznego:

1. **Niezależność manuali:** dodać per-głosowy zestaw banków/mixture i filtrów oraz tryb „dwa manuale” (np. podział strefami lub kanałami MIDI), z niezależnymi CC/pedałami dla każdego głosu.
2. **Filtry:** w v1.1 zrealizowano już wspólną szynę i 2 SVF na kanał (HP → BP) na wzór grafu VST; w v1.2 doszły tryby LP/BR/Bypass, 2× oversampling, kalibrowane Q(r), limiter i bezpieczna samooscylacja. Nadal opcjonalne/otwarte pozostają tabele DLL, kontrolowane przesterowanie „trompeten”, szerszy zakres cutoffu i pomiar w Live.
3. **Oscylator pomocniczy i szum:** nadal otwarta jest niezależna częstotliwość oscylatora pomocniczego (nie tylko ±12 ct); w v1.2 jest cyfrowy szum tła `Noise`, ale bez routingu przez filtry i bez wyboru White/Pink z VST.
4. **Dynamika i Schlagwerk:** od v1.2 MPE Press wpływa per głos na gain (kanały 2–16); nadal otwarte: mapowanie nacisku na barwę/przesterowanie, AR z trybem trigger/free-run LFO, Schlagwerk i routing CC4/CC11 na wzmocnienie sumy (drugi ADSR i miks Gate/ADSR są już od v1.1).
5. **Efekty i proveniencja:** frequency shifter SSB jest zrealizowany w v1.1 (patrz [`plan_frequency_shifter_ssb.md`](plan_frequency_shifter_ssb.md)), a w v1.2 doszła zewnętrzna modulacja `FS Mod` (globalna, do Δf/Shift); w README oznaczono pochodzenie funkcji z VST 2005 vs rozwiązania autorskie (Nachbar, presety wibrata, temperament, S/R, MPE, PM).

### 4.5. Frequency shifter Sali a „Pitch Shifter” w VST Neumixturtrautonium

**Ważne rozstrzygnięcie:** blok odzyskany z VST jako `Pitch Shifter#1470` **nie jest** frequency shifterem Sali. Strona `output` wtyczki ma sekcję **„pitch shifter”** z kontrolkami `delay`, `filter`, `shift`, `mix`; netlista pokazuje **4× Delay2 + 2× Ideal Ramp + X-Mix**, a nie modulator pierścieniowy, filtr kwarcowy SSB i drugi demodulator, które składają się na urządzenie Sali.

| Cecha | Frequency shifter Sali (1965) | „Pitch Shifter” w VST Neumixturtrautonium (2005) |
|---|---|---|
| **Typ efektu** | rzeczywiste przesunięcie częstotliwości (frequency shifting) | przesunięcie wysokości przez modulowane linie opóźniające (time-domain pitch shifting) |
| **Zasada** | podwójna heterodynacja: modulator pierścieniowy × nośna \(C\), filtr kwarcowy wybiera górną wstęgę \(C+S\), drugi modulator × nośna \(C_1\), filtr dolnoprzepustowy | 4 linie Delay2 (po dwie na kanał), modulacja czasu opóźnienia rampami z `Ideal Ramp`, crossfade X-Mix między liniami |
| **Widmo** | każda składowa \(f_i\) przesunięta o stałe \(\Delta f\) w Hz; różnice częstotliwości zachowane, stosunki interwałowe zmienione; dźwięk inharmoniczny | skala wysokości przez zmianę tempa odczytu; w idealnym przypadku zachowane stosunki harmoniczne, jak w pitch shifterze |
| **Zakres / skala** | ok. −5 kHz…+3 kHz; jawnie w Hz; po przekroczeniu 0 Hz składowe „odbijają się” i mogą odwrócić kolejność | `shift` = `Amount` 0…10,06 (bez kalibracji w Hz lub semitonach); `filter` = #1773 1…4,4; `delay` = #1785 0…10; `mix` = #1759 −5…+5 |
| **Sterowanie** | duża tarcza \(\Delta f\) z przekładnią 1:30/1:1000, zerowanie z mikrometrem, przełącznik O/U/O+U, regulatory wejść i wyjść | `delay`, `filter`, `shift`, `mix`; wewnętrzne `Phase Mod#1627`, dwa `Input 2` (#1585/#1697) i stałe kalibracyjne |
| **Miejsce w torze** | zewnętrzne urządzenie obok Mixturtrautonium, używane w studiu | wewnątrz `Ouput Container#1056`, po `UD-Reverb`, w mokrej ścieżce; `Delay2#1052/#1797` (0…1 s) jest pre-delayem, a `Mix#1759` miesza ścieżkę przesuniętą z wyjściem reverbu |
| **Technologia** | lampy, modulator pierścieniowy, kwarcowy filtr jednowstęgowy (Rohde & Schwarz), termostaty | cyfrowe moduły SynthEdit: Delay2, Oscillator, Divide, Multiply, X-Mix, 1 Pole HP; bez SSB i bez filtru kwarcowego |
| **Wierność wobec Sali** | punkt odniesienia | **nie jest** modelem frequency shiftera Sali; to odrębny, przybliżony efekt delayowy, nazwany „pitch shifterem” |

**Jak wygląda tor VST z netlisty (skrót):**

- Wejście mokrej ścieżki: `UD-Reverb` → `Delay2#1052/#1797` (pre-delay 0…1 s, sterowany `Modulation#1785`) → `1 Pole HP#1753/#1755` (wspólne sterowanie `N0007` z suwaka #1773) → cztery `Delay2` (#1727/#1731 dla L, #1743/#1747 dla R), każdy max 0,1 s, interpolacja, feedback 0.
- `Ideal Ramp#1564` i `#1672` generują rampy z par oscylatorów trójkątnych: master #1606/#1689 (częstotliwość z `N0007`) synchronizuje slave #1598/#1710 (podział przez `Input 2` = 2). `Phase Mod#1627` przesuwa fazę drugiej rampy.
- Rampy są mnożone przez `Amount#1458` (`Level Adj#1723/#1724` → `Multiply#1740/#1722`), sumowane i podawane jako `N0010` do modulacji czasu wszystkich czterech `Delay2`. `Oscillator#1618` (trójkąt, ta sama częstotliwość `N0007`) steruje crossfade `X-Mix#1735/#1741` między liniami w parze.
- `X-Mix#1757/#1771` miesza finalnie ścieżkę przesuniętą (`A`) z wyjściem reverbu (`B`) przez `Mix#1759`; `delay` (#1785), `filter` (#1773), `shift` (`Amount#1458`) i `mix` (#1759) odpowiadają czterem kontrolkom widocznym na stronie `output`.

**Co w tym grafie wygląda podejrzanie / niepełnie:**

- Obie linie `Delay2` w każdej parze mają **ten sam sygnał wejściowy, tę samą modulację `N0010` i identyczne nastawy** (0,1 s, interpolacja, feedback 0). Przy takim połączeniu ich wyjścia powinny być praktycznie identyczne, więc crossfade `X-Mix` nie działałby jak klasyczne okno pitch shiftera.
- `Comparator#1737` porównuje stałe 10 V i 0 V, więc jego wyjście jest stałe (1); pełni raczej rolę enable/offsetu niż dynamicznego przełącznika.
- Wejście `Phase Mod` pierwszej rampy (#1564/#1606) jest niepodłączone; tylko druga rampa (#1672/#1689) dostaje `Phase Mod#1627`. Rampy są sumowane, a nie kierowane osobno do dwóch linii opóźniających.
- Ten sam `N0007` steruje **filtrem HP** i **częstotliwością oscylatorów ramp**, co jest nietypowym sprzężeniem „filter” z szybkością okna.
- Etykiety tekstowe w kontenerze („Set Phase to 180”, „Keep freq +”, „Invert wave (-1) on downshift”) są tylko opisami, nie są podłączone; sugerują jednak, że autor VST zmagał się z artefaktami przy przesunięciu w dół.

**Wniosek:** VST Neumixturtrautonium nie zawiera frequency shiftera Sali. Jego „pitch shifter” to delayowy efekt wysokościowy z rampami i crossfade; z powodu podejrzanego okablowania może brzmieć nietypowo, ale nadal nie jest to SSB frequency shifter. Do wiernego odtworzenia efektu Sali trzeba zaimplementować podwójną heterodynację z filtrem jednowstęgowym albo metodę kwadraturową/Hilberta, a nie modulowane linie opóźniające.

**Plan wdrożenia (zrealizowany w v1.1):** zastąpienie dawnego „Pitch Shiftera” w urządzeniu rzeczywistym frequency shifterem SSB (para kwadraturowa I/Q, 5 nowych parametrów, testy i usunięcie pól `ps*` z presetów) opisuje [`plan_frequency_shifter_ssb.md`](plan_frequency_shifter_ssb.md); wyniki pomiarów są w [`analysis/fs_design.md`](../analysis/fs_design.md), a model referencyjny w [`analysis/fs_reference.py`](../analysis/fs_reference.py).

---

## 5. Rozbieżności i niuanse źródłowe

1. **Maksymalny dzielnik: 1:20 czy 1:24?** Monografia Deutsches Museum pisze o „do 20 subharmonicznych” w oryginale [3]; opis późniejszej repliki z lat 80. (wypożyczonej Sali przez Deutsche Telekom, zbudowanej na Fachhochschule der Deutschen Bundespost) podaje przełączniki 24-pozycyjne 1…24 [5]. Patent US 2 740 892 wspomina o stabilnej synchronizacji do stosunku 1:16 w jednym z opisywanych przykładów [6]. Nasz device używa 1…20, co odpowiada historycznemu opisowi z DM.
2. **Egzemplarz na zdjęciach Doepfera to nie oryginał z 1952 r.** Doepfer wyraźnie pisze, że fotografowany instrument to późniejsza replika („Mixturtrautonium nach Oskar Sala”, 1985), zbudowana na Fachhochschule der Deutschen Bundespost i użyczona Sali przez Deutsche Telekom, z cyfrowymi dzielnikami i 12 wyświetlaczami [3][5]. Szczegóły typu „12 dzielników” opisują tę replikę, a nie cztery lampowe generatory oryginału [3].
3. **Różna terminologia: obwiednie i VCA.** Deutsches Museum pisze, że w Trautonium nie ma obwiedni, sterowanych napięciowo filtrów ani wzmacniaczy — wszystkie funkcje realizują ręcznie regulowane układy [3]. Doepfer opisuje natomiast Kanal-Verstärker i Summen-Verstärker jako VCA sterowane napięciem z manualu/pedału oraz Schlagwerk jako dwa generatory A/R [5]. Najpewniej nie ma tu sprzeczności: chodzi o wzmacniacze sterowane fizycznymi napięciami z manualu/pedału lub Schlagwerk, a nie o syntezatorową matrycę modulacji z niezależnymi obwiedniami per głos; różnica wynika z tego, co autorzy uznają za „VCA/obwiednię”.
4. **Terminologia: „oryginał historyczny” a „wzorzec VST”.** Wcześniejsze wersje README i komentarzy kodu nazywały „oryginałem” wtyczkę Neumixturtrautonium (2005), np. przy przełączaniu banku CC1, `Nachbar`, `Aux Frequenz`, `UD-Reverb` i pitch shifterze [7]. Dokumentacja została ujednolicona: mowa jest o „wzorcu VST” lub „wtyczce”, a „oryginał historyczny” oznacza instrument Sali z 1948–1952. Cechy warstwy VST (m.in. CC1, Nachbar, Aux Frequenz) nie są cechami historycznego Mixturtrautonium, ale też nie są celem kopiowania 1:1 — zostały wybrane, zmienione lub odrzucone świadomie. Pitch shifter z VST został w v1.1 zastąpiony frequency shifterem SSB (decyzja projektowa opisana w planie wdrożenia).

---

## 6. Źródła

1. **Deutsches Museum, kolekcja cyfrowa, obiekt 2004-385 „Mixturtrautonium”** — datowanie 1952, wymiary 930 × 880 × 550 mm, masa 106 kg, materiał, informacja o *Ptakach* Hitchcocka, wykaz patentów i literatury.  
   <https://digital.deutsches-museum.de/de/digital-catalogue/collection-object/2004-385/>
2. **Deutsches Museum, komunikat prasowy z 27.02.2023, „Ein Leben für die elektronische Musik”** — biografia Sali, Trautonium 1930, Rundfunk-/Konzert-/Mixturtrautonium, prawykonanie Genzmera w 1952 r., Schlagwerk/szum/metronom, *Ptaki*, depozyt w Bonn 1995.  
   <https://www.deutsches-museum.de/museum/presse/meldung/ein-leben-fuer-die-elektronische-musik>
3. **Peter Donhauser, *Oskar Sala als Instrumentenbauer. Ein Leben für das Trautonium*, Deutsches Museum Studies 11, 2022** — zwłaszcza rozdz. 7 „Das Mixturtrautonium” (s. 79–84), rozdz. 8.3 „Das elektronische Schlagwerk”, 8.5 „Der Frequenzumsetzer”, 11.1 „Das Mixturtrautonium nach Oskar Sala”. PDF:  
   <https://www.deutsches-museum.de/assets/Verlag/Download/Studies/studies-11-download.pdf>
4. **Oskar-Sala-Fonds / Deutsches Museum, strona „Mixturtrautonium”** — patenty DE 917470, FR 1074838, US 2740892; dwa manuale i pedały; cztery subharmoniczne na dźwięk; płynne rezystory; przełączanie oktawy; muzeum w Bonn.  
   <https://www.oskar-sala.de/oskar-sala-fonds/trautonium/mixturtrautonium/index.html>
5. **Doepfer, „The Trautonium Project” (wersja angielska)** — budowa manualu (struna, płyta, pionowy ruch, języczki, płynny rezystor), dwa manuale ~70 cm / 3½ oktawy, 4 dzielniki 1…24 w późniejszej replice, 3 mixture na manual, oscylator pomocniczy, szum, Kanal-/Summen-Verstärker, Schlagwerk A/R + LFO, 8 filtrów formantowych BP/LP, efekty zewnętrzne; zastrzeżenie, że fotografowany egzemplarz to replika z 1985 r.  
   <https://doepfer.de/traut/traut_e.htm>
6. **US Patent 2,740,892, Oskar Sala, „Synchronizing system for electrical musical instruments”** (zgłoszenie 22.07.1952, przyznanie 1956) — synchronizacja tyratronowych oscylatorów relaksacyjnych, lampa odwracająca fazę i kompensacja amplitudy, stosunki podziału.  
   <https://patents.google.com/patent/US2740892A/en>
7. **Źródła repozytorium `m4l-devices`:**  
   - `devices/ReMixturTrautonium/README.md` — opis urządzenia v1.2, parametrów, ograniczeń i historii wzorca VST;
   - `devices/ReMixturTrautonium/docs/changelog_v1.2.md` — zmiany v1.2 (Etapy 1–3) i zgodność v1.1 → v1.2;
   - `devices/ReMixturTrautonium/gen_core.genexpr` — rdzeń DSP v1.2 (wzory, oscylatory, filtry 2× OS, obwiednie, efekt, MPE/zegar/FS Mod);
   - `devices/ReMixturTrautonium/build_device.py` — definicje parametrów, routing, taby, walidacja;
   - `devices/ReMixturTrautonium/poly_voices.js`, `osmose_mpe.js` — alokacja głosów i parser MPE/CC (od v1.2 ekspresja per głos);
   - `devices/ReMixturTrautonium/analysis/stageA_report.md` — analiza grafu Neumixturtrautonium VST i tabela „wzorzec VST vs device v0.9”;
   - `devices/ReMixturTrautonium/analysis/stageB_report.md` + `sem_findings.json` — deasemblacja SEM i modułów DLL wzorca VST;
   - `devices/ReMixturTrautonium/docs/reverse_engineering_vst.md` — scalone kluczowe ustalenia reverse engineeringu i mapa różnic wobec v1.2.
8. **trautonium.de (Jürgen Hiller), „Geschichte des Trautoniums: Das Mixturtrautonium”** — datowanie 1948–1952, późniejsze rozszerzenia o Schlagwerk, szum i układy perkusyjne, zasada czterech subharmonicznych, ekspozycja w Deutsches Museum Bonn.  
   <https://trautonium.de/history5.htm>
