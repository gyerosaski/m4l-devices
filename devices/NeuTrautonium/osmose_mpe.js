// Osmose / MPE + kontrolery: lekki parser surowych bajtow MIDI (z obiektu midiin).
// Wyjscia:
//   0 = pitch bend aktywnej nuty (-1..1), tylko kanal aktualnie granej nuty
//   1 = channel pressure aktywnej nuty (0..1)  [Osmose Press / Aftertouch]
//   2 = CC74 (MPE Slide / Timbre) aktywnej nuty (0..1)
//   3 = CC1  Mod Wheel (0..1, dowolny kanal)
//   4 = CC2  Breath (0..1)
//   5 = CC4  Foot pedal (0..1)
//   6 = CC11 Expression (0..1)
//   7 = CC16 Touché os 1 / dol (0..1)
//   8 = CC17 Touché os 2 / gora (0..1)
//   9 = CC18 Touché os 3 / lewo (0..1)
//  10 = CC19 Touché os 4 / prawo (0..1)
// Dzieki temu w trybie MPE Osmose ruch klawisza na boki (pitch bend), Press i Slide
// dzialaja tylko dla aktualnie granej nuty, a CCS z kontrolerow (Touché, Breath, Foot,
// Expression, Mod Wheel) sa przekazywane niezaleznie od kanalu.
autowatch = 1;
inlets = 1;
outlets = 11;

var status = 0;
var d0 = -1;
var activeCh = -1;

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

function process(st, a, b) {
	var type = st & 0xF0;
	var ch = st & 0x0F;
	if (type === 0x90) {                 // note on (velocity 0 = note off)
		if (b > 0) {
			activeCh = ch;
			outlet(0, 0);                // nowa nuta startuje od srodka (bend 0)
		} else if (ch === activeCh) {
			outlet(0, 0);                // zwolnienie aktywnej nuty: wroc do srodka
		}
	} else if (type === 0x80) {          // note off
		if (ch === activeCh) outlet(0, 0);
	} else if (type === 0xE0) {          // pitch bend (14 bit): a = LSB, b = MSB
		if (ch === activeCh) {
			var raw = ((b & 0x7F) << 7) | (a & 0x7F);
			outlet(0, (raw - 8192) / 8192);
		}
	} else if (type === 0xD0) {          // channel pressure (MPE Press / Aftertouch)
		if (ch === activeCh) outlet(1, a / 127);
	} else if (type === 0xB0) {          // CC
		var val = b / 127;
		if (a === 74 && ch === activeCh) outlet(2, val);   // MPE Slide / Timbre
		if (a === 1) outlet(3, val);                        // Mod Wheel
		else if (a === 2) outlet(4, val);                   // Breath
		else if (a === 4) outlet(5, val);                   // Foot pedal
		else if (a === 11) outlet(6, val);                  // Expression
		else if (a === 16) outlet(7, val);                  // Touché dol
		else if (a === 17) outlet(8, val);                  // Touché gora
		else if (a === 18) outlet(9, val);                  // Touché lewo
		else if (a === 19) outlet(10, val);                 // Touché prawo
	}
}
