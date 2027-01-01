/*
 * Live UI — prymitywy Canvas 2D i generyczne renderery natywnych kontrolek Live 12
 * (dial, menu, tab, toggle, comment, separator, pasek głosu).
 * Moduł UMD; w przeglądarce wymaga wcześniej wczytanego live-ui-theme.js.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory(require('./live-ui-theme.js'));
  } else {
    var api = factory(root.LiveUI || {});
    root.LiveUI = root.LiveUI || {};
    for (var k in api) if (Object.prototype.hasOwnProperty.call(api, k)) root.LiveUI[k] = api[k];
  }
}(typeof globalThis !== 'undefined' ? globalThis : this, function (theme) {
  'use strict';

  var DEFAULT_COLORS = theme.COLORS;
  var DEFAULT_STACK = theme.FONT_STACK;

  function clampInt(v, lo, hi) {
    v = Math.round(Number(v));
    if (!isFinite(v)) v = lo;
    return v < lo ? lo : (v > hi ? hi : v);
  }
  function rgb(c) { return 'rgb(' + c[0] + ',' + c[1] + ',' + c[2] + ')'; }
  function rgba(c, a) { return 'rgba(' + c[0] + ',' + c[1] + ',' + c[2] + ',' + a + ')'; }
  function accentColor(name, colors) {
    var c = colors || DEFAULT_COLORS;
    if (name && typeof name === 'object') return name;
    return name === 'A' ? c.accentA : (name === 'B' ? c.accentB : c.accentN);
  }
  function colorsOf(opts) { return (opts && opts.colors) || DEFAULT_COLORS; }
  function stackOf(opts) { return (opts && opts.fontStack) || DEFAULT_STACK; }

  function setFont(ctx, weight, size, stack) {
    ctx.font = weight + ' ' + size + 'px ' + (stack || DEFAULT_STACK);
  }
  function fillRectColor(ctx, x, y, w, h, color) {
    ctx.fillStyle = color; ctx.fillRect(x, y, w, h);
  }
  function roundPath(ctx, x, y, w, h, r) {
    r = Math.min(r, w / 2, h / 2);
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.arcTo(x + w, y, x + w, y + r, r);
    ctx.lineTo(x + w, y + h - r);
    ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
    ctx.lineTo(x + r, y + h);
    ctx.arcTo(x, y + h, x, y + h - r, r);
    ctx.lineTo(x, y + r);
    ctx.arcTo(x, y, x + r, y, r);
    ctx.closePath();
  }
  function fillRound(ctx, x, y, w, h, r, color) {
    roundPath(ctx, x, y, w, h, r);
    ctx.fillStyle = color; ctx.fill();
  }
  function strokeRound(ctx, x, y, w, h, r, color, lw) {
    roundPath(ctx, x, y, w, h, r);
    ctx.strokeStyle = color; ctx.lineWidth = lw || 1; ctx.stroke();
  }
  function line(ctx, x1, y1, x2, y2, color, lw) {
    ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2);
    ctx.strokeStyle = color; ctx.lineWidth = lw || 1; ctx.lineCap = 'butt'; ctx.stroke();
  }
  function circle(ctx, x, y, r, color) {
    ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = color; ctx.fill();
  }
  function strokeRect(ctx, x, y, w, h, color, lw) {
    ctx.strokeStyle = color;
    ctx.lineWidth = lw || 1;
    ctx.strokeRect(x, y, w, h);
  }
  function text(ctx, str, x, y, color, size, weight, align, stack) {
    setFont(ctx, weight || 400, size, stack);
    ctx.textAlign = align || 'left';
    ctx.textBaseline = 'alphabetic';
    ctx.fillStyle = color;
    ctx.fillText(str, x, y);
  }
  function textWidth(ctx, str, size, weight, stack) {
    setFont(ctx, weight || 400, size, stack);
    return ctx.measureText(str).width;
  }

  // ------------------------------------------------------------------ formatowanie wartości
  function formatInt(value) {
    var v = Number(value);
    return String(Math.round(isFinite(v) ? v : 0));
  }
  function formatPercent(value) {
    return formatInt(value) + ' %';
  }

  // ------------------------------------------------------------------ natywne kontrolki Live 12
  var DIAL_METRICS = {
    radius: 11.95,
    trackStroke: 2.0,
    fillStroke: 2.5,
    cy: 25.5,
    labelBaseline: 9,
    valueBaseline: 46,
    labelSize: 9.4,
    valueSize: 9.4,
    startAngle: 121,
    sweepAngle: 296
  };

  // spec: {rect:[x,y,w,h], label, accent:'A'|'B'|'N'|[r,g,b], min, max, bipolar?, format?}
  function drawDial(ctx, spec, value, opts) {
    var r = spec.rect;
    var x = r[0], y = r[1], w = r[2];
    var colors = colorsOf(opts);
    var stack = stackOf(opts);
    var m = DIAL_METRICS;
    if (opts && opts.dialMetrics) {
      m = {};
      for (var mk in DIAL_METRICS) if (Object.prototype.hasOwnProperty.call(DIAL_METRICS, mk)) m[mk] = DIAL_METRICS[mk];
      for (var ok in opts.dialMetrics) if (Object.prototype.hasOwnProperty.call(opts.dialMetrics, ok)) m[ok] = opts.dialMetrics[ok];
    }
    var cx = x + w / 2, cy = y + m.cy;
    var v = Math.round(Number(value));
    if (!isFinite(v)) v = spec.min;
    v = Math.min(spec.max, Math.max(spec.min, v));
    var f = (v - spec.min) / (spec.max - spec.min);
    var col = accentColor(spec.accent, colors);
    var bipolar = spec.bipolar !== undefined ? !!spec.bipolar : (spec.min < 0 && spec.max > 0);
    var label = spec.label || '';
    var disp = spec.format ? spec.format(v) : formatInt(v);

    text(ctx, label, x + w / 2, y + m.labelBaseline, rgb(colors.text), m.labelSize, 400, 'center', stack);
    text(ctx, disp, x + w / 2, y + m.valueBaseline, rgb(colors.text), m.valueSize, 400, 'center', stack);

    var a0base = m.startAngle * Math.PI / 180;
    var sweep = m.sweepAngle * Math.PI / 180;
    ctx.lineCap = 'round';
    ctx.beginPath(); ctx.arc(cx, cy, m.radius, a0base, a0base + sweep, false);
    ctx.strokeStyle = rgb(colors.dialTrack); ctx.lineWidth = m.trackStroke; ctx.stroke();

    var f0 = bipolar ? 0.5 : 0;
    if (Math.abs(f - f0) > 1e-4) {
      var a0 = a0base + sweep * Math.min(f, f0);
      var a1 = a0base + sweep * Math.max(f, f0);
      ctx.beginPath(); ctx.arc(cx, cy, m.radius, a0, a1, false);
      ctx.strokeStyle = rgb(col); ctx.lineWidth = m.fillStroke; ctx.stroke();
    }

    var ang = a0base + sweep * f;
    ctx.beginPath();
    ctx.moveTo(cx, cy);
    ctx.lineTo(cx + m.radius * Math.cos(ang), cy + m.radius * Math.sin(ang));
    ctx.strokeStyle = rgb(colors.needle);
    ctx.lineWidth = m.fillStroke; ctx.lineCap = 'round'; ctx.stroke();
    ctx.lineCap = 'butt';
    return v;
  }

  // spec: {text, accent}
  function drawMenu(ctx, rect, spec, opts) {
    var x = rect[0], y = rect[1], w = rect[2];
    var colors = colorsOf(opts);
    var stack = stackOf(opts);
    var col = accentColor(spec.accent, colors);
    var bx = x + 1, by = y + 1, bw = w - 2, bh = 13;
    fillRectColor(ctx, bx, by, bw, bh, rgb(colors.ctrlBorder));
    fillRectColor(ctx, bx + 1, by + 1, bw - 2, bh - 2, rgb(colors.menuBg));
    ctx.save();
    ctx.beginPath(); ctx.rect(bx + 2, by + 1, bw - 14, bh - 2); ctx.clip();
    text(ctx, spec.text == null ? '' : String(spec.text), bx + 2.3, by + 10, rgb(colors.text), 10.4, 400, 'left', stack);
    ctx.restore();
    var ax = x + w - 10.5, ay = y + 5.0;
    ctx.beginPath();
    ctx.moveTo(ax, ay);
    ctx.lineTo(ax + 7, ay);
    ctx.lineTo(ax + 3.5, ay + 5);
    ctx.closePath();
    ctx.fillStyle = rgb(col); ctx.fill();
  }

  var TAB_ACTIVE_TINTS = {
    A: { cornerRow: [20, 17, 14], topEdge: [56, 41, 25], top: [57, 41, 25], side: [56, 41, 24] },
    B: { cornerRow: [11, 18, 18], topEdge: [9, 45, 48], top: [9, 45, 49], side: [9, 45, 49] }
  };
  function mixColor(a, b, t) {
    return [Math.round(a[0] + (b[0] - a[0]) * t), Math.round(a[1] + (b[1] - a[1]) * t), Math.round(a[2] + (b[2] - a[2]) * t)];
  }
  function tabTints(accentName, accentRgb, opts) {
    if (opts && opts.tabTints) return opts.tabTints;
    if (accentName === 'A' || accentName === 'B') return TAB_ACTIVE_TINTS[accentName];
    var base = [13, 13, 13], edge = [41, 41, 41];
    return {
      cornerRow: mixColor(base, accentRgb, 0.03),
      topEdge: mixColor(edge, accentRgb, 0.18),
      top: mixColor(edge, accentRgb, 0.2),
      side: mixColor(edge, accentRgb, 0.18)
    };
  }
  function drawTabSegment(ctx, sx, sy, w, h, on, accentName, accentRgb, opts) {
    var colors = colorsOf(opts);
    var c48 = [48, 48, 48], c41 = [41, 41, 41], c13 = [13, 13, 13], c11 = [11, 11, 11], c22 = [22, 22, 22];
    // Pikselowy wzór natywnego live.tab (zmierzony dla wysokości 20 px).
    fillRectColor(ctx, sx + 1, sy, 1, 1, rgb(c48));
    fillRectColor(ctx, sx + 2, sy, w - 4, 1, rgb(c41));
    fillRectColor(ctx, sx + w - 2, sy, 1, 1, rgb(c48));
    fillRectColor(ctx, sx + 1, sy + h - 1, 1, 1, rgb(c48));
    fillRectColor(ctx, sx + 2, sy + h - 1, w - 4, 1, rgb(c41));
    fillRectColor(ctx, sx + w - 2, sy + h - 1, 1, 1, rgb(c48));
    if (on) {
      var t = tabTints(accentName, accentRgb, opts);
      [1, h - 2].forEach(function (ry) {
        var y = sy + ry;
        fillRectColor(ctx, sx, y, 1, 1, rgb(c48));
        fillRectColor(ctx, sx + w - 1, y, 1, 1, rgb(c48));
        fillRectColor(ctx, sx + 1, y, 1, 1, rgb(t.cornerRow));
        fillRectColor(ctx, sx + w - 2, y, 1, 1, rgb(t.cornerRow));
        fillRectColor(ctx, sx + 2, y, 1, 1, rgb(t.topEdge));
        fillRectColor(ctx, sx + w - 3, y, 1, 1, rgb(t.topEdge));
        fillRectColor(ctx, sx + 3, y, w - 6, 1, rgb(t.top));
      });
    } else {
      [1, h - 2].forEach(function (ry) {
        var y = sy + ry;
        fillRectColor(ctx, sx, y, 1, 1, rgb(c48));
        fillRectColor(ctx, sx + w - 1, y, 1, 1, rgb(c48));
        fillRectColor(ctx, sx + 1, y, 1, 1, rgb(c11));
        fillRectColor(ctx, sx + w - 2, y, 1, 1, rgb(c11));
        fillRectColor(ctx, sx + 2, y, w - 4, 1, rgb(c13));
      });
    }
    if (on) {
      var t2 = tabTints(accentName, accentRgb, opts);
      fillRectColor(ctx, sx, sy + 2, 1, h - 4, rgb(c41));
      fillRectColor(ctx, sx + w - 1, sy + 2, 1, h - 4, rgb(c41));
      fillRectColor(ctx, sx + 1, sy + 2, 1, h - 4, rgb(t2.side));
      fillRectColor(ctx, sx + w - 2, sy + 2, 1, h - 4, rgb(t2.side));
      fillRectColor(ctx, sx + 2, sy + 2, w - 4, h - 4, rgb(accentRgb));
    } else {
      fillRectColor(ctx, sx, sy + 2, 1, h - 4, rgb(c41));
      fillRectColor(ctx, sx + w - 1, sy + 2, 1, h - 4, rgb(c41));
      fillRectColor(ctx, sx + 1, sy + 2, 1, h - 4, rgb(c13));
      fillRectColor(ctx, sx + w - 2, sy + 2, 1, h - 4, rgb(c13));
      fillRectColor(ctx, sx + 2, sy + 2, w - 4, h - 4, rgb(c22));
    }
  }
  // spec: {options:[...], index, accent}
  function drawTab(ctx, rect, spec, opts) {
    var x = rect[0], y = rect[1], w = rect[2], h = rect[3];
    var options = spec.options || [];
    var n = options.length || 1;
    var cur = clampInt(spec.index, 0, n - 1);
    var colors = colorsOf(opts);
    var stack = stackOf(opts);
    var segW = w / n;
    var accentName = spec.accent;
    var accentRgb = accentColor(accentName, colors);
    for (var i = 0; i < n; i++) {
      var sx = x + i * segW;
      var on = i === cur;
      drawTabSegment(ctx, sx, y, segW, h, on, typeof accentName === 'string' ? accentName : null, accentRgb, opts);
      ctx.letterSpacing = '0.32px';
      text(ctx, options[i], sx + segW / 2, y + 13.2, on ? '#0f0f0f' : rgb(colors.text), 8.5, 400, 'center', stack);
      ctx.letterSpacing = '0px';
    }
  }

  function drawToggle(ctx, rect, on, accentName, opts) {
    var colors = colorsOf(opts);
    var col = accentColor(accentName, colors);
    fillRectColor(ctx, rect[0] + 1, rect[1] + 1, 20, 20, rgb(colors.ctrlBorder));
    fillRectColor(ctx, rect[0] + 2, rect[1] + 2, 18, 18, on ? rgb(col) : rgb(colors.toggleOff));
  }

  // live.comment / podpis nad kontrolką.
  // spec: {size, weight, pad, baseline}
  function drawComment(ctx, rect, str, spec, opts) {
    var colors = colorsOf(opts);
    var stack = stackOf(opts);
    var s = spec || {};
    text(ctx, str, rect[0] + (s.pad || 0), rect[1] + (s.baseline || 0),
      s.color ? rgb(s.color) : rgb(colors.text), s.size || 9.5, s.weight || 400, 'left', stack);
  }

  function drawSeparator(ctx, rect, opts) {
    var colors = colorsOf(opts);
    fillRectColor(ctx, rect[0], rect[1], rect[2], rect[3], rgb(colors.sep));
  }

  // Pasek głosu: pełna kolumna + dwie półprzezroczyste kolumny (zmierzone w Live).
  function drawVoiceBar(ctx, bar, opts) {
    var colors = colorsOf(opts);
    var color = bar.color ? rgb(bar.color) : rgb(accentColor(bar.accent, colors));
    var halfColor = bar.halfColor ? rgb(bar.halfColor) : rgb(accentColor(bar.accent, colors));
    var half = bar.half || [];
    for (var i = 0; i < half.length; i++) {
      var q = half[i];
      fillRectColor(ctx, q[0], q[1], q[2], q[3], halfColor);
    }
    var full = bar.full;
    if (full) fillRectColor(ctx, full[0], full[1], full[2], full[3], color);
  }

  return {
    clampInt: clampInt,
    rgb: rgb, rgba: rgba, accentColor: accentColor,
    setFont: setFont, fillRectColor: fillRectColor,
    roundPath: roundPath, fillRound: fillRound, strokeRound: strokeRound,
    strokeRect: strokeRect, line: line, circle: circle, text: text, textWidth: textWidth,
    formatInt: formatInt, formatPercent: formatPercent,
    DIAL_METRICS: DIAL_METRICS,
    drawDial: drawDial, drawMenu: drawMenu, drawTab: drawTab, drawToggle: drawToggle,
    drawComment: drawComment, drawSeparator: drawSeparator, drawVoiceBar: drawVoiceBar,
    tabTints: tabTints
  };
}));
