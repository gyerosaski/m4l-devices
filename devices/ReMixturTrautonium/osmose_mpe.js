// Osmose / MPE + kontrolery: lekki parser surowych bajtow MIDI (z obiektu midiin).
// Wyjscia:
//   0 = pitch bend kanalu 1 / master (legacy, -1..1)            -> mbend
//   1 = channel pressure kanalu 1 / master (0..1)               -> mpress
//   2 = CC74 kanalu 1 / master (0..1)                           -> mslide
//   3 = CC1  Mod Wheel (0..1, dowolny kanal)
//   4 = CC2  Breath (0..1)
//   5 = CC4  Foot pedal (0..1)
//   6 = CC11 Expression (0..1)
//   7 = CC16 Touche os 1 / dol (0..1)
//   8 = CC17 Touche os 2 / gora (0..1)
//   9 = CC18 Touche os 3 / lewo (0..1)
//  10 = CC19 Touche os 4 / prawo (0..1)
//  11 = nuta do poly_voices.js: "note <pitch> <vel> <kanal 0..15>"
//  12 = ekspresja per kanal MPE do poly_voices.js:
//       "mpe <kanal 0..15> <bend -1..1> <press 0..1> <slide 0..1>"
//  13 = channel pressure aktywnej nuty (dowolny kanal, 0..1)    -> mafter (S/R)
//  14 = CC74 aktywnej nuty (dowolny kanal, 0..1)                -> mcc74 (S/R)
//
// MPE per glos: kanal 1 MIDI (indeks 0) jest kanalem master / legacy (globalne
// mbend/mpress/mslide - zachowanie jak v1.1 dla zwyklego MIDI i Osmose
// "legacy single-channel"). Kanaly 2..16 (indeks 1..15) to kanaly per-nutowe MPE:
// kazda nuta ma wlasny bend/pressure/slide przekazywany do poly_voices.js, a dalej
// per glos do gen~. Na note-on kanalu MPE stan ekspresji wraca do wartosci
// neutralnych (bend 0, press 1, slide 0.5). Outlety 13/14 (zrodla S/R) dalej
// dotycza aktywnej nuty (ostatnio nacisnietej), dowolny kanal.
autowatch = 1;
inlets = 1;
outlets = 15;

var status = 0;
var d0 = -1;
var activeCh = -1;
var held = [];                  // [{pitch, ch}] w kolejnosci nacisniecia

var NCH = 16;
var chBend = [], chPress = [], chSlide = [];
for (var i = 0; i < NCH; i++) {
	chBend[i] = 0;
	chPress[i] = 1;
	chSlide[i] = 0.5;
}

function msg_int(b) {
	b = b & 0xFF;
	if (b >= 0xF8) return;               // realtime (clock, active sensing itp.)
	if (b & 0x80) {                      // status byte
		status = b;
		d0 = -1;
		return;
	}
	if (!status) return;
	var type = status & 0xF0;
	if (type === 0xC0 || type === 0xD0) {
		// 1 bajt danych: program change / channel pressure
		process(status, b, 0);
		return;
	}
	if (type === 0x80 || type === 0x90 || type === 0xA0 || type === 0xB0 || type === 0xE0) {
		if (d0 < 0) { d0 = b; return; }
		process(status, d0, b);
		d0 = -1;
	}
	// pozostale komunikaty systemowe (F0..F7) ignorujemy
}

function addHeld(pitch, ch) {
	for (var i = 0; i < held.length; i++) {
		if (held[i].pitch === pitch && held[i].ch === ch) {
			held.splice(i, 1);
			break;
		}
	}
	held.push({ pitch: pitch, ch: ch });
}

function removeHeld(pitch, ch) {
	for (var i = held.length - 1; i >= 0; i--) {
		if (held[i].pitch === pitch && held[i].ch === ch) {
			held.splice(i, 1);
			return;
		}
	}
}

function resetChannel(ch) {
	chBend[ch] = 0;
	chPress[ch] = 1;
	chSlide[ch] = 0.5;
	outlet(12, "mpe", ch, chBend[ch], chPress[ch], chSlide[ch]);
}

function noteOff(pitch, ch) {
	removeHeld(pitch, ch);
	outlet(11, "note", pitch, 0, ch);
	if (ch === 0) outlet(0, 0);          // master/legacy: zwolnienie nuty wraca do srodka
	if (ch === activeCh && held.length > 0) {
		activeCh = held[held.length - 1].ch;
	}
}

function process(st, a, b) {
	var type = st & 0xF0;
	var ch = st & 0x0F;
	if (type === 0x90) {                 // note on (velocity 0 = note off)
		if (b > 0) {
			activeCh = ch;
			addHeld(a, ch);
			resetChannel(ch);
			outlet(11, "note", a, b, ch);
			if (ch === 0) outlet(0, 0);  // legacy: nowa nuta kanalu 1 startuje od srodka
		} else {
			noteOff(a, ch);
		}
	} else if (type === 0x80) {          // note off
		noteOff(a, ch);
	} else if (type === 0xE0) {          // pitch bend (14 bit): a = LSB, b = MSB
		var raw = ((b & 0x7F) << 7) | (a & 0x7F);
		var bend = (raw - 8192) / 8192;
		chBend[ch] = bend;
		outlet(12, "mpe", ch, chBend[ch], chPress[ch], chSlide[ch]);
		if (ch === 0) outlet(0, bend);
	} else if (type === 0xD0) {          // channel pressure (MPE Press / Aftertouch)
		var press = a / 127;
		chPress[ch] = press;
		outlet(12, "mpe", ch, chBend[ch], chPress[ch], chSlide[ch]);
		if (ch === 0) outlet(1, press);
		if (ch === activeCh) outlet(13, press);
	} else if (type === 0xB0) {          // CC
		var val = b / 127;
		if (a === 74) {                  // MPE Slide / Timbre
			chSlide[ch] = val;
			outlet(12, "mpe", ch, chBend[ch], chPress[ch], chSlide[ch]);
			if (ch === 0) outlet(2, val);
			if (ch === activeCh) outlet(14, val);
		}
		if (a === 1) outlet(3, val);                        // Mod Wheel
		else if (a === 2) outlet(4, val);                   // Breath
		else if (a === 4) outlet(5, val);                   // Foot pedal
		else if (a === 11) outlet(6, val);                  // Expression
		else if (a === 16) outlet(7, val);                  // Touche dol
		else if (a === 17) outlet(8, val);                  // Touche gora
		else if (a === 18) outlet(9, val);                  // Touche lewo
		else if (a === 19) outlet(10, val);                 // Touche prawo
	}
}
