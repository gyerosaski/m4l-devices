/*
 * Live UI — paleta i motyw repliki natywnych kontrolek Live 12 (domyślny ciemny motyw).
 * Wartości zmierzone w Live 12.4.17; moduł UMD, bez zależności.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else {
    var api = factory();
    root.LiveUI = root.LiveUI || {};
    for (var k in api) if (Object.prototype.hasOwnProperty.call(api, k)) root.LiveUI[k] = api[k];
  }
}(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var COLORS = {
    bg: [52, 52, 52],
    text: [216, 216, 216],
    accentA: [255, 173, 86],
    accentB: [3, 195, 213],
    accentN: [131, 131, 131],
    dialTrack: [9, 9, 9],
    needle: [15, 15, 15],
    ctrlBorder: [9, 9, 9],
    menuBg: [29, 29, 29],
    tabBorder: [13, 13, 13],
    tabBg: [22, 22, 22],
    toggleOff: [22, 22, 22],
    sep: [40, 40, 40],
    barHalfA: [152, 111, 68],
    barHalfB: [27, 122, 131]
  };

  var LCD_COLORS = {
    bg: [15, 15, 15],
    frame: [64, 64, 64],
    edge: [58, 58, 58],
    fg: [255, 173, 86],
    alt: [3, 195, 213],
    title: [216, 216, 216],
    scale: [170, 170, 170],
    zombie: [170, 170, 170],
    grid: [210, 210, 210]
  };

  var FONT_STACK = '"Roboto", "Segoe UI", Arial, sans-serif';
  var MONO_STACK = '"Space Mono", "JetBrains Mono", "Cascadia Mono", Consolas, ui-monospace, monospace';

  var THEME = {
    controls: COLORS,
    lcd: LCD_COLORS,
    fontStack: FONT_STACK,
    monoStack: MONO_STACK
  };

  function accentColor(name, colors) {
    var c = colors || COLORS;
    if (name && typeof name === 'object') return name;
    return name === 'A' ? c.accentA : (name === 'B' ? c.accentB : c.accentN);
  }

  return {
    COLORS: COLORS,
    LCD_COLORS: LCD_COLORS,
    FONT_STACK: FONT_STACK,
    MONO_STACK: MONO_STACK,
    THEME: THEME,
    accentColor: accentColor
  };
}));
