"""SE1 sequential stream walker / deserializer emulator.

Starts at the CContainer class definition area (0x36ac31) with the slot
counter positioned at 58 (verified: CContainer -> 0x803a, CPlugFeature ->
0x803c, CPlugIO2 -> 0x8040, CPlug2 -> 0x8042, CLine2 -> 0x804e).
"""
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
DOC = r"C:\Users\gyero\AppData\Local\Temp\opencode\neumixturt\SE1_decoded.bin"
D = open(DOC, "rb").read()
VER = 0x176D8


class Stream:
    def __init__(self, data, pos, cnt, cls):
        self.d = data
        self.p = pos
        self.cnt = cnt
        self.cls = dict(cls)
        self.defs = []
        self.handles = {}   # slot -> object dict
        self.depth = 0

    # ---- primitives ----
    def u8(self):
        v = self.d[self.p]
        self.p += 1
        return v

    def u16(self):
        v = struct.unpack_from("<H", self.d, self.p)[0]
        self.p += 2
        return v

    def u32(self):
        v = struct.unpack_from("<I", self.d, self.p)[0]
        self.p += 4
        return v

    def raw(self, n):
        if self.p + n > len(self.d):
            raise Exception("EOF at %x (+%d)" % (self.p, n))
        v = self.d[self.p:self.p + n]
        self.p += n
        return v

    def string(self):
        b = self.u8()
        if b < 0xFF:
            return self.raw(b).decode("latin-1")
        w = self.u16()
        if w == 0xFFFE:
            n = self.u8()
            if n == 0xFF:
                n = self.u16()
            return self.raw(n * 2).decode("utf-16-le", "replace")
        if w == 0xFFFF:
            n = self.u32()
            return self.raw(n).decode("latin-1")
        return self.raw(w).decode("latin-1")

    def count(self):
        v = self.u16()
        if v == 0xFFFF:
            return self.u32()
        return v

    # ---- object slots ----
    def slot(self, expect=None):
        at = self.p
        w = self.u16()
        if w == 0xFFFF:
            ver = self.u16()
            ln = self.u16()
            name = self.raw(ln).decode("latin-1")
            dslot = self.cnt
            self.cnt += 1
            self.cls[dslot] = name
            islot = self.cnt
            self.cnt += 1
            self.defs.append((at, dslot, name, ver))
            clsname = name
            kind = "new"
        elif w == 0x7FFF:
            h = self.u32()
            return ("ref32", h)
        elif w >= 0x8000:
            cid = w & 0x7FFF
            clsname = self.cls.get(cid, "?%x" % cid)
            islot = self.cnt
            self.cnt += 1
            kind = "inst"
        else:
            return ("ref", w)
        self.depth += 1
        if self.depth > 120:
            raise Exception("depth overflow at %x" % at)
        fn = self.reader(clsname)
        try:
            obj = fn(islot, at)
        finally:
            self.depth -= 1
        self.handles[islot] = (clsname, obj, at)
        return (kind, islot, clsname)

    def reader(self, name):
        fn = getattr(self, "R_" + name.replace(" ", "_").replace("-", "_"), None)
        if fn is None:
            return self.R_unknown
        return fn

    def R_unknown(self, slot, at):
        name = self.cls.get(slot, "?")
        raise Exception("unknown class reader %r (def/inst slot %d) at %x" % (name, slot, self.p))

    def list_items(self):
        n = self.count()
        out = []
        for _ in range(n):
            out.append(self.slot())
        return out

    def tag_name_list(self):
        tag = self.u16()
        name = self.string()
        items = self.list_items()
        return {"tag": tag, "name": name, "items": items}

    # ---- class readers ----
    def R_imbedded_file(self, slot, at):
        path = self.string()
        sz = self.u32()
        self.raw(sz)
        return {"path": path, "size": sz}

    def R_CPlug2(self, slot, at):
        return self.tag_name_list()

    def R_CPlugFeature(self, slot, at):
        o = self.tag_name_list()
        o["f64"] = self.u32()
        o["f68"] = self.u32()
        o["f5c"] = self.u32()
        o["s60"] = self.string()
        o["s6c"] = self.string()
        if VER > 0x173B9:
            o["f70"] = self.u32()
        return o

    def R_CPlugFeature2(self, slot, at):
        return self.R_CPlugFeature(slot, at)

    def R_CPlugFeature4(self, slot, at):
        return self.R_CPlugFeature(slot, at)

    def R_CPlugFeature3(self, slot, at):
        o = self.R_CPlugFeature(slot, at)
        o["b74"] = self.u8()
        return o

    def R_CPlugNameable(self, slot, at):
        o = self.tag_name_list()
        o["extra"] = self.string()
        return o

    def R_CPlugIO2(self, slot, at):
        o = self.R_CPlugNameable(slot, at)
        o["u64"] = self.u16()
        o["obj60"] = self.slot()
        if VER > 0x172F1:
            o["u68"] = self.u16()
        return o

    def R_CPlugControled(self, slot, at):
        o = self.R_CPlugNameable(slot, at)
        o["d60"] = self.u32()
        o["d64"] = self.u32()
        o["s68"] = self.string()
        return o

    def R_CUG(self, slot, at):
        o = {}
        o["type"] = self.string() if VER > 0x24 else ""
        o["items"] = self.list_items()
        o["inst"] = self.string()
        if VER <= 7:
            self.u32()
        if VER > 0x24:
            o["flag"] = self.u16()
        o["rect"] = self.raw(16)
        return o

    R_CMidiAutomator = R_CUG
    def R_Ctl_Text(self, slot, at):
        o = self.R_CUG(slot, at)
        o["raw4"] = self.raw(4)
        o["x"] = self.u32()
        n = self.count()
        o["strings"] = [self.string() for _ in range(n)]
        o["raw16"] = self.raw(16)
        o["s_d8"] = self.string()
        return o

    def R_Ctl_WaveShape(self, slot, at):
        o = self.R_CUG(slot, at)
        o["rect"] = self.raw(16)
        return o

    def R_GUI_base(self, slot, at, listtype):
        o = self.R_CUG(slot, at)
        if VER > 0x53:
            o["u10c"] = self.raw(4)
        n = self.u32()
        o["list_n"] = n
        vals = []
        if listtype == 0:
            for _ in range(max(0, n)):
                vals.append(self.u32())
        elif listtype == 1:
            for _ in range(max(0, n)):
                vals.append(self.raw(8))
        elif listtype == 3:
            for _ in range(max(0, n)):
                vals.append(struct.unpack("<d", self.raw(8))[0])
        else:
            raise Exception("GUI listtype %d at %x" % (listtype, self.p))
        o["vals"] = vals
        o["raw16"] = self.raw(16)
        if VER > 0x3C:
            o["s_d8"] = self.string()
        return o

    def R_Ctl_Slider(self, slot, at):
        return self.R_GUI_base(slot, at, 3)
    def R_Ctl_Combo(self, slot, at):
        return self.R_GUI_base(slot, at, 0)

    def R_control_ob_base(self, slot, at):
        o = self.R_CUG(slot, at)
        o["slot0"] = self.slot()
        o["rect2"] = self.raw(16)
        v = self.u32()
        o["head"] = v
        triples = []
        if v != 0xFFFFFFFF:
            while True:
                a = self.u32(); b = self.u32(); c = self.u32()
                triples.append((a, b, c))
                if c == 0xFFFFFFFF:
                    break
        o["triples"] = triples
        return o
    R_control_ob_bitmap = R_control_ob_base
    R_control_ob_list = R_control_ob_base

    def R_Ctl_LED(self, slot, at):
        return self.R_GUI_base(slot, at, 3)

    def R_CPlugin(self, slot, at):
        o = self.R_CUG(slot, at)
        o["extra"] = self.string()
        return o

    def R_CPlugin2(self, slot, at):
        o = self.R_CUG(slot, at)
        o["extra"] = self.string()
        o["guid"] = self.raw(16)
        return o

    R_Ctl_PatchSel = R_CUG
    R_CSwitch = R_CUG
    R_ui_enum_to_bools = R_CUG
    R_ui_float_to_bool = R_CUG
    R_ui_incrementor2 = R_CUG
    R_ui_param_enum_in_B = R_CUG

    def R_CContainer(self, slot, at):
        o = self.R_CUG(slot, at)
        o["slot188"] = self.slot() if VER > 0x17425 else None
        children = []
        if VER >= 0x17459:
            cnt = 0x7FFFFFFF
        else:
            cnt = self.u32()
        i = 0
        while i < cnt:
            ch = self.slot()
            if ch[0] == "ref" and ch[1] == 0:
                break
            children.append(ch)
            i += 1
        o["children"] = children
        o["r_fc"] = self.raw(16)
        if VER > 0x172E6:
            o["r_dc"] = self.raw(16)
        o["r_ec"] = self.raw(16)
        if VER > 0x1B:
            o["r10c"] = self.raw(8)
            o["r114"] = self.raw(8)
        if VER > 8:
            o["d4"] = self.u32()
        o["s"] = self.string()
        if VER > 0x172E6:
            o["b13c"] = self.u8()
        return o

    def R_CLine2(self, slot, at):
        o = {}
        o["name"] = self.string()
        o["from"] = self.slot(expect="CPlug2")
        o["to"] = self.slot(expect="CPlug2")
        return o

    def R_CPatchManager(self, slot, at):
        o = {}
        o["a"] = self.u32()
        cnt = self.u32()
        o["cnt"] = cnt
        names = []
        for _ in range(max(0, cnt)):
            v = self.u32()
            names.append((v, self.string()))
        o["names"] = names
        mods = []
        while True:
            wid = self.u32()
            if wid >= 0x80000000:
                break
            if wid == 1:
                dv = self.u32()
                sl = self.slot()
                stype = self.string()
                b1 = self.u8(); x1 = self.u32(); b2 = self.u8(); x2 = self.u32(); n = self.u32()
                curves = [self.string() for _ in range(n)]
                mods.append(("WaveShaper", dv, sl, stype, b1, x1, b2, x2, n, curves))
            elif wid == 0:
                dv = self.u32()
                sl = self.slot()
                stype = self.string()
                b = self.u8(); x1 = self.u32(); x2 = self.u32(); x3 = self.u32()
                flag = self.u8()
                arr = [self.u16() for _ in range(128)]
                mods.append(("PatchMemListB", dv, sl, stype, b, x1, x2, x3, flag, arr))
            else:
                raise Exception("CPatchManager unknown module id %d at %x" % (wid, self.p))
        o["mods"] = mods
        return o


def main():
    st = Stream(D, 0x36AC31, 58, {1: "imbedded_file", 58: "CContainer"})
    try:
        root = st.slot()
        print("done root", root, "pos", hex(st.p), "cnt", st.cnt)
    except Exception as e:
        print("ERROR:", e)
        print("pos", hex(st.p), "cnt", st.cnt)
    print("class defs so far:")
    for at, dslot, name, ver in st.defs:
        print("  @%06x slot %-4d -> 0x%04x %-24s ver=%d" % (at, dslot, 0x8000 | dslot, name, ver))


if __name__ == "__main__":
    main()
