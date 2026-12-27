// cuesampler_ui.js - CueSampler background layer (jsui / mgraphics)
//
// Live 12 native-style background: charcoal device surface (#343434), near-black wells
// (#0f0f0f fill, #242424 border), captions in Ableton Sans Small and the dynamic
// Reverse (On/Off) and Gain (%) values. Drawn BEHIND the native live.* controls by a
// background jsui (background=1, ignoreclick=1, border=0), so controls remain clickable,
// automatable and show their Polish Info View from annotation_name + annotation.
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

// Live 12 native palette (max-for-live-design-principles tokens)
var C_BG      = [0.059, 0.059, 0.059, 1.0];      // #0f0f0f well / display
var C_SURFACE = [0.204, 0.204, 0.204, 1.0];      // #343434 charcoal device surface
var C_BORDER  = [0.141, 0.141, 0.141, 1.0];      // #242424 outer frame / well border
var C_LINE    = [0.298, 0.298, 0.298, 1.0];      // #4c4c4c section divider
var C_ORANGE  = [1.0, 0.678431, 0.337255, 1.0];  // #ffad56
var C_CYAN    = [0.011765, 0.764706, 0.835294, 1.0]; // #03c3d5
var C_SILVER  = [0.847059, 0.847059, 0.847059, 1.0]; // #d8d8d8
var C_ROW     = [0.760, 0.760, 0.760, 1.0];      // #c2c2c2
var C_LABEL   = [0.667, 0.667, 0.667, 1.0];      // #aaaaaa
var C_MUTED   = [0.439, 0.439, 0.439, 1.0];      // #707070
var C_DIM     = [0.384, 0.384, 0.384, 1.0];      // #626262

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
    // status strip well at the top (orange dot = status; text drawn by obj-pos)
    fillRound(8, 4, 464, 18, 3, C_BG);
    strokeRound(8.5, 4.5, 463, 17, 3, C_BORDER, 1.0);
    dot(17.0, 13.0, 2.2, C_ORANGE);

    // device title (name field + Set/Delete/Pop-out buttons sit to the right)
    text(8.0, 39.0, "CueSampler", C_SILVER, 10.8, F_BOLD);

    // control captions: centered above each native control (8 px outer margins)
    var captions = [
        [34, "Mode"], [81, "Reverse"], [128, "Fade In"], [190, "Fade Out"],
        [250, "Pitch"], [317, "Pitch Alg"], [390, "Quality"], [450, "Gain"]
    ];
    for (var i = 0; i < captions.length; i++) {
        text(captions[i][0], 113.0, captions[i][1], C_LABEL, 9.6, F_REG, "center");
    }

    // Reverse state caption below its 22x22 toggle (Off/On)
    text(81.0, 157.0, reverseOn ? "On" : "Off",
        reverseOn ? C_ORANGE : C_MUTED, 10.2, F_BOLD, "center");

    // Gain percent below the 44x44 Free-style dial (dial spans x=428..472, cy=138)
    var pct = Math.round((Number(gainValue) || 0) * 100);
    if (pct < 0) pct = 0;
    text(450.0, 157.0, pct + "%", C_SILVER, 10.2, F_BOLD, "center");
}

// ------------------------------------------------------------------ popup view (1000 x 660)
function drawCueList() {
    var x = 20.0, baseline = 462.0;
    if (!uiLines.length) {
        text(x, 486.0, "No cues loaded", C_MUTED, 9.6, F_REG);
        return;
    }
    // header row: file name + cue count, then a thin separator
    text(x, baseline, uiLines[0], C_LABEL, 9.6, F_REG);
    line(20.0, 470.5, 608.0, 470.5, C_LINE, 1.0);
    var rows = uiLines.slice(1);
    if (!rows.length) return;
    var first = 488.0, step = 16.5, bottom = 638.0;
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
    // ---- panel frames first (charcoal surface + near-black wells, 8 px outer margin) ----
    // status strip well at the top (text drawn by pop-pos)
    fillRound(8, 8, 984, 20, 3, C_BG);
    strokeRound(8.5, 8.5, 983, 19, 3, C_BORDER, 1.0);
    dot(19.0, 18.0, 2.2, C_ORANGE);

    // cue list well (rows drawn below by drawCueList)
    fillRound(8, 440, 616, 212, 4, C_BG);
    strokeRound(8.5, 440.5, 615, 211, 4, C_BORDER, 1.0);

    // pitch pads well
    fillRound(632, 440, 360, 212, 4, C_BG);
    strokeRound(632.5, 440.5, 359, 211, 4, C_BORDER, 1.0);

    // ---- texts ----
    // header: product name + muted context caption (Delete cue button on the right)
    text(8.0, 47.0, "CueSampler", C_SILVER, 10.8, F_BOLD);
    text(82.0, 47.0, "Detached view  " + DOT + "  waveform and regions",
         C_LABEL, 9.6, F_REG);

    // cue list header + rows
    drawCueList();

    // pitch pads heading
    text(644.0, 461.0, "Pitch pads", C_SILVER, 10.8, F_BOLD);
    text(980.0, 461.0, "Selected cue", C_MUTED, 9.2, F_REG, "right");

    // compact flow legend instead of a paragraph of help text (details live in Info View)
    text(644.0, 620.0, "Hold variant key, then press a region pad.", C_MUTED, 9.0, F_REG);
    text(644.0, 636.0, "No modifier = variant 1  " + DOT + "  Numpad 1-9, 0, ., +",
         C_MUTED, 9.0, F_REG);
}

// ------------------------------------------------------------------ painting
function paint() {
    var w = mgraphics.size[0], h = mgraphics.size[1];
    if (w < 2 || h < 2) return;
    mgraphics.relative_coords = 0;

    // charcoal device surface (#343434); wells/panels draw #0f0f0f above it
    setColor(C_SURFACE);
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
