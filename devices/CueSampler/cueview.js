/*
 * cueview.js - jsui / mgraphics waveform view for CueSampler.
 *
 * Draws:
 *   - waveform of `buffer~ cueaudio` (overview peaks cached per file; detail peaks
 *     computed on demand for the zoomed-in view),
 *   - ALL cue regions (translucent fills + labels), always visible (also when stopped),
 *   - active region highlighted,
 *   - playhead line,
 *   - dragged marker boundary (thick white line + time).
 * No grid / ruler / tick lines.
 *
 * Mouse:
 *   click on region            -> outlet "click <index>" (node.script plays that cue)
 *   double-click on waveform   -> outlet "addregion <ms>" (split region / new region in gap)
 *   double-click on shared edge-> outlet "delboundary <ms>" (merge adjacent regions)
 *   Alt/Option + double-click  -> outlet "delregion <index>" (remove whole region)
 *   drag a region edge         -> moves that boundary (and the neighbour's shared edge);
 *                                 on release -> outlet "moved <index> <startMs> <endMs>"
 *   hover over a region edge   -> cursor <-> (this.setcursor)
 *   Ctrl + wheel               -> zoom around the mouse position (like Ableton Sampler)
 *   wheel (no Ctrl)            -> pan horizontally when zoomed in
 *
 * Messages (from node.script via [route to_wave ...]):
 *   clear
 *   clearcues               (like clear, but keeps zoom / peak cache for region edits)
 *   attrsClear
 *   bufferchanged
 *   addcue <index> <startMs> <endMs> <url-encoded label>
 *   cueattrs <index> <mode> <reverse> <pitch> <warpBeats> <fadeIn> <fadeOut>
 *   cuepitches <index> <count> <p0> <p1> ...  (pitch-pad offsets for the badge)
 *   select <index>          (-1 = none) white frame around the inspected cue
 *   active <index>          (-1 = none)
 *   playhead <ms>           (< 0 = hide)
 */

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 0;

var cues = [];
var attrs = [];            // per-cue inspector attributes for badges
var pitches = [];          // per-cue pitch-pad offsets (multi-pad regions)
var activeIdx = -1;
var selectedIdx = -1;
var playheadMs = -1;

var buf = null;
var peaks = null;          // overview: {min:[], max:[], buckets:n, t0, t1}
var peaksFrames = -1;
var bufferDuration = 0;    // ms
var peaksDetail = null;    // detail peaks for the current view range
var detailKey = '';

var viewStart = 0;         // visible range in ms
var viewEnd = 0;

var N_BUCKETS = 8192;
var DETAIL_BUCKETS = 1024;
var DETAIL_MAX_FRAMES = 1500000; // compute detail peaks if visible range <= ~34 s @44.1 kHz
var MIN_SPAN_MS = 60;      // max zoom-in span
var ZOOM_STEP = 1.25;      // zoom factor per wheel notch

var EDGE_TOL_PX = 6;       // grab radius around a region edge (pixels)
var MIN_DUR_MS = 100;      // minimum region length when dragging (ms)
// Max cursor ids (t_jmouse_cursortype): 1 = arrow, 8 = horizontal resize (<->)
var CURSOR_ARROW = 1;
var CURSOR_RESIZE_LR = 8;
var REGION_COLORS = [
    [0.25, 0.70, 0.95],   // blue
    [0.35, 0.85, 0.55],   // green
    [1.00, 0.65, 0.25],   // orange
    [0.80, 0.50, 1.00],   // violet
    [1.00, 0.45, 0.55],   // red/pink
    [0.30, 0.85, 0.85],   // teal
    [0.95, 0.85, 0.35],   // yellow
    [0.65, 0.75, 1.00]    // light blue
];

var drag = null; // { t0, leftIdx, rightIdx, minT, maxT, curT, moved }
var hoverEdge = false;

// ---------------------------------------------------------------------------
// messages
// ---------------------------------------------------------------------------

function clear() {
    cues = [];
    attrs = [];
    pitches = [];
    activeIdx = -1;
    selectedIdx = -1;
    playheadMs = -1;
    drag = null;
    hoverEdge = false;
    viewStart = 0;
    viewEnd = 0;
    peaksDetail = null;
    detailKey = '';
    mgraphics.redraw();
}

// Region list refresh after an edit in node.script: clears regions/attributes/selection
// but keeps the current zoom range and cached peaks (unlike clear() on a new file).
function clearcues() {
    cues = [];
    attrs = [];
    pitches = [];
    activeIdx = -1;
    selectedIdx = -1;
    playheadMs = -1;
    drag = null;
    hoverEdge = false;
    mgraphics.redraw();
}

function bufferchanged() {
    peaks = null;
    peaksFrames = -1;
    peaksDetail = null;
    detailKey = '';
    mgraphics.redraw();
}

function addcue(idx, startMs, endMs, label) {
    var i = Number(idx);
    var lab = String(label || '');
    try { lab = decodeURIComponent(lab); } catch (e) {}
    cues[i] = { start: Number(startMs), end: Number(endMs), label: lab };
    if (!(viewEnd > viewStart)) {
        viewStart = 0;
        viewEnd = durationMs();
    }
    mgraphics.redraw();
}

function attrsClear() {
    attrs = [];
    pitches = [];
    mgraphics.redraw();
}

function cueattrs(idx, mode, reverse, pitch, warpbeats, fadein, fadeout) {
    var i = Number(idx);
    attrs[i] = {
        mode: String(mode || 'trigger'),
        reverse: !!Number(reverse),
        pitch: Number(pitch) || 0,
        warpBeats: Number(warpbeats) || 0,
        fadeIn: Number(fadein) || 0,
        fadeOut: Number(fadeout) || 0
    };
    mgraphics.redraw();
}

// Pitch-pad offsets for one region: cuepitches <index> <count> <p0> <p1> ...
function cuepitches(idx) {
    var i = Number(idx);
    var count = Number(arguments[1]);
    if (!(count >= 0)) count = 0;
    var arr = [];
    for (var k = 0; k < count && (k + 2) < arguments.length; k++) {
        arr.push(Number(arguments[k + 2]) || 0);
    }
    pitches[i] = arr;
    mgraphics.redraw();
}

function select(idx) {
    selectedIdx = Number(idx);
    mgraphics.redraw();
}

function active(idx) {
    activeIdx = Number(idx);
    mgraphics.redraw();
}

function playhead(ms) {
    playheadMs = Number(ms);
    mgraphics.redraw();
}

// ---------------------------------------------------------------------------
// helpers: time / view mapping
// ---------------------------------------------------------------------------

function fmtTime(ms) {
    var s = Math.max(0, ms / 1000);
    var m = Math.floor(s / 60);
    var r = s - m * 60;
    // Max jsui has no String.prototype.padStart - pad manually
    var rs = ('00000' + r.toFixed(2)).slice(-5);
    return m + ':' + rs;
}

function ensureBuffer() {
    try {
        if (!buf) buf = new Buffer("cueaudio");
        var frames = buf.framecount();
        if (frames !== peaksFrames) {
            peaksFrames = frames;
            bufferDuration = buf.length();
            peaks = null;
            peaksDetail = null;
            detailKey = '';
            viewStart = 0;
            viewEnd = bufferDuration > 0 ? bufferDuration : 0;
        }
    } catch (e) {
        // Buffer API unavailable or buffer not ready yet
    }
}

function durationMs() {
    ensureBuffer();
    if (bufferDuration > 0) return bufferDuration;
    var maxEnd = 0;
    for (var i = 0; i < cues.length; i++) {
        if (cues[i] && cues[i].end > maxEnd) maxEnd = cues[i].end;
    }
    return maxEnd;
}

function ensureView(dur) {
    if (!(viewEnd > viewStart) || viewStart < 0 || viewEnd > dur + 0.5) {
        viewStart = 0;
        viewEnd = dur;
        peaksDetail = null;
        detailKey = '';
    }
}

function msToX(ms) {
    var d = durationMs();
    if (d <= 0) return 0;
    ensureView(d);
    var w = mgraphics.size[0];
    return (ms - viewStart) / (viewEnd - viewStart) * w;
}

function xToMs(x) {
    var d = durationMs();
    if (d <= 0) return 0;
    ensureView(d);
    var w = mgraphics.size[0];
    if (w < 1) return viewStart;
    return viewStart + (Number(x) / w) * (viewEnd - viewStart);
}

// ---------------------------------------------------------------------------
// peaks
// ---------------------------------------------------------------------------

function computePeaks() {
    peaks = null;
    try {
        if (!buf) buf = new Buffer("cueaudio");
        var frames = buf.framecount();
        if (!frames || frames < 4) return;
        var buckets = Math.min(N_BUCKETS, Math.max(64, Math.floor(frames / 2)));
        var mn = new Array(buckets);
        var mx = new Array(buckets);
        for (var i = 0; i < buckets; i++) { mn[i] = 1e9; mx[i] = -1e9; }
        var chunk = 131072;
        var pos = 0;
        while (pos < frames) {
            var cnt = Math.min(chunk, frames - pos);
            var arr = buf.peek(1, pos, cnt); // channel 1
            for (var j = 0; j < cnt; j++) {
                var v = arr[j];
                var b = Math.floor((pos + j) * buckets / frames);
                if (b >= buckets) b = buckets - 1;
                if (v < mn[b]) mn[b] = v;
                if (v > mx[b]) mx[b] = v;
            }
            pos += cnt;
        }
        peaks = {
            min: mn, max: mx, buckets: buckets,
            t0: 0, t1: (bufferDuration > 0 ? bufferDuration : frames),
        };
    } catch (e) {
        peaks = null;
    }
}

function computeRangePeaks(f0, f1, buckets) {
    try {
        if (!buf || f1 - f0 < 2) return null;
        var total = f1 - f0;
        var mn = new Array(buckets);
        var mx = new Array(buckets);
        for (var i = 0; i < buckets; i++) { mn[i] = 1e9; mx[i] = -1e9; }
        var chunk = 131072;
        var pos = f0;
        while (pos < f1) {
            var cnt = Math.min(chunk, f1 - pos);
            var arr = buf.peek(1, pos, cnt);
            for (var j = 0; j < cnt; j++) {
                var v = arr[j];
                var b = Math.floor((pos - f0 + j) * buckets / total);
                if (b >= buckets) b = buckets - 1;
                if (v < mn[b]) mn[b] = v;
                if (v > mx[b]) mx[b] = v;
            }
            pos += cnt;
        }
        var msPerFrame = peaksFrames > 0 ? (bufferDuration / peaksFrames) : 0;
        return { min: mn, max: mx, buckets: buckets, t0: f0 * msPerFrame, t1: f1 * msPerFrame };
    } catch (e) {
        return null;
    }
}

// ---------------------------------------------------------------------------
// mouse: hover cursor, click to play, drag edges, ctrl+wheel zoom
// ---------------------------------------------------------------------------

function findBoundaryAt(x) {
    var w = mgraphics.size[0];
    if (w < 2) return null;
    var dur = durationMs();
    if (dur <= 0) return null;
    ensureView(dur);
    var best = null;
    var bestDist = EDGE_TOL_PX + 0.001;
    for (var i = 0; i < cues.length; i++) {
        var c = cues[i];
        if (!c) continue;
        var d = Math.abs(x - msToX(c.start));
        if (d < bestDist) { bestDist = d; best = c.start; }
        d = Math.abs(x - msToX(c.end));
        if (d < bestDist) { bestDist = d; best = c.end; }
    }
    return best;
}

function applyCursor(ctx, n) {
    try {
        if (ctx && typeof ctx.setcursor === 'function') ctx.setcursor(n);
    } catch (e) {}
}

// hover: change cursor to <-> over a draggable region edge, arrow elsewhere
function setHover(x, ctx) {
    var over = (findBoundaryAt(Number(x)) !== null);
    if (over !== hoverEdge) {
        hoverEdge = over;
        applyCursor(ctx, over ? CURSOR_RESIZE_LR : CURSOR_ARROW);
    }
}

function onidle(x, y, button, mod1, shift, caps, opt, mod2) {
    if (drag) return;
    setHover(x, this);
}

function onidleout(x, y, button, mod1, shift, caps, opt, mod2) {
    if (hoverEdge) {
        hoverEdge = false;
        applyCursor(this, CURSOR_ARROW);
    }
}

function startDrag(t0) {
    var eps = 0.5; // ms tolerance for a shared boundary
    var leftIdx = -1, rightIdx = -1;
    for (var i = 0; i < cues.length; i++) {
        if (!cues[i]) continue;
        if (leftIdx < 0 && Math.abs(cues[i].end - t0) <= eps) leftIdx = i;
        if (rightIdx < 0 && Math.abs(cues[i].start - t0) <= eps) rightIdx = i;
    }
    if (leftIdx < 0 && rightIdx < 0) return null;
    var minT = 0, maxT = durationMs();
    if (leftIdx >= 0) minT = cues[leftIdx].start + MIN_DUR_MS;
    if (rightIdx >= 0) maxT = cues[rightIdx].end - MIN_DUR_MS;
    if (maxT < minT) return null;
    return { t0: t0, leftIdx: leftIdx, rightIdx: rightIdx, minT: minT, maxT: maxT, curT: t0, moved: false };
}

function updateDrag(x) {
    if (!drag) return;
    var w = mgraphics.size[0];
    if (w < 2) return;
    var xf = Number(x);
    if (xf < 0) xf = 0;
    if (xf > w) xf = w;
    var t = xToMs(xf);
    if (t < drag.minT) t = drag.minT;
    if (t > drag.maxT) t = drag.maxT;
    drag.curT = t;
    if (Math.abs(t - drag.t0) > 0.25) drag.moved = true;
    if (drag.leftIdx >= 0 && cues[drag.leftIdx]) cues[drag.leftIdx].end = t;
    if (drag.rightIdx >= 0 && cues[drag.rightIdx]) cues[drag.rightIdx].start = t;
    mgraphics.redraw();
}

function finalizeDrag() {
    if (!drag) return;
    var d = drag;
    drag = null;
    mgraphics.redraw();
    if (d.moved) {
        if (d.leftIdx >= 0 && cues[d.leftIdx]) {
            outlet(0, 'moved', d.leftIdx, cues[d.leftIdx].start, cues[d.leftIdx].end);
        }
        if (d.rightIdx >= 0 && d.rightIdx !== d.leftIdx && cues[d.rightIdx]) {
            outlet(0, 'moved', d.rightIdx, cues[d.rightIdx].start, cues[d.rightIdx].end);
        }
    } else {
        // simple click on a boundary (no drag): select + play the region on the right, else on the left
        var ci = d.rightIdx >= 0 ? d.rightIdx : d.leftIdx;
        if (ci >= 0 && cues[ci]) {
            outlet(0, 'select', ci);
            outlet(0, 'click', ci);
        }
    }
}

// mouse down: on an edge -> start dragging; inside a region -> play it
function onclick(x, y, button, mod1) {
    drag = null;
    var xf = Number(x);
    var b = findBoundaryAt(xf);
    if (b !== null) {
        drag = startDrag(b);
        if (drag) {
            hoverEdge = true;
            applyCursor(this, CURSOR_RESIZE_LR);
            var si = drag.rightIdx >= 0 ? drag.rightIdx : drag.leftIdx;
            if (si >= 0 && cues[si]) outlet(0, 'select', si);
            mgraphics.redraw();
            return;
        }
    }
    var w = mgraphics.size[0];
    if (w < 2) return;
    var dur = durationMs();
    if (dur <= 0) return;
    ensureView(dur);
    var xc = Math.max(0, Math.min(w, xf));
    var t = xToMs(xc);
    for (var i = 0; i < cues.length; i++) {
        var c = cues[i];
        if (!c) continue;
        if (t >= c.start && t < c.end) {
            outlet(0, 'select', i);
            outlet(0, 'click', i);
            return;
        }
    }
}

// double-click: Simpler-style region editing directly on the waveform.
// jsui signature: ondblclick(x, y, button, cmd, shift, capslock, option, ctrl)
function ondblclick(x, y, button, cmd, shift, capslock, option, ctrl) {
    var w = mgraphics.size[0];
    if (w < 2) return;
    var dur = durationMs();
    if (dur <= 0) return;
    ensureView(dur);
    var xf = Number(x);
    if (!(xf >= 0)) xf = 0; // also handles NaN
    if (xf > w) xf = w;
    drag = null;
    var t = xToMs(xf);
    var hitIdx = -1;
    for (var i = 0; i < cues.length; i++) {
        var c = cues[i];
        if (!c) continue;
        if (t >= c.start && t < c.end) { hitIdx = i; break; }
    }
    // Alt/Option + double-click inside a region: delete the whole region
    if (Number(option)) {
        if (hitIdx >= 0 && cues[hitIdx]) outlet(0, 'delregion', hitIdx);
        return;
    }
    // double-click on an existing edge: merge adjacent regions (node verifies adjacency)
    var b = findBoundaryAt(xf);
    if (b !== null) {
        outlet(0, 'delboundary', b);
        return;
    }
    // double-click inside a region or in a gap: split / create region at this time
    outlet(0, 'addregion', t);
}

// mouse drag / release: jsui calls ondrag with button=1 while dragging, button=0 on release
function ondrag(x, y, button, mod1) {
    if (!drag) return;
    var xf = Number(x);
    if (button) {
        updateDrag(xf);
        applyCursor(this, CURSOR_RESIZE_LR);
    } else {
        updateDrag(xf);
        finalizeDrag();
        setHover(xf, this);
    }
}

// Ctrl + wheel: zoom around mouse (like Ableton Sampler); wheel: pan when zoomed in
function onwheel(x, y, scrollx, scrolly, mod1, shift, caps, opt, mod2) {
    var w = mgraphics.size[0];
    var dur = durationMs();
    if (w < 2 || dur <= 0) return;
    ensureView(dur);
    var ctrl = (Number(mod1) || Number(mod2)) ? 1 : 0;
    var dy = Number(scrolly) || 0;
    var dx = Number(scrollx) || 0;
    var delta = Math.abs(dy) >= Math.abs(dx) ? dy : dx;
    if (!delta) return;
    var steps = Math.max(1, Math.min(12, Math.abs(delta)));
    var span = viewEnd - viewStart;
    if (ctrl) {
        // wheel up (delta > 0) = zoom in (smaller span), wheel down = zoom out
        var factor = Math.pow(ZOOM_STEP, delta > 0 ? -steps : steps);
        var newSpan = span * factor;
        if (newSpan < MIN_SPAN_MS) newSpan = Math.min(dur, MIN_SPAN_MS);
        if (newSpan > dur) newSpan = dur;
        var xf = Number(x);
        if (xf < 0) xf = 0;
        if (xf > w) xf = w;
        var ratio = xf / w;
        var tMouse = viewStart + ratio * span;
        var ns = tMouse - ratio * newSpan;
        if (ns < 0) ns = 0;
        if (ns + newSpan > dur) ns = dur - newSpan;
        viewStart = ns;
        viewEnd = ns + newSpan;
    } else {
        if (span >= dur - 0.5) return;
        var step = (delta > 0 ? -1 : 1) * span * 0.1 * steps;
        var ns2 = viewStart + step;
        if (ns2 < 0) ns2 = 0;
        if (ns2 + span > dur) ns2 = dur - span;
        viewStart = ns2;
        viewEnd = ns2 + span;
    }
    peaksDetail = null;
    detailKey = '';
    mgraphics.redraw();
}

// ---------------------------------------------------------------------------
// painting
// ---------------------------------------------------------------------------

function paint() {
    var sz = mgraphics.size;
    var w = sz[0];
    var h = sz[1];
    if (w < 2 || h < 2) return;

    mgraphics.relative_coords = 0;

    // background
    mgraphics.set_source_rgba(0.07, 0.07, 0.07, 1.0);
    mgraphics.rectangle(0, 0, w, h);
    mgraphics.fill();

    ensureBuffer();
    var dur = durationMs();

    if (dur <= 0) {
        mgraphics.select_font_face("Arial", "bold");
        mgraphics.set_font_size(11);
        mgraphics.set_source_rgba(0.55, 0.55, 0.55, 1.0);
        mgraphics.move_to(12, h / 2 + 4);
        mgraphics.show_text("Drop a WAV file with cue markers here");
        return;
    }

    ensureView(dur);
    var span = viewEnd - viewStart;

    // ---- waveform (no grid, no ruler, no ticks) ----
    if (!peaks && peaksFrames > 4) computePeaks();

    var p = null;
    if (peaksFrames > 4 && bufferDuration > 0) {
        var srEst = peaksFrames / (bufferDuration / 1000);
        var f0 = Math.max(0, Math.floor(viewStart / 1000 * srEst));
        var f1 = Math.min(peaksFrames, Math.ceil(viewEnd / 1000 * srEst));
        if (f1 > f0 && (f1 - f0) <= DETAIL_MAX_FRAMES && (f1 - f0) < peaksFrames * 0.95) {
            var key = f0 + ':' + f1;
            if (!peaksDetail || detailKey !== key) {
                peaksDetail = computeRangePeaks(f0, f1, DETAIL_BUCKETS);
                detailKey = key;
            }
            p = peaksDetail;
        } else {
            p = peaks;
        }
    }

    if (p) {
        var mid = h * 0.5;
        var amp = h * 0.44;
        var pspan = p.t1 - p.t0;
        if (pspan <= 0) pspan = 1;
        mgraphics.set_source_rgba(0.55, 0.75, 1.0, 0.85);
        mgraphics.set_line_width(1.0);
        for (var x = 0; x < w; x++) {
            var ta = viewStart + (x / w) * span;
            var tb = viewStart + ((x + 1) / w) * span;
            var b0 = Math.floor((ta - p.t0) / pspan * p.buckets);
            var b1 = Math.ceil((tb - p.t0) / pspan * p.buckets);
            if (b0 < 0) b0 = 0;
            if (b1 > p.buckets) b1 = p.buckets;
            if (b1 <= b0) b1 = b0 + 1;
            var lo = 1e9, hi = -1e9;
            for (var b = b0; b < b1 && b < p.buckets; b++) {
                if (p.min[b] < lo) lo = p.min[b];
                if (p.max[b] > hi) hi = p.max[b];
            }
            if (lo > hi) continue;
            var y0 = mid - hi * amp;
            var y1 = mid - lo * amp;
            if (y1 - y0 < 1.0) y1 = y0 + 1.0;
            mgraphics.move_to(x + 0.5, y0);
            mgraphics.line_to(x + 0.5, y1);
        }
        mgraphics.stroke();
    }

    // ---- cue regions (always visible, even when not playing) ----
    mgraphics.select_font_face("Arial", "bold");
    mgraphics.set_font_size(9.0);
    for (var i = 0; i < cues.length; i++) {
        var c = cues[i];
        if (!c) continue;
        var xs = msToX(c.start);
        var xe = msToX(c.end);
        if (xe < 0 || xs > w) continue;
        var x0 = Math.max(0, xs);
        var x1 = Math.min(w, xe);
        var rw = Math.max(1.0, x1 - x0);
        var isActive = (i === activeIdx);
        var col = REGION_COLORS[i % REGION_COLORS.length];

        // translucent fill
        mgraphics.set_source_rgba(col[0], col[1], col[2], isActive ? 0.42 : 0.16);
        mgraphics.rectangle(x0, 0, rw, h);
        mgraphics.fill();

        // region edges (only when inside the visible range)
        mgraphics.set_source_rgba(col[0], col[1], col[2], isActive ? 1.0 : 0.70);
        if (xs >= 0 && xs <= w - 1.5) {
            mgraphics.rectangle(xs, 0, 1.5, h);
            mgraphics.fill();
        }
        if (xe >= 1.0 && xe <= w && rw > 2.0) {
            mgraphics.rectangle(xe - 1.0, 0, 1.0, h);
            mgraphics.fill();
        }

        // label inside region (if it fits in the visible part)
        var tw = mgraphics.text_measure(c.label)[0];
        if (rw > tw + 8) {
            mgraphics.set_source_rgba(1.0, 1.0, 1.0, isActive ? 1.0 : 0.85);
            mgraphics.move_to(x0 + 4, 11);
            mgraphics.show_text(c.label);
        }

        // selection frame (cue shown in the inspector)
        if (i === selectedIdx) {
            mgraphics.set_source_rgba(1.0, 1.0, 1.0, 0.92);
            mgraphics.set_line_width(2.0);
            mgraphics.rectangle(x0 + 1.5, 1.5, Math.max(1.0, rw - 3.0), Math.max(1.0, h - 3.0));
            mgraphics.stroke();
        }

        // attribute badges (bottom-left inside the region); multi-pad regions show
        // their pitch list when it fits, otherwise a compact P×N badge
        var at = attrs[i];
        var plist = pitches[i];
        if (!plist || !plist.length) plist = (at && at.pitch) ? [at.pitch] : [];
        if (rw > 26) {
            mgraphics.select_font_face("Arial", "bold");
            mgraphics.set_font_size(8.0);
            var head = [];
            if (at) {
                if (at.mode === 'gate') head.push('GATE');
                if (at.reverse) head.push('REV');
            }
            var tail = (at && at.warpBeats > 0) ? ['W' + at.warpBeats] : [];
            var pLong = '', pShort = '';
            if (plist.length > 1) {
                var offs = [];
                for (var pk = 0; pk < plist.length && pk < 6; pk++) {
                    var pv = Number(plist[pk]) || 0;
                    offs.push((pv > 0 ? '+' : '') + pv);
                }
                pLong = 'P' + plist.length + ': ' + offs.join(' ') + (plist.length > 6 ? ' ...' : '');
                pShort = 'P' + String.fromCharCode(215) + plist.length;
            } else if (plist.length === 1 && Number(plist[0])) {
                var pv1 = Number(plist[0]) || 0;
                pLong = pShort = (pv1 > 0 ? '+' : '') + pv1 + 'st';
            }
            var btxt = '';
            if (pLong) {
                var cand = head.concat([pLong], tail).join(' ');
                if (rw > mgraphics.text_measure(cand)[0] + 8) btxt = cand;
                else {
                    var cand2 = head.concat([pShort], tail).join(' ');
                    if (rw > mgraphics.text_measure(cand2)[0] + 8) btxt = cand2;
                    else {
                        var cand3 = head.concat(tail).join(' ');
                        if (cand3 && rw > mgraphics.text_measure(cand3)[0] + 8) btxt = cand3;
                    }
                }
            } else {
                var cand4 = head.concat(tail).join(' ');
                if (cand4 && rw > mgraphics.text_measure(cand4)[0] + 8) btxt = cand4;
            }
            if (btxt) {
                mgraphics.set_source_rgba(1.0, 0.88, 0.45, 0.95);
                mgraphics.move_to(x0 + 4, h - 4);
                mgraphics.show_text(btxt);
            }
            mgraphics.select_font_face("Arial", "bold");
            mgraphics.set_font_size(9.0);
        }
    }

    // ---- playhead ----
    if (playheadMs >= 0) {
        var px = msToX(playheadMs);
        if (px >= 0 && px <= w - 1) {
            mgraphics.set_source_rgba(1.0, 0.95, 0.45, 1.0);
            mgraphics.set_line_width(2.0);
            mgraphics.move_to(px, 0);
            mgraphics.line_to(px, h);
            mgraphics.stroke();
        }
    }

    // ---- dragged marker boundary ----
    if (drag) {
        var dx = msToX(drag.curT);
        if (dx >= 0 && dx <= w - 1) {
            mgraphics.set_source_rgba(1.0, 1.0, 1.0, 0.95);
            mgraphics.set_line_width(3.0);
            mgraphics.move_to(dx, 0);
            mgraphics.line_to(dx, h);
            mgraphics.stroke();

            // time label next to the dragged line
            var txt = fmtTime(drag.curT);
            mgraphics.select_font_face("Consolas", "bold");
            mgraphics.set_font_size(10.0);
            var tw2 = mgraphics.text_measure(txt)[0];
            var tx = dx + 5;
            if (tx + tw2 + 6 > w) tx = dx - tw2 - 7;
            if (tx < 2) tx = 2;
            mgraphics.set_source_rgba(0.0, 0.0, 0.0, 0.85);
            mgraphics.rectangle(tx - 3, 2, tw2 + 6, 14);
            mgraphics.fill();
            mgraphics.set_source_rgba(1.0, 1.0, 1.0, 1.0);
            mgraphics.move_to(tx, 13);
            mgraphics.show_text(txt);
        }
    }

    // ---- zoom indicator (only when zoomed in) ----
    if (span < dur - 1) {
        var ztxt = fmtTime(viewStart) + ' - ' + fmtTime(viewEnd) + '  x' + (dur / span).toFixed(1);
        mgraphics.select_font_face("Consolas", "bold");
        mgraphics.set_font_size(9.0);
        var zw = mgraphics.text_measure(ztxt)[0];
        var zx = w - zw - 6;
        var zy = h - 5;
        mgraphics.set_source_rgba(0.0, 0.0, 0.0, 0.75);
        mgraphics.rectangle(zx - 3, zy - 11, zw + 6, 13);
        mgraphics.fill();
        mgraphics.set_source_rgba(0.9, 0.9, 0.9, 1.0);
        mgraphics.move_to(zx, zy);
        mgraphics.show_text(ztxt);
    }
}
