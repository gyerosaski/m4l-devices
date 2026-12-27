// NeuTrautonium: alokacja 2 glosow + tryby gry (Polifonia 2 / Legato / Mono).
// Wejscie: listy [pitch, velocity] z midiparse (velocity 0 = note-off) oraz komunikat "playmode N".
// Wyjscia:
//   0 = komunikaty do gen~: "v1pitch N", "v1vel N", "v1gate 0/1", "v1trig 0/1" (i analogicznie v2...)
//   1 = komunikaty do jsui: "pitch N", "gate 0/1" (panel Stan)
autowatch = 1;
inlets = 1;
outlets = 2;

var mode = 0;                  // 0 = Polifonia 2, 1 = Legato, 2 = Mono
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
	} else if (mode === 1) {
		// Legato: 1 glos; pierwsza nuta atakuje, nakladana zmienia tylko wysokosc
		if (had === 0) {
			vpitch[0] = pitch;
			vactive[0] = 1;
			vorder[0] = ++order;
			send(0, "pitch", pitch);
			send(0, "vel", vel);
			send(0, "gate", 1);
			trig(0);
		} else {
			vpitch[0] = pitch;
			vactive[0] = 1;
			send(0, "pitch", pitch);
		}
		disp(pitch, 1);
	} else {
		// Mono: 1 glos; kazda nowa nuta ponownie uruchamia atak
		vpitch[0] = pitch;
		vactive[0] = 1;
		vorder[0] = ++order;
		send(0, "pitch", pitch);
		send(0, "vel", vel);
		send(0, "gate", 1);
		trig(0);
		disp(pitch, 1);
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
		} else if (vpitch[0] === pitch) {
			// wracamy do ostatnio trzymanej nuty
			var fb = held[held.length - 1];
			vpitch[0] = fb.pitch;
			send(0, "pitch", fb.pitch);
			if (mode === 2) {
				send(0, "vel", fb.vel);
				trig(0);
			}
			disp(fb.pitch, 1);
		} else {
			disp(vpitch[0], 1);
		}
	}
}
