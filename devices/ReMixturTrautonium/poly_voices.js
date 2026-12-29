// ReMixturTrautonium: alokacja 2 glosow + tryby gry (Polifonia 2 / Legato / Mono) + priorytet mono
// + ekspresja MPE per glos (bend / pressure / slide z kanalu nuty).
// Wejscie (z osmose_mpe.js):
//   "note <pitch> <vel> <kanal 0..15>" (vel 0 = note-off; brak kanalu = 0)
//   "mpe <kanal 0..15> <bend -1..1> <press 0..1> <slide 0..1>"
//   komunikaty "playmode N" (0/1/2), "monoprio N" (0 Off, 1 Low, 2 High, 3 Last), "retrig 0/1".
// Wyjscia:
//   0 = komunikaty do gen~: "v1pitch N", "v1vel N", "v1gate 0/1", "v1trig 0/1",
//       "v1bend X", "v1press X", "v1slide X" (i analogicznie v2...)
//   1 = komunikaty do jsui: "pitch N", "gate 0/1" (panel Stan)
// Kanal 1 MIDI (indeks 0) to kanal master/legacy: per-voice zostaje neutralny
// (bend 0, press 1, slide 0.5), a globalne mbend/mpress/mslide z gen~ dzialaja jak w v1.1.
// Kanaly 2..16 (indeks 1..15) sa routowane per glos (kazdy glos pamieta swoj kanal).
autowatch = 1;
inlets = 1;
outlets = 2;

var mode = 0;                  // 0 = Polifonia 2, 1 = Legato, 2 = Mono
var priority = 3;              // 0 = Off, 1 = Low, 2 = High, 3 = Last
var retrigOn = 0;              // Retrigger w Legato (0/1)
var vpitch = [60, 60];
var vch = [0, 0];              // kanal MIDI (0..15) nuty granej na glosie
var vactive = [0, 0];
var vorder = [0, 0];
var order = 0;
var trigState = [0, 0];        // naprzemiennie 0/1 - kazda zmiana = retrigger obwiedni w gen~
var held = [];                 // [{pitch, vel, ch}] w kolejnosci nacisniecia

var NCH = 16;
var chBend = [], chPress = [], chSlide = [];
for (var i = 0; i < NCH; i++) {
	chBend[i] = 0;
	chPress[i] = 1;
	chSlide[i] = 0.5;
}

function note(pitch, vel, ch) {
	pitch = Math.round(Number(pitch));
	vel = Math.round(Number(vel));
	ch = (ch === undefined) ? 0 : Math.round(Number(ch));
	if (isNaN(pitch) || isNaN(vel)) return;
	if (isNaN(ch) || ch < 0 || ch > 15) ch = 0;
	if (vel > 0) noteOn(pitch, vel, ch);
	else noteOff(pitch, ch);
}

function list(pitch, vel, ch) {
	note(pitch, vel, ch);
}

function mpe(ch, bend, press, slide) {
	ch = Math.round(Number(ch));
	if (isNaN(ch) || ch < 0 || ch > 15) return;
	chBend[ch] = Number(bend);
	chPress[ch] = Number(press);
	chSlide[ch] = Number(slide);
	for (var i = 0; i < 2; i++) {
		if (vactive[i] && vch[i] === ch) sendExpr(i);
	}
}

function playmode(v) {
	v = Math.round(Number(v));
	if (isNaN(v) || v === mode) return;
	mode = v;
	releaseAll();
}

function monoprio(v) {
	v = Math.round(Number(v));
	if (isNaN(v)) return;
	priority = Math.max(0, Math.min(3, v));
}

function retrig(v) {
	retrigOn = (Number(v) > 0.5) ? 1 : 0;
}

function send(vi, key, val) {
	outlet(0, "v" + (vi + 1) + key, val);
}

function exprFor(ch) {
	if (ch <= 0) return [0, 1, 0.5];   // master/legacy: globalne parametry w gen~
	return [chBend[ch], chPress[ch], chSlide[ch]];
}

function sendExpr(vi) {
	var e = exprFor(vch[vi]);
	send(vi, "bend", e[0]);
	send(vi, "press", e[1]);
	send(vi, "slide", e[2]);
}

function disp(pitch, gate) {
	outlet(1, "pitch", pitch);
	outlet(1, "gate", gate);
}

function trig(vi) {
	trigState[vi] = 1 - trigState[vi];
	send(vi, "trig", trigState[vi]);
}

function removeHeld(pitch, ch) {
	for (var i = held.length - 1; i >= 0; i--) {
		if (held[i].pitch === pitch && held[i].ch === ch) {
			held.splice(i, 1);
			return;
		}
	}
}

function addHeld(pitch, vel, ch) {
	removeHeld(pitch, ch);
	held.push({ pitch: pitch, vel: vel, ch: ch });
}

// Wybor nuty z listy trzymanych wg priorytetu mono (Off/Low/High/Last)
function pickHeld() {
	if (held.length === 0) return null;
	if (priority === 1) {
		var low = held[0];
		for (var i = 1; i < held.length; i++) {
			if (held[i].pitch < low.pitch) low = held[i];
		}
		return low;
	}
	if (priority === 2) {
		var high = held[0];
		for (var i = 1; i < held.length; i++) {
			if (held[i].pitch > high.pitch) high = held[i];
		}
		return high;
	}
	// Last (3) oraz Off (0) = ostatnio nacisnieta nuta
	return held[held.length - 1];
}

function releaseAll() {
	for (var i = 0; i < 2; i++) {
		vactive[i] = 0;
		send(i, "gate", 0);
	}
	held = [];
	disp(vpitch[0], 0);
}

function resetChState(ch) {
	chBend[ch] = 0;
	chPress[ch] = 1;
	chSlide[ch] = 0.5;
}

function noteOn(pitch, vel, ch) {
	resetChState(ch);
	var had = held.length;
	addHeld(pitch, vel, ch);
	if (mode === 0) {
		// Polifonia 2: ten sam pitch i kanal -> ten glos; wolny glos; inaczej najstarszy
		var vi = -1;
		for (var i = 0; i < 2; i++) {
			if (vactive[i] && vpitch[i] === pitch && vch[i] === ch) { vi = i; break; }
		}
		if (vi < 0) {
			for (var i = 0; i < 2; i++) {
				if (!vactive[i]) { vi = i; break; }
			}
		}
		if (vi < 0) vi = (vorder[0] <= vorder[1]) ? 0 : 1;
		vpitch[vi] = pitch;
		vch[vi] = ch;
		vactive[vi] = 1;
		vorder[vi] = ++order;
		send(vi, "pitch", pitch);
		send(vi, "vel", vel);
		sendExpr(vi);
		send(vi, "gate", 1);
		trig(vi);
		disp(pitch, 1);
	} else {
		// Legato (1) / Mono (2): jeden glos z priorytetem mono
		var target = pickHeld();
		if (!target) return;
		var first = (had === 0) || !vactive[0];
		var changed = (vpitch[0] !== target.pitch) || (vch[0] !== target.ch);
		vpitch[0] = target.pitch;
		vch[0] = target.ch;
		vactive[0] = 1;
		vorder[0] = ++order;
		if (first) {
			send(0, "pitch", target.pitch);
			send(0, "vel", target.vel);
			sendExpr(0);
			send(0, "gate", 1);
			trig(0);
		} else if (mode === 2) {
			// Mono: kazda nowa nuta ponownie uruchamia atak
			send(0, "pitch", target.pitch);
			send(0, "vel", target.vel);
			sendExpr(0);
			trig(0);
		} else if (changed) {
			// Legato: nakladana nuta zmienia tylko wysokosc (i kanal ekspresji);
			// Retrigger (opcjonalnie) ponawia atak
			send(0, "pitch", target.pitch);
			sendExpr(0);
			if (retrigOn) { send(0, "vel", target.vel); trig(0); }
		}
		disp(target.pitch, 1);
	}
}

function noteOff(pitch, ch) {
	removeHeld(pitch, ch);
	if (mode === 0) {
		for (var i = 0; i < 2; i++) {
			if (vactive[i] && vpitch[i] === pitch && vch[i] === ch) {
				vactive[i] = 0;
				send(i, "gate", 0);
			}
		}
		var any = vactive[0] || vactive[1];
		var lp = pitch;
		if (vactive[0]) lp = vpitch[0];
		if (vactive[1]) lp = vpitch[1];
		disp(lp, any ? 1 : 0);
	} else {
		if (held.length === 0) {
			vactive[0] = 0;
			send(0, "gate", 0);
			disp(pitch, 0);
		} else {
			var target = pickHeld();
			if (target && (target.pitch !== vpitch[0] || target.ch !== vch[0])) {
				vpitch[0] = target.pitch;
				vch[0] = target.ch;
				send(0, "pitch", target.pitch);
				send(0, "vel", target.vel);
				sendExpr(0);
				if (mode === 2) trig(0);
			}
			if (target) disp(target.pitch, 1);
		}
	}
}
