#!/usr/bin/env python3
"""Synthetic ROM image and RomRaider definition for the DEV-1 phone run of
the offline ROM workspace (scenario 5), and the host-side check of what the
phone exported.

Nothing here is a real ROM or a real ECU's definition. The image is 64 KiB of
seeded pseudo-random bytes sized for the bundled synthetic profile
(assets/ecu_studio/profiles/synthetic_reference_ecu.json: protected
[0x0000, 0x1000), calibration [0x1000, 0xFF00), checksum table
[0xFF00, 0x10000)), with a few tables at fixed addresses and a two-slot
RomRaider "Checksum Fix" table at 0xFF00 whose values are valid.

  make <dir>
      writes dev1-synthetic-rom.bin and dev1-synthetic-def.xml
  check <dir> <exported.bin> [--manifest M] [--app-image B] [--app-manifest M]
        [--oracle-upstream DIR --oracle-work DIR [--java-home DIR]]
      checks an exported image against the one edit the phone journey makes
      (DEV1 Rev Limit 6000 rpm -> 6500 rpm): only that cell and checksum value
      fields changed, every checksum slot holds RomRaider's value (computed
      here), the manifest names the image, the saved copy equals the app's
      copy, and, with the oracle options, RomRaider itself
      (tool/ecu_studio/romraider_oracle) validates the checksums and reads
      6500 back. Prints one line per check and `verdict=PASS|FAIL ...` last.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import struct
import sys

SIZE = 0x10000
ID_ADDRESS = 0x1000
ID_STRING = b"TTDEV1R1"
XMLID = "TTDEV1"
REV_ADDRESS = 0x2000          # uint16 big-endian, rpm = x * 25
REV_RAW_BEFORE = 240          # 6000 rpm
REV_RAW_AFTER = 260           # 6500 rpm, the value the phone journey types
FUEL_ADDRESS, FUEL_X, FUEL_Y = 0x2100, 0x2120, 0x2130
CHECKSUM_ADDRESS = 0xFF00
CHECKSUM_RANGES = ((0x1000, 0x8000), (0x8000, 0xFF00))
TARGET = 0x5AA5A55A
MASK = 0xFFFFFFFF
IMAGE_NAME = "dev1-synthetic-rom.bin"
DEFINITION_NAME = "dev1-synthetic-def.xml"

DEFINITION = f"""<?xml version="1.0" encoding="UTF-8"?>
<!-- DEV-1 synthetic definition for a synthetic 64 KiB image. It describes no real ECU. -->
<roms>
  <rom>
    <romid>
      <xmlid>{XMLID}</xmlid>
      <internalidaddress>{ID_ADDRESS:X}</internalidaddress>
      <internalidstring>{ID_STRING.decode()}</internalidstring>
      <make>DEV1</make>
      <model>Synthetic</model>
      <filesize>64kb</filesize>
      <noramoffset/>
    </romid>
    <table type="2D" name="Checksum Fix" category="Checksum" storagetype="uint8" storageaddress="{CHECKSUM_ADDRESS:X}" sizey="{12 * len(CHECKSUM_RANGES)}"/>
    <table type="1D" name="DEV1 Rev Limit" category="DEV1 Limits" storagetype="uint16" endian="big" storageaddress="{REV_ADDRESS:X}">
      <scaling units="rpm" expression="x*25" to_byte="x/25" format="0" min="0" max="10000"/>
    </table>
    <table type="3D" name="DEV1 Fuel Map" category="DEV1 Fuel" storagetype="uint8" storageaddress="{FUEL_ADDRESS:X}" sizex="4" sizey="3">
      <scaling units="ms" expression="x*.5" to_byte="x/.5" format="0.0"/>
      <table type="X Axis" name="Load" storagetype="uint8" storageaddress="{FUEL_X:X}">
        <scaling units="g" expression="x*2" to_byte="x/2" format="0"/>
      </table>
      <table type="Y Axis" name="RPM" storagetype="uint16" endian="big" storageaddress="{FUEL_Y:X}">
        <scaling units="rpm" expression="x*50" to_byte="x/50" format="0"/>
      </table>
    </table>
  </rom>
</roms>
"""


def u32(data, at):
    return int.from_bytes(data[at:at + 4], "big")


def range_sum(data, start, end):
    """RomRaider RomChecksum: a full big-endian word at every i < end."""
    return sum(u32(data, i) for i in range(start, end, 4)) & MASK


def slot_value(data, start, end):
    return (TARGET - range_sum(data, start, end)) & MASK


def build_image():
    stream, counter = bytearray(), 0
    while len(stream) < SIZE:
        stream += hashlib.sha256(b"dev1-synthetic-rom-v1:%d" % counter).digest()
        counter += 1
    image = bytearray(SIZE)                       # protected region stays zero
    image[0x1000:CHECKSUM_ADDRESS] = stream[0x1000:CHECKSUM_ADDRESS]
    image[ID_ADDRESS:ID_ADDRESS + len(ID_STRING)] = ID_STRING
    image[REV_ADDRESS:REV_ADDRESS + 2] = REV_RAW_BEFORE.to_bytes(2, "big")
    image[FUEL_ADDRESS:FUEL_ADDRESS + 12] = bytes([20, 22, 24, 26, 30, 32, 34, 36, 40, 42, 44, 46])
    image[FUEL_X:FUEL_X + 4] = bytes([10, 20, 30, 40])
    image[FUEL_Y:FUEL_Y + 6] = b"".join(v.to_bytes(2, "big") for v in (20, 60, 100))
    for k, (start, end) in enumerate(CHECKSUM_RANGES):
        at = CHECKSUM_ADDRESS + 12 * k
        image[at:at + 4] = start.to_bytes(4, "big")
        image[at + 4:at + 8] = end.to_bytes(4, "big")
    for k, (start, end) in enumerate(CHECKSUM_RANGES):
        at = CHECKSUM_ADDRESS + 12 * k
        image[at + 8:at + 12] = slot_value(image, start, end).to_bytes(4, "big")
    return bytes(image)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def make(out):
    out.mkdir(parents=True, exist_ok=True)
    image = build_image()
    (out / IMAGE_NAME).write_bytes(image)
    (out / DEFINITION_NAME).write_text(DEFINITION, encoding="utf-8")
    print(f"{IMAGE_NAME} {len(image)} bytes sha256={sha(image)}")
    print(f"{DEFINITION_NAME} sha256={sha((out / DEFINITION_NAME).read_bytes())}")
    for k, (start, end) in enumerate(CHECKSUM_RANGES):
        print(f"slot {k} [{start:#x}, {end:#x}) value={u32(image, CHECKSUM_ADDRESS + 12 * k + 8):#010x}")


class Checks:
    def __init__(self):
        self.failed = []
        self.count = 0

    def __call__(self, name, ok, detail=""):
        self.count += 1
        if not ok:
            self.failed.append(name)
        print(f"{'ok  ' if ok else 'FAIL'} {name} {detail}".rstrip(), flush=True)


def oracle_dump(args, label, image_path, definition_path):
    """One RomRaider load through tool/ecu_studio/romraider_oracle."""
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "romraider_oracle"))
    import run_oracle  # noqa: E402 - the oracle's own build and launcher

    runner = run_oracle.Runner(argparse.Namespace(
        upstream=args.oracle_upstream, work=args.oracle_work, java_home=args.java_home, only=None))
    if not hasattr(oracle_dump, "built"):
        runner.build()
        oracle_dump.built = runner.classpath
    runner.classpath = oracle_dump.built
    dump, _ = runner.rr(label, str(definition_path), str(image_path))
    return dump


def rev_value(dump):
    """The scaled value RomRaider shows in the one cell of DEV1 Rev Limit."""
    for table in dump.get("tables", []):
        if table.get("name") == "DEV1 Rev Limit" and table.get("cells"):
            real = table["cells"][0].get("real")  # {"bits": "<16 hex>", "value": ...}
            if not isinstance(real, dict) or "bits" not in real:
                return None
            return struct.unpack(">d", bytes.fromhex(real["bits"]))[0]
    return None


def check(args):
    folder = Path(args.dir)
    original = (folder / IMAGE_NAME).read_bytes()
    image = Path(args.image).read_bytes()
    c = Checks()
    print(f"original sha256={sha(original)} exported sha256={sha(image)} length={len(image)}")
    c("original_is_the_generated_fixture", original == build_image())
    c("length_unchanged", len(image) == SIZE, str(len(image)))
    c("edited_cell_holds_6500_rpm", image[REV_ADDRESS:REV_ADDRESS + 2] == REV_RAW_AFTER.to_bytes(2, "big"),
      image[REV_ADDRESS:REV_ADDRESS + 2].hex())
    changed = {i for i in range(min(len(image), SIZE)) if image[i] != original[i]}
    cell = {REV_ADDRESS, REV_ADDRESS + 1}
    values = {CHECKSUM_ADDRESS + 12 * k + 8 + j for k in range(len(CHECKSUM_RANGES)) for j in range(4)}
    c("only_the_cell_and_checksum_values_changed", cell <= changed and changed <= cell | values,
      "changed=" + ",".join(f"{i:#06x}" for i in sorted(changed)))
    for k, (start, end) in enumerate(CHECKSUM_RANGES):
        at = CHECKSUM_ADDRESS + 12 * k
        want = slot_value(image, start, end)
        c(f"checksum_slot_{k}_valid", u32(image, at) == start and u32(image, at + 4) == end
          and u32(image, at + 8) == want, f"stored={u32(image, at + 8):#010x} want={want:#010x}")
        c(f"original_slot_{k}_valid", u32(original, at + 8) == slot_value(original, start, end))
    if args.app_image:
        c("saved_copy_equals_app_copy", Path(args.app_image).read_bytes() == image)
    if args.manifest:
        manifest = json.loads(Path(args.manifest).read_text(encoding="utf-8"))
        c("manifest_names_the_image", manifest.get("image_sha256") == sha(image)
          and manifest.get("image_length") == len(image),
          f"image_sha256={manifest.get('image_sha256')} image_length={manifest.get('image_length')} "
          f"parent={manifest.get('parent_image_sha256')} origin={manifest.get('origin')} "
          f"verification={manifest.get('verification')}")
        if args.app_manifest:
            c("saved_manifest_equals_app_copy",
              Path(args.app_manifest).read_bytes() == Path(args.manifest).read_bytes())
    if args.oracle_upstream:
        definition = folder / DEFINITION_NAME
        for label, path, raw in (("dev1-original", folder / IMAGE_NAME, 6000.0),
                                 ("dev1-export", Path(args.image), 6500.0)):
            dump = oracle_dump(args, label, path, definition)
            problems = [dump.get(k) for k in ("fatal", "loadError", "populateError") if dump.get(k)]
            verdicts = [x.get("validate", x.get("validateError")) for x in dump.get("checksums", [])]
            c(f"romraider_{label}_loads", not problems, str(problems)[:200])
            c(f"romraider_{label}_checksums_valid", verdicts == [0], f"validate={verdicts}")
            value = rev_value(dump)
            c(f"romraider_{label}_rev_limit_{int(raw)}", value == raw, f"read={value}")
    verdict = "PASS" if not c.failed else "FAIL"
    print(f"verdict={verdict} checks={c.count} failed={','.join(c.failed) or '-'}")
    return 0 if verdict == "PASS" else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    one = sub.add_parser("make")
    one.add_argument("dir")
    two = sub.add_parser("check")
    two.add_argument("dir")
    two.add_argument("image")
    two.add_argument("--manifest")
    two.add_argument("--app-image")
    two.add_argument("--app-manifest")
    two.add_argument("--oracle-upstream")
    two.add_argument("--oracle-work", default="/private/tmp/telltale-dev1/romraider")
    two.add_argument("--java-home", default=os.environ.get("JAVA_HOME"))
    args = parser.parse_args()
    if args.command == "make":
        make(Path(args.dir))
        return 0
    return check(args)


if __name__ == "__main__":
    sys.exit(main())
