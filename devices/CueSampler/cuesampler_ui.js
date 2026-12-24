// cuesampler_ui.js - CueSampler background layer (jsui / mgraphics)
//
// Live 12 / Drift native-style background: full device canvas (#0f0f0f), status strip,
// panel frames (#121212 fill, #242424 border), captions in Ableton Sans Small and the
// dynamic Reverse (On/Off) and Gain (%) values. Drawn BEHIND the native live.* controls
// by a background jsui (background=1, ignoreclick=1, border=0), so controls remain
// clickable, automatable and show their Info View hints from parameter_longname.
//
// One script serves both views, selected by the jsui canvas width:
//   ~480 px wide  = docked device strip (captions + Reverse/Gain values)
//   ~1000 px wide = POP-OUT detached window (panels, header, Pitch pads captions, legend)
//
// jsarguments[0] = "docked" (480x168 device strip) or "popup" (1000x660 detached window).
// Messages (docked only, from the root patcher):
//   ui_gain <float>    gain value 0..2 (shown as percent)
//   ui_reverse <0|1>   reverse toggle state (shown as Off/On)
//
// Max JS engine notes: ES5 only, no String.padStart; mgraphics.text_measure (not
// text_extents) after select_font_face + set_font_size.

autowatch = 1;
inlets = 1;
outlets = 0;

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 1;

// Drift / Live 12 palette
var C_BG      = [0.059, 0.059, 0.059, 1.0];      // #0f0f0f
var C_PANEL   = [0.071, 0.071, 0.071, 1.0];      // #121212
var C_BORDER  = [0.141, 0.141, 0.141, 1.0];      // #242424
var C_LINE    = [0.165, 0.165, 0.165, 1.0];      // #2a2a2a
var C_ORANGE  = [1.0, 0.678431, 0.337255, 1.0];  // #ffad56
var C_CYAN    = [0.011765, 0.764706, 0.835294, 1.0]; // #03c3d5
var C_SILVER  = [0.847059, 0.847059, 0.847059, 1.0]; // #d8d8d8
var C_ROW     = [0.760, 0.760, 0.760, 1.0];      // #c2c2c2
var C_LABEL   = [0.667, 0.667, 0.667, 1.0];      // #aaaaaa
var C_MUTED   = [0.520, 0.520, 0.520, 1.0];      // #858585
var C_DIM     = [0.360, 0.360, 0.360, 1.0];      // #5c5c5c

var F_REG  = "Ableton Sans Small";
var F_BOLD = "Ableton Sans Small Bold";
var DOT = String.fromCharCode(183);              // middle dot

// Dynamic values drawn behind native controls (docked view)
var gainValue = 1.0;   // matches live.dial Gain initial (100 %)
var reverseOn = 0;     // matches Cue Reverse initial (Off)

// Cue list rows for the POP-OUT panel, fed by node.script through to_ui clear / append.
var uiLines = [];

// ------------------------------------------------------------------ drawing helpers
function setColor(c) {
    mgraphics.set_source_rgba(c[0], c[1], c[2], c[3]);
}

function text(x, y, s, c, size, face, align) {
    face = face || F_REG;
    mgraphics.select_font_face(face);
    mgraphics.set_font_size(size);
    var w = mgraphics.text_measure(s)[0];
    var px = x;
    if (align === "center") px = x - w / 2.0;
    else if (align === "right") px = x - w;
    mgraphics.new_path();
    setColor(c);
    mgraphics.move_to(px, y);
    mgraphics.show_text(s);
    return w;
}

function roundPath(x, y, w, h, r) {
    if (r > w / 2.0) r = w / 2.0;
    if (r > h / 2.0) r = h / 2.0;
    mgraphics.new_path();
    mgraphics.move_to(x + r, y);
    mgraphics.line_to(x + w - r, y);
    mgraphics.arc(x + w - r, y + r, r, -Math.PI / 2.0, 0);
    mgraphics.line_to(x + w, y + h - r);
    mgraphics.arc(x + w - r, y + h - r, r, 0, Math.PI / 2.0);
    mgraphics.line_to(x + r, y + h);
    mgraphics.arc(x + r, y + h - r, r, Math.PI / 2.0, Math.PI);
    mgraphics.line_to(x, y + r);
    mgraphics.arc(x + r, y + r, r, Math.PI, 1.5 * Math.PI);
    mgraphics.close_path();
}

function fillRound(x, y, w, h, r, c) {
    roundPath(x, y, w, h, r);
    setColor(c);
    mgraphics.fill();
}

function strokeRound(x, y, w, h, r, c, lw) {
    roundPath(x, y, w, h, r);
    setColor(c);
    mgraphics.set_line_width(lw || 1.0);
    mgraphics.stroke();
}

function line(x1, y1, x2, y2, c, lw) {
    mgraphics.new_path();
    mgraphics.move_to(x1, y1);
    mgraphics.line_to(x2, y2);
    setColor(c);
    mgraphics.set_line_width(lw || 1.0);
    mgraphics.stroke();
}

function dot(x, y, r, c) {
    mgraphics.new_path();
    mgraphics.arc(x, y, r, 0, 2.0 * Math.PI);
    setColor(c);
    mgraphics.fill();
}

// ------------------------------------------------------------------ docked view (480 x 168)
function paintDocked(w, h) {
    // status strip at the very top (orange dot = status; text drawn by obj-pos)
    fillRound(15, 3, 450, 18, 3, C_PANEL);
    strokeRound(15.5, 3.5, 449, 17, 3, C_BORDER, 1.0);
    dot(24.0, 12.0, 2.2, C_ORANGE);

    // device title (name field + Set/Delete/Pop-out buttons sit to the right)
    text(15.0, 38.0, "CueSampler", C_SILVER, 11.2, F_BOLD);

    // control captions: centered above each native control, 4 px gap to the band
    var captions = [
        [15, 52, "Mode"], [75, 22, "Reverse"], [105, 52, "Fade in"],
        [165, 52, "Fade out"], [225, 48, "Pitch"], [281, 66, "Pitch alg"],
        [355, 58, "Quality"], [421, 44, "Gain"]
    ];
    for (var i = 0; i < captions.length; i++) {
        var cap = captions[i];
        text(cap[0] + cap[1] / 2.0, 113.0, cap[2], C_LABEL, 9.6, F_REG, "center");
    }

    // Reverse state caption below its 22x22 toggle (Off/On)
    text(75.0 + 11.0, 157.0, reverseOn ? "On" : "Off",
        reverseOn ? C_ORANGE : C_MUTED, 10.2, F_BOLD, "center");

    // Gain percent below the 44x44 Free-style dial (dial spans x=421..465, cy=138)
    var pct = Math.round((Number(gainValue) || 0) * 100);
    if (pct < 0) pct = 0;
    text(421.0 + 22.0, 157.0, pct + "%", C_SILVER, 10.2, F_BOLD, "center");
}

// ------------------------------------------------------------------ popup view (1000 x 660)
function drawCueList() {
    var x = 30.0, baseline = 493.0;
    if (!uiLines.length) {
        text(x, 494.0, "No cues loaded", C_MUTED, 9.6, F_REG);
        return;
    }
    // header row: file name + cue count, then a thin separator
    text(x, baseline, uiLines[0], C_LABEL, 9.6, F_REG);
    line(30.0, 500.5, 612.0, 500.5, C_LINE, 1.0);
    var rows = uiLines.slice(1);
    if (!rows.length) return;
    var first = 517.0, step = 16.5, bottom = 640.0;
    var maxRows = Math.floor((bottom - first) / step) + 1;
    var shown = Math.min(rows.length, maxRows);
    var more = 0;
    if (rows.length > maxRows) {
        shown = maxRows - 1;
        more = rows.length - shown;
    }
    for (var i = 0; i < shown; i++) {
        text(x, first + i * step, rows[i], C_ROW, 9.6, F_REG);
    }
    if (more > 0) {
        text(x, first + shown * step, "... and " + more + " more " + (more === 1 ? "cue" : "cues"),
             C_MUTED, 9.4, F_REG);
    }
}

function paintPopup(w, h) {
    // ---- panel frames first (all shapes before text/shape mixing quirks) ----
    // status strip at the very top (text drawn by pop-pos)
    fillRound(16, 8, 968, 24, 3, C_PANEL);
    strokeRound(16.5, 8.5, 967, 23, 3, C_BORDER, 1.0);
    dot(27.0, 20.0, 2.4, C_ORANGE);

    // cue list panel frame (rows drawn below by drawCueList)
    fillRound(16, 470, 610, 174, 4, C_PANEL);
    strokeRound(16.5, 470.5, 609, 173, 4, C_BORDER, 1.0);

    // pitch pads panel frame
    fillRound(632, 448, 352, 202, 4, C_PANEL);
    strokeRound(632.5, 448.5, 351, 201, 4, C_BORDER, 1.0);

    // ---- texts ----
    // header: product name + muted context caption (Delete cue button on the right)
    text(16.0, 53.0, "CueSampler", C_SILVER, 12.0, F_BOLD);
    text(92.0, 53.0, "Detached view  " + DOT + "  waveform and regions",
         C_MUTED, 9.6, F_REG);

    // cue list header + rows
    drawCueList();

    // pitch pads heading
    text(644.0, 466.5, "Pitch pads", C_SILVER, 10.8, F_BOLD);
    text(972.0, 466.0, "Selected cue", C_MUTED, 9.2, F_REG, "right");

    // compact flow legend instead of a paragraph of help text (details live in Info View)
    text(644.0, 622.0, "Hold variant key, then press a region pad.", C_MUTED, 9.0, F_REG);
    text(644.0, 636.0, "No modifier = variant 1  " + DOT + "  Numpad 1-9, 0, ., +",
         C_MUTED, 9.0, F_REG);
}

// ------------------------------------------------------------------ painting
function paint() {
    var w = mgraphics.size[0], h = mgraphics.size[1];
    if (w < 2 || h < 2) return;
    mgraphics.relative_coords = 0;

    // device background (#0f0f0f); no pure black
    setColor(C_BG);
    mgraphics.rectangle(0, 0, w, h);
    mgraphics.fill();

    // jsui size selects the layout robustly (js arguments are not always delivered):
    // docked strip is 480 px wide, detached POP-OUT window is 1000 px wide.
    if (w > 700) paintPopup(w, h);
    else paintDocked(w, h);
}

// ------------------------------------------------------------------ messages (docked)
function ui_gain(v) {
    var n = Number(v);
    if (!(n >= 0)) return;
    gainValue = n;
    mgraphics.redraw();
}

function ui_reverse(v) {
    reverseOn = (Number(v) ? 1 : 0);
    mgraphics.redraw();
}

// ------------------------------------------------------------------ messages (popup cue list)
// node.script -> to_ui clear | to_ui append <line...> -> receive #0ui -> pop-bg
function clear() {
    uiLines = [];
    mgraphics.redraw();
}

function append() {
    var parts = [];
    for (var i = 0; i < arguments.length; i++) parts.push(String(arguments[i]));
    uiLines.push(parts.join(" "));
    mgraphics.redraw();
}
