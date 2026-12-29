// Headless test (Node): symulacja osmose_mpe.js + poly_voices.js (Etap 3).
// Sprawdza MPE per glos (2 nuty na roznych kanalach, niezalezny bend/press/slide),
// tryby Polifonia 2 / Legato / Mono, priorytet, retrigger oraz zachowanie legacy
// (kanal 1 = master/globalny, brak MPE). Uruchom: node test_mpe_clock.js
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const DIR = __dirname;
const SRC_OSMOSE = fs.readFileSync(path.join(DIR, "osmose_mpe.js"), "utf8");
const SRC_POLY = fs.readFileSync(path.join(DIR, "poly_voices.js"), "utf8");

function makeSim() {
  const osLog = [];
  const osOut = new Map();
  const polyLog = [];
  const sim = { osLog, osOut, polyLog, os: null, poly: null };

  const polySandbox = {
    outlet: function (idx, ...args) {
      polyLog.push({ idx, args });
    },
  };
  polySandbox.global = polySandbox;
  vm.createContext(polySandbox);
  vm.runInContext(SRC_POLY, polySandbox, { filename: "poly_voices.js" });
  sim.poly = polySandbox;

  const osSandbox = {
    outlet: function (idx, ...args) {
      osLog.push({ idx, args });
      if (!osOut.has(idx)) osOut.set(idx, []);
      osOut.get(idx).push(args);
      if (idx === 11) {
        // "note <pitch> <vel> <ch>"
        polySandbox.note(args[1], args[2], args[3]);
      } else if (idx === 12) {
        // "mpe <ch> <bend> <press> <slide>"
        polySandbox.mpe(args[1], args[2], args[3], args[4]);
      }
    },
  };
  osSandbox.global = osSandbox;
  vm.createContext(osSandbox);
  vm.runInContext(SRC_OSMOSE, osSandbox, { filename: "osmose_mpe.js" });
  sim.os = osSandbox;
  return sim;
}

function send(sim, bytes) {
  for (const b of bytes) sim.os.msg_int(b);
}
function noteOn(sim, ch, pitch, vel) { send(sim, [0x90 | ch, pitch, vel]); }
function noteOff(sim, ch, pitch) { send(sim, [0x80 | ch, pitch, 0]); }
function noteOnVel0(sim, ch, pitch) { send(sim, [0x90 | ch, pitch, 0]); }
function setBend(sim, ch, norm) {
  let raw = Math.round(8192 + norm * 8192);
  if (raw < 0) raw = 0;
  if (raw > 16383) raw = 16383;
  send(sim, [0xE0 | ch, raw & 0x7F, (raw >> 7) & 0x7F]);
}
function setPressure(sim, ch, val) { send(sim, [0xD0 | ch, Math.round(val * 127)]); }
function cc(sim, ch, num, val) { send(sim, [0xB0 | ch, num, val]); }

function polyLast(sim, key) {
  for (let i = sim.polyLog.length - 1; i >= 0; i--) {
    const e = sim.polyLog[i];
    if (e.idx === 0 && e.args[0] === key) return e.args[1];
  }
  return undefined;
}
function osLast(sim, outlet) {
  const list = sim.osOut.get(outlet);
  if (!list || !list.length) return undefined;
  const a = list[list.length - 1];
  return a.length === 1 ? a[0] : a.slice(1);
}
function osCount(sim, outlet) {
  const list = sim.osOut.get(outlet);
  return list ? list.length : 0;
}

let passed = 0;
let failed = 0;
function check(name, cond, detail) {
  if (cond) {
    passed++;
    console.log("PASS " + name + (detail ? " [" + detail + "]" : ""));
  } else {
    failed++;
    console.log("FAIL " + name + (detail ? " [" + detail + "]" : ""));
  }
}
function approx(a, b, eps) {
  return typeof a === "number" && Math.abs(a - b) <= (eps || 1e-6);
}
function near(a, b, eps) {
  return Math.abs(a - b) <= (eps || 1 / 127 + 1e-6);
}

// --- 1. MPE per glos: dwie nuty na roznych kanalach, niezalezny bend/press/slide
{
  const s = makeSim();
  noteOn(s, 1, 60, 100); // kanal MIDI 2 -> glos 1
  check("MPE: glos 1 startuje (pitch 60, gate 1)", polyLast(s, "v1pitch") === 60 && polyLast(s, "v1gate") === 1);
  check("MPE: glos 1 neutralna ekspresja na starcie",
    polyLast(s, "v1bend") === 0 && polyLast(s, "v1press") === 1 && polyLast(s, "v1slide") === 0.5);
  noteOn(s, 2, 64, 90); // kanal MIDI 3 -> glos 2
  check("MPE: glos 2 startuje (pitch 64, gate 1)", polyLast(s, "v2pitch") === 64 && polyLast(s, "v2gate") === 1);
  check("MPE: glos 2 neutralna ekspresja na starcie",
    polyLast(s, "v2bend") === 0 && polyLast(s, "v2press") === 1 && polyLast(s, "v2slide") === 0.5);

  setBend(s, 1, 0.5);
  check("MPE: bend kanalu 2 trafia tylko do glosu 1", approx(polyLast(s, "v1bend"), 0.5) && polyLast(s, "v2bend") === 0,
    "v1bend=" + polyLast(s, "v1bend") + " v2bend=" + polyLast(s, "v2bend"));
  check("MPE: bend kanalu 2 nie rusza globalnego mbend (kanal 1)", osCount(s, 0) === 0);
  setBend(s, 2, -0.25);
  check("MPE: bend kanalu 3 trafia tylko do glosu 2",
    approx(polyLast(s, "v2bend"), -0.25) && approx(polyLast(s, "v1bend"), 0.5));

  setPressure(s, 1, 0.25);
  check("MPE: pressure kanalu 2 trafia tylko do glosu 1", near(polyLast(s, "v1press"), 0.25) && polyLast(s, "v2press") === 1);
  const before13 = osCount(s, 13);
  check("MPE: pressure nieaktywnej nuty (starszej) nie zmienia zrodla S/R mafter", before13 === 0,
    "osCount13=" + before13);
  setPressure(s, 2, 0.75);
  check("MPE: pressure kanalu 3 trafia tylko do glosu 2",
    near(polyLast(s, "v2press"), 0.75) && near(polyLast(s, "v1press"), 0.25),
    "v2press=" + polyLast(s, "v2press"));
  check("MPE: pressure aktywnej nuty (kanal 3) trafia do mafter (S/R)", near(osLast(s, 13), 0.75));

  cc(s, 1, 74, 127);
  check("MPE: slide (CC74) kanalu 2 trafia tylko do glosu 1", approx(polyLast(s, "v1slide"), 1) && polyLast(s, "v2slide") === 0.5);
  const before14 = osCount(s, 14);
  check("MPE: CC74 nieaktywnej nuty nie zmienia mcc74", before14 === 0, "osCount14=" + before14);
  cc(s, 2, 74, 0);
  check("MPE: slide (CC74) kanalu 3 trafia tylko do glosu 2", polyLast(s, "v2slide") === 0 && approx(polyLast(s, "v1slide"), 1));
  check("MPE: CC74 aktywnej nuty trafia do mcc74 (S/R)", osLast(s, 14) === 0);

  noteOff(s, 1, 60);
  check("MPE: note-off kanalu 2 zamyka tylko glos 1", polyLast(s, "v1gate") === 0 && polyLast(s, "v2gate") === 1);
  noteOff(s, 2, 64);
  check("MPE: note-off kanalu 3 zamyka glos 2", polyLast(s, "v2gate") === 0);
}

// --- 2. Reset ekspresji na nowa nute na tym samym kanale MPE + voice stealing
{
  const s = makeSim();
  noteOn(s, 1, 60, 100);
  setBend(s, 1, 0.5);
  setPressure(s, 1, 0.25);
  cc(s, 1, 74, 127);
  noteOff(s, 1, 60);
  noteOn(s, 1, 62, 100);
  check("MPE: nowa nuta na kanale MPE resetuje bend/press/slide",
    polyLast(s, "v1bend") === 0 && polyLast(s, "v1press") === 1 && polyLast(s, "v1slide") === 0.5,
    [polyLast(s, "v1bend"), polyLast(s, "v1press"), polyLast(s, "v1slide")].join("/"));

  noteOn(s, 2, 64, 100);
  noteOn(s, 3, 67, 100); // trzecia nuta przejmuje najstarszy glos 1 (kanal 3)
  check("MPE: voice stealing przejmuje glos 1 na kanal 3",
    polyLast(s, "v1pitch") === 67 && polyLast(s, "v1gate") === 1 && polyLast(s, "v1bend") === 0);
  setBend(s, 3, 0.5);
  setBend(s, 2, -0.5);
  check("MPE: po voice stealing bend kanalu 3 dziala na glos 1, kanalu 2 na glos 2",
    approx(polyLast(s, "v1bend"), 0.5) && approx(polyLast(s, "v2bend"), -0.5));
  setBend(s, 1, 0.75); // kanal 1 (poprzedni glos 1) nie jest juz nigdzie grany
  check("MPE: bend kanalu bez aktywnego glosu nie zmienia glosow",
    approx(polyLast(s, "v1bend"), 0.5) && approx(polyLast(s, "v2bend"), -0.5));
}

// --- 3. Legato / Mono: glos 1 podaza za wybrana nuta i jej kanalem
{
  const s = makeSim();
  s.poly.playmode(1); // Legato
  noteOn(s, 1, 60, 100);
  setBend(s, 1, 0.5);
  setPressure(s, 1, 0.5);
  const trigBefore = polyLast(s, "v1trig");
  check("Legato: pierwsza nuta uruchamia glos 1", polyLast(s, "v1pitch") === 60 && polyLast(s, "v1gate") === 1);
  noteOn(s, 2, 64, 100);
  check("Legato: nakladana nuta zmienia pitch i kanal ekspresji bez retrigera",
    polyLast(s, "v1pitch") === 64 && polyLast(s, "v1gate") === 1 &&
    polyLast(s, "v1trig") === trigBefore &&
    polyLast(s, "v1bend") === 0 && polyLast(s, "v1press") === 1 && polyLast(s, "v1slide") === 0.5);
  setBend(s, 2, 0.25);
  check("Legato: bend aktywnej nuty (kanal 3) dziala na glos 1", approx(polyLast(s, "v1bend"), 0.25));
  setBend(s, 1, -0.25); // nizsza trzymana nuta
  check("Legato: bend nizszej trzymanej nuty nie zmienia glosu 1", approx(polyLast(s, "v1bend"), 0.25));
  noteOff(s, 2, 64);
  check("Legato: po puszczeniu wraca do trzymanej nuty z jej ekspresja",
    polyLast(s, "v1pitch") === 60 && polyLast(s, "v1gate") === 1 &&
    approx(polyLast(s, "v1bend"), -0.25) && near(polyLast(s, "v1press"), 0.5),
    "pitch=" + polyLast(s, "v1pitch") + " bend=" + polyLast(s, "v1bend") + " press=" + polyLast(s, "v1press"));
  noteOff(s, 1, 60);
  check("Legato: puszczenie ostatniej nuty zamyka bramke", polyLast(s, "v1gate") === 0);

  // Mono (2): kazda nowa nuta ponawia atak (trig) i ekspresje kanalu
  s.poly.playmode(2);
  noteOn(s, 1, 60, 90);
  const t1 = polyLast(s, "v1trig");
  setBend(s, 1, 0.5);
  noteOn(s, 2, 67, 90);
  check("Mono: nowa nuta ponawia trig i zmienia kanal ekspresji",
    polyLast(s, "v1pitch") === 67 && polyLast(s, "v1trig") !== t1 &&
    polyLast(s, "v1bend") === 0 && polyLast(s, "v1press") === 1);
  setBend(s, 2, -0.5);
  check("Mono: bend aktywnej nuty dziala na glos 1", approx(polyLast(s, "v1bend"), -0.5));
  // Priorytet High: najwyzsza nuta wybrana
  s.poly.monoprio(2);
  noteOn(s, 3, 72, 90);
  noteOn(s, 4, 65, 90);
  check("Mono: priorytet High wybiera najwyzsza trzymana nute", polyLast(s, "v1pitch") === 72,
    "pitch=" + polyLast(s, "v1pitch"));
  noteOff(s, 3, 72);
  check("Mono: po puszczeniu najwyzszej wybiera nastepna (67)", polyLast(s, "v1pitch") === 67);
}

// --- 4. Retrigger w Legato (istniejaca funkcja)
{
  const s = makeSim();
  s.poly.playmode(1);
  s.poly.retrig(0);
  noteOn(s, 1, 60, 100);
  const tA = polyLast(s, "v1trig");
  noteOn(s, 2, 64, 100);
  check("Legato bez Retrigger: nakladana nuta nie zmienia trig", polyLast(s, "v1trig") === tA);
  s.poly.retrig(1);
  noteOn(s, 3, 67, 100);
  check("Legato z Retrigger: nakladana nuta zmienia trig", polyLast(s, "v1trig") !== tA);
}

// --- 5. Legacy / brak MPE: kanal 1 (indeks 0) = master/globalny, per-voice neutralne
{
  const s = makeSim();
  noteOn(s, 0, 60, 100);
  check("Legacy: nuta na kanale 1 startuje glos 1 (neutralne per-voice)",
    polyLast(s, "v1pitch") === 60 && polyLast(s, "v1gate") === 1 &&
    polyLast(s, "v1bend") === 0 && polyLast(s, "v1press") === 1 && polyLast(s, "v1slide") === 0.5);
  check("Legacy: note-on kanalu 1 zeruje globalny bend", osLast(s, 0) === 0);
  setBend(s, 0, 0.5);
  check("Legacy: bend kanalu 1 -> globalny mbend (nie per-voice)",
    approx(osLast(s, 0), 0.5) && polyLast(s, "v1bend") === 0);
  setPressure(s, 0, 0.4);
  check("Legacy: pressure kanalu 1 -> mpress i mafter (aktywna nuta)",
    near(osLast(s, 1), 0.4) && near(osLast(s, 13), 0.4) && polyLast(s, "v1press") === 1);
  cc(s, 0, 74, 127);
  check("Legacy: CC74 kanalu 1 -> mslide i mcc74 (aktywna nuta)",
    approx(osLast(s, 2), 1) && approx(osLast(s, 14), 1) && polyLast(s, "v1slide") === 0.5);
  // 2. nuta na tym samym (legacy) kanale: oba glosy neutralne per-voice
  noteOn(s, 0, 64, 100);
  check("Legacy: drugi glos takze neutralny per-voice (globalny bend dziala na oba)",
    polyLast(s, "v1bend") === 0 && polyLast(s, "v2bend") === 0 &&
    polyLast(s, "v1press") === 1 && polyLast(s, "v2press") === 1);
  // CC1/2/4/11/16-19 jak w v1.1
  const ccCases = [[1, 3], [2, 4], [4, 5], [11, 6], [16, 7], [17, 8], [18, 9], [19, 10]];
  let ccOk = true;
  for (const [num, out] of ccCases) {
    cc(s, 5, num, 64);
    if (!near(osLast(s, out), 64 / 127)) ccOk = false;
  }
  check("Legacy: CC1/2/4/11/16..19 -> outlety 3..10 (dowolny kanal)", ccOk);
  noteOff(s, 0, 60);
  check("Legacy: note-off kanalu 1 zamyka glos 1, glos 2 dalej gra",
    polyLast(s, "v1gate") === 0 && polyLast(s, "v2gate") === 1);
  check("Legacy: note-off kanalu 1 zeruje globalny bend", osLast(s, 0) === 0);
}

// --- 6. Note-on z velocity 0 traktowany jak note-off + running status
{
  const s = makeSim();
  noteOn(s, 1, 60, 100);
  setBend(s, 1, 0.5);
  noteOnVel0(s, 1, 60);
  check("Running status: note-on vel 0 zamyka glos", polyLast(s, "v1gate") === 0);

  const s2 = makeSim();
  noteOn(s2, 1, 60, 100);
  cc(s2, 1, 74, 100);
  check("Running status: CC74 ustawia slide", approx(polyLast(s2, "v1slide"), 100 / 127));
  s2.os.msg_int(74); // running status 0xB1: numer kontrolera
  s2.os.msg_int(0);  // wartosc 0
  check("Running status: kolejny CC74 bez powtarzania statusu dziala", polyLast(s2, "v1slide") === 0);
}

// --- 7. Start: trig przyjmuje 0/1
{
  const s = makeSim();
  s.poly.playmode(0);
  noteOn(s, 1, 60, 100);
  const t = polyLast(s, "v1trig");
  check("Start: trig przyjmuje 0/1", t === 0 || t === 1);
}

console.log("\n" + passed + " passed, " + failed + " failed");
process.exit(failed ? 1 : 0);
