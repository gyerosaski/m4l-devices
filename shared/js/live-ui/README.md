# Live UI — współdzielony UI kit repliki urządzenia Live 12

Pakiet dla interaktywnych dokumentacji urządzeń w repo `m4l-devices` (canvas + DOM).
Bez zależności, bez buildera, działa offline (`file://`) i w Node (testy). Kanoniczne źródło:
`shared/js/live-ui/` w hubie. Do device'ów trafia **vendored kopia** w `docs/vendor/live-ui/`
przez `python tools/sync_live_ui.py` (nie edytuj kopii w device — zmieniaj `shared/` i synchronizuj).

## Pliki

| Plik | Rola |
|---|---|
| `live-ui-theme.js` | zmierzona paleta natywnych kontrolek Live 12 (ciemny motyw), paleta LCD, stack fontu, `THEME` |
| `live-ui-draw.js` | prymitywy Canvas 2D + generyczne renderery: `drawDial`, `drawMenu`, `drawTab`, `drawToggle`, `drawComment`, `drawSeparator`, `drawVoiceBar`, formaty `formatInt`/`formatPercent` |
| `live-ui-display.js` | LCD: `lcdPalette`, `drawWell`, `drawTabFrame`, `drawPitchGrid`, `drawBeatGrid`, `collectEvents`, `drawNoteBlocks`, `drawPlayhead`, `drawLcdFooter`, `drawEmptyMessage`, `cycleBarLabel` |
| `live-ui-device.js` | shell repliki: `LiveUI.Device` (kanwy, skalowanie do szerokości wzorca, zoom, przezroczyste kontrolki DOM, menu popover, ARIA) oraz `LiveUI.Tooltip` |
| `live-ui.css` | style `.live-ui-*` (replika, popover, tooltip); self-contained |
| `fonts.css` + `fonts/Roboto-…` | otwarty Roboto (Apache 2.0) osadzony jako data URI (offline bez CORS) |
| `example.html` | minimalny działający przykład użycia |

## Szybki start w dokumentacji device'a

1. Skopiuj pakiet skryptem z huba:

```powershell
python tools/sync_live_ui.py Metamorphosis   # wpis w CONSUMERS w tools/sync_live_ui.py
python tools/sync_live_ui.py --check         # wykrywa rozjazd vendored kopii
```

2. W `docs/index.html` dołącz (kolejność ma znaczenie):

```html
<link rel="stylesheet" href="vendor/live-ui/fonts.css">
<link rel="stylesheet" href="vendor/live-ui/live-ui.css">
...
<script src="vendor/live-ui/live-ui-theme.js"></script>
<script src="vendor/live-ui/live-ui-draw.js"></script>
<script src="vendor/live-ui/live-ui-display.js"></script>
<script src="vendor/live-ui/live-ui-device.js"></script>
```

3. Renderuj panel i LCD własnymi funkcjami (logiczne współrzędne), korzystając z `LiveUI`:

```js
var UI = window.LiveUI;
var DIAL = { rect: [10, 10, 48, 47], label: 'Cutoff', accent: 'A', min: 0, max: 100 };

function renderPanel(ctx, params) {
  UI.fillRectColor(ctx, 0, 0, 400, 120, UI.rgb(UI.COLORS.bg));
  UI.drawDial(ctx, DIAL, params.cutoff);
  UI.drawComment(ctx, [70, 10, 80, 14], 'Mode', { size: 9.5, weight: 400, pad: 4.5, baseline: 11 });
  UI.drawMenu(ctx, [70, 26, 80, 20], { text: 'Lowpass', accent: 'A' });
}

function renderLcd(ctx, state) {
  UI.drawWell(ctx, 160, 80, UI.lcdPalette());
  // ... własna treść LCD (siatka, nuty: UI.drawBeatGrid / UI.drawNoteBlocks / UI.drawLcdFooter)
}

var device = new UI.Device({
  el: document.getElementById('device'),
  viewport: document.getElementById('deviceViewport'),
  arena: document.getElementById('arena'),
  width: 400, height: 120,
  lcd: [216, 8, 160, 80], lcdZoneId: 'lcd',
  params: { cutoff: 50 },
  controls: {
    dials: [{ key: 'cutoff', rect: DIAL.rect, label: DIAL.label, accent: 'A', min: 0, max: 100, def: 50, ariaLabel: 'Cutoff' }],
    menus: [{ key: 'mode', rect: [70, 26, 80, 20], options: ['Lowpass', 'Highpass'], accent: 'A' }],
    tabs: [], toggles: []
  },
  zones: [{ id: 'lcd', region: [216, 8, 160, 80] }],
  lcdViews: [{ id: 'main', label: 'Main', rect: [8, 6, 48, 18] }],
  initialLcdView: 'main',
  fitTo: '#my-rolls',          // element/selector/funkcja — szerokość wzorcowa (np. piano rolli)
  renderPanel: renderPanel, renderLcd: renderLcd,
  formatValue: function (key, val) { return key === 'cutoff' ? String(val) + ' %' : val; },
  infoForControl: function (key) { return { kicker: 'Info View', title: 'Cutoff', body: 'Opis…' }; },
  infoForView: function (id) { return { kicker: 'Widok', title: 'LCD', body: 'Opis…' }; },
  fonts: ['400 10px "Roboto"', '600 10px "Roboto"', '700 10px "Roboto"'],
  onParamChange: function (key, value) { /* synchronizacja modelu */ },
  onZoomRequest: function (viewId) { device.setFocus(viewId); }
});
```

`LiveUI.Device` automatycznie: skaluje kanwy do szerokości `fitTo` (z `ResizeObserver`),
rasteryzuje panel/LCD w skali `s × devicePixelRatio`, obsługuje przeciąganie/kółko/klawiaturę
dial, menu popover, segmenty, toggle, zakładki LCD, strefy zoomu, tooltipy, coach highlight
(`highlightParams(keys)`), `setFocus(id)` / powrót do szerokości wzorca.

## Zasady

- `live-ui-draw.js` i `live-ui-display.js` nie znają konkretnego urządzenia — dostają specyfikacje
  (`rect`, `label`, `accent`, `min/max`, `options`, `format`) i rysują w logicznych pikselach.
- Kolory i geometria pochodzą z pomiarów Live 12.4.17; można nadpisać `opts.colors`,
  `opts.dialMetrics`, `opts.tabTints`, `opts.fontStack`.
- Formatowanie wartości jest per urządzenie (`formatValue` / `spec.format`).
- W vendored kopii nie poprawiaj plików ręcznie — synchronizuj z huba.
