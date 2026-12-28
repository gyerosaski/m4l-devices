"""Build semantic netlist from parsed SE1 graph (se1_walk) -- Stage A.

Outputs (in this dir, later copied to device analysis/):
  se1_netlist.json  - lines (classified), nets, modules (pins named), summary
  se1_netlist.txt   - human readable netlist (global nets + per-container modules)
  se1_module_params.json - pin-name/description database derived from DLL rdata
"""
import sys, collections, json, os

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import se1_walk as W

D = W.D
st = W.Stream(D, 0x36AC31, 58, {58: "CContainer", 1: "imbedded_file"})
try:
    while st.p < 0x39B74C:
        st.slot()
except Exception as e:
    print("parse stop at %x: %s" % (st.p, e))
H = st.handles

# ---------------------------------------------------------------- pin database (Stage A.2)
# Names/defaults/descriptions from Neumixturtrautonium.dll .rdata (module init code,
# extracted with all_pins_parsed.txt); entries marked (*) are inferred from wiring
# when the DLL does not expose a string table for the legacy module.
PIN_DB = {
    "Oscillator": [
        ("Pitch", 5, "1 Volt per Octave, 5V = Middle A; range 100,0,10,0"),
        ("Pulse Width", 5, "Width of rectangular pulse. -10 to 10 Volts = 0 to 100%"),
        ("Waveform", 1, "Sine, Saw, Ramp, Triangle, Pulse, White Noise, Pink Noise"),
        ("Audio Out", 0, ""),
        ("Sync", 0, "Syncs this Oscillator to an external signal (100,0,5,-5)"),
        ("Phase Mod", 0, "Varies the phase (-5 to +5 Volts); range 100,0,10,0"),
        ("Freq Scale", 0, "1 Volt/Octave, 1 Volt/kHz"),
        ("PM Depth", 5, "Varies the phase modulation depth (0 to 10 Volts)"),
        ("Smooth Peaks (Gibbs Effect)", 1, "Improves the Wave Appearance by rolling off upper harmonics"),
        ("Sync X-Fade (Anti Alias)", 1, "Reduces Alias noise when Syncing at Audio rates"),
    ],
    "SV Filter": [
        ("Signal", 0, "Input signal"),
        ("Pitch", 5, "Controls the Filter's 'Cutoff'. 1 Volt per Octave"),
        ("Resonance", 5, "Emphasises the Cutoff frequency"),
        ("Low Pass", 0, "Low Pass output"),
        ("Hi Pass", 0, "Hi Pass output"),
        ("Band Pass", 0, "Band Pass output"),
        ("Band Reject", 0, "Band Reject output"),
        ("Freq Scale", 0, "1 Volt/Octave, 1 Volt/kHz"),
    ],
    "ADSR": [
        ("Gate", 1, "Triggers the Attack phase when greater then 0 V"),
        ("Attack", 0, "Controls the rate of the attack, 0 V is quickest, 10 V slowest"),
        ("Decay", 5, "The Decay rate"),
        ("Sustain", 7, "The 'hold' level, while the gate is high (key is down)"),
        ("Release", 4, "The Release rate"),
        ("Overall Level", 10, "Controls the overall output level"),
        ("Signal Out", 0, ""),
    ],
    "Delay2": [
        ("Signal In", "", ""),
        ("Modulation", 10, "Varies the delay time dynamically (0 to 10V); range 10,0,10,0"),
        ("Signal Out", "", ""),
        ("Delay Time (secs)", "1.0", "Max delay time in Seconds. Limited to maximum 10s."),
        ("Interpolate Output", 0, "Provides smoother modulation of delay time"),
        ("Feedback", 0, "Feedback 0..10"),
    ],
    "X-Mix": [
        ("Input A", 0, ""),
        ("Input B", 0, ""),
        ("Mix", 0, "Varies the mix from +5V - Input A, to -5V - Input B; range 5,-5,5,-5"),
        ("Signal Out", 5, ""),
        ("Fade Law", 1, "Equal Intensity (0dB), Equal Power(+3dB), Sqr Root"),
    ],
    "Subtract": [("Input 1", 8, "Input 2 is Subtracted from Input 1"), ("Input 2", 8, ""), ("Output", 0, "")],
    "Multiply": [("Input 1", 8, "The 2 inputs are Multiplied"), ("Input 2", 8, ""), ("Output", 0, "")],
    "Divide": [("Input 1", 8, "Input 1 is Divided by Input 2"), ("Input 2", 8, ""), ("Output", 0, "")],
    "Clipper": [
        ("Signal In", 0, ""),
        ("Hi Limit", 5, "Clips any input signal above this voltage"),
        ("Lo Limit", -2, "Clips any input signal below this voltage; range -100,0,0,-10"),
        ("Signal Out", 0, ""),
    ],
    "Comparator": [
        ("Input A", 8, "The 2 inputs are compared"),
        ("Input B", 8, ""),
        ("Output", 0, ""),
        ("Hi Out Val", 5, ""),
        ("Lo Out Val", -5, ""),
    ],
    "Pan": [
        ("Input", 0, "Audio signal input"),
        ("Pan", 0, "-5V = Left, +5V = Right; range 5,-5,5,-5"),
        ("Left Out", 5, ""),
        ("Right Out", 5, ""),
        ("Volume", 8, "Controls the Volume of the input signal. 10 V = original volume, 0 V = silence"),
        ("Fade Law", 1, "Equal Intensity (0dB), Equal Power(+3dB), Sqr Root"),
    ],
    "1 Pole HP": [
        ("Signal", 0, ""),
        ("Pitch", 5, "Controls the Filter's 'Cutoff'. 1 Volt per Octave"),
        ("Output", 0, ""),
        ("Freq Scale", 0, "1 Volt/Octave, 1 Volt/kHz"),
    ],
    "Level Adj": [  # (*) inferred from all 10 instances
        ("Signal In", 8, "(*inferred) input signal"),
        ("Level", 8, "(*inferred) level / gain control voltage"),
        ("Signal Out", 0, "(*inferred) output"),
    ],
    "VCA": [  # (*) inferred from 2 instances
        ("Input", 0, "(*inferred) audio input"),
        ("Volume", 8, "(*inferred) gain control voltage"),
        ("Output", 0, "(*inferred) output"),
        ("Fade Law", 1, "(*inferred) response/curve; default 1"),
    ],
    "Voice Combiner": [  # (*)
        ("Signal Out", 0, "(*inferred) output to Multiply#728"),
        ("Signal In", 0, "(*inferred) voice signal input from ADSR#721"),
    ],
    "Voltage To List": [("Voltage In", 0, "(*inferred) from Controllers#1304.P8"), ("List Out", 0, "(*inferred) to Switch(1->Many)#2072")],
    "Controllers": [  # (*) legacy module
        ("MIDI In", 0, ""),
        ("Channel", -1, ""),
        ("Type/Count", 1, ""),
        ("Type A", 2, "from Ctl_Combo 'Type'#1312"),
        ("Type B", 3, "from Ctl_Combo 'Type'#1422"),
        ("P5", 4, ""), ("P6", "", ""), ("P7", "", ""),
        ("To Voltage To List", "", ""),
        ("Modulation Out", "", "to Level Adj#1346 (Modulation slider)"),
        ("Release Mod Out", "", "to Level Adj#1408 (Release Mod slider)"),
        ("P11", "", ""),
    ],
    "Midi to CV": [
        ("MIDI In", 0, ""), ("Channel", -1, "All=-1..16"), ("Bend Range", 12, "range 0,12 semitones"),
        ("Gate", 0, "Use this to control an envelope (ADSR)"),
        ("Pitch", 0, "Use this to control an Oscillator or Filter Pitch"),
        ("Velocity", 0, "Provides MIDI velocity level"),
        ("Aftertouch", 0, "Provides MIDI Aftertouch level"),
        ("Mono Mode", 0, "On=1,Off=0"), ("Retrigger", 1, "On=1,Off=0"),
        ("Portamento Time", 0, ""), ("Mono Note Priority", 3, "Off,Low,High,Last"),
    ],
    "Fixed Values": "named",
    "WaveShaper": [  # Ctl_WaveShape (*)
        ("Signal In", 0, "(*inferred) from RJ_Swarf P3"),
        ("Signal Out", "", "(*inferred) to filter input bus / Level Adj P0"),
        ("Spare", 0, "(*inferred) unused"),
    ],
    "RJ_Temper": [  # (* labels from UI combos)
        ("Pitch In", 0, "from Midi to CV P4"),
        ("P1 (unconnected)", 0, ""),
        ("Root", 0, "Ctl_Combo 'Root'#839"),
        ("IIb", 0, ""), ("II", 0, ""), ("IIIb", 0, ""), ("III", 0, ""), ("IV", 0, ""),
        ("Vb", 0, ""), ("V", 0, ""), ("VIb", 0, ""), ("VI", 0, ""), ("VIb(2)", 0, ""), ("VII", 0, ""),
        ("Pitch Correction Out", "", "added onto global pitch bus N0001"),
    ],
    "RJ_Swarf": [
        ("Audio In", 0, "from Oscillator Audio Out"),
        ("Wake/Gate", 0, "from gate/wake net"),
        ("Pitch", 0, "from global pitch bus"),
        ("Out", "", "to Ctl_WaveShape P0"),
    ],
    "Unkargherth SE Reverb ": [  # UD-Reverb (*)
        ("In L", 0, ""), ("In R", 0, ""), ("Out L", "", ""), ("Out R", "", ""), ("P4", 0, ""),
        ("Size", 5, "from slider Size#1256"), ("Width", 5, "from slider Width#1268"),
        ("Damp", 5, "from slider Damp#1280"), ("Reverb Mix", 0, "from slider Reverb Mix#1292"),
        ("P9", 0, ""), ("P10", 1, ""),
    ],
    "Synthedit BPM Clock V2": [("Clock Out", "", ""), ("P1", "", ""), ("P2", "", ""), ("P3", "", ""), ("Pulse Divide", 16, "from combo 'Pulse Divide'#1824")],
    "dehaupt MIDI ControlMeister_A": [("MIDI In", "", ""), ("P1", "", ""), ("MIDI Out", "", "to MidiAutomator P1"), ("P3", " 123456789", ""), ("P4", 0, "")],
    "dehaupt MIDI ControlMeister_B": [("MIDI In", "", ""), ("MIDI Out", "", ""), ("Learn In", "", "from Slider Learn#1034"), ("P3", "", ""), ("LED Out", "", "to Ctl_LED#1047"), ("P5", " 123456789", ""), ("P6", 0, "")],
    "Ctl_Slider": [("P0", -1, ""), ("P1", 0, ""), ("P2", "", ""), ("P3", "", "GUI config"), ("P4", 0, ""), ("P5", 0, ""),
                   ("Value Out", "", "slider output voltage"), ("Min (Lo Value)", "", ""), ("Max (Hi Value)", "", ""),
                   ("Appearance", "", ""), ("Show Readout", "", ""), ("Show Title On Panel", "", "")],
    "Ctl_Combo": [("P0", 0, ""), ("P1", 0, ""), ("P2", "", ""), ("P3", -1, ""), ("P4", 0, ""), ("P5", 0, ""),
                  ("Value Out", "", "combo index output"), ("P7", "", ""), ("P8", "", "")],
}


def pin_name(mtype, tag, cls=None):
    db = PIN_DB.get(mtype or "")
    if isinstance(db, list) and isinstance(tag, int) and 0 <= tag < len(db):
        return db[tag][0]
    if isinstance(tag, int):
        return "P%d" % tag
    return "?"


def pin_desc(mtype, tag):
    db = PIN_DB.get(mtype or "")
    if isinstance(db, list) and isinstance(tag, int) and 0 <= tag < len(db):
        return db[tag][2]
    return ""


# ---------------------------------------------------------------- ownership / ancestry
owner = {}
for h, (nm, o, a) in H.items():
    if not isinstance(o, dict):
        continue
    for key in ("items", "children"):
        for it in o.get(key, []) or []:
            if isinstance(it, (list, tuple)) and len(it) >= 2 and isinstance(it[1], int) and it[1] != 0:
                if it[1] in H and it[1] not in owner:
                    owner[it[1]] = h

parent = {}
for h, (nm, o, a) in H.items():
    if nm != "CContainer":
        continue
    for ch in o.get("children", []):
        if ch[0] in ("ref", "inst", "new") and ch[1] in H:
            parent.setdefault(ch[1], h)


def ancestry(h):
    out, seen, cur = [], set(), h
    while cur is not None and cur not in seen:
        seen.add(cur)
        v = H.get(cur)
        if not v:
            break
        nm, o, a = v
        if nm == "CContainer":
            out.append("%s#%d" % (o.get("inst"), cur))
        elif nm in ("CUG", "CPlugin2", "CPlugin"):
            out.append("%s:%s/%s#%d" % (nm, o.get("type"), o.get("inst"), cur))
        else:
            out.append("%s:%s#%d" % (nm, o.get("inst") or o.get("type") or "", cur))
        cur = parent.get(cur)
    return list(reversed(out))


def module_label(h):
    v = H.get(h)
    if not v:
        return "?%s" % h
    nm, o, a = v
    if nm == "CContainer":
        return "CONT[%s#%d]" % (o.get("inst"), h)
    if nm in ("CUG", "CPlugin2", "CPlugin"):
        name = o.get("inst") if o.get("inst") and o.get("inst") != o.get("type") else o.get("type")
        return "%s[%s#%d]" % (nm, name, h)
    return "%s[%s#%d]" % (nm, o.get("inst") or o.get("type") or "", h)


def mod_type(h):
    v = H.get(h)
    if not v:
        return ""
    nm, o, a = v
    if nm == "CUG":
        return o.get("type") or ""
    if nm in ("CPlugin2", "CPlugin"):
        return o.get("type") or ""
    return nm


# ---------------------------------------------------------------- union-find over plugs
PLUG_CLASSES = ("CPlug2", "CPlugIO2", "CPlugNameable")
par = {}


def find(x):
    par.setdefault(x, x)
    while par[x] != x:
        par[x] = par[par[x]]
        x = par[x]
    return x


def union(a, b):
    ra, rb = find(a), find(b)
    if ra != rb:
        par[ra] = rb


for h, (nm, o, a) in H.items():
    if nm == "CPlugIO2":
        p = o.get("obj60")
        if p and p[0] in ("ref", "inst") and p[1] and p[1] in H and H[p[1]][0] == "CPlugIO2":
            union(h, p[1])

line_records = []
for h, (nm, o, a) in sorted(H.items()):
    if nm != "CLine2":
        continue
    f, t = o.get("from"), o.get("to")
    fh = f[1] if isinstance(f, (list, tuple)) and f[0] in ("ref", "inst", "new") and f[1] in H else None
    th = t[1] if isinstance(t, (list, tuple)) and t[0] in ("ref", "inst", "new") and t[1] in H else None
    fplug = fh is not None and H[fh][0] in PLUG_CLASSES
    tplug = th is not None and H[th][0] in PLUG_CLASSES
    if fplug and tplug:
        union(fh, th)
        kind = "signal"
    else:
        kind = "gui_property"
    line_records.append({
        "handle": h, "offset": "0x%x" % a, "kind": kind,
        "from": {"handle": fh, "class": H[fh][0] if fh else None},
        "to": {"handle": th, "class": H[th][0] if th else None},
    })

nets_by_root = collections.defaultdict(set)
for h, (nm, o, a) in H.items():
    if nm in PLUG_CLASSES and h in par:
        nets_by_root[find(h)].add(h)

isolated = sum(1 for h, v in H.items() if v[0] in PLUG_CLASSES and h not in par)


def plug_info(h):
    v = H.get(h)
    if not v:
        return {"handle": h, "missing": True}
    nm, o, a = v
    ow = owner.get(h)
    otype = mod_type(ow) if ow else None
    ocls = H[ow][0] if ow else None
    d = {
        "handle": h, "class": nm, "offset": "0x%x" % a, "owner": ow,
        "owner_class": ocls, "owner_type": otype,
        "owner_label": module_label(ow) if ow else None,
        "owner_path": ancestry(ow) if ow else [],
    }
    if nm == "CPlug2":
        d.update({"tag": o.get("tag"), "value": o.get("name"), "kind": "pin",
                  "name": pin_name(otype, o.get("tag")) if ocls in ("CUG", "CPlugin2", "CPlugin") else "P%s" % o.get("tag"),
                  "description": pin_desc(otype, o.get("tag")) if ocls in ("CUG", "CPlugin2", "CPlugin") else ""})
        if ocls not in ("CUG", "CPlugin2", "CPlugin"):
            d["gui_type"] = otype
    elif nm == "CPlugIO2":
        d.update({"tag": o.get("tag"), "label": o.get("extra", ""), "name": o.get("name", ""),
                  "side": o.get("u64"), "type68": o.get("u68"), "kind": "io",
                  "pair": o.get("obj60")[1] if isinstance(o.get("obj60"), (list, tuple)) and len(o.get("obj60")) > 1 else None})
    else:
        d.update({"tag": o.get("tag"), "label": o.get("extra", ""), "name": o.get("name", ""), "kind": "named"})
    lines = []
    for it in o.get("items", []) or []:
        if isinstance(it, (list, tuple)) and len(it) >= 2 and H.get(it[1], (None,))[0] == "CLine2":
            lines.append(it[1])
    d["lines"] = lines
    return d


nets = []
root_to_net = {}
for i, (root, members) in enumerate(sorted(nets_by_root.items(), key=lambda kv: (-len(kv[1]), kv[0])), 1):
    nid = "N%04d" % i
    root_to_net[root] = nid
    nets.append({"id": nid, "size": len(members), "plugs": [plug_info(h) for h in sorted(members)]})

for lr in line_records:
    if lr["kind"] == "signal":
        fh = lr["from"]["handle"]
        lr["net"] = root_to_net.get(find(fh))

modules = []
for h, (nm, o, a) in sorted(H.items()):
    if nm not in ("CUG", "CPlugin2", "CPlugin", "CSwitch", "CMidiAutomator", "Ctl_PatchSel", "Ctl_Slider",
                  "Ctl_Combo", "Ctl_WaveShape", "Ctl_LED", "Ctl_Text", "ui_param_enum_in_B", "ui_incrementor2"):
        continue
    if not isinstance(o, dict):
        continue
    ent = {"handle": h, "class": nm, "offset": "0x%x" % a, "type": o.get("type"), "inst": o.get("inst"),
           "extra": o.get("extra"), "container": parent.get(h), "path": ancestry(h)}
    plugs = []
    for it in o.get("items", []) or []:
        if isinstance(it, (list, tuple)) and len(it) >= 2 and it[1] in H and H[it[1]][0] in PLUG_CLASSES:
            pi = plug_info(it[1])
            pi["net"] = root_to_net.get(find(it[1])) if it[1] in par else None
            plugs.append(pi)
    ent["plugs"] = plugs
    if "vals" in o:
        ent["vals"] = o["vals"]
    if "strings" in o:
        ent["strings"] = o["strings"]
    modules.append(ent)

summary = {
    "handles": len(H), "plugs": sum(1 for v in H.values() if v[0] in PLUG_CLASSES),
    "lines_total": len(line_records),
    "lines_signal": sum(1 for l in line_records if l["kind"] == "signal"),
    "lines_gui_property": sum(1 for l in line_records if l["kind"] == "gui_property"),
    "isolated_plugs": isolated, "nets": len(nets),
    "net_sizes": dict(sorted(collections.Counter(n["size"] for n in nets).items())),
    "class_counts": dict(collections.Counter(v[0] for v in H.values())),
}
out = {"summary": summary, "lines": line_records, "nets": nets, "modules": modules}
json.dump(out, open(os.path.join(HERE, "se1_netlist.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
json.dump({"source": "Neumixturtrautonium.dll .rdata (module registration code) + wiring inference (*)",
           "modules": PIN_DB}, open(os.path.join(HERE, "se1_module_params.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- readable text
def peer_desc(p, exclude_owner=None):
    ow = p.get("owner_label") or "?"
    if p.get("owner") == exclude_owner:
        return None
    if p["class"] == "CPlug2":
        if p.get("owner_class") in ("CUG", "CPlugin2", "CPlugin"):
            return "%s.%s=%r" % (ow, p.get("name"), p["value"])
        return "%s.P%s=%r" % (ow, p["tag"], p["value"])
    if p["class"] == "CPlugIO2":
        return "%s.IO[%s%s]" % (ow, p["label"], ("=" + str(p["name"])) if p.get("name") else "")
    return "%s.N[%s=%s]" % (ow, p["label"], p.get("name"))


def is_boundary(p):
    return (p.get("owner_class") == "CContainer") or (p.get("owner_class") == "CUG" and p.get("owner_type") == "IO Mod")


net_peers = {}
for net in nets:
    for p in net["plugs"]:
        lst = []
        for q in net["plugs"]:
            if q["handle"] == p["handle"]:
                continue
            if is_boundary(q):
                continue
            s = peer_desc(q)
            if s:
                lst.append(s)
        net_peers[p["handle"]] = (net["id"], lst)

txt = []
txt.append("SE1 netlist NeuMixturtrautonium (Stage A)")
txt.append("summary: %s" % json.dumps(summary, ensure_ascii=False))
txt.append("")
txt.append("== 1. GLOBAL NETS (terminals: real modules/controls; container/IO-Mod boundary pins omitted) ==")
for net in nets:
    sig = [p for p in net["plugs"] if not is_boundary(p)]
    if not sig:
        continue
    txt.append("-- %s (%d plugs, %d significant)" % (net["id"], net["size"], len(sig)))
    for p in sig:
        txt.append("     %s" % peer_desc(p))
txt.append("")
txt.append("== 2. NON-SIGNAL LINES (GUI/property/list links, excluded from nets) ==")
for lr in line_records:
    if lr["kind"] == "gui_property":
        fh, th = lr["from"]["handle"], lr["to"]["handle"]
        def ldesc(hh):
            v = H.get(hh)
            if not v:
                return str(hh)
            nm, o, a = v
            return "%d:%s(%s)" % (hh, nm, ",".join("%s=%s" % (k, o.get(k)) for k in ("tag", "name", "extra", "s60", "s6c") if isinstance(o, dict) and o.get(k)))
        txt.append("  L%d: %s -> %s" % (lr["handle"], ldesc(fh), ldesc(th)))
txt.append("")
txt.append("== 3. PER-CONTAINER MODULE NETLIST ==")


def container_path(h):
    res, cur, seen = [], h, set()
    while cur is not None and cur not in seen:
        seen.add(cur)
        v = H.get(cur)
        if v and v[0] == "CContainer":
            res.append("%s#%d" % (v[1].get("inst"), cur))
        cur = parent.get(cur)
    return list(reversed(res))


container_mods = collections.defaultdict(list)
for m in modules:
    if m["container"] is not None:
        container_mods[m["container"]].append(m)

for ch, (nm, o, a) in sorted(H.items()):
    if nm != "CContainer":
        continue
    txt.append("")
    txt.append("### CONTAINER %s" % " / ".join(container_path(ch)))
    for m in container_mods.get(ch, []):
        mt = m.get("type") if m["class"] in ("CUG", "CPlugin2", "CPlugin") else m["class"]
        if mt == "IO Mod":
            continue
        head = "  %s #%d %s" % (m["class"] if m["class"] != "CUG" else mt, m["handle"], ("'%s'" % m.get("inst")) if m.get("inst") and m.get("inst") != mt else "")
        if m.get("extra"):
            head += " extra=%s" % m["extra"]
        txt.append(head)
        for p in m.get("plugs", []):
            nid, peers = net_peers.get(p["handle"], (p.get("net"), []))
            if p["class"] == "CPlug2":
                key = "%s=%r" % (p.get("name"), p.get("value"))
            elif p["class"] == "CPlugIO2":
                key = "IO[%s%s]" % (p.get("label"), ("=" + str(p["name"])) if p.get("name") else "")
            else:
                key = "N[%s=%s]" % (p.get("label"), p.get("name"))
            if p.get("gui_type") in ("Ctl_Slider", "Ctl_Combo", "Ctl_WaveShape", "Ctl_LED", "Ctl_Text", "Ctl_Switch"):
                key = "P%s=%r" % (p.get("tag"), p.get("value"))
            txt.append("      %-34s %-5s -> %s" % (key, nid or "-", "; ".join(peers[:6]) if peers else ""))
open(os.path.join(HERE, "se1_netlist.txt"), "w", encoding="utf-8").write("\n".join(txt))
print("summary:", json.dumps(summary, ensure_ascii=False))
print("nets:", len(nets), "modules:", len(modules))
