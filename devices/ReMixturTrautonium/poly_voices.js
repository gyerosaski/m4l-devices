// ReMixturTrautonium: alokacja 2 glosow + tryby gry (Polifonia 2 / Legato / Mono) + priorytet mono.
// Wejscie: listy [pitch, velocity] z midiparse (velocity 0 = note-off),
//          komunikaty "playmode N" (0/1/2) oraz "monoprio N" (0 Off, 1 Low, 2 High, 3 Last).
// Wyjscia:
//   0 = komunikaty do gen~: "v1pitch N", "v1vel N", "v1gate 0/1", "v1trig 0/1" (i analogicznie v2...)
//   1 = komunikaty do jsui: "pitch N", "gate 0/1" (panel Stan)
autowatch = 1;
inlets = 1;
outlets = 2;

var mode = 0;                  // 0 = Polifonia 2, 1 = Legato, 2 = Mono
var priority = 3;              // 0 = Off, 1 = Low, 2 = High, 3 = Last
var retrigOn = 0;                // Retrigger w Legato (0/1)
var vpitch = [60, 60];
var vactive = [0, 0];
var vorder = [0, 0];
var order = 0;
var trigState = [0, 0];        // naprzemiennie 0/1 - kazda zmiana = retrigger obwiedni w gen~
var held = [];                 // [{pitch, vel}] w kolejnosci nacisniecia

function list(pitch, vel) {
	pitch = Math.round(Number(pitch));
	vel = Math.round(Number(vel));
	if (isNaN(pitch) || isNaN(vel)) return;
	if (vel > 0) noteOn(pitch, vel);
	else noteOff(pitch);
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

function disp(pitch, gate) {
	outlet(1, "pitch", pitch);
	outlet(1, "gate", gate);
}

function trig(vi) {
	trigState[vi] = 1 - trigState[vi];
	send(vi, "trig", trigState[vi]);
}

function removeHeld(pitch) {
	for (var i = held.length - 1; i >= 0; i--) {
		if (held[i].pitch === pitch) {
			held.splice(i, 1);
			return;
		}
	}
}

function addHeld(pitch, vel) {
	removeHeld(pitch);
	held.push({ pitch: pitch, vel: vel });
}

// Wybor nuty z listy trzymanych wg priorytetu mono (Off/Low/High/Last)
function pickHeld() {
	if (held.length === 0) return null;
	if (priority === 1) {
		var low = held[0];
		for (var i = 1; i < held.length; i++) if (held[i].pitch < low.pitch) low = held[i];
		return low;
	}
	if (priority === 2) {
		var high = held[0];
		for (var i = 1; i < held.length; i++) if (held[i].pitch > high.pitch) high = held[i];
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

function noteOn(pitch, vel) {
	var had = held.length;
	addHeld(pitch, vel);
	if (mode === 0) {
		// Polifonia 2: ten sam pitch -> ten glos; wolny glos; inaczej najstarszy
		var vi = -1;
		for (var i = 0; i < 2; i++) {
			if (vactive[i] && vpitch[i] === pitch) { vi = i; break; }
		}
		if (vi < 0) {
			for (var i = 0; i < 2; i++) {
				if (!vactive[i]) { vi = i; break; }
			}
		}
		if (vi < 0) vi = (vorder[0] <= vorder[1]) ? 0 : 1;
		vpitch[vi] = pitch;
		vactive[vi] = 1;
		vorder[vi] = ++order;
		send(vi, "pitch", pitch);
		send(vi, "vel", vel);
		send(vi, "gate", 1);
		trig(vi);
		disp(pitch, 1);
	} else {
		// Legato (1) / Mono (2): jeden glos z priorytetem mono
		var target = pickHeld();
		if (!target) return;
		var first = (had === 0) || !vactive[0];
		var changed = (vpitch[0] !== target.pitch);
		vpitch[0] = target.pitch;
		vactive[0] = 1;
		vorder[0] = ++order;
		if (first) {
			send(0, "pitch", target.pitch);
			send(0, "vel", target.vel);
			send(0, "gate", 1);
			trig(0);
		} else if (mode === 2) {
			// Mono: kazda nowa nuta ponownie uruchamia atak
			send(0, "pitch", target.pitch);
			send(0, "vel", target.vel);
			trig(0);
		} else if (changed) {
			// Legato: nakladana nuta zmienia tylko wysokosc; Retrigger (opcjonalnie) ponawia atak
			send(0, "pitch", target.pitch);
			if (retrigOn) { send(0, "vel", target.vel); trig(0); }
		}
		disp(target.pitch, 1);
	}
}

function noteOff(pitch) {
	removeHeld(pitch);
	if (mode === 0) {
		for (var i = 0; i < 2; i++) {
			if (vactive[i] && vpitch[i] === pitch) {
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
			if (target && target.pitch !== vpitch[0]) {
				vpitch[0] = target.pitch;
				send(0, "pitch", target.pitch);
				send(0, "vel", target.vel);
				if (mode === 2) trig(0);
			}
			if (target) disp(target.pitch, 1);
		}
	}
}
