/*
 * Live UI — współdzielone elementy LCD/display na Canvas 2D: paleta LCD,
 * well, siatka, bloki nut, playhead, stopka, puste komunikaty.
 * Moduł UMD; w przeglądarce wymaga live-ui-theme.js i live-ui-draw.js.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory(require('./live-ui-theme.js'), require('./live-ui-draw.js'));
  } else {
    var api = factory(root.LiveUI || {}, root.LiveUI || {});
    root.LiveUI = root.LiveUI || {};
    for (var k in api) if (Object.prototype.hasOwnProperty.call(api, k)) root.LiveUI[k] = api[k];
  }
}(typeof globalThis !== 'undefined' ? globalThis : this, function (theme, D) {
  'use strict';

  function lcdPalette(lcdColors) {
    var L = lcdColors || theme.LCD_COLORS;
    return {
      bg: L.bg,
      frame: L.frame,
      fg: L.fg,
      alt: L.alt,
      title: L.title,
      scale: L.scale,
      zombie: L.zombie,
      grid: L.grid,
      edge: L.edge,
      active: L.title,
      block: D.rgba(L.frame, 0.55),
      blockEdge: D.rgb(L.frame),
      gridBar: D.rgba(L.grid, 0.95),
      gridBeat: D.rgba(L.grid, 0.42),
      muted: D.rgba(L.scale, 0.72),
      dim: D.rgba(L.scale, 0.48)
    };
  }

  function fmtCycleNum(n) {
    n = Math.max(0, Math.round(Number(n) || 0));
    if (n >= 1000000) return (Math.round(n / 100000) / 10) + 'M';
    if (n >= 10000) return (Math.round(n / 100) / 10) + 'k';
    return String(n);
  }
  function cycleBarLabel(cyc, absBar) {
    var b = Math.round(Number(absBar) || 0);
    if (!cyc || typeof cyc !== 'object') return 'bar ' + b;
    var pre = Math.max(0, Math.round(Number(cyc.pre) || 0));
    var len = Math.round(Number(cyc.len) || 0);
    if (!(len > 0)) return 'bar ' + b;
    if (b < pre) return 'intro ' + fmtCycleNum(b + 1) + '/' + fmtCycleNum(pre);
    var c = (((b - pre) % len) + len) % len + 1;
    return 'bar ' + fmtCycleNum(c) + '/' + fmtCycleNum(len);
  }

  function drawWell(ctx, w, h, C, radius, lw) {
    radius = radius === undefined ? 4 : radius;
    D.fillRound(ctx, 0, 0, w, h, radius, D.rgb(C.bg));
    D.strokeRound(ctx, 0.5, 0.5, w - 1, h - 1, radius, D.rgb(C.frame), lw || 1.0);
  }

  function drawTabFrame(ctx, tab, C, lw) {
    D.strokeRect(ctx, tab.x + 0.25, tab.y + 0.25, tab.w - 0.5, tab.h - 0.5, D.rgb(C.frame), lw || 1.5);
  }

  function drawEmptyMessage(ctx, width, baseline, msg, color, size, weight, stack) {
    D.text(ctx, msg, width / 2, baseline, color, size || 9.2, weight || 400, 'center', stack);
  }

  function collectEvents(list, xStart, xEnd) {
    var out = [];
    if (!list || !list.length) return out;
    for (var i = 0; i < list.length; i++) {
      var e = list[i];
      if (!e || e.length < 8) continue;
      var b = Number(e[1]), d = Number(e[3]);
      if (!isFinite(b) || !isFinite(d)) continue;
      if (b >= xEnd - 1e-6) continue;
      if (b + d < xStart - 1e-6) continue;
      out.push(e);
    }
    out.sort(function (p, q) { return Number(p[1]) - Number(q[1]); });
    return out;
  }

  function drawPitchGrid(ctx, x0, x1, yOf, minP, maxP, color, stepPitch) {
    var step = stepPitch || 12;
    var pc0 = Math.ceil(minP / step) * step;
    for (var pc = pc0; pc <= maxP; pc += step) {
      D.line(ctx, x0, yOf(pc), x1, yOf(pc), color, 1.0);
    }
  }

  function drawBeatGrid(ctx, x0, x1, top, bottom, xOf, xStart, xEnd, bpb, barColor, beatColor) {
    var firstBeat = Math.max(0, Math.ceil(xStart - 1e-9));
    var lastBeat = Math.floor(xEnd + 1e-9);
    for (var eb = firstBeat; eb <= lastBeat; eb++) {
      var gx = xOf(eb);
      if (gx < x0 - 0.5 || gx > x1 + 0.5) continue;
      var barF = eb / bpb;
      var isBar = Math.abs(barF - Math.round(barF)) < 1e-6;
      D.line(ctx, gx, top, gx, bottom, isBar ? barColor : beatColor, 1.0);
    }
  }

  // events: [[k, beat, pitch, durBeats, velocity, accentFlag, effA, ladderLen], ...]
  function drawNoteBlocks(ctx, events, color, ghost, xStart, xEnd, xOf, yOf, nh, cx0, cx1) {
    for (var i = 0; i < events.length; i++) {
      var e = events[i];
      var beat = Number(e[1]), pitch = Number(e[2]);
      var dur = Number(e[3]); if (!isFinite(dur)) dur = 0;
      var vel = Number(e[4]) || 0;
      var accent = Number(e[5]) ? 1 : 0;
      var xa = xOf(Math.max(beat, xStart));
      var xb = xOf(Math.min(beat + dur, xEnd));
      if (xa < cx0) xa = cx0;
      if (xb > cx1) xb = cx1;
      if (xb < xa + 1.4) xb = Math.min(cx1, xa + 1.4);
      var nw = Math.max(1.5, xb - xa);
      var ny = yOf(pitch) - nh / 2.0;
      var a = ghost ? (0.20 + 0.22 * (vel / 127.0)) : (0.55 + 0.42 * (vel / 127.0));
      if (a > 0.97) a = 0.97;
      D.fillRound(ctx, xa, ny, nw, nh, Math.min(2.0, nh / 2.0), D.rgba(color, a));
      if (accent) {
        var aw = Math.min(2.4, nw);
        D.fillRound(ctx, xa, ny, aw, nh, Math.min(1.4, Math.min(aw, nh) / 2.0), D.rgba(color, ghost ? 0.62 : 1.0));
      }
    }
  }

  function drawPlayhead(ctx, beatNow, xStart, xEnd, xOf, top, bottom, titleColor) {
    if (beatNow < xStart - 1e-6 || beatNow > xEnd + 1e-6) return;
    var px = xOf(beatNow);
    D.line(ctx, px, top - 1.5, px, bottom + 1.5, D.rgba(titleColor, 0.88), 1.4);
    ctx.beginPath();
    ctx.moveTo(px - 3.4, top - 2.8);
    ctx.lineTo(px + 3.4, top - 2.8);
    ctx.lineTo(px, top + 1.4);
    ctx.closePath();
    ctx.fillStyle = D.rgb(titleColor); ctx.fill();
  }

  // spec: {width, ruleY, dot:{x,y,r,color}?, items:[{text,x,y,color,size,weight,align,letterSpacing?}],
  //        right:{text,x,y,color,size,weight,align,letterSpacing?,maxWidth?,shrinkSize?}?}
  function drawLcdFooter(ctx, spec, C) {
    D.line(ctx, 10.0, spec.ruleY, spec.width - 10.0, spec.ruleY, D.rgb(C.edge), 1.0);
    if (spec.dot) D.circle(ctx, spec.dot.x, spec.dot.y, spec.dot.r, spec.dot.color);
    var items = spec.items || [];
    for (var i = 0; i < items.length; i++) {
      var it = items[i];
      if (it.letterSpacing) ctx.letterSpacing = it.letterSpacing;
      D.text(ctx, it.text, it.x, it.y, it.color, it.size, it.weight, it.align || 'left', it.stack);
      if (it.letterSpacing) ctx.letterSpacing = '0px';
    }
    if (spec.right) {
      var r = spec.right;
      if (r.letterSpacing) ctx.letterSpacing = r.letterSpacing;
      var fs = r.size;
      if (r.maxWidth && D.textWidth(ctx, r.text, fs, r.weight, r.stack) > r.maxWidth) fs = r.shrinkSize || fs;
      D.text(ctx, r.text, r.x, r.y, r.color, fs, r.weight, r.align || 'right', r.stack);
      if (r.letterSpacing) ctx.letterSpacing = '0px';
    }
  }

  return {
    lcdPalette: lcdPalette,
    fmtCycleNum: fmtCycleNum,
    cycleBarLabel: cycleBarLabel,
    drawWell: drawWell,
    drawTabFrame: drawTabFrame,
    drawEmptyMessage: drawEmptyMessage,
    collectEvents: collectEvents,
    drawPitchGrid: drawPitchGrid,
    drawBeatGrid: drawBeatGrid,
    drawNoteBlocks: drawNoteBlocks,
    drawPlayhead: drawPlayhead,
    drawLcdFooter: drawLcdFooter
  };
}));
