#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Opt-in oracle run: RomRaider against this repository's offline ROM studio.

RomRaider is the desktop editor the community definitions are written for.
This script runs RomRaider's own editor model as an independent oracle for
definition loading, table decoding, typed-value encoding and the Subaru/Denso
checksum table, and compares it with lib/ecu_studio/rom on the same inputs.

    python3 tool/ecu_studio/romraider_oracle/run_oracle.py \
        [--upstream DIR] [--work DIR] [--java-home DIR] [--only ID,ID]

--upstream holds three checkouts at the commits pinned in
docs/ecu-studio/source-ledger.md (S-04, S-10, S-11):
    RomRaider_RomRaider     9ee89f863c653105c673c694216128b8a426c352
    TD-D_SubaruDefs         c6f66c952aad2ce1884baa7f4d454acca8713feb
    callistoprime_brz-defs  9652a58f1dddbaac167f50dece7b5f5fb1af1d09
Nothing from them is copied into this repository. RomRaider is compiled with
javac (JDK 9 or later, `--release 8`) into --work, which must be outside the
repository; community definitions are read in place; every ROM image is
generated at run time and stays in --work.

What runs, per case (see COMMUNITY, EDGE_DEF, LITTLE_DEF and Runner.build_cases):
  1. The image is a seeded pseudo-random fill of the definition's file size
     with the definition's internal id written at its address. Nothing else
     about the layout is known to the generator.
  2. RomRaider loads it once to say where its "Checksum Fix" tables are. The
     runner writes entry headers {start, end} there and RomRaider's own
     recompute writes the values, so the checksums are RomRaider-valid.
  3. RomRaider loads the final image and dumps every table it instantiates,
     every cell (raw and scaled, as exact IEEE-754 bits), its checksum
     verdicts, and what it stores for typed values ("probes").
  4. One `flutter test` run of test/ecu_studio/rom/oracle/
     romraider_oracle_peer.dart dumps the same from this repository's code,
     edits cells through RomWorkspace and exports.
  5. RomRaider reads the edited and exported images.
  6. The two sides are compared cell by cell, verdict by verdict.

Result lines start with PASS, REFUSAL, FINDING or FAIL:
  PASS     both sides agree;
  REFUSAL  this implementation declines what RomRaider does, for a reason
           its own code documents (counted, not a failure);
  FINDING  a disagreement that needs a person's judgement;
  FAIL     the two sides produce different values or verdicts for the same
           input, or the runner itself broke.
The exit status is 0 only when there is no FAIL and no FINDING.

Requires python3, a JDK (17 is what this was run with), and flutter on PATH.
POSIX only.
"""
import argparse
import glob
import hashlib
import json
import os
import random
import re
import struct
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

REPO_ROOT = os.path.dirname(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
)
HERE = os.path.dirname(os.path.abspath(__file__))
DRIVER = os.path.join(HERE, "RomRaiderOracle.java")
PEER = "test/ecu_studio/rom/oracle/romraider_oracle_peer.dart"

PINNED = {
    "RomRaider_RomRaider": "9ee89f863c653105c673c694216128b8a426c352",
    "TD-D_SubaruDefs": "c6f66c952aad2ce1884baa7f4d454acca8713feb",
    "callistoprime_brz-defs": "9652a58f1dddbaac167f50dece7b5f5fb1af1d09",
}
CHECK_TOTAL = 0x5AA5A55A

# (id, repository, path in repository, xmlid, what it is)
COMMUNITY = [
    ("fa20-za1ja01n", "TD-D_SubaruDefs", "RomRaider/ecu/RR_ZA1JA01N.xml",
     "ZA1JA01N", "FA20 BRZ 2013 CN MT, 1280 KiB, two Checksum Fix tables"),
    ("fa20-za1j700k", "TD-D_SubaruDefs", "RomRaider/ecu/RR_ZA1J700K.xml",
     "ZA1J700K", "FA20 BRZ/86 Zenki, 1280 KiB"),
    ("fa20-za1jv00c00g", "callistoprime_brz-defs", "ZA1JV00C00G_v36.xml",
     "ZA1JV00C00G", "FA20 2020 JP, 11-character internal id"),
    ("fa20-za1js10c", "callistoprime_brz-defs", "ZA1JS10C_v7.xml",
     "ZA1JS10C", "FA20 2019 US; its own <rom> names no Checksum Fix"),
    ("sh7058-a2wc510n", "TD-D_SubaruDefs", "RomRaider/ecu/metric/ecu_defs.xml",
     "A2WC510N", "32-bit SH7058 1024 KiB, from the 7.9 MB consolidated file"),
    ("sh7055-a2zj500j", "TD-D_SubaruDefs", "RomRaider/ecu/metric/ecu_defs.xml",
     "A2ZJ500J", "32-bit SH7055 512 KiB"),
    ("hc16-a4sg900c", "TD-D_SubaruDefs", "RomRaider/ecu/metric/ecu_defs.xml",
     "A4SG900C", "16-bit 68HC16 192 KiB; 16BITBASE has beforeram tables"),
    ("diesel-jz2f401a", "TD-D_SubaruDefs", "RomRaider/ecu/JZ2F401A_rom_def.xml",
     "JZ2F401A", "Impreza 2.0D EDM, int8 and int16 tables, float axes"),
]


# ---------------------------------------------------------------------------
# Small helpers.

def log(msg):
    print(msg, flush=True)


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def git_head(path):
    return subprocess.run(["git", "-C", path, "rev-parse", "HEAD"], check=True,
                          capture_output=True, text=True).stdout.strip()


def seed_of(text):
    return int.from_bytes(hashlib.sha256(text.encode()).digest()[:8], "big")


def bits_of(value):
    return struct.pack(">d", value).hex()


def value_of(bits):
    return struct.unpack(">d", bytes.fromhex(bits))[0]


def is_nan_bits(bits):
    return value_of(bits) != value_of(bits)


def plain(value, digits):
    """A decimal without exponent, as RomRaider's NumberFormat parses it."""
    text = "%.*f" % (digits, value)
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


def format_digits(fmt):
    """Decimal places of a DecimalFormat ("0.00", "#") or printf ("%.2f")."""
    if not fmt:
        return None
    fmt = fmt.strip()
    m = re.fullmatch(r"[#0,]+(?:\.([#0]+))?", fmt)
    if m:
        return len(m.group(1) or "")
    m = re.fullmatch(r"%\.(\d{1,3})f", fmt)
    if m:
        return int(m.group(1))
    return None


def parse_filesize(text):
    text = text.strip()
    low = text.lower()
    if low.endswith("kb"):
        return int(text[:-2]) * 1024
    if low.endswith("mb"):
        return int(text[:-2]) * 1024 * 1024
    if low.endswith("b"):
        return int(text[:-1])
    return int(text)


_DOCS = {}


def rom_identity(path, rom_id):
    """Internal id and file size of one <rom>, following base= for the size."""
    if path not in _DOCS:
        _DOCS[path] = ET.parse(path).getroot()
    root = _DOCS[path]
    roms = {}
    for rom in root.iter("rom"):
        rid = rom.find("romid")
        if rid is not None and rid.findtext("xmlid"):
            roms[rid.findtext("xmlid").strip()] = rom
    rom = roms[rom_id]
    rid = rom.find("romid")
    address = int(rid.findtext("internalidaddress").strip().lower().replace("0x", ""), 16)
    text = rid.findtext("internalidstring").strip()
    ident = bytes.fromhex(text[2:]) if text.lower().startswith("0x") else text.encode("ascii")
    size, cur = None, rom
    while cur is not None and size is None:
        fs = cur.find("romid").findtext("filesize")
        if fs:
            size = parse_filesize(fs)
        base = cur.get("base")
        cur = roms.get(base) if base and base.lower() != "none" else None
    return address, ident, size


def random_image(case_id, size, id_address, ident):
    data = bytearray(random.Random(seed_of(case_id)).randbytes(size))
    data[id_address:id_address + len(ident)] = ident
    return data


def split_range(start, end, count):
    step = ((end - start) // count) // 4 * 4
    edges = [start + i * step for i in range(count)] + [end]
    return [(edges[i], edges[i + 1]) for i in range(count)]


def write_checksum_headers(image, tables, second_edit=None):
    """{start, end, 0} in every slot of every checksum table.

    Split the prefix before the tables and the tail after them into disjoint
    ranges. With multiple tables, give the second one a workspace edit's
    range in exchange for one tail range.
    """
    tables = sorted(tables, key=lambda t: t["offset"])
    first = tables[0]["offset"]
    last = max(t["offset"] + t["entries"] * 12 for t in tables)
    tail = (last + 3) // 4 * 4
    plans = []
    if len(tables) == 1:
        n = tables[0]["entries"]
        if len(image) - tail >= 64 and n > 1:
            plans.append(split_range(0, first, n - 1) + split_range(tail, len(image), 1))
        else:
            plans.append(split_range(0, first, n))
    else:
        plans.append(split_range(0, first, tables[0]["entries"]))
        rest = split_range(tail, len(image), sum(t["entries"] for t in tables[1:]))
        for t in tables[1:]:
            plans.append(rest[:t["entries"]])
            rest = rest[t["entries"]:]
        if second_edit is not None:
            for k, (start, end) in enumerate(plans[0]):
                if start <= second_edit < end:
                    plans[0][k], plans[1][0] = plans[1][0], plans[0][k]
                    break
    for t, plan in zip(tables, plans):
        for k, (s, e) in enumerate(plan):
            struct.pack_into(">III", image, t["offset"] + 12 * k, s, e, 0)
    return [{"table": t["table"], "ranges": plan} for t, plan in zip(tables, plans)]


# ---------------------------------------------------------------------------
# Runner-authored definitions. Everything below is written for this oracle;
# no byte or line comes from a community definition.

EDGE_DEF = """<?xml version="1.0" encoding="UTF-8"?>
<roms>
  <rom>
    <romid>
      <xmlid>TTORACLE1</xmlid>
      <internalidaddress>100</internalidaddress>
      <internalidstring>TTORACLE</internalidstring>
      <filesize>64kb</filesize>
      <memmodel>SH7058</memmodel>
    </romid>
    <table type="1D" name="S8 Offset" category="Edge" storagetype="int8" storageaddress="1000">
      <scaling units="C" expression="x-40" to_byte="x+40" format="0"/>
    </table>
    <table type="2D" name="S16 LE" category="Edge" storagetype="int16" endian="little" storageaddress="1010" sizey="8">
      <scaling units="u" expression="x*0.1" to_byte="x/0.1" format="0.0"/>
    </table>
    <table type="2D" name="S32 BE" category="Edge" storagetype="int32" endian="big" storageaddress="1040" sizey="4">
      <scaling units="u" expression="x*0.001" to_byte="x/0.001" format="0.000"/>
    </table>
    <table type="2D" name="U32 BE" category="Edge" storagetype="uint32" endian="big" storageaddress="1060" sizey="4">
      <scaling units="u" expression="x" to_byte="x" format="0"/>
    </table>
    <table type="2D" name="U16 LE Float Axis" category="Edge" storagetype="uint16" endian="little" storageaddress="1080" sizey="6">
      <scaling units="u" expression="x*0.01" to_byte="x/0.01" format="0.00"/>
      <table type="Y Axis" name="Float Axis Declared Little" storagetype="float" endian="little" storageaddress="10A0">
        <scaling units="u" expression="x" to_byte="x" format="0.00"/>
      </table>
    </table>
    <table type="3D" name="Map 4x3" category="Edge" storagetype="uint16" endian="big" storageaddress="1100" sizex="4" sizey="3">
      <scaling units="kPa" expression="(x*.0030517578125)-100" to_byte="(x+100)/.0030517578125" format="0.00"/>
      <table type="X Axis" name="Load" storagetype="uint8" storageaddress="1120">
        <scaling units="g" expression="x*2" to_byte="x/2" format="0"/>
      </table>
      <table type="Y Axis" name="RPM" storagetype="uint16" endian="little" storageaddress="1130">
        <scaling units="rpm" expression="x*50" to_byte="x/50" format="0"/>
      </table>
    </table>
    <table type="1D" name="Div Zero" category="Edge" storagetype="uint8" storageaddress="1200" sizex="4">
      <scaling units="u" expression="100/x" to_byte="100/x" format="0.00"/>
    </table>
    <table type="1D" name="Inconsistent Inverse" category="Edge" storagetype="uint8" storageaddress="1210">
      <scaling units="u" expression="x*2" to_byte="x/3" format="0"/>
    </table>
    <table type="1D" name="No Inverse" category="Edge" storagetype="uint16" endian="big" storageaddress="1220">
      <scaling units="u" expression="x*0.5" format="0.0"/>
    </table>
    <table type="2D" name="Static Axis Table" category="Edge" storagetype="uint8" storageaddress="1230" sizey="3">
      <scaling units="u" expression="x" to_byte="x" format="0"/>
      <table type="Static Y Axis" name="Gear" sizey="3"><data>1st</data><data>2nd</data><data>3rd</data></table>
    </table>
    <table type="1D" name="No Endian U16" category="Edge" storagetype="uint16" storageaddress="1240">
      <scaling units="u" expression="x" to_byte="x" format="0"/>
    </table>
    <table type="1D" name="Clamp U8" category="Edge" storagetype="uint8" storageaddress="1250">
      <scaling units="u" expression="x" to_byte="x" format="0" min="0" max="100"/>
    </table>
    <table type="1D" name="Half Step S8" category="Edge" storagetype="int8" storageaddress="1260" sizex="4">
      <scaling units="u" expression="x*0.5" to_byte="x/0.5"/>
    </table>
    <table type="3D" name="Swapped" category="Edge" storagetype="uint8" storageaddress="1300" sizex="3" sizey="2" swapxy="true">
      <scaling units="u" expression="x" to_byte="x"/>
      <table type="X Axis" name="SX" storagetype="uint8" storageaddress="1310"><scaling expression="x" to_byte="x"/></table>
      <table type="Y Axis" name="SY" storagetype="uint8" storageaddress="1318"><scaling expression="x" to_byte="x"/></table>
    </table>
    <table type="1D" name="Masked" category="Edge" storagetype="uint8" storageaddress="1320" mask="F0">
      <scaling units="u" expression="x" to_byte="x"/>
    </table>
    <table type="1D" name="Float Overflow" category="Edge" storagetype="float" storageaddress="1330">
      <scaling units="u" expression="x*1e300" to_byte="x/1e300"/>
    </table>
    <table type="2D" name="Float Specials" category="Edge" storagetype="float" storageaddress="1340" sizey="4">
      <scaling units="u" expression="x" to_byte="x"/>
    </table>
    <table type="1D" name="Pow Scaling" category="Edge" storagetype="uint8" storageaddress="1360">
      <scaling units="u" expression="x^2" to_byte="x^0.5"/>
    </table>
    <table type="2D" name="Checksum Fix" category="Checksum Fix" storagetype="uint8" storageaddress="F000" sizey="48"/>
  </rom>
</roms>
"""

# (address, struct format, values) written over the pseudo-random fill.
EDGE_VALUES = [
    (0x1000, ">b", [-128]),
    (0x1010, "<8h", [-32768, -1, 0, 1, 32767, -1234, 1234, 100]),
    (0x1040, ">4i", [-2147483648, -1, 2147483647, 123456789]),
    (0x1060, ">4I", [0, 2147483648, 4294967295, 3000000000]),
    (0x1080, "<6H", [0, 1, 500, 1000, 40000, 65535]),
    (0x10A0, ">6f", [100.0, 200.5, 300.25, -1.5, 0.0, 1000000.0]),
    (0x1100, ">12H", [0, 1, 32767, 32768, 32769, 65535, 1000, 2000, 3000, 40000, 50000, 60000]),
    (0x1120, ">4B", [10, 20, 40, 80]),
    (0x1130, "<3H", [20, 60, 120]),
    (0x1200, ">4B", [0, 1, 3, 255]),
    (0x1210, ">B", [7]),
    (0x1220, ">H", [0x0123]),
    (0x1230, ">3B", [1, 2, 3]),
    (0x1240, ">H", [0x1234]),
    (0x1250, ">B", [50]),
    (0x1260, ">4b", [-3, -1, 1, 3]),
    (0x1320, ">B", [0xAB]),
    (0x1330, ">f", [1e38]),
    (0x1340, ">4f", [float("nan"), float("inf"), float("-inf"), 1e-45]),
    (0x1360, ">B", [5]),
]

# (table, part, x, y, typed text) for both encoders.
EDGE_PROBES = [
    ("S8 Offset", "data", 0, 0, "-168"), ("S8 Offset", "data", 0, 0, "-169"),
    ("S8 Offset", "data", 0, 0, "87"), ("S8 Offset", "data", 0, 0, "88"),
    ("S16 LE", "data", 2, 0, "-3276.8"), ("S16 LE", "data", 2, 0, "3276.7"),
    ("S16 LE", "data", 2, 0, "-0.15"), ("S16 LE", "data", 2, 0, "3276.8"),
    ("S32 BE", "data", 1, 0, "2147483.647"), ("S32 BE", "data", 1, 0, "-2147483.648"),
    ("S32 BE", "data", 1, 0, "2147483.648"),
    ("U32 BE", "data", 0, 0, "100"), ("U32 BE", "data", 0, 0, "3000000000"),
    ("U32 BE", "data", 0, 0, "4294967295"), ("U32 BE", "data", 0, 0, "-1"),
    ("U16 LE Float Axis", "data", 1, 0, "655.35"), ("U16 LE Float Axis", "data", 1, 0, "-1"),
    ("U16 LE Float Axis", "axis", 1, 0, "123.5"),
    ("U16 LE Float Axis", "axis", 1, 0, "340282350000000000000000000000000000000"),
    ("Map 4x3", "data", 1, 1, "0"), ("Map 4x3", "data", 1, 1, "100.002"),
    ("Map 4x3", "data", 2, 0, "-50.5"), ("Map 4x3", "x", 1, 0, "41"),
    ("Map 4x3", "y", 2, 0, "7000"),
    ("Div Zero", "data", 1, 0, "50"), ("Div Zero", "data", 1, 0, "0"),
    ("Inconsistent Inverse", "data", 0, 0, "10"),
    ("No Inverse", "data", 0, 0, "100.5"),
    ("No Endian U16", "data", 0, 0, "1000"),
    ("Clamp U8", "data", 0, 0, "100"), ("Clamp U8", "data", 0, 0, "150"),
    ("Clamp U8", "data", 0, 0, "300"),
    ("Half Step S8", "data", 0, 0, "1.25"), ("Half Step S8", "data", 0, 0, "-1.25"),
    ("Half Step S8", "data", 0, 0, "-0.75"),
    ("Float Specials", "data", 0, 0, "0.1"),
    ("Masked", "data", 0, 0, "3"),
]

# Cells are named by storage index (y * sizeX + x), as RomRaider counts them;
# rrX/rrY is the same cell in RomRaider's own coordinates for its probe.
EDGE_EDITS = [
    {"table": "Map 4x3", "index": 6, "rrX": 2, "rrY": 1, "mode": "rawStep", "rawStep": 1},
    {"table": "S16 LE", "index": 5, "rrX": 5, "rrY": 0, "mode": "typed", "input": "-0.15"},
    {"table": "U32 BE", "index": 2, "rrX": 2, "rrY": 0, "mode": "typed", "input": "3000000000"},
    {"table": "S8 Offset", "index": 0, "rrX": 0, "rrY": 0, "mode": "typed", "input": "-12"},
]

LITTLE_DEF = """<?xml version="1.0" encoding="UTF-8"?>
<roms>
  <rom base="TTLITTLEBASE">
    <romid>
      <xmlid>TTORACLE2</xmlid>
      <internalidaddress>100</internalidaddress>
      <internalidstring>TTLITTLE</internalidstring>
      <filesize>64kb</filesize>
      <memmodel endian="little">SH7058</memmodel>
    </romid>
    <table name="Inherited U16 Declared Big" storageaddress="2000"/>
    <table name="Inherited Float" storageaddress="2020"/>
    <table type="2D" name="Own S32" storagetype="int32" endian="big" storageaddress="2040" sizey="3">
      <scaling units="u" expression="x*0.5" to_byte="x/0.5" format="0.0"/>
    </table>
  </rom>
  <rom>
    <romid>
      <xmlid>TTLITTLEBASE</xmlid>
      <filesize>64kb</filesize>
    </romid>
    <table type="2D" name="Inherited U16 Declared Big" storagetype="uint16" endian="big" sizey="4">
      <scaling units="u" expression="x*0.25" to_byte="x/0.25" format="0.00"/>
    </table>
    <table type="2D" name="Inherited Float" storagetype="float" endian="big" sizey="3">
      <scaling units="u" expression="x" to_byte="x" format="0.000"/>
    </table>
  </rom>
</roms>
"""

LITTLE_VALUES = [
    (0x2000, "<4H", [1, 256, 4660, 65535]),
    (0x2020, "<3f", [1.5, -2.25, 1000.125]),
    (0x2040, "<3i", [-7, 7, 2147483647]),
]


def derive_single_checksum(source, target):
    """A community definition with its checksum declaration restated in the
    form this implementation accepts (test/ecu_studio/rom/workspace/support/
    workspace_fixtures.dart: one 2D uint8 "Checksum Fix") and "Checksum Fix 2"
    left out. Every other table is the community definition's own."""
    tree = ET.parse(source)
    for rom in tree.getroot().iter("rom"):
        for table in list(rom.findall("table")):
            name = table.get("name") or ""
            if not name.lower().startswith("checksum fix"):
                continue
            if name != "Checksum Fix":
                rom.remove(table)
            elif table.get("type") == "Switch":
                size = table.get("sizey")
                category = table.get("category") or "Checksum Fix"
                tail = table.tail
                table.clear()
                table.tail = tail
                table.attrib.update({"type": "2D", "name": name, "category": category,
                                     "storagetype": "uint8", "sizey": size})
    tree.write(target, encoding="utf-8", xml_declaration=True)


# ---------------------------------------------------------------------------

class Runner:
    def __init__(self, args):
        self.args = args
        self.upstream = os.path.abspath(os.path.expanduser(args.upstream))
        self.work = os.path.abspath(args.work)
        if os.path.commonpath([self.work, REPO_ROOT]) == REPO_ROOT:
            sys.exit("--work must be outside the repository")
        self.rr_root = os.path.join(self.upstream, "RomRaider_RomRaider")
        self.java_home = args.java_home or os.environ.get("JAVA_HOME") or self._java_home()
        self.results = []
        self.cases = []
        self.after_dart = []

    @staticmethod
    def _java_home():
        try:
            return subprocess.run(["/usr/libexec/java_home", "-v", "17"], check=True,
                                  capture_output=True, text=True).stdout.strip()
        except (OSError, subprocess.CalledProcessError):
            sys.exit("set JAVA_HOME or pass --java-home")

    def result(self, level, case, what, detail=""):
        self.results.append({"level": level, "case": case, "what": what, "detail": detail})
        log("%-8s %-28s %s%s" % (level, case, what, (" | " + detail) if detail else ""))

    # -- provenance --------------------------------------------------------

    def provenance(self):
        prov = {"repo": REPO_ROOT, "upstream": {}}
        for name, commit in PINNED.items():
            head = git_head(os.path.join(self.upstream, name))
            prov["upstream"][name] = head
            if head != commit:
                sys.exit("%s is at %s, the ledger pins %s" % (name, head, commit))
        java = subprocess.run([os.path.join(self.java_home, "bin", "java"), "-version"],
                              capture_output=True, text=True)
        prov["java"] = (java.stderr or java.stdout).splitlines()[0]
        files = sorted(glob.glob(os.path.join(REPO_ROOT, "lib/ecu_studio/rom/**/*.dart"),
                                 recursive=True))
        files += [os.path.join(REPO_ROOT, PEER), DRIVER, os.path.abspath(__file__),
                  os.path.join(REPO_ROOT, "test/ecu_studio/rom/workspace/support/workspace_fixtures.dart")]
        prov["sha256"] = {os.path.relpath(f, REPO_ROOT): sha256_file(f) for f in files}
        try:
            prov["git"] = subprocess.run(["git", "-C", REPO_ROOT, "rev-parse", "HEAD"],
                                         capture_output=True, text=True).stdout.strip()
        except OSError:
            prov["git"] = None
        self.prov = prov
        log("RomRaider %s, TD-D %s, callistoprime %s" % tuple(prov["upstream"][k][:12] for k in PINNED))
        log("java: %s" % prov["java"])
        for f, h in prov["sha256"].items():
            if f.startswith("lib/"):
                log("lib sha256 %s %s" % (h[:16], f))

    # -- build ---------------------------------------------------------------

    def build(self):
        javac = os.path.join(self.java_home, "bin", "javac")
        commit = PINNED["RomRaider_RomRaider"]
        out = os.path.join(self.work, "rr-build", commit[:12])
        classes = os.path.join(out, "classes")
        jars = sorted(glob.glob(os.path.join(self.rr_root, "lib", "common", "*.jar")))
        stamp = os.path.join(out, "built")
        if not os.path.exists(stamp):
            gen = os.path.join(out, "gen", "com", "romraider")
            os.makedirs(gen, exist_ok=True)
            os.makedirs(classes, exist_ok=True)
            # build.xml generates Version.java from this template with an Ant
            # filterset; the values only label the build.
            with open(os.path.join(self.rr_root, "src/main/java/com/romraider/Version.java.template")) as f:
                template = f.read()
            with open(os.path.join(gen, "Version.java"), "w") as f:
                f.write(re.sub(r"@[A-Za-z0-9_.]+@", "0", template))
            sources = sorted(glob.glob(os.path.join(self.rr_root, "src/main/java/**/*.java"), recursive=True))
            sources.append(os.path.join(gen, "Version.java"))
            listing = os.path.join(out, "sources.txt")
            with open(listing, "w") as f:
                f.write("\n".join(sources) + "\n")
            t = time.time()
            subprocess.run([javac, "-nowarn", "-encoding", "UTF-8", "--release", "8",
                            "-cp", ":".join(jars), "-d", classes, "@" + listing],
                           check=True, capture_output=True, text=True)
            with open(stamp, "w") as f:
                f.write("%d sources\n" % len(sources))
            log("built RomRaider %s: %d sources in %.1fs" % (commit[:12], len(sources), time.time() - t))
        driver = os.path.join(self.work, "driver")
        os.makedirs(driver, exist_ok=True)
        subprocess.run([javac, "-encoding", "UTF-8", "--release", "8", "-Xlint:-options",
                        "-cp", ":".join([classes] + jars), "-d", driver, DRIVER],
                       check=True, capture_output=True, text=True)
        self.classpath = ":".join([driver, classes] + jars + [
            os.path.join(self.rr_root, "i18n"),
            os.path.join(self.rr_root, "src/main/resources")])

    def rr(self, name, definition, image, romid=None, recompute=False, probes=None,
           tables=True):
        """One RomRaider load in a fresh JVM (Table.memModelEndian is static)."""
        out = os.path.join(self.work, "rr", name + ".json")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        cmd = [os.path.join(self.java_home, "bin", "java"), "-Djava.awt.headless=true",
               "-Duser.language=en", "-Duser.country=US", "-Dfile.encoding=UTF-8",
               "-cp", self.classpath, "RomRaiderOracle",
               "--definition", definition, "--image", image, "--out", out]
        if romid:
            cmd += ["--romid", romid]
        if not tables:
            cmd += ["--no-tables"]
        recompute_out = None
        if recompute:
            recompute_out = os.path.join(self.work, "img", name + ".rr-recompute.bin")
            cmd += ["--recompute-out", recompute_out]
        if probes:
            tsv = os.path.join(self.work, "rr", name + ".probes.tsv")
            with open(tsv, "w", encoding="utf-8") as f:
                for p in probes:
                    f.write("\t".join([p["table"], p["part"], str(p["x"]), str(p["y"]), p["input"]]) + "\n")
            cmd += ["--probes", tsv]
        with open(os.path.join(self.work, "rr", name + ".stderr"), "w") as err:
            subprocess.run(cmd, check=True, cwd=self.rr_root, stdout=err, stderr=err, timeout=900)
        with open(out) as f:
            dump = json.load(f)
        # A checksum table RomRaider dropped as faulty (Rom.java:312-332) is
        # reported as an error verdict instead of disappearing.
        for d in dump.get("checksumDialogs", []):
            if (d.get("dialog") or "").startswith("faulty"):
                dump.setdefault("checksums", []).append({"table": d["table"], "validateError": d["dialog"]})
        return dump, recompute_out

    # -- image pipeline ------------------------------------------------------

    def prepare(self, case):
        """Steps 1-3 for one case; returns the RomRaider dump of the final image."""
        cid = case["id"]
        img_dir = os.path.join(self.work, "img")
        os.makedirs(img_dir, exist_ok=True)
        address, ident, size = rom_identity(case["definition"], case["romId"])
        image = random_image(cid, size, address, ident)
        for addr, fmt, values in case.get("values", []):
            struct.pack_into(fmt, image, addr, *values)
        if case.get("lowercaseId"):
            image[address:address + len(ident)] = ident.lower()
        raw0 = os.path.join(img_dir, cid + ".0.bin")
        with open(raw0, "wb") as f:
            f.write(image)
        first, _ = self.rr(cid + ".0", case["definition"], raw0)
        if first.get("loadError") or first.get("fatal"):
            case["rrLoadError"] = first.get("loadError") or first.get("fatal")
            case["image"] = raw0
            return first
        tables = [{"table": d["table"], "offset": d["storageAddress"] - d["ramOffset"],
                   "entries": d["dataSize"] // 12}
                  for d in first.get("checksumDialogs", [])]
        if tables:
            second_edit = None
            if len(tables) > 1:
                edits = self.pick_edits(first, case)
                second_edit = next((e["offset"] for e in edits if e["mode"] == "rawStep"), None)
            case["ranges"] = write_checksum_headers(image, tables, second_edit)
            raw1 = os.path.join(img_dir, cid + ".1.bin")
            with open(raw1, "wb") as f:
                f.write(image)
            _, final = self.rr(cid + ".1", case["definition"], raw1, recompute=True)
        else:
            final = raw0
        case["image"] = final
        case["checksumTables"] = tables
        case["probes"] = case.get("probes") or self.pick_probes(first)
        dump, _ = self.rr(cid + ".2", case["definition"], final, probes=case["probes"])
        return dump

    @staticmethod
    def editable_candidates(dump):
        """Tables RomRaider decodes that have an inverse, by storage type."""
        picks = {}
        for t in sorted(dump.get("tables", []), key=lambda t: t["name"]):
            scale = t.get("scale") or {}
            if (t["type"] not in ("TABLE_2D", "TABLE_3D") or t["name"].lower().startswith("checksum")
                    or not scale.get("toByte") or t["bitMask"] or t["locked"]
                    or len(t["cells"]) < 4 or t["staticData"]):
                continue
            reals = [c for c in t["cells"] if "real" in c and isinstance(c["real"]["value"], float)]
            if len(reals) < 4:
                continue
            picks.setdefault(t["storageType"], []).append(t)
        return picks

    def pick_probes(self, dump):
        probes = []
        for storage, tables in sorted(self.editable_candidates(dump).items()):
            for t in tables[:2]:
                digits = format_digits(t["scale"].get("format"))
                digits = 6 if digits is None else digits
                cells = [c for c in t["cells"] if "real" in c and isinstance(c["real"]["value"], float)]
                for k in range(3):
                    target, source = cells[(k + 1) % len(cells)], cells[k]
                    probes.append(self._probe(t, target, plain(source["real"]["value"], digits)))
                a, b = cells[0]["real"]["value"], cells[1]["real"]["value"]
                if a != b:
                    probes.append(self._probe(t, cells[2], plain((a + b) / 2, 6)))
                probes.append(self._probe(t, cells[3], "1000000000"))
                probes.append(self._probe(t, cells[3], "-1000000000"))
        return probes

    @staticmethod
    def _probe(table, cell, text):
        x = cell.get("x", cell["index"])
        return {"table": table["name"], "part": "data", "x": x, "y": cell.get("y", 0), "input": text}

    def pick_edits(self, dump, case):
        """Per storage type, one table: a raw step at one cell and a typed
        value (another cell's value as RomRaider prints it) at the next."""
        edits = []
        for storage, tables in sorted(self.editable_candidates(dump).items()):
            t = tables[0]
            cells = [c for c in t["cells"] if "real" in c and isinstance(c["real"]["value"], float)]
            mid, other = cells[len(cells) // 2], cells[len(cells) // 2 + 1]
            digits = format_digits(t["scale"].get("format"))
            digits = 6 if digits is None else digits
            for cell, mode in ((mid, "rawStep"), (other, "typed")):
                edit = {"table": t["name"], "index": cell["index"], "rrX": cell.get("x", cell["index"]),
                        "rrY": cell.get("y", 0), "mode": mode, "offset": cell["offset"]}
                if mode == "rawStep":
                    edit["rawStep"] = 1
                else:
                    edit["input"] = plain(cells[0]["real"]["value"], digits)
                edits.append(edit)
        return edits

    # -- cases ---------------------------------------------------------------

    def build_cases(self):
        only = set(self.args.only.split(",")) if self.args.only else None
        defs = os.path.join(self.work, "defs")
        os.makedirs(defs, exist_ok=True)
        cases = []
        for cid, repo, path, romid, note in COMMUNITY:
            cases.append({"id": cid, "kind": "community", "note": note, "romId": romid,
                          "definition": os.path.join(self.upstream, repo, path)})
        derived = os.path.join(defs, "ZA1JA01N_single_checksum.xml")
        derive_single_checksum(os.path.join(self.upstream, "TD-D_SubaruDefs",
                                            "RomRaider/ecu/RR_ZA1JA01N.xml"), derived)
        cases.append({"id": "fa20-derived-za1ja01n", "kind": "derived", "romId": "ZA1JA01N",
                      "definition": derived,
                      "note": "RR_ZA1JA01N.xml with Checksum Fix restated as 2D uint8, Fix 2 left out"})
        edge = os.path.join(defs, "telltale_oracle_edges.xml")
        with open(edge, "w") as f:
            f.write(EDGE_DEF)
        edge_probes = [{"table": t, "part": p, "x": x, "y": y, "input": v} for t, p, x, y, v in EDGE_PROBES]
        cases.append({"id": "edge-types", "kind": "authored", "romId": "TTORACLE1", "definition": edge,
                      "values": EDGE_VALUES, "probes": edge_probes, "edits": EDGE_EDITS,
                      "note": "runner-authored: signed, int32/uint32, little-endian ints, specials"})
        cases.append({"id": "edge-lowercase-id", "kind": "authored", "romId": "TTORACLE1",
                      "definition": edge, "values": EDGE_VALUES, "lowercaseId": True,
                      "probes": edge_probes[:1], "edits": EDGE_EDITS[:1],
                      "expectRefusal": "documented: ours compares the internal id exactly "
                                       "(rom_definition.dart:748-751), RomID.checkMatch ignores case",
                      "note": "internal id written in lower case"})
        little = os.path.join(defs, "telltale_oracle_little.xml")
        with open(little, "w") as f:
            f.write(LITTLE_DEF)
        cases.append({"id": "edge-memmodel-little", "kind": "authored", "romId": "TTORACLE2",
                      "definition": little, "values": LITTLE_VALUES, "edits": [],
                      "probes": [{"table": "Own S32", "part": "data", "x": 1, "y": 0, "input": "-3.5"},
                                 {"table": "Inherited U16 Declared Big", "part": "data", "x": 2, "y": 0,
                                  "input": "1.25"}],
                      "note": "memmodel endian=little, tables inherited from a base"})
        self.cases = [c for c in cases if not only or c["id"] in only]

    # -- checksum variants (c) ----------------------------------------------

    def checksum_variants(self, base_case):
        """Edits of the checksum slots of a RomRaider-valid image."""
        with open(base_case["image"], "rb") as f:
            valid = f.read()
        tables = sorted(base_case["checksumTables"], key=lambda t: t["offset"])
        t0 = tables[0]
        off = t0["offset"]
        size = len(valid)

        def slot(img, k):
            return struct.unpack_from(">III", img, off + 12 * k)

        def put(img, k, start=None, end=None, value=None):
            s, e, v = slot(img, k)
            struct.pack_into(">III", img, off + 12 * k,
                             s if start is None else start & 0xFFFFFFFF,
                             e if end is None else end & 0xFFFFFFFF,
                             v if value is None else value & 0xFFFFFFFF)

        variants = []

        def add(name, why, fn):
            img = bytearray(valid)
            fn(img)
            variants.append((name, why, img))

        s0, e0, _ = slot(valid, 0)
        add("flip-byte", "one byte inside slot 0's range changed",
            lambda img: img.__setitem__(s0 + 0x100, img[s0 + 0x100] ^ 0xFF))
        add("bad-value", "slot 5's stored value off by one",
            lambda img: put(img, 5, value=slot(img, 5)[2] + 1))
        add("first-disabled", "slot 0 = {0, 0, 0x5AA5A55A}",
            lambda img: put(img, 0, 0, 0, CHECK_TOTAL))
        add("first-zero-pair", "slot 0 = {0, 0, 0x12345678}",
            lambda img: put(img, 0, 0, 0, 0x12345678))
        last = t0["entries"] - 1
        add("later-disabled", "last slot = {0, 0, 0x5AA5A55A}",
            lambda img: put(img, last, 0, 0, CHECK_TOTAL))
        add("covers-table", "slot 3 sums across the checksum table itself",
            lambda img: put(img, 3, start=off - 0x100, end=off + 0x40))
        s2, e2, _ = slot(valid, 2)
        add("end-unaligned", "slot 2 end + 2 (straddles a word)",
            lambda img: put(img, 2, end=e2 + 2))
        s4, e4, _ = slot(valid, 4)
        add("start-unaligned", "slot 4 start + 2",
            lambda img: put(img, 4, start=s4 + 2))
        add("end-beyond-image", "slot 1 end past the end of the image",
            lambda img: put(img, 1, end=size + 0x100))
        s6, e6, _ = slot(valid, 6)
        add("inverted", "slot 6 = {end, start}",
            lambda img: put(img, 6, start=e6, end=s6))
        out = []
        for name, why, img in variants:
            vid = "cks-%s" % name
            path = os.path.join(self.work, "img", vid + ".bin")
            with open(path, "wb") as f:
                f.write(img)
            dump, recomputed = self.rr(vid, base_case["definition"], path, recompute=True, tables=False)
            after = None
            if recomputed:
                after, _ = self.rr(vid + ".after", base_case["definition"], recomputed, tables=False)
            out.append({"id": vid, "why": why, "image": path, "recomputed": recomputed,
                        "rr": dump, "rrAfter": after})
        return out

    # -- run -----------------------------------------------------------------

    def dart(self, label, cases):
        """One `flutter test` run of the peer over [cases]; returns id -> output."""
        dart = os.path.join(self.work, "dart")
        os.makedirs(dart, exist_ok=True)
        for entry in cases:
            entry["out"] = os.path.join(dart, entry["id"] + ".json")
            if os.path.exists(entry["out"]):
                os.remove(entry["out"])
        job_path = os.path.join(self.work, "dart-job-%s.json" % label)
        with open(job_path, "w") as f:
            json.dump({"cases": cases}, f, indent=1)
        t = time.time()
        flutter = subprocess.run(["flutter", "test", "--no-pub", PEER], cwd=REPO_ROOT,
                                 env=dict(os.environ, ROMRAIDER_ORACLE_JOB=job_path),
                                 capture_output=True, text=True, timeout=3600)
        with open(os.path.join(self.work, "flutter-%s.log" % label), "w") as f:
            f.write(flutter.stdout + flutter.stderr)
        log("flutter test (%s, %d cases) %s in %.1fs" % (
            label, len(cases), "passed" if flutter.returncode == 0 else "FAILED (exit %d)" % flutter.returncode,
            time.time() - t))
        if flutter.returncode != 0:
            self.result("FAIL", "-", "flutter peer run (%s)" % label, (flutter.stdout + flutter.stderr)[-600:])
        ours = {}
        for entry in cases:
            if os.path.exists(entry["out"]):
                with open(entry["out"]) as f:
                    ours[entry["id"]] = json.load(f)
            else:
                self.result("FAIL", entry["id"], "peer wrote no output")
        return ours

    def run(self):
        os.makedirs(self.work, exist_ok=True)
        self.provenance()
        self.build()
        self.build_cases()
        self.layouts = {}
        for case in self.cases:
            t = time.time()
            case["rr"] = self.prepare(case)
            log("prepared %-28s %.1fs" % (case["id"], time.time() - t))
            self.layouts[case["id"]] = [
                {"table": c["table"], "storageAddress": c["storageAddress"],
                 "ramOffset": c["ramOffset"], "entryCount": c["dataSize"] // 12}
                for c in case["rr"].get("checksums", []) if "storageAddress" in c]
            if "edits" not in case:
                case["edits"] = self.pick_edits(case["rr"], case)
            typed = [{"table": e["table"], "part": "data", "x": e["rrX"], "y": e["rrY"],
                      "input": e["input"]} for e in case["edits"] if e["mode"] == "typed"]
            if typed and not case["rr"].get("loadError"):
                # RomRaider's own encoding of every typed edit, for the
                # comparison after export.
                dump, _ = self.rr(case["id"] + ".edits", case["definition"], case["image"],
                                  probes=typed, tables=False)
                case["rrTypedEdits"] = dump.get("probes", [])

        variants = []
        base = next((c for c in self.cases if c["id"] == "fa20-za1ja01n" and c.get("checksumTables")), None)
        if base:
            variants = self.checksum_variants(base)

        cases = []
        for case in self.cases:
            cases.append({
                "id": case["id"], "definitions": [case["definition"]], "romId": case["romId"],
                "image": case["image"], "checksumLayouts": self.layouts.get(case["id"], []),
                "discoverLayout": True,
                "probes": [dict(p, bits=bits_of(float(p["input"]))) for p in case.get("probes", [])],
                "profileRegions": self.profile_regions(case),
                "workspace": {
                    "edits": [dict(e, bits=bits_of(float(e["input"]))) if e["mode"] == "typed" else e
                              for e in case.get("edits", [])],
                    "profileRegions": self.profile_regions(case),
                    "exportOut": os.path.join(self.work, "img", case["id"] + ".exported.bin"),
                    "patchedOut": os.path.join(self.work, "img", case["id"] + ".patched.bin"),
                },
            })
        for v in variants:
            for label, path in (("before", v["image"]), ("after", v["recomputed"])):
                if path:
                    cases.append({"id": "%s.%s" % (v["id"], label), "definitions": [base["definition"]],
                                  "romId": base["romId"], "image": path, "decode": False,
                                  "checksumLayouts": self.layouts[base["id"]]})
        ours = self.dart("main", cases)

        for case in self.cases:
            mine = ours.get(case["id"])
            if mine is None:
                continue
            self.compare_case(case, mine)
            self.compare_edits(case, mine)
        for v in variants:
            self.compare_variant(v, ours.get(v["id"] + ".before"), ours.get(v["id"] + ".after"))

        # Edited (not exported) community images: ours verifies the bytes
        # RomRaider judged, before and after RomRaider's own recompute.
        second = []
        for case, patched, recomputed, dump in self.after_dart:
            for label, path in (("patched", patched), ("patched-recomputed", recomputed)):
                second.append({"id": "%s.%s" % (case["id"], label), "definitions": [case["definition"]],
                               "romId": case["romId"], "image": path, "decode": False,
                               "checksumLayouts": self.layouts[case["id"]]})
        if second:
            ours2 = self.dart("edited", second)
            for case, patched, recomputed, dump in self.after_dart:
                cid = case["id"]
                one = ours2.get(cid + ".patched")
                two = ours2.get(cid + ".patched-recomputed")
                if one:
                    self.compare_checksums(cid, dump.get("checksums", []), one.get("checksums", []),
                                           "edited, not recomputed",
                                           required="invalid" if case["kind"] == "community" else None)
                if two:
                    self.compare_checksums(cid, dump.get("recompute", {}).get("after", []),
                                           two.get("checksums", []), "edited, after RomRaider's recompute",
                                           required="valid")
        self.summary()

    @staticmethod
    def profile_regions(case):
        size = rom_identity(case["definition"], case["romId"])[2]
        regions, cursor = [], 0
        for t in sorted(case.get("checksumTables", []), key=lambda t: t["offset"]):
            if t["offset"] > cursor:
                regions.append({"start": cursor, "length": t["offset"] - cursor, "kind": "calibration_and_code"})
            regions.append({"start": t["offset"], "length": t["entries"] * 12, "kind": "checksum_table"})
            cursor = t["offset"] + t["entries"] * 12
        if cursor < size:
            regions.append({"start": cursor, "length": size - cursor, "kind": "calibration_and_code"})
        return regions

    # -- comparison ----------------------------------------------------------

    @staticmethod
    def storage_of(name):
        return {"uint8": (1, False), "int8": (1, True), "uint16": (2, False), "int16": (2, True),
                "uint32": (4, False), "int32": (4, True), "float32": (99, False)}.get(name)

    @staticmethod
    def issue_key(t):
        """The first reason ours gives, without table-specific names."""
        if not t.get("issues"):
            return None
        code, _, rest = t["issues"][0][len("TableIssue("):-1].partition(", ")
        if code == "axisNotViewable":
            for axis in (t.get("xAxis"), t.get("yAxis")):
                if axis and axis.get("issues"):
                    return "axis: " + Runner.issue_key(axis)
            return code
        if code in ("missingAttribute", "unsupportedAttribute", "unsupportedStorageType", "unknownKind",
                    "unknownChildElement", "invalidForwardExpression", "missingScaling"):
            return "%s %s" % (code, rest)
        return code

    def compare_cells(self, rr_t, our_t, stats, where):
        """Compares one table or axis that both sides decoded."""
        problems = []
        rr_off = rr_t["storageAddress"] - rr_t["ramOffset"]
        our_off = our_t["storageAddress"] - our_t["ramOffset"]
        if rr_off != our_off:
            problems.append("address rr=0x%x ours=0x%x" % (rr_off, our_off))
        storage = self.storage_of(our_t.get("storageType"))
        if storage and rr_t["storageType"] != storage[0]:
            problems.append("storage rr=%s ours=%s" % (rr_t["storageType"], our_t["storageType"]))
        elif storage and storage[0] != 99 and rr_t["signed"] != storage[1]:
            problems.append("signedness rr=%s ours=%s" % (rr_t["signed"], our_t["storageType"]))
        # The scaling as written. Where ours has none RomRaider falls back to
        # its raw scale, and an unstated format is "#.##" there (Scale.java:33-42).
        ours_scaling = our_t.get("scaling")
        rr_scale = rr_t.get("scale") or {}
        if ours_scaling is not None and ours_scaling.get("forward") is None:
            # A <scaling> without expression=: RomRaider keeps its default
            # "x" (Scale.java:36) and shows the raw number; ours has no
            # forward expression and shows none (counted as "no scaling").
            if rr_scale.get("expression") != "x":
                problems.append("expression rr=%r ours none" % rr_scale.get("expression"))
            else:
                stats["scalings_no_expression"] += 1
        elif ours_scaling is not None:
            stats["scalings"] += 1
            if ours_scaling.get("forward") != rr_scale.get("expression"):
                problems.append("expression rr=%r ours=%r" % (rr_scale.get("expression"), ours_scaling.get("forward")))
            elif ours_scaling.get("inverse") != rr_scale.get("toByte"):
                problems.append("to_byte rr=%r ours=%r" % (rr_scale.get("toByte"), ours_scaling.get("inverse")))
            elif ours_scaling.get("format") is not None and ours_scaling["format"] != rr_scale.get("format"):
                problems.append("format rr=%r ours=%r" % (rr_scale.get("format"), ours_scaling.get("format")))
            else:
                stats["scalings_equal"] += 1
        rr_cells = sorted(rr_t["cells"], key=lambda c: c["index"])
        our_cells = our_t.get("cells") or []
        if len(rr_cells) != len(our_cells):
            problems.append("cells rr=%d ours=%d" % (len(rr_cells), len(our_cells)))
        fmt = (our_t.get("scaling") or {}).get("format")
        digits = format_digits(fmt)
        tolerance = None if digits is None else 0.5 * 10 ** -digits
        for rc, oc in zip(rr_cells, our_cells):
            stats["cells"] += 1
            if rc["index"] != oc["index"]:
                problems.append("cell order rr=%d ours=%d" % (rc["index"], oc["index"]))
                break
            if rc.get("bytes") and oc.get("bytes") and rc["bytes"] != oc["bytes"]:
                problems.append("cell %d bytes rr=%s ours=%s" % (rc["index"], rc["bytes"], oc["bytes"]))
                continue
            rb, ob = rc["raw"]["bits"], oc["raw"]["bits"]
            if rb == ob or (is_nan_bits(rb) and is_nan_bits(ob)):
                stats["raw_exact"] += 1
            else:
                problems.append("cell %d raw rr=%s ours=%s" % (rc["index"], rc["raw"]["value"], oc["raw"]["value"]))
                continue
            if "real" not in rc:
                stats["real_rr_error"] += 1
                continue
            rr_value = value_of(rc["real"]["bits"])
            rr_finite = rr_value == rr_value and abs(rr_value) != float("inf")
            if oc["real"] is None:
                if oc["failure"] == "noScaling":
                    stats["real_no_scaling"] += 1
                elif not rr_finite and oc["failure"] in ("nonFiniteInput", "nonFiniteResult", "divisionByZero"):
                    stats["real_both_nonfinite"] += 1
                else:
                    problems.append("cell %d real rr=%s ours none (%s)" % (
                        rc["index"], rc["real"]["value"], oc["failure"]))
                continue
            if rc["real"]["bits"] == oc["real"]["bits"]:
                stats["real_exact"] += 1
            elif rr_finite and tolerance is not None and abs(rr_value - value_of(oc["real"]["bits"])) <= tolerance:
                stats["real_within_format"] += 1
            else:
                problems.append("cell %d real rr=%s ours=%s (format %s)" % (
                    rc["index"], rc["real"]["value"], oc["real"]["value"], fmt))
        return ["%s: %s" % (where, p) for p in problems]

    def compare_case(self, case, mine):
        cid = case["id"]
        rr = case["rr"]
        if mine.get("error"):
            self.result("FAIL", cid, "peer error", mine["error"])
            return
        if rr.get("loadError") or rr.get("fatal"):
            viewable = sum(1 for t in mine.get("tables", []) if "cells" in t)
            self.result("FINDING" if viewable else "PASS", cid, "RomRaider did not load the image",
                        "%s; ours: %s, %d tables decoded" % (rr.get("loadError") or rr.get("fatal"),
                                                           mine.get("matchVerdict") or mine.get("resolveError"),
                                                           viewable))
            return
        if mine.get("resolveError"):
            self.result("FINDING", cid, "ours cannot resolve a definition RomRaider loads", mine["resolveError"])
            return
        stats = {k: 0 for k in ("cells", "raw_exact", "real_exact", "real_within_format", "real_both_nonfinite",
                                "real_no_scaling", "real_rr_error", "labels_exact", "labels_trimmed",
                                "shapes_equal", "scalings", "scalings_equal", "scalings_no_expression")}
        ours_by_name = {t["name"]: t for t in mine.get("tables", [])}
        rr_names = set()
        compared, switches, problems = 0, 0, []
        refused, examples = {}, {}
        for rt in rr.get("tables", []):
            name = rt["name"]
            rr_names.add(name)
            ot = ours_by_name.get(name)
            if ot is None:
                problems.append("%r: RomRaider shows it, ours has no table of that name" % name)
                continue
            if rt["type"] == "SWITCH":
                switches += 1
                if ot["kind"] not in ("switchTable", "bitwiseSwitch"):
                    problems.append("%r: RomRaider switch, ours %s" % (name, ot["kind"]))
                continue
            if "cells" not in ot:
                key = self.issue_key(ot)
                if key is None and ot.get("decodeError"):
                    key = "decodeError " + ot["decodeError"].split("(")[1].split(",")[0]
                key = key or "not decoded"
                refused[key] = refused.get(key, 0) + 1
                examples.setdefault(key, name)
                views = mine.get("overlapReads", {}).get(name)
                if views:
                    counts = dict.fromkeys(stats, 0)
                    differences = self.compare_cells(rt, views["data"], counts, name)
                    differences += self.compare_cells(rt["axis"], views["axis"], counts, name + "/axis")
                    self.result("FAIL" if differences or counts["real_within_format"] else "PASS", cid,
                                "independent data and axis reads for %r (overlap refused)" % name,
                                "; ".join(differences) or "%d cells, %d raw exact, %d scaled exact, %d both non-finite" %
                                (counts["cells"], counts["raw_exact"], counts["real_exact"], counts["real_both_nonfinite"]))
                continue
            compared += 1
            # Shape: the kind, and for 3D tables both dimensions. Cells are
            # matched by storage index, so a transposed table would otherwise
            # only show in its axis lengths.
            kind = {"TABLE_1D": "table1D", "TABLE_2D": "table2D", "TABLE_3D": "table3D"}.get(rt["type"])
            if kind != ot["kind"]:
                problems.append("%r: type rr=%s ours=%s" % (name, rt["type"], ot["kind"]))
            elif rt["type"] == "TABLE_3D" and (rt["sizeX"], rt["sizeY"]) != (ot["sizeX"], ot["sizeY"]):
                problems.append("%r: size rr=%sx%s ours=%sx%s" % (name, rt["sizeX"], rt["sizeY"],
                                                                 ot["sizeX"], ot["sizeY"]))
            else:
                stats["shapes_equal"] += 1
            problems += self.compare_cells(rt, ot, stats, repr(name))
            if rt["type"] == "TABLE_3D":
                rr_axes = [("x", rt.get("xAxis")), ("y", rt.get("yAxis"))]
            elif rt["type"] == "TABLE_2D":
                rr_axes = [("axis", rt.get("axis"))]
            else:
                rr_axes = []
            for which, ra in rr_axes:
                if ra is None or not ra.get("declared"):
                    continue
                oa = {"x": ot.get("xAxis"), "y": ot.get("yAxis")}.get(which) or \
                    (ot.get("xAxis") or ot.get("yAxis") if which == "axis" else None)
                where = "%r/%s" % (name, which)
                if ra["staticData"]:
                    # RomRaider keeps the blanks around a label (it splits the
                    # text only on tab, newline, CR and form feed, DataCell.java
                    # :69-75); ours trims them (rom_definition.dart:1427).
                    labels = [c.get("static") or "" for c in sorted(ra["cells"], key=lambda c: c["index"])]
                    theirs = oa.get("labels") if oa else None
                    if theirs == labels:
                        stats["labels_exact"] += len(labels)
                    elif theirs == [label.strip(" \t\r\n") for label in labels]:
                        stats["labels_trimmed"] += len(labels)
                    else:
                        problems.append("%s: static labels rr=%s ours=%s" % (where, labels, theirs))
                    continue
                if oa is None or "cells" not in oa:
                    problems.append("%s: RomRaider decodes the axis, ours %s" % (
                        where, "has none" if oa is None else "does not decode it"))
                    continue
                problems += self.compare_cells(ra, oa, stats, where)
        ours_only = [t["name"] for t in mine.get("tables", []) if "cells" in t and t["name"] not in rr_names]
        detail = ("rr tables %d (switch %d), ours %d; both decoded %d; cells %d: raw exact %d, real exact %d, "
                  "within format %d, both non-finite %d, ours no scaling %d, rr no value %d; static labels "
                  "exact %d, equal after trimming blanks %d; type/3D size equal %d of %d; scaling text equal "
                  "%d of %d (+%d without expression=, RomRaider's default x)" % (
                      len(rr.get("tables", [])), switches, len(mine.get("tables", [])), compared, stats["cells"],
                      stats["raw_exact"], stats["real_exact"], stats["real_within_format"],
                      stats["real_both_nonfinite"], stats["real_no_scaling"], stats["real_rr_error"],
                      stats["labels_exact"], stats["labels_trimmed"], stats["shapes_equal"], compared,
                      stats["scalings_equal"], stats["scalings"], stats["scalings_no_expression"]))
        if problems:
            self.result("FAIL", cid, "decode: %d disagreement(s)" % len(problems), detail)
            for p in problems[:30]:
                self.result("FAIL", cid, "decode " + p)
        else:
            self.result("PASS", cid, "decode", detail)
        if stats["real_within_format"]:
            self.result("FINDING", cid, "scaled values equal only within the display format",
                        "%d cells" % stats["real_within_format"])
        expected = case.get("expectRefusal")
        for key, n in sorted(refused.items(), key=lambda kv: -kv[1]):
            level = "REFUSAL" if compared or expected else "FINDING"
            self.result(level, cid, "ours declines %d table(s) RomRaider decodes: %s" % (n, key),
                        "e.g. %r%s" % (examples[key], ("; " + expected) if expected else ""))
        if ours_only:
            self.result("FINDING", cid, "ours decodes %d table(s) RomRaider does not instantiate" % len(ours_only),
                        ", ".join(repr(n) for n in ours_only[:6]))
        self.compare_checksums(cid, rr.get("checksums", []), mine.get("checksums", []), "baseline")
        found = mine.get("discoveredLayout") or {}
        if rr.get("checksums"):
            if found.get("refusal"):
                self.result("REFUSAL" if expected else "FINDING", cid,
                            "ours finds no checksum layout (%s)" % found["refusal"],
                            "; ".join("%r %s %s [%s]" % (d["name"], d["kind"], d["resolution"], ", ".join(d["issues"]))
                                      for d in found.get("declarations", [])))
            else:
                expected_layouts = sorted((c["storageAddress"], c["ramOffset"], c["entryCount"])
                                          for c in self.layouts[cid])
                actual_layouts = sorted((c["tableAddress"], c["ramOffset"], c["entryCount"])
                                        for c in found["layouts"])
                self.result("PASS" if actual_layouts == expected_layouts else "FAIL", cid,
                            "discovered checksum layouts (address, RAM offset, slots)",
                            "RomRaider %s, ours %s" % (expected_layouts, actual_layouts))
        elif found.get("declarations") and found.get("refusal"):
            self.result("FINDING", cid, "RomRaider instantiates no checksum table; ours holds %d unresolved "
                        "declaration(s) and refuses (%s)" % (len(found["declarations"]), found["refusal"]),
                        "; ".join("%r %s" % (d["name"], d["resolution"]) for d in found["declarations"]))
        self.compare_probes(cid, rr.get("probes", []), mine.get("probes", []), rr)

    @staticmethod
    def verdict_rr(c):
        if "validateError" in c:
            return ("error", c["validateError"].split(" @")[0])
        v = c.get("validate")
        if v == 0:
            return ("valid", None)
        if v == -1:
            return ("allDisabled", None)
        return ("invalid", v - 1)

    @staticmethod
    def verdict_ours(c):
        if c.get("refusal"):
            return ("refused", c["refusal"])
        v = c["verdict"]
        if v == "allActiveEntriesOk":
            return ("valid", None)
        if v == "allDisabled":
            return ("allDisabled", None)
        if v == "hasMismatch":
            first = next(e for e in c["entries"] if e["status"] == "mismatch")
            return ("invalid", first["index"])
        first = next(e for e in c["entries"] if e["status"] in ("skipped", "malformedRange", "overlapsTable")
                     or (e["status"] == "ok" and e["summedStart"] is None))
        return ("refused", "%s at slot %d%s" % (first["status"], first["index"],
                                                (" (%s)" % first["defect"]) if first.get("defect") else ""))

    def compare_checksums(self, cid, rr_list, our_list, label, required=None):
        ours = {c["table"]: c for c in our_list}
        if required and {c["table"] for c in rr_list} != {t["table"] for t in self.layouts[cid]}:
            self.result("FAIL", cid, "checksum %s: RomRaider table set changed" % label)
        for c in rr_list:
            o = ours.get(c["table"])
            if o is None:
                self.result("FAIL" if required or "validateError" not in c else "PASS", cid,
                            "checksum %s %r: no layout for ours" % (label, c["table"]),
                            "rr %s" % (self.verdict_rr(c),))
                continue
            rv, ov = self.verdict_rr(c), self.verdict_ours(o)
            text = "rr %s, ours %s" % (rv[0] + ("" if rv[1] is None else
                                                (" at slot %d" % rv[1] if isinstance(rv[1], int) else " (%s)" % rv[1])),
                                       ov[0] + ("" if ov[1] is None else
                                                (" at slot %d" % ov[1] if isinstance(ov[1], int) else " (%s)" % ov[1])))
            entries = self.compare_entries(c, o)
            if required and (rv != ov or rv[0] != required):
                entries.append("expected %s from both readers" % required)
            if rv == ov and not entries:
                self.result("PASS", cid, "checksum %s %r" % (label, c["table"]), text)
            elif rv[0] in ("invalid", "error") and ov[0] == "refused" and not entries:
                self.result("PASS", cid, "checksum %s %r: neither accepts it" % (label, c["table"]), text)
            elif rv[0] == "valid" and ov[0] == "refused" and not entries:
                self.result("REFUSAL", cid, "checksum %s %r: ours refuses a table RomRaider accepts" % (
                    label, c["table"]), text)
            else:
                self.result("FAIL", cid, "checksum %s %r" % (label, c["table"]),
                            text + ("; " + "; ".join(entries[:4]) if entries else ""))

    @staticmethod
    def compare_entries(rr_c, our_c):
        """Slots both sides summed and judged differently."""
        out = []
        ours = {e["index"]: e for e in our_c.get("entries", [])}
        for e in rr_c.get("entries", []):
            if e.get("firstSlotDisablesAll"):
                break
            o = ours.get(e["index"])
            if o is None or "result" not in e or o["status"] not in ("ok", "mismatch"):
                continue
            if (e["result"] == 0) != (o["status"] == "ok"):
                out.append("slot %d rr %s ours %s" % (e["index"], "ok" if e["result"] == 0 else "mismatch",
                                                      o["status"]))
        return out

    def compare_probes(self, cid, rr_probes, our_probes, rr):
        if not rr_probes:
            return
        counts = {"same": 0, "ours right": 0, "refused": 0, "over-refused": 0, "both refuse": 0}
        lines = []
        tables = {t["name"]: t for t in rr.get("tables", [])}
        for rp, op in zip(rr_probes, our_probes):
            tag = "%s[%s %d,%d] %r" % (rp["table"], rp["part"], rp["x"], rp["y"], rp["input"])
            if rp.get("parsed", {}).get("bits") != bits_of(float(rp["input"])):
                lines.append(("FAIL", "probe %s: RomRaider parsed the text as %s" % (tag, rp.get("parsed"))))
                continue
            reason = op.get("refusal") or op.get("error")
            if op.get("writability"):
                reason += "/" + op["writability"]
            if "error" in rp:
                if reason:
                    counts["both refuse"] += 1
                    lines.append(("PASS", "probe %s: both refuse (rr %s; ours %s)" % (
                        tag, rp["error"].split(" @")[0], reason)))
                else:
                    lines.append(("FINDING", "probe %s: RomRaider refuses (%s), ours stores %s" % (
                        tag, rp["error"].split(" @")[0], op.get("bytes"))))
                continue
            requested = float(rp["input"])
            rr_real = value_of(rp["realAfter"]["bits"])
            digits = format_digits((self._table_scale(tables, rp) or {}).get("format"))
            tolerance = 0.0 if digits is None else 0.5 * 10 ** -digits
            rr_as_asked = rr_real == rr_real and abs(rr_real - requested) <= tolerance
            rr_text = "raw %s = %s%s" % (rp["rawAfter"]["value"], rp["realAfter"]["value"],
                                         "" if rp["bytesAfter"] != rp["bytesBefore"] else " (bytes unchanged)")
            if op.get("bytes") is not None:
                if op["bytes"] == rp["bytesAfter"]:
                    counts["same"] += 1
                    continue
                ours_real = op.get("real") and value_of(op["real"]["bits"])
                if ours_real is not None and abs(ours_real - requested) <= tolerance and not rr_as_asked:
                    counts["ours right"] += 1
                    lines.append(("FINDING", "probe %s: RomRaider stores %s, not the request; ours stores raw %s = %s" % (
                        tag, rr_text, op["raw"]["value"], op["real"]["value"])))
                else:
                    lines.append(("FAIL", "probe %s: rr %s (bytes %s), ours raw %s (bytes %s)" % (
                        tag, rr_text, rp["bytesAfter"], op["raw"]["value"], op["bytes"])))
                continue
            documented = (op.get("refusal") in ("outsideDeclaredRange", "readOnly", "notViewable")
                          or not rr_as_asked)
            if documented:
                counts["refused"] += 1
                lines.append(("REFUSAL", "probe %s: ours refuses (%s); RomRaider stores %s" % (tag, reason, rr_text)))
            else:
                counts["over-refused"] += 1
                lines.append(("FINDING", "probe %s: ours refuses (%s), RomRaider stores the request: %s" % (
                    tag, reason, rr_text)))
        worst = "FAIL" if any(l[0] == "FAIL" for l in lines) else \
            "FINDING" if any(l[0] == "FINDING" for l in lines) else \
            "REFUSAL" if not counts["same"] and counts["refused"] else "PASS"
        self.result(worst, cid, "probes: %d typed values" % len(rr_probes),
                    ", ".join("%s %d" % kv for kv in counts.items()))
        for level, text in lines:
            self.result(level, cid, text)

    @staticmethod
    def _table_scale(tables, rp):
        t = tables.get(rp["table"])
        if t is None:
            return None
        part = {"x": "xAxis", "y": "yAxis", "axis": "axis"}.get(rp["part"])
        if part:
            t = t.get(part) or {}
        return t.get("scale")

    # -- edits (b) -----------------------------------------------------------

    def compare_edits(self, case, mine):
        cid = case["id"]
        community_checksums = case["kind"] == "community" and bool(self.layouts.get(cid))
        ws = mine.get("workspace")
        if not ws:
            return
        applied = [e for e in ws.get("edits", []) if "applied" in e]
        self.result("PASS" if ws["compatibility"]["definition"] == "match" or case.get("expectRefusal")
                    else "FINDING", cid, "workspace opened",
                    "definition %s, tiers %s, checksum %s" % (
                        ws["compatibility"]["definition"], ws["tiers"], ws["checksumStatus"]["state"]))
        for e in ws.get("edits", []):
            if "applied" not in e:
                declined = e.get("rejected") or e.get("tableEditRefusal") or \
                    (e.get("access") or {}).get("tier") == "unavailable"
                self.result("REFUSAL" if declined else "FAIL", cid,
                            "edit %r cell %s %s not applied" % (e["table"], e["index"], e["mode"]),
                            "rejected %s %s; table edit %s; access %s; %s" % (
                                e.get("rejected"), e.get("rejectedAccess") or "", e.get("tableEditRefusal"),
                                e.get("access"), e.get("error") or ""))
        expect_export = case["kind"] in ("derived", "authored") and not case.get("expectRefusal")
        if ws.get("exportRefused"):
            level = "FAIL" if expect_export else "FINDING" if case["kind"] == "community" else "REFUSAL"
            self.result(level, cid, "export refused: %s" % ws["exportRefused"]["reason"],
                        "%d edit(s) applied in the workspace; checksum %s" % (
                            len(applied), ws["checksumStatus"]["state"]))
        elif ws.get("export"):
            ex = ws["export"]
            self.result("PASS", cid, "export", "%d bytes changed, %d checksum value(s) rewritten, "
                        "checksumsNotUpdated %s, review blockers %s" % (
                            ex["changedByteCount"], len(ex["checksumEntriesChanged"]), ex["checksumsNotUpdated"],
                            ",".join(ex["flashBlockers"])))
        if not applied:
            if community_checksums:
                self.result("FAIL", cid, "no applied edit for the stale checksum control")
            return
        exported = os.path.join(self.work, "img", cid + ".exported.bin")
        patched = os.path.join(self.work, "img", cid + ".patched.bin")
        # RomRaider reads the bytes of the edits: the exported image when
        # there is one, else the table-edit bytes applied without checksums.
        target, label = (exported, "exported") if ws.get("export") else (patched, "patched")
        if not os.path.exists(target):
            self.result("FAIL", cid, "no %s image written" % label)
            return
        dump, recomputed = self.rr(cid + "." + label, case["definition"], target, recompute=True)
        if dump.get("loadError") or dump.get("fatal"):
            self.result("FAIL", cid, "RomRaider cannot load the %s image" % label,
                        dump.get("loadError") or dump.get("fatal"))
            return
        rr_tables = {t["name"]: t for t in dump.get("tables", [])}
        typed = {(p["table"], p["x"], p["y"], p["input"]): p for p in case.get("rrTypedEdits", [])}
        for e in applied:
            t = rr_tables.get(e["table"])
            cell = None if t is None else next((c for c in t["cells"] if c["index"] == e["index"]), None)
            want_raw = e["applied"]["rawStored"]["bits"]
            want_real = e["applied"]["valueStored"]["bits"] if e["applied"]["valueStored"] else None
            tag = "%r cell %d %s" % (e["table"], e["index"], "raw+1" if e["mode"] == "rawStep" else repr(e["input"]))
            if cell is None:
                self.result("FAIL", cid, "%s edit %s: RomRaider has no such cell" % (label, tag))
                continue
            detail = "rr reads raw %s = %s; ours stored raw %s = %s" % (
                cell["raw"]["value"], cell["real"]["value"], e["applied"]["rawStored"]["value"],
                e["applied"]["valueStored"] and e["applied"]["valueStored"]["value"])
            ok = cell["raw"]["bits"] == want_raw and cell["real"]["bits"] == want_real
            if e["mode"] == "rawStep":
                # The value asked for is this implementation's forward
                # expression at raw + 1; RomRaider's reading of the stored
                # raw must be that same double.
                ok = ok and want_real == e["value"]["bits"]
            self.result("PASS" if ok else "FAIL", cid, "%s edit %s read back by RomRaider" % (label, tag), detail)
            if e["mode"] == "typed":
                rp = typed.get((e["table"], e["rrX"], e["rrY"], e["input"]))
                if rp and "rawAfter" in rp:
                    same = rp["rawAfter"]["bits"] == want_raw
                    self.result("PASS" if same else "FINDING", cid,
                                "%s edit %s: RomRaider's own encoding of the same text" % (label, tag),
                                "rr would store raw %s, ours stored raw %s" % (
                                    rp["rawAfter"]["value"], e["applied"]["rawStored"]["value"]))
        with open(case["image"], "rb") as f:
            before = f.read()
        with open(target, "rb") as f:
            after = f.read()
        changed = [i for i in range(len(before)) if before[i] != after[i]]
        allowed = set()
        for e in applied:
            allowed.update(range(e["applied"]["start"], e["applied"]["start"] + e["applied"]["length"]))
        fields = set()
        for c in dump.get("checksums", []):
            if "storageAddress" in c:
                base = c["storageAddress"] - c["ramOffset"]
                for k in range(c["dataSize"] // 12):
                    fields.update(range(base + 12 * k + 8, base + 12 * k + 12))
        stray = [i for i in changed if i not in allowed and i not in fields]
        in_fields = sum(1 for i in changed if i in fields and i not in allowed)
        self.result("PASS" if not stray else "FAIL", cid,
                    "%s image: no byte changed outside the edited cells and checksum value fields" % label,
                    "%d changed, %d of them checksum value bytes, %d elsewhere%s" % (
                        len(changed), in_fields, len(stray), (" (first 0x%x)" % stray[0]) if stray else ""))
        if label == "exported" and len(case["checksumTables"]) > 1:
            # Use RomRaider's actual slot headers and the bytes on disk. Each
            # table must have a rewritten value caused by an edit only it covers.
            slots = [(c["table"], e) for c in dump.get("checksums", []) for e in c.get("entries", [])]
            witnesses = {}
            for address in sorted(allowed.intersection(changed)):
                covering = [(name, e) for name, e in slots if e["startShifted"] <= address < e["endShifted"]]
                if len(covering) == 1:
                    name, entry = covering[0]
                    value = entry["offset"] + 8
                    if before[value:value + 4] != after[value:value + 4]:
                        witnesses.setdefault(name, "edit 0x%x, slot %d, value 0x%x" %
                                             (address, entry["index"], value))
            for table in case["checksumTables"]:
                name = table["table"]
                self.result("PASS" if name in witnesses else "FAIL", cid, "exclusive edit rewrites %r" % name,
                            witnesses.get(name, "no changed value covers an exclusive edit"))
        for c in dump.get("checksums", []):
            rv = self.verdict_rr(c)
            if label == "exported":
                self.result("PASS" if rv[0] == "valid" else "FAIL", cid,
                            "exported image: RomRaider's verdict on %r" % c["table"], "%s %s" % rv)
            else:
                self.result("PASS", cid, "patched image (no recompute): RomRaider's verdict on %r" % c["table"],
                            "%s %s" % rv)
        if community_checksums or (label == "patched" and self.layouts.get(cid)):
            if label == "exported":
                dump, recomputed = self.rr(cid + ".patched", case["definition"], patched,
                                           recompute=True, tables=False)
            self.after_dart.append((case, patched, recomputed, dump))

    # -- checksum variants (c) ----------------------------------------------

    def compare_variant(self, v, before, after):
        vid = v["id"]
        self.result("PASS", vid, "variant", v["why"])
        if before is None:
            self.result("FAIL", vid, "peer wrote no output for the variant")
            return
        self.compare_checksums(vid, v["rr"].get("checksums", []), before.get("checksums", []), "as edited")
        order = v["rr"].get("recompute", {}).get("order", [])
        for o in order:
            if o.get("error"):
                self.result("PASS", vid, "RomRaider's recompute of %r threw" % o["table"],
                            o["error"].split(" @")[0])
        if v["rrAfter"] is not None and after is not None:
            self.compare_checksums(vid, v["rrAfter"].get("checksums", []), after.get("checksums", []),
                                   "after RomRaider's recompute")

    # -- summary ---------------------------------------------------------------

    def summary(self):
        counts = {}
        for r in self.results:
            counts[r["level"]] = counts.get(r["level"], 0) + 1
        log("")
        log("SUMMARY " + ", ".join("%s %d" % kv for kv in sorted(counts.items())))
        with open(os.path.join(self.work, "results.json"), "w") as f:
            json.dump({"provenance": self.prov, "results": self.results,
                       "cases": [{k: v for k, v in c.items() if k not in ("rr", "values")} for c in self.cases]},
                      f, indent=1)
        self.exit_code = 1 if counts.get("FAIL") or counts.get("FINDING") else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--upstream", default=os.environ.get(
        "ROMRAIDER_ORACLE_UPSTREAM", "~/Projects/scratch/telltale-ecu-studio-aux/upstream"))
    parser.add_argument("--work", default="/private/tmp/telltale-romraider-oracle")
    parser.add_argument("--java-home")
    parser.add_argument("--only", help="comma-separated case ids")
    args = parser.parse_args()
    runner = Runner(args)
    runner.run()
    sys.exit(runner.exit_code)


if __name__ == "__main__":
    main()
