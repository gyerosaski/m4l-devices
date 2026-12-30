// ThemeTile hero panel — v8ui + mgraphics, theme-following Live 12 style prototype.
// Reads Live dynamic colors in paint() (max.getcolor) so the well follows the
// active Live theme. No fixed surface palette: the device body is Live's native
// background, and the only custom-drawn area is this LCD-style response well.
//
// Inlet messages (one value each): cutoff, resonance, drive, mix, mode, sync, shape, tone, bang.
// Outlet: none. This is a read-only display; all parameters live in native live.* controls.

autowatch = 0; // reopen/re-add the device after editing this file
inlets = 1;
outlets = 0;

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 1;

var HERO_W = 192;
var HERO_H = 152;

// Initial state mirrors the parameter defaults in build_theme_tile.py, so the
// first paint is valid before any control message arrives.
var st = {
  cutoff: 1200,
  resonance: 35,
  drive: 6,
  mix: 100,
  mode: 0,    // 0 Lowpass, 1 Highpass, 2 Bandpass
  sync: 1,
  shape: 0,   // 0 Smooth, 1 Triangle, 2 Stepped
  tone: 0     // 0 Warm, 1 Bright
};

var FONT_REG = "Ableton Sans Small";
var FONT_BOLD = "Ableton Sans Small Bold";

var MODE_NAMES = ["Lowpass", "Highpass", "Bandpass"];
var TONE_NAMES = ["Warm", "Bright"];

// Fallbacks are used only when max.getcolor is unavailable (outside Live).
// Inside Live every token below resolves from the active Live theme.
var FALLBACK = {
  lcd_bg: [0.094, 0.094, 0.094, 1],
  lcd_frame: [0.243, 0.243, 0.243, 1],
  lcd_fg: [1.0, 0.678, 0.337, 1],
  lcd_alt: [0.012, 0.765, 0.835, 1],
  scale_text: [0.525, 0.525, 0.525, 1],
  grid: [0.714, 0.714, 0.714, 0.247]
};

function color(token) {
  var fb = FALLBACK[token] || [0.5, 0.5, 0.5, 1];
  try {
    if (typeof max !== "undefined" && max && typeof max.getcolor === "function") {
      var c = max.getcolor("live_" + token);
      if (c && c.length >= 3) {
        return [Number(c[0]), Number(c[1]), Number(c[2]), c.length > 3 ? Number(c[3]) : 1];
      }
    }
  } catch (e) {
    // fall through to the fallback
  }
  return fb;
}

// ---------------------------------------------------------------- state inputs
function setValue(key, v) {
  var n = Number(v);
  if (!isFinite(n)) return;
  st[key] = n;
  mgraphics.redraw();
}

function cutoff(v) { setValue("cutoff", v); }
function resonance(v) { setValue("resonance", v); }
function drive(v) { setValue("drive", v); }
function mix(v) { setValue("mix", v); }
function mode(v) { setValue("mode", v); }
function sync(v) { setValue("sync", v); }
function shape(v) { setValue("shape", v); }
function tone(v) { setValue("tone", v); }

function bang() { mgraphics.redraw(); }

// ---------------------------------------------------------------- drawing helpers
function rgba(c, a) {
  mgraphics.set_source_rgba(c[0], c[1], c[2], a === undefined ? (c[3] === undefined ? 1 : c[3]) : a);
}

function roundRect(x, y, w, h, r) {
  r = Math.min(r, w / 2, h / 2);
  mgraphics.new_path();
  mgraphics.move_to(x + r, y);
  mgraphics.line_to(x + w - r, y);
  mgraphics.arc(x + w - r, y + r, r, -Math.PI / 2, 0);
  mgraphics.line_to(x + w, y + h - r);
  mgraphics.arc(x + w - r, y + h - r, r, 0, Math.PI / 2);
  mgraphics.line_to(x + r, y + h);
  mgraphics.arc(x + r, y + h - r, r, Math.PI / 2, Math.PI);
  mgraphics.line_to(x, y + r);
  mgraphics.arc(x + r, y + r, r, Math.PI, 1.5 * Math.PI);
  mgraphics.close_path();
}

function drawText(x, y, s, col, size, face, align) {
  mgraphics.select_font_face(face || FONT_REG);
  mgraphics.set_font_size(size || 9.5);
  var w = mgraphics.text_measure(s)[0];
  var px = x;
  if (align === "right") px = x - w;
  else if (align === "center") px = x - w / 2;
  rgba(col);
  mgraphics.move_to(px, y);
  mgraphics.show_text(s);
  return w;
}

function line(x1, y1, x2, y2, col, width, a) {
  mgraphics.new_path();
  mgraphics.move_to(x1, y1);
  mgraphics.line_to(x2, y2);
  mgraphics.set_line_width(width || 1);
  rgba(col, a);
  mgraphics.stroke();
}

// ---------------------------------------------------------------- filter response model
// Log-frequency filter magnitude (first-order resonating section), mapped to dB.
function magnitudeDb(freq) {
  var fc = Math.max(20, Math.min(20000, Math.max(20, st.cutoff)));
  var r = freq / fc;
  var q = 0.707 + Math.max(0, st.resonance) / 100 * 8.0;
  var denom = Math.sqrt(Math.pow(1 - r * r, 2) + Math.pow(r / q, 2));
  if (denom < 1e-6) denom = 1e-6;
  var mag;
  if (st.mode === 1) mag = (r * r) / denom;             // highpass
  else if (st.mode === 2) mag = (r / q) / denom;      // bandpass
  else mag = 1 / denom;                                // lowpass

  var db = 20 * Math.log(Math.max(mag, 1e-6)) / Math.LN10;
  // Warm gently rolls off the top; Bright lifts the presence region.
  var fNorm = Math.log(freq / 20) / Math.log(1000);
  if (st.tone === 0) db -= 2.5 * fNorm;
  else db += 2.0 * fNorm;
  return Math.max(-30, Math.min(18, db));
}

var DB_TOP = 18;
var DB_BOTTOM = -24;

function freqToNorm(freq) {
  return Math.log(freq / 20) / Math.log(1000);
}

function freqToX(freq, gx, gw) {
  return gx + freqToNorm(freq) * gw;
}

function dbToY(db, gy, gh) {
  return gy + (DB_TOP - db) / (DB_TOP - DB_BOTTOM) * gh;
}

function drawGraph(col) {
  // Inside the well: header + graph + small axis labels.
  var gx = 12;
  var gy = 32;
  var gw = HERO_W - 24;
  var gh = HERO_H - 32 - 24;

  // horizontal dB grid
  var dbLines = [12, 0, -12, -24];
  for (var i = 0; i < dbLines.length; i++) {
    var y = dbToY(dbLines[i], gy, gh);
    line(gx, y, gx + gw, y, col.grid, 1, i === 1 ? 0.9 : 0.55);
  }
  // vertical frequency grid
  var freqs = [50, 100, 200, 500, 1000, 2000, 5000, 10000];
  for (var j = 0; j < freqs.length; j++) {
    var x = freqToX(freqs[j], gx, gw);
    line(x, gy, x, gy + gh, col.grid, 1, 0.55);
  }

  // Build response curve in log-frequency space (sample per pixel column).
  var pts = [];
  var samples = Math.max(48, Math.round(gw));
  for (var k = 0; k <= samples; k++) {
    var t = k / samples;
    var f = 20 * Math.pow(1000, t);
    pts.push([gx + t * gw, dbToY(magnitudeDb(f), gy, gh)]);
  }

  // soft fill under the curve (primary LCD color at low alpha)
  mgraphics.new_path();
  mgraphics.move_to(pts[0][0], gy + gh);
  for (var p = 0; p < pts.length; p++) mgraphics.line_to(pts[p][0], pts[p][1]);
  mgraphics.line_to(pts[pts.length - 1][0], gy + gh);
  mgraphics.close_path();
  rgba(col.lcd_fg, 0.10);
  mgraphics.fill();

  // main response line
  mgraphics.new_path();
  mgraphics.move_to(pts[0][0], pts[0][1]);
  for (var q = 1; q < pts.length; q++) mgraphics.line_to(pts[q][0], pts[q][1]);
  mgraphics.set_line_width(1.7);
  rgba(col.lcd_fg, 0.95);
  mgraphics.stroke();

  // cutoff marker (secondary LCD color)
  var cutX = freqToX(Math.max(20, Math.min(20000, st.cutoff)), gx, gw);
  line(cutX, gy, cutX, gy + gh, col.lcd_alt, 1, 0.75);
  mgraphics.new_path();
  mgraphics.arc(cutX, gy - 3.5, 2.2, 0, 2 * Math.PI);
  rgba(col.lcd_alt);
  mgraphics.fill();

  // axis labels
  drawText(gx, HERO_H - 8, "20", col.scale_text, 8.5, FONT_REG, "left");
  drawText(gx + gw / 3, HERO_H - 8, "200", col.scale_text, 8.5, FONT_REG, "center");
  drawText(gx + 2 * gw / 3, HERO_H - 8, "2k", col.scale_text, 8.5, FONT_REG, "center");
  drawText(gx + gw, HERO_H - 8, "20k", col.scale_text, 8.5, FONT_REG, "right");

  // header row
  drawText(gx, 18, "Filter Response", col.scale_text, 9.5, FONT_REG, "left");
  var modeName = MODE_NAMES[Math.max(0, Math.min(2, Math.round(st.mode)))] || MODE_NAMES[0];
  drawText(gx + gw, 18, modeName + " · " + TONE_NAMES[st.tone ? 1 : 0], col.lcd_alt, 9.5, FONT_BOLD, "right");
}

function paint() {
  var col = {
    lcd_bg: color("lcd_bg"),
    lcd_frame: color("lcd_frame"),
    lcd_fg: color("lcd_control_fg"),
    lcd_alt: color("lcd_control_fg_alt"),
    scale_text: color("display_scale_text"),
    grid: color("spectrum_grid_lines")
  };

  // LCD well, inset half a pixel so the 1 px frame stays crisp.
  roundRect(0.5, 0.5, HERO_W - 1, HERO_H - 1, 4);
  rgba(col.lcd_bg);
  mgraphics.fill();
  roundRect(0.5, 0.5, HERO_W - 1, HERO_H - 1, 4);
  mgraphics.set_line_width(1);
  rgba(col.lcd_frame);
  mgraphics.stroke();

  drawGraph(col);
}
