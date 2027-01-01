/*
 * Live UI — generyczny shell interaktywnej repliki urządzenia:
 * kanwy panelu i LCD w skali dopasowanej do wzorcowego elementu (np. piano rolli),
 * przezroczyste kontrolki DOM, menu popover, tooltipy, zoom widoków, coach highlight.
 *
 * Moduł UMD, bez zależności od DOM przy ładowaniu (DOM tworzony dopiero w konstruktorze).
 * Wymaga wcześniej wczytanych live-ui-theme.js (w przeglądarce) lub require w Node.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory();
  } else {
    var api = factory();
    root.LiveUI = root.LiveUI || {};
    for (var k in api) if (Object.prototype.hasOwnProperty.call(api, k)) root.LiveUI[k] = api[k];
  }
}(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var ESC_MAP = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' };
  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return ESC_MAP[c]; }); }
  function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }

  // ------------------------------------------------------------------ tooltip
  function Tooltip(opts) {
    opts = opts || {};
    this.el = document.createElement('div');
    this.el.className = 'live-ui-tooltip' + (opts.className ? ' ' + opts.className : '');
    this.el.setAttribute('role', 'tooltip');
    (opts.container || document.body).appendChild(this.el);
    this.anchor = null;
    this.visible = false;
  }
  Tooltip.prototype.show = function (info, anchor) {
    if (!info || !anchor) return;
    this.anchor = anchor;
    this.el.innerHTML =
      '<div class="tip-kicker">' + esc(info.kicker || '') + '</div>' +
      '<h3>' + esc(info.title || '') + '</h3>' +
      '<p>' + esc(info.body || '') + '</p>' +
      (info.meta ? '<div class="tip-meta">' + esc(info.meta) + '</div>' : '') +
      (info.hint ? '<div class="tip-hint">' + esc(info.hint) + '</div>' : '');
    this.el.classList.add('is-on');
    this.visible = true;
    this.place();
  };
  Tooltip.prototype.place = function () {
    if (!this.visible || !this.anchor) return;
    var a = this.anchor.getBoundingClientRect();
    var vw = window.innerWidth, vh = window.innerHeight;
    var tw = this.el.offsetWidth, th = this.el.offsetHeight;
    var gap = 12, x, y, side;
    if (a.bottom + gap + th <= vh - 8 && a.width > 40) {
      side = 'top'; y = a.bottom + gap; x = a.left + a.width / 2 - tw / 2;
    } else if (a.top - gap - th >= 8) {
      side = 'bottom'; y = a.top - gap - th; x = a.left + a.width / 2 - tw / 2;
    } else if (a.right + gap + tw <= vw - 8) {
      side = 'left'; x = a.right + gap; y = a.top + a.height / 2 - th / 2;
    } else if (a.left - gap - tw >= 8) {
      side = 'right'; x = a.left - gap - tw; y = a.top + a.height / 2 - th / 2;
    } else {
      side = 'top'; x = a.left; y = a.bottom + gap;
    }
    x = clamp(x, 8, Math.max(8, vw - tw - 8));
    y = clamp(y, 8, Math.max(8, vh - th - 8));
    this.el.style.left = Math.round(x) + 'px';
    this.el.style.top = Math.round(y) + 'px';
    this.el.dataset.side = side;
    var caretX = clamp(a.left + a.width / 2 - x, 18, tw - 18);
    var caretY = clamp(a.top + a.height / 2 - y, 18, th - 18);
    if (side === 'top' || side === 'bottom') this.el.style.setProperty('--caret', caretX + 'px');
    else this.el.style.setProperty('--caret', caretY + 'px');
  };
  Tooltip.prototype.hide = function (force) {
    if (!force && this.pinned) return;
    this.visible = false;
    this.anchor = null;
    this.el.classList.remove('is-on');
  };

  function rectStyle(node, rect) {
    node.style.left = rect[0] + 'px';
    node.style.top = rect[1] + 'px';
    node.style.width = rect[2] + 'px';
    node.style.height = rect[3] + 'px';
  }
  function accentClass(accent) {
    return (accent === 'A' || accent === 'B' || accent === 'N') ? ' live-ui-accent-' + accent : '';
  }

  // ------------------------------------------------------------------ Device
  // options:
  //   el, viewport?, arena?              — elementy strony
  //   width, height                      — logiczny rozmiar panelu (np. 761×168)
  //   lcd                                — [x,y,w,h] obszar LCD w panelu (opcjonalny)
  //   lcdViews                           — [{id,label,rect:[localX,localY,w,h],ariaLabel?}]
  //   lcdZoneId                          — id widoku/regionu LCD (zoom + tooltip)
  //   params                             — wspólny obiekt wartości parametrów
  //   controls: {dials, menus, tabs, toggles} — tablice specyfikacji kontrolek
  //   zones: [{id, region:[x,y,w,h]}]    — strefy zoomu/tooltipu
  //   captions: [{rect, zoom?}]          — przezroczyste obszary podpisów (zoom)
  //   renderPanel(ctx, params)           — rysowanie panelu (logiczne współrzędne)
  //   renderLcd(ctx, state)              — rysowanie LCD (współrzędne lokalne LCD)
  //   viewKey                            — nazwa pola widoku w state (domyślnie 'view')
  //   infoForControl(key), infoForView(id) — treści tooltipów
  //   formatValue(key, value)            — tekst do aria-valuetext / aria-label menu
  //   onParamChange(key, value), onZoomRequest(viewId), onLcdView(viewId)
  //   fitTo                              — element/selector/funkcja zwracająca szerokość wzorca
  //   zoom: {maxHeight, maxScale, minScale}
  //   fonts: ['400 10px "Roboto"', ...]  — fonty do wczytania przed repaintem
  function Device(opts) {
    this.opts = opts || {};
    this.el = this.opts.el;
    if (!this.el) throw new Error('LiveUI.Device: missing options.el');
    this.viewport = this.opts.viewport || null;
    this.arena = this.opts.arena || null;
    this.params = this.opts.params || {};
    this.W = Number(this.opts.width) || 0;
    this.H = Number(this.opts.height) || 0;
    var lcd = this.opts.lcd;
    if (Array.isArray(lcd)) this.lcd = { x: lcd[0], y: lcd[1], w: lcd[2], h: lcd[3] };
    else this.lcd = lcd ? { x: lcd.x, y: lcd.y, w: lcd.w, h: lcd.h } : { x: 0, y: 0, w: 0, h: 0 };
    this.controls = this.opts.controls || {};
    this.dials = this.controls.dials || [];
    this.menus = this.controls.menus || [];
    this.tabs = this.controls.tabs || [];
    this.toggles = this.controls.toggles || [];
    this.lcdViews = this.opts.lcdViews || [];
    this.lcdView = this.opts.initialLcdView || (this.lcdViews[0] && this.lcdViews[0].id) || null;
    this.lcdZoneId = this.opts.lcdZoneId || null;
    this.focusViews = (this.opts.views || this.opts.zones || []).slice();
    this.zones = (this.opts.views || this.opts.zones || []).filter(function (z) { return z.region && z.id !== this.lcdZoneId; }, this);
    this.captions = this.opts.captions || [];
    this.lcdState = null;
    this.focusId = null;
    this.cssScale = 1;
    this.zoomOpts = this.opts.zoom || {};
    this.tooltip = this.opts.tooltip || new Tooltip();
    this.popover = null;
    this.activePopoverKey = null;
    this.dialNodes = {};
    this.menuNodes = {};
    this.tabNodes = {};
    this.toggleNodes = {};
    this.zoneNodes = {};
    this.captionNodes = [];
    this.paramSpecs = {};
    this._lastAvail = null;
    this.build();
    this.bind();
    this.update();
    this.layout();
    var self = this;
    if (typeof document !== 'undefined' && document.fonts && document.fonts.load && this.opts.fonts) {
      Promise.all(this.opts.fonts.map(function (f) { return document.fonts.load(f); }))
        .then(function () { self.repaint(); }).catch(function () {});
      if (document.fonts.ready && document.fonts.ready.then) {
        document.fonts.ready.then(function () { self.repaint(); });
      }
    }
    if (typeof ResizeObserver !== 'undefined' && this.arena) {
      this._ro = new ResizeObserver(function () {
        var w = Math.round(self._measureWidth() * 100) / 100;
        if (w !== self._lastAvail) self.layout();
      });
      this._ro.observe(this.arena);
      var fitEl = this._fitElement();
      if (fitEl) this._ro.observe(fitEl);
    }
  }

  Device.prototype._fitElement = function () {
    var fit = this.opts.fitTo;
    if (!fit || typeof fit === 'function') return null;
    if (typeof fit === 'string') return (typeof document !== 'undefined') ? document.querySelector(fit) : null;
    return fit;
  };

  Device.prototype._ctrlLabel = function (spec) {
    if (spec.ariaLabel) return spec.ariaLabel;
    var info = this.opts.infoForControl ? this.opts.infoForControl(spec.key) : null;
    var lab = spec.label || spec.key;
    return info && info.title ? lab + ' — ' + info.title : lab;
  };

  Device.prototype.build = function () {
    var self = this;
    var el = this.el;
    el.innerHTML = '';
    el.className = 'live-ui-device';
    el.style.width = this.W + 'px';
    el.style.height = this.H + 'px';
    if (this.viewport) this.viewport.classList.add('live-ui-viewport');

    // 0. Kanwa panelu.
    var panelCanvas = document.createElement('canvas');
    panelCanvas.className = 'live-ui-panel-canvas';
    panelCanvas.style.width = this.W + 'px';
    panelCanvas.style.height = this.H + 'px';
    panelCanvas.setAttribute('aria-hidden', 'true');
    el.appendChild(panelCanvas);
    this.panelCanvas = panelCanvas;

    // 1. Strefy zoomu/tooltipu (poza LCD, które ma własną warstwę).
    this.zones.forEach(function (z) {
      var node = document.createElement('div');
      node.className = 'live-ui-zone live-ui-zone-' + z.id;
      node.dataset.zone = z.id;
      node.dataset.zoom = z.id;
      node.dataset.viewInfo = z.id;
      rectStyle(node, z.region);
      node.setAttribute('aria-hidden', 'true');
      el.appendChild(node);
      self.zoneNodes[z.id] = node;
    });

    // 2. Warstwa LCD: kanwa + przezroczyste zakładki widoków.
    if (this.lcd.w > 0 && this.lcd.h > 0) {
      var layer = document.createElement('div');
      layer.className = 'live-ui-lcd-layer';
      layer.style.left = this.lcd.x + 'px';
      layer.style.top = this.lcd.y + 'px';
      layer.style.width = this.lcd.w + 'px';
      layer.style.height = this.lcd.h + 'px';
      if (this.lcdZoneId) {
        layer.dataset.zone = this.lcdZoneId;
        layer.dataset.zoom = this.lcdZoneId;
        layer.dataset.viewInfo = this.lcdZoneId;
      }
      el.appendChild(layer);
      this.lcdLayer = layer;

      var canvas = document.createElement('canvas');
      canvas.className = 'live-ui-lcd-canvas';
      canvas.style.width = this.lcd.w + 'px';
      canvas.style.height = this.lcd.h + 'px';
      canvas.setAttribute('role', 'img');
      canvas.setAttribute('aria-label', this.opts.lcdAriaLabel || 'Panel LCD urządzenia');
      layer.appendChild(canvas);
      this.lcdCanvas = canvas;

      this.lcdViews.forEach(function (v) {
        var b = document.createElement('button');
        b.type = 'button';
        b.className = 'live-ui-lcd-tab' + (v.id === self.lcdView ? ' is-active' : '');
        b.dataset.lcdView = v.id;
        if (v.rect) rectStyle(b, v.rect);
        b.setAttribute('aria-pressed', v.id === self.lcdView ? 'true' : 'false');
        b.setAttribute('aria-label', v.ariaLabel || ('Widok LCD: ' + (v.label || v.id)));
        b.addEventListener('click', function (ev) {
          ev.stopPropagation();
          self.setLcdView(v.id);
          if (self.opts.onLcdView) self.opts.onLcdView(v.id);
        });
        layer.appendChild(b);
        self.lcdTabNodes = self.lcdTabNodes || {};
        self.lcdTabNodes[v.id] = b;
      });
    }

    // 3. Obszary podpisów (zoom/hover; tekst rysuje kanwa).
    this.captions.forEach(function (c) {
      if (!c || !c.rect) return;
      var s = document.createElement('span');
      s.className = 'live-ui-caption';
      rectStyle(s, c.rect);
      if (c.zoom) {
        s.dataset.zoom = c.zoom;
        s.dataset.viewInfo = c.zoom;
      }
      s.setAttribute('aria-hidden', 'true');
      el.appendChild(s);
      self.captionNodes.push(s);
    });

    // 4. Diale.
    this.dials.forEach(function (spec) {
      self.paramSpecs[spec.key] = {
        kind: 'dial', key: spec.key, min: spec.min, max: spec.max, def: spec.def,
        bipolar: spec.bipolar !== undefined ? !!spec.bipolar : (spec.min < 0 && spec.max > 0)
      };
      var d = document.createElement('div');
      d.className = 'live-ui-ctl live-ui-dial' + accentClass(spec.accent);
      d.dataset.param = spec.key;
      d.tabIndex = 0;
      d.setAttribute('role', 'slider');
      d.setAttribute('aria-label', self._ctrlLabel(spec));
      d.setAttribute('aria-valuemin', spec.min);
      d.setAttribute('aria-valuemax', spec.max);
      rectStyle(d, spec.rect);
      d.addEventListener('pointerdown', function (ev) { self.startDial(ev, spec.key); });
      d.addEventListener('dblclick', function (ev) { ev.preventDefault(); self.setParam(spec.key, spec.def); });
      d.addEventListener('wheel', function (ev) {
        ev.preventDefault();
        var dir = ev.deltaY < 0 ? 1 : -1;
        var step = Math.max(1, Math.round((spec.max - spec.min) / 48));
        self.nudge(spec.key, dir * step * (ev.shiftKey ? 4 : 1));
      }, { passive: false });
      d.addEventListener('keydown', function (ev) { self.onDialKey(ev, spec.key); });
      el.appendChild(d);
      self.dialNodes[spec.key] = d;
    });

    // 5. Menu.
    this.menus.forEach(function (spec) {
      var options = spec.options || [];
      self.paramSpecs[spec.key] = { kind: 'menu', key: spec.key, min: 0, max: Math.max(0, options.length - 1), def: spec.def || 0, options: options };
      var wrap = document.createElement('div');
      wrap.className = 'live-ui-ctl live-ui-menu-ctl' + accentClass(spec.accent);
      wrap.dataset.param = spec.key;
      rectStyle(wrap, spec.rect);
      var btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'live-ui-menu-btn';
      btn.setAttribute('aria-haspopup', 'listbox');
      btn.setAttribute('aria-expanded', 'false');
      btn.setAttribute('aria-label', self._ctrlLabel(spec));
      btn.addEventListener('click', function (ev) { ev.stopPropagation(); self.toggleMenu(spec.key, btn); });
      btn.addEventListener('keydown', function (ev) {
        if (ev.key === 'ArrowDown' || ev.key === 'Enter' || ev.key === ' ') {
          ev.preventDefault(); ev.stopPropagation(); self.openMenu(spec.key, btn, true);
        }
      });
      wrap.appendChild(btn);
      el.appendChild(wrap);
      self.menuNodes[spec.key] = { wrap: wrap, btn: btn, spec: spec };
    });

    // 6. Przełączniki segmentowe.
    this.tabs.forEach(function (spec) {
      var options = spec.options || [];
      self.paramSpecs[spec.key] = { kind: 'tab', key: spec.key, min: 0, max: Math.max(0, options.length - 1), def: spec.def || 0, options: options };
      var wrap = document.createElement('div');
      wrap.className = 'live-ui-ctl live-ui-seg-ctl' + accentClass(spec.accent);
      wrap.dataset.param = spec.key;
      wrap.setAttribute('role', 'group');
      wrap.setAttribute('aria-label', self._ctrlLabel(spec));
      rectStyle(wrap, spec.rect);
      var segW = spec.rect[2] / Math.max(1, options.length);
      options.forEach(function (opt, idx) {
        var b = document.createElement('button');
        b.type = 'button';
        b.className = 'live-ui-seg-btn';
        b.dataset.idx = idx;
        b.style.left = (idx * segW) + 'px';
        b.style.width = segW + 'px';
        b.setAttribute('aria-label', opt);
        b.setAttribute('aria-pressed', 'false');
        b.addEventListener('click', function (ev) { ev.stopPropagation(); self.setParam(spec.key, idx); });
        wrap.appendChild(b);
      });
      el.appendChild(wrap);
      self.tabNodes[spec.key] = wrap;
    });

    // 7. Toggle.
    this.toggles.forEach(function (spec) {
      self.paramSpecs[spec.key] = { kind: 'toggle', key: spec.key, min: 0, max: 1, def: spec.def || 0 };
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'live-ui-ctl live-ui-toggle-ctl' + accentClass(spec.accent);
      b.dataset.param = spec.key;
      rectStyle(b, spec.rect);
      b.setAttribute('aria-label', self._ctrlLabel(spec));
      b.addEventListener('click', function (ev) {
        ev.stopPropagation();
        self.setParam(spec.key, self.params[spec.key] ? 0 : 1);
      });
      el.appendChild(b);
      self.toggleNodes[spec.key] = b;
    });
  };

  Device.prototype.attachTooltipHandlers = function (node, getInfo) {
    var self = this;
    if (node._liveTipBound) return;
    node._liveTipBound = true;
    node.addEventListener('pointerenter', function (ev) {
      if (ev.pointerType === 'touch') return;
      var info = getInfo();
      if (info) self.tooltip.show(info, node);
    });
    node.addEventListener('pointerleave', function () { self.tooltip.hide(); });
    node.addEventListener('focus', function () { var info = getInfo(); if (info) self.tooltip.show(info, node); });
    node.addEventListener('blur', function () { self.tooltip.hide(); });
  };

  Device.prototype.ctrlInfo = function (key) {
    return this.opts.infoForControl ? this.opts.infoForControl(key) : null;
  };
  Device.prototype.viewInfo = function (viewId) {
    return this.opts.infoForView ? this.opts.infoForView(viewId) : null;
  };

  Device.prototype.bindZone = function (node, viewId) {
    var self = this;
    node.addEventListener('pointerenter', function (ev) {
      if (ev.pointerType === 'touch') return;
      self.setHot(viewId, true);
      var vi = self.viewInfo(viewId);
      if (vi) self.tooltip.show(vi, node);
    });
    node.addEventListener('pointerleave', function () { self.setHot(viewId, false); self.tooltip.hide(); });
    node.addEventListener('click', function (ev) {
      if (ev.target.closest && ev.target.closest('.live-ui-ctl, .live-ui-lcd-tab')) return;
      ev.stopPropagation();
      if (self.opts.onZoomRequest) self.opts.onZoomRequest(viewId);
    });
  };

  Device.prototype.bind = function () {
    var self = this;
    this.dials.forEach(function (spec) {
      if (self.dialNodes[spec.key]) self.attachTooltipHandlers(self.dialNodes[spec.key], function () { return self.ctrlInfo(spec.key); });
    });
    this.menus.forEach(function (spec) {
      if (self.menuNodes[spec.key]) self.attachTooltipHandlers(self.menuNodes[spec.key].wrap, function () { return self.ctrlInfo(spec.key); });
    });
    this.tabs.forEach(function (spec) {
      if (self.tabNodes[spec.key]) self.attachTooltipHandlers(self.tabNodes[spec.key], function () { return self.ctrlInfo(spec.key); });
    });
    this.toggles.forEach(function (spec) {
      if (self.toggleNodes[spec.key]) self.attachTooltipHandlers(self.toggleNodes[spec.key], function () { return self.ctrlInfo(spec.key); });
    });
    this.zones.forEach(function (z) {
      if (self.zoneNodes[z.id]) self.bindZone(self.zoneNodes[z.id], z.id);
    });
    if (this.lcdLayer && this.lcdZoneId) this.bindZone(this.lcdLayer, this.lcdZoneId);
    this.captionNodes.forEach(function (node) {
      var zid = node.dataset.zoom;
      if (!zid) return;
      node.addEventListener('pointerenter', function (ev) {
        if (ev.pointerType === 'touch') return;
        self.setHot(zid, true);
        var vi = self.viewInfo(zid);
        if (vi) self.tooltip.show(vi, node);
      });
      node.addEventListener('pointerleave', function () { self.setHot(zid, false); self.tooltip.hide(); });
      node.addEventListener('click', function (ev) {
        ev.stopPropagation();
        if (self.opts.onZoomRequest) self.opts.onZoomRequest(zid);
      });
    });

    document.addEventListener('pointerdown', function (ev) {
      if (self.popover && !self.popover.contains(ev.target)) self.closeMenu();
      if (self.tooltip.visible && ev.target && typeof ev.target.closest === 'function' &&
          !ev.target.closest('.live-ui-ctl, .live-ui-caption, .live-ui-zone, .live-ui-lcd-layer, .live-ui-popover, .live-ui-tooltip')) {
        self.tooltip.hide(true);
      }
    }, true);
    window.addEventListener('resize', function () { self.layout(); self.tooltip.hide(true); });
    window.addEventListener('scroll', function () { self.tooltip.hide(true); }, true);
    document.addEventListener('keydown', function (ev) {
      if (ev.key === 'Escape' && self.popover) {
        self.closeMenu();
        if (ev.stopImmediatePropagation) ev.stopImmediatePropagation(); else ev.stopPropagation();
      }
    });
  };

  Device.prototype.setHot = function (viewId, on) {
    var z = this.zoneNodes[viewId];
    if (!z && this.lcdZoneId === viewId) z = this.lcdLayer;
    if (z) z.classList.toggle('is-hot', !!on);
    this.captionNodes.forEach(function (c) {
      if (c.dataset.zoom === viewId) c.classList.toggle('is-hot', !!on);
    });
  };

  // ------------------------------------------------------------------ param logic
  Device.prototype.setParam = function (key, val) {
    var spec = this.paramSpecs[key];
    if (!spec) return;
    val = clamp(Math.round(Number(val)), spec.min, spec.max);
    if (!isFinite(val)) return;
    if (this.params[key] === val) return;
    this.params[key] = val;
    if (this.opts.onParamChange) this.opts.onParamChange(key, val);
    this.update();
  };
  Device.prototype.nudge = function (key, delta) {
    var spec = this.paramSpecs[key];
    if (!spec) return;
    this.setParam(key, clamp(this.params[key] + delta, spec.min, spec.max));
  };
  Device.prototype.startDial = function (ev, key) {
    if (ev.button !== undefined && ev.button !== 0) return;
    ev.preventDefault();
    var self = this, node = this.dialNodes[key], spec = this.paramSpecs[key];
    if (!node || !spec) return;
    node.focus({ preventScroll: true });
    this.tooltip.hide(true);
    var startY = ev.clientY, startVal = this.params[key];
    var range = spec.max - spec.min;
    var scale = clamp(this.currentScale ? this.currentScale() : 1, 0.7, 3.3);
    var pxPerRange = Math.max(90 * scale, 100);
    if (node.setPointerCapture) { try { node.setPointerCapture(ev.pointerId); } catch (e) { /* ignore */ } }
    function move(e) {
      var dy = startY - e.clientY;
      var fine = e.shiftKey ? 0.25 : 1;
      var raw = startVal + (dy / pxPerRange) * range * fine;
      self.setParam(key, raw);
    }
    function up(e) {
      window.removeEventListener('pointermove', move);
      window.removeEventListener('pointerup', up);
      window.removeEventListener('pointercancel', up);
      if (e && e.pointerType !== 'touch') {
        var info = self.ctrlInfo(key);
        if (info) self.tooltip.show(info, node);
      }
    }
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
    window.addEventListener('pointercancel', up);
  };
  Device.prototype.currentScale = function () {
    if (this.cssScale) return this.cssScale;
    var rect = this.el.getBoundingClientRect();
    return rect.width / (this.W || 1) || 1;
  };
  Device.prototype.onDialKey = function (ev, key) {
    var spec = this.paramSpecs[key];
    if (!spec) return;
    var big = Math.max(1, Math.round((spec.max - spec.min) / 24));
    if (ev.key === 'ArrowUp' || ev.key === 'ArrowRight') { ev.preventDefault(); this.nudge(key, ev.shiftKey ? big : 1); }
    else if (ev.key === 'ArrowDown' || ev.key === 'ArrowLeft') { ev.preventDefault(); this.nudge(key, ev.shiftKey ? -big : -1); }
    else if (ev.key === 'PageUp') { ev.preventDefault(); this.nudge(key, big); }
    else if (ev.key === 'PageDown') { ev.preventDefault(); this.nudge(key, -big); }
    else if (ev.key === 'Home') { ev.preventDefault(); this.setParam(key, spec.min); }
    else if (ev.key === 'End') { ev.preventDefault(); this.setParam(key, spec.max); }
  };

  // ------------------------------------------------------------------ menu / tabs / toggles / dials UI state
  Device.prototype.formatValue = function (key, val) {
    if (this.opts.formatValue) return this.opts.formatValue(key, val);
    var spec = this.paramSpecs[key];
    if (spec && spec.kind === 'menu' || spec && spec.kind === 'tab') {
      var opts = spec.options || [];
      return opts[clamp(Math.round(Number(val)), 0, opts.length - 1)];
    }
    return String(val);
  };
  Device.prototype.updateMenu = function (key) {
    var n = this.menuNodes[key];
    if (!n) return;
    var vis = this.formatValue(key, this.params[key]);
    var base = n.spec.ariaLabel || this._ctrlLabel(n.spec);
    n.btn.setAttribute('aria-label', vis ? base + ' · ' + vis : base);
  };
  Device.prototype.updateTab = function (key) {
    var wrap = this.tabNodes[key];
    if (!wrap) return;
    var cur = this.params[key];
    Array.prototype.forEach.call(wrap.children, function (b) {
      var on = Number(b.dataset.idx) === Number(cur);
      b.classList.toggle('is-active', on);
      b.setAttribute('aria-pressed', on ? 'true' : 'false');
    });
  };
  Device.prototype.updateToggle = function (key) {
    var b = this.toggleNodes[key];
    if (!b) return;
    var on = !!this.params[key];
    b.classList.toggle('is-on', on);
    b.setAttribute('aria-pressed', on ? 'true' : 'false');
  };
  Device.prototype.updateDial = function (key) {
    var node = this.dialNodes[key];
    if (!node) return;
    var val = this.params[key];
    node.setAttribute('aria-valuenow', val);
    node.setAttribute('aria-valuetext', this.formatValue(key, val));
  };
  Device.prototype.toggleMenu = function (key, btn) {
    if (this.activePopoverKey === key) { this.closeMenu(); return; }
    this.openMenu(key, btn, false);
  };
  Device.prototype.openMenu = function (key, btn, viaKeyboard) {
    var self = this, node = this.menuNodes[key];
    if (!node) return;
    var spec = node.spec, options = spec.options || [];
    this.closeMenu();
    this.activePopoverKey = key;
    var pop = document.createElement('div');
    pop.className = 'live-ui-popover' + accentClass(spec.accent);
    pop.setAttribute('role', 'listbox');
    pop.setAttribute('aria-label', spec.label || key);
    options.forEach(function (opt, idx) {
      var o = document.createElement('button');
      o.type = 'button';
      o.className = 'live-ui-popover-opt' + (Number(self.params[key]) === idx ? ' is-selected' : '');
      o.setAttribute('role', 'option');
      o.setAttribute('aria-selected', Number(self.params[key]) === idx ? 'true' : 'false');
      o.dataset.idx = idx;
      o.textContent = opt;
      o.addEventListener('click', function (ev) { ev.stopPropagation(); self.setParam(key, idx); self.closeMenu(); btn.focus(); });
      pop.appendChild(o);
    });
    document.body.appendChild(pop);
    this.popover = pop;
    btn.setAttribute('aria-expanded', 'true');
    var r = btn.getBoundingClientRect();
    var vw = window.innerWidth, vh = window.innerHeight;
    var pw = Math.max(r.width, 132);
    pop.style.minWidth = pw + 'px';
    var pw2 = pop.offsetWidth, ph2 = pop.offsetHeight;
    var below = r.bottom + 4 + ph2 <= vh - 8;
    pop.style.left = clamp(r.left, 8, vw - pw2 - 8) + 'px';
    pop.style.top = (below ? r.bottom + 4 : Math.max(8, r.top - ph2 - 4)) + 'px';
    if (viaKeyboard) {
      var sel = pop.querySelector('.is-selected') || pop.firstChild;
      if (sel) sel.focus();
    }
    pop.addEventListener('keydown', function (ev) {
      var opts = Array.prototype.slice.call(pop.children), idx = opts.indexOf(document.activeElement);
      if (ev.key === 'ArrowDown') { ev.preventDefault(); opts[(idx + 1 + opts.length) % opts.length].focus(); }
      else if (ev.key === 'ArrowUp') { ev.preventDefault(); opts[(idx - 1 + opts.length) % opts.length].focus(); }
      else if (ev.key === 'Home') { ev.preventDefault(); opts[0].focus(); }
      else if (ev.key === 'End') { ev.preventDefault(); opts[opts.length - 1].focus(); }
      else if (ev.key === 'Escape') { ev.preventDefault(); ev.stopPropagation(); self.closeMenu(); btn.focus(); }
      else if (ev.key === 'Enter' || ev.key === ' ') {
        if (document.activeElement && document.activeElement.classList.contains('live-ui-popover-opt')) {
          ev.preventDefault(); document.activeElement.click();
        }
      }
    });
  };
  Device.prototype.closeMenu = function () {
    if (this.popover && this.popover.parentNode) this.popover.parentNode.removeChild(this.popover);
    this.popover = null;
    if (this.activePopoverKey && this.menuNodes[this.activePopoverKey]) {
      this.menuNodes[this.activePopoverKey].btn.setAttribute('aria-expanded', 'false');
    }
    this.activePopoverKey = null;
  };

  // ------------------------------------------------------------------ canvas painting
  Device.prototype._paint = function (canvas, logicalW, logicalH, drawFn, pxScale) {
    var bw = Math.max(1, Math.round(logicalW * pxScale));
    var bh = Math.max(1, Math.round(logicalH * pxScale));
    if (canvas.width !== bw || canvas.height !== bh) { canvas.width = bw; canvas.height = bh; }
    var ctx = canvas.getContext('2d');
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, bw, bh);
    ctx.setTransform(pxScale, 0, 0, pxScale, 0, 0);
    drawFn(ctx);
  };
  Device.prototype._pixelScale = function () {
    var dpr = (typeof window !== 'undefined' && window.devicePixelRatio) ? window.devicePixelRatio : 1;
    return (this.cssScale || 1) * dpr;
  };
  Device.prototype._repaintCanvases = function () {
    var self = this;
    if (!this.panelCanvas || !this.opts.renderPanel) return;
    var s = this._pixelScale();
    this._paint(this.panelCanvas, this.W, this.H, function (ctx) { self.opts.renderPanel(ctx, self.params); }, s);
  };
  Device.prototype._repaintLcd = function () {
    if (!this.lcdCanvas || !this.opts.renderLcd) return;
    var self = this;
    var s = this._pixelScale();
    var state = {};
    if (this.lcdState) for (var k in this.lcdState) if (Object.prototype.hasOwnProperty.call(this.lcdState, k)) state[k] = this.lcdState[k];
    if (this.lcdView != null) state[this.opts.viewKey || 'view'] = this.lcdView;
    this._paint(this.lcdCanvas, this.lcd.w, this.lcd.h, function (ctx) { self.opts.renderLcd(ctx, state); }, s);
  };
  Device.prototype.repaint = function () {
    this._repaintCanvases();
    this._repaintLcd();
  };

  // ------------------------------------------------------------------ public API
  Device.prototype.setLcdView = function (v) {
    this.lcdView = v;
    if (this.lcdTabNodes) {
      for (var id in this.lcdTabNodes) if (Object.prototype.hasOwnProperty.call(this.lcdTabNodes, id)) {
        var b = this.lcdTabNodes[id];
        var on = id === v;
        b.classList.toggle('is-active', on);
        b.setAttribute('aria-pressed', on ? 'true' : 'false');
      }
    }
    this._repaintLcd();
  };
  Device.prototype.drawLcd = function (state) {
    this.lcdState = state || {};
    this._repaintLcd();
  };
  Device.prototype.update = function () {
    var self = this;
    this.dials.forEach(function (spec) { self.updateDial(spec.key); });
    this.menus.forEach(function (spec) { self.updateMenu(spec.key); });
    this.tabs.forEach(function (spec) { self.updateTab(spec.key); });
    this.toggles.forEach(function (spec) { self.updateToggle(spec.key); });
    this._repaintCanvases();
  };

  // ------------------------------------------------------------------ zoom / layout
  Device.prototype._measureWidth = function () {
    var fit = this.opts.fitTo;
    if (typeof fit === 'function') {
      var fw = Number(fit());
      if (fw > 0) return fw;
    } else {
      var el = this._fitElement();
      if (el) {
        var ew = el.getBoundingClientRect().width;
        if (ew > 0) return ew;
      }
    }
    if (this.arena) {
      var aw = this.arena.getBoundingClientRect().width;
      if (aw > 0) return aw;
      return this.arena.clientWidth || 0;
    }
    return this.W || 0;
  };
  Device.prototype.layout = function () {
    if (!this.viewport || !this.el) return;
    var avail = this._measureWidth();
    if (!(avail > 0)) avail = Math.max(120, (this.arena && this.arena.clientWidth) || this.W || 761);
    this._lastAvail = Math.round(avail * 100) / 100;
    var z = this.zoomOpts;
    var maxH = z.maxHeight || 410, maxS = z.maxScale || 3.25, minS = z.minScale || 0.95;
    var s;
    var focusSpec = null;
    if (this.focusId) {
      focusSpec = this.focusViews.filter(function (x) { return x.id === this.focusId; }, this)[0] || null;
    }
    if (this.focusId && focusSpec && focusSpec.region) {
      var reg = focusSpec.region;
      s = Math.min(avail / reg[2], maxH / reg[3], maxS);
      s = Math.max(minS, s);
      if (this.arena) this.arena.classList.add('has-zoom');
      this.viewport.style.width = Math.ceil(reg[2] * s) + 'px';
      this.viewport.style.height = Math.ceil(reg[3] * s) + 'px';
      this.el.style.transform = 'translate(' + (-reg[0] * s).toFixed(2) + 'px,' + (-reg[1] * s).toFixed(2) + 'px) scale(' + s.toFixed(6) + ')';
      this.viewport.dataset.focus = this.focusId;
      this.viewport.style.setProperty('--zoom-scale', s.toFixed(4));
    } else {
      if (this.arena) { this.arena.classList.remove('has-zoom'); this.arena.scrollLeft = 0; }
      s = Math.max(0.05, avail / (this.W || 1));
      this.viewport.style.width = avail.toFixed(3) + 'px';
      this.viewport.style.height = (this.H * s).toFixed(3) + 'px';
      this.el.style.transform = (Math.abs(s - 1) < 1e-6) ? 'none' : 'scale(' + s.toFixed(6) + ')';
      delete this.viewport.dataset.focus;
      this.viewport.style.setProperty('--zoom-scale', s.toFixed(4));
    }
    this.cssScale = s;
    this.repaint();
  };
  Device.prototype.setFocus = function (viewId) {
    var all = this.focusViews || [];
    var ok = viewId && all.some(function (x) { return x.id === viewId && x.region; });
    this.focusId = ok ? viewId : null;
    this.tooltip.hide(true);
    this.closeMenu();
    this.layout();
  };
  Device.prototype.highlightParams = function (keys) {
    Array.prototype.forEach.call(this.el.querySelectorAll('.live-ui-ctl'), function (n) {
      var on = keys && keys.indexOf(n.dataset.param) >= 0;
      n.classList.toggle('is-coach', !!on);
    });
  };
  Device.prototype.destroy = function () {
    if (this.tooltip && this.tooltip.el && this.tooltip.el.parentNode) this.tooltip.el.parentNode.removeChild(this.tooltip.el);
    if (this._ro) this._ro.disconnect();
  };

  return { Device: Device, Tooltip: Tooltip };
}));
