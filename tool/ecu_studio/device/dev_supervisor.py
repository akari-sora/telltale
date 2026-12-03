#!/usr/bin/env python3
"""Host service for the ECU Studio phone journeys (DEV-1).

The phone runs ``integration_test/ecu_studio_device_test.dart`` inside the
isolated rig app ``com.cbstudio.telltale.rig``. Two loopback ports reach this
host through ``adb reverse`` on the machine the phone is attached to and one
``ssh -R`` from this host to that machine:

  35100  the simulated OpenPort: bridge.py alone, or chaos_proxy.py or a hold
         relay in front of a bridge on an internal port
  35190  this service's control port: one line in, one line out

With --lan-listen the same two ports are also relayed from a LAN address
(only to --lan-allow peers), for an APK built with that address in
TELLTALE_OPENPORT_HOST and DEV1_CONTROL_HOST: the app's sockets then go over
Wi-Fi and survive resets of the USB debug link.

Every control line starts with the run token. Commands:

  PING | PHASE? | PHASE <name> | LOG <text> | RESULT <phase> <PASS|FAIL> <text>
  MODE clean | MODE chaos <seed> [<fault> [<frame>]] | MODE hold-ati | MODE down
  KILL           SIGKILL the bridge's process group (bridge and simulator)
  STAT           host commands the current simulator received, by command
  SHOT <name>    phone screenshot, kept on the phone until SHOTS pull
  SHOTS pull     copy the kept screenshots into the evidence directory
  ADB wake | ADB home | ADB home_return <ms> | ADB screen_cycle <ms>
  ADB force_stop_relaunch <ms>   replies first, then force-stops the rig app,
                                 waits <ms> and starts it from the launcher
  UI pick <file> | UI save <file> | UI save-over <existing file>
                 drive the system file dialog the app just opened
                 (com.google.android.documentsui): go to Downloads >
                 telltale-dev1, then choose <file> or press Save there
  UI last        the last UI command and its reply
  FILE pull <file> <logs|exports>   copy the saved file out of
                 Download/telltale-dev1 and the app's own copy into the
                 evidence directory; sizes, SHA-256s and the first lines
  FILE app-ls <logs|exports>        the app's exported files, by name
  FILE saved <file>                 whether the saved copy is still there
  FILE cache                        the rig app's cache, file_picker copies
  FILE rom-check <image> <manifest> dev1_rom_fixture.py check (+ RomRaider)

Device commands are fixed templates naming only the rig package; nothing
received on the control port is passed to a shell. File names must match
SAFE_NAME and live in /sdcard/Download/telltale-dev1 or the app's
app_flutter/ecu_studio/{logs,exports}.

  serve   run the service (foreground; SIGTERM stops it and its children)
  client  send one control line to a running service
  device  one-shot helpers: install APK, uninstall-rig, reverse, launch, wake
"""

from __future__ import annotations

import argparse
import asyncio
import base64
from contextlib import suppress
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
HARNESS = HERE.parent / "openport_harness"
PACKAGE = "com.cbstudio.telltale.rig"  # the only package this tool acts on
ACTIVITY = f"{PACKAGE}/com.cbstudio.telltale.MainActivity"
DEFAULT_ADB = os.environ.get("DEV1_ADB", "adb")
FAULTS = ("none", "drop", "duplicate", "corrupt", "close", "pending",
          "late-duplicate", "wrong-responder")
SSH = ("ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=15", "-T")
# Shared storage the phone journeys may read and write, and nothing else.
SHARED_DIR = "/sdcard/Download/telltale-dev1"
FOLDER = "telltale-dev1"
APP_DIRS = {"logs": "app_flutter/ecu_studio/logs", "exports": "app_flutter/ecu_studio/exports"}
SAFE_NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]{0,150}")
DOCS = "com.google.android.documentsui"
UI_DUMP = "/data/local/tmp/dev1-ui.xml"
SHOT_DIR = "/data/local/tmp/dev1-shots"
STREAM_LIMIT = 1 << 22  # one uiautomator dump is a single line, often > 64 KiB


def _safe_name(name):
    if not SAFE_NAME.fullmatch(name) or ".." in name:
        raise ValueError("file name refused")
    return name


def _center(bounds):
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", bounds or "[0,0][0,0]"))
    return (x1 + x2) // 2, (y1 + y2) // 2


def _b64json(value):
    """JSON in one space-free word of a reply line."""
    return base64.b64encode(json.dumps(value, ensure_ascii=True).encode()).decode()


def _upper(bounds):
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", bounds or "[0,0][0,0]"))
    return (x1 + x2) // 2, y1 + (y2 - y1) // 4


def _csv_summary(text):
    """Data rows of an exported log: count, time order, distinct values."""
    lines = [line for line in text.split("\n") if line and not line.startswith("#")]
    if not lines:
        return "rows=0"
    header, rows = lines[0].split(","), [line.split(",") for line in lines[1:]]
    times = []
    for row in rows:
        with suppress(ValueError):
            times.append(float(row[0]))
    distinct = {}
    for index, column in enumerate(header[1:], start=1):
        seen = sorted({row[index] for row in rows if len(row) > index})
        distinct[column] = seen[:12] + (["..."] if len(seen) > 12 else [])
    ordered = len(times) == len(rows) and all(b >= a for a, b in zip(times, times[1:]))
    span = (times[-1] - times[0]) if times else 0
    return (f"rows={len(rows)} time_ordered={ordered} span_ms={span:.0f} "
            f"columns_b64={_b64json(distinct)}")


class Screen:
    """What one uiautomator dump of the system file dialog shows.

    Only the fields this tool needs are kept; the owner's own file and
    account names in the dump are neither logged nor stored."""

    def __init__(self, root):
        nodes = [n.attrib for n in root.iter("node")]
        self.docs = any(a.get("package") == DOCS for a in nodes)
        self.drawer = any(a.get("resource-id", "").endswith(":id/drawer_roots") for a in nodes)
        self.crumbs = [a.get("text", "") for a in nodes
                       if a.get("resource-id", "").endswith(":id/breadcrumb_text")]
        # Drawer entries ("roots") and directory entries both use
        # android:id/title; the drawer's sit under :id/roots_list.
        self.roots, in_drawer = {}, set()
        for node in root.iter("node"):
            if node.attrib.get("resource-id", "").endswith(":id/roots_list"):
                for item in node.iter("node"):
                    in_drawer.add(id(item))
                    b = item.attrib
                    if b.get("resource-id") == "android:id/title":
                        self.roots.setdefault(b.get("text", ""), _center(b.get("bounds")))
        self.titles = {}
        for node in root.iter("node"):
            a = node.attrib
            if (id(node) not in in_drawer and a.get("resource-id") == "android:id/title"
                    and a.get("package") == DOCS):
                self.titles.setdefault(a.get("text", ""), _center(a.get("bounds")))
        self.show_roots = next((_center(a.get("bounds")) for a in nodes
                                if a.get("content-desc") == "Show roots"), None)
        # The save bar is drawn under the three-button navigation bar: a tap
        # at the button's centre (y 2267 of 2200-2335 on the S21+) reached
        # the navigation bar and nothing happened. Tap its upper quarter.
        self.save_button = next((_upper(a.get("bounds")) for a in nodes
                                 if a.get("package") == DOCS and a.get("clickable") == "true"
                                 and a.get("text", "").strip().lower() == "save"), None)
        self.name_field = next((a.get("text", "") for a in nodes
                                if a.get("package") == DOCS
                                and a.get("class", "").endswith("EditText")), None)
        self.select_button = next((_center(a.get("bounds")) for a in nodes
                                   if a.get("package") == DOCS and a.get("clickable") == "true"
                                   and a.get("text", "").strip().lower() in ("select", "open")),
                                  None)
        # The positive button of a dialog DocumentsUI shows over itself (the
        # overwrite confirmation). Matched by its text: the save bar's own
        # button also carries android:id/button1 on this phone.
        self.confirm_button = next((_upper(a.get("bounds")) for a in nodes
                                    if a.get("package") == DOCS
                                    and a.get("clickable") == "true"
                                    and a.get("text", "").strip().lower()
                                    in ("ok", "overwrite", "replace", "yes")), None)

    @property
    def in_folder(self):
        return bool(self.crumbs) and self.crumbs[-1] == FOLDER

    @property
    def in_downloads(self):
        return bool(self.crumbs) and self.crumbs[-1] == "Downloads"


def _now():
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="milliseconds")


def _record_ends(stream: bytes):
    """End offsets of complete simulator records (chaos_proxy.device_record)."""
    ends, at = [], 0
    while at + 3 <= len(stream) and stream[at:at + 2] == b"ar":
        if stream[at + 2:at + 3].isdigit():
            if at + 4 > len(stream):
                break
            end = at + 4 + stream[at + 3]
        else:
            newline = stream.find(b"\n", at)
            if newline < 0:
                break
            end = newline + 1
        if end > len(stream):
            break
        ends.append(end)
        at = end
    return ends


def _proxy_stat(path: Path):
    """Fault count and whether replies were really split and coalesced."""
    faults, blocks = 0, []
    for line in path.read_text(errors="replace").splitlines():
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if event.get("direction") == "fault":
            faults += 1
        elif event.get("direction") == "to_client":
            blocks.append(bytes.fromhex(event.get("data_hex", "")))
    stream = b"".join(blocks)
    ends = set(_record_ends(stream))
    splits = coalesced = 0
    at = 0
    for block in blocks:
        end = at + len(block)
        if any(at < e < end for e in ends):
            coalesced += 1
        if end not in ends and end < max(ends, default=0):
            splits += 1
        at = end
    return (f"proxy_faults={faults} to_client_blocks={len(blocks)} "
            f"records={len(ends)} splits={splits} coalesced={coalesced}")


class Events:
    def __init__(self, path: Path):
        self.file = path.open("a", buffering=1)

    def __call__(self, kind, **info):
        record = {"t": _now(), "mono": round(time.monotonic(), 3), "kind": kind, **info}
        self.file.write(json.dumps(record, ensure_ascii=False) + "\n")
        print(json.dumps(record, ensure_ascii=False), flush=True)


class AdbShell:
    """One persistent `adb shell` reached over ssh; commands are fixed templates."""

    def __init__(self, ssh_host, adb, serial, events):
        self.ssh_host, self.adb, self.serial, self.events = ssh_host, adb, serial, events
        self.proc = None
        self.lock = asyncio.Lock()
        self.count = 0

    async def start(self):
        self.proc = await asyncio.create_subprocess_exec(
            *SSH, self.ssh_host, f"{self.adb} -s {self.serial} shell",
            stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.DEVNULL, limit=STREAM_LIMIT)
        rc, out = await self.run("getprop ro.product.model")
        self.events("adb_shell_ready", model=out.strip(), rc=rc)

    async def run(self, command, timeout=30.0):
        """Runs [command]; restarts the shell once if a USB reset closed it."""
        try:
            return await self._run(command, timeout)
        except (RuntimeError, ConnectionError, BrokenPipeError) as error:
            self.events("adb_shell_restart", reason=str(error), command=command)
            await self.close()
            await asyncio.sleep(1)
            self.proc = await asyncio.create_subprocess_exec(
                *SSH, self.ssh_host, f"{self.adb} -s {self.serial} wait-for-device shell",
                stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.DEVNULL, limit=STREAM_LIMIT)
            return await self._run(command, timeout)

    async def _run(self, command, timeout):
        async with self.lock:
            if self.proc is None or self.proc.returncode is not None:
                raise RuntimeError("adb shell not running")
            self.count += 1
            marker = f"__DEV1_DONE_{self.count}__"
            started = time.monotonic()
            self.proc.stdin.write(f"{command}; echo {marker} $?\n".encode())
            await self.proc.stdin.drain()
            out = []
            while True:
                line = await asyncio.wait_for(self.proc.stdout.readline(), timeout)
                if not line:
                    raise RuntimeError("adb shell closed")
                text = line.decode(errors="replace").rstrip("\r\n")
                if marker in text:
                    head, _, tail = text.partition(marker)
                    if head:
                        out.append(head)
                    rc = int(tail.split()[0]) if tail.split() else -1
                    self.events("adb", command=command, rc=rc,
                                ms=round((time.monotonic() - started) * 1000))
                    return rc, "\n".join(out)
                out.append(text)

    async def close(self):
        if self.proc and self.proc.returncode is None:
            with suppress(Exception):
                self.proc.stdin.write(b"exit\n")
                await self.proc.stdin.drain()
            with suppress(Exception):
                await asyncio.wait_for(self.proc.wait(), 5)
            if self.proc.returncode is None:
                self.proc.kill()
                await self.proc.wait()


class Backend:
    """The simulated OpenPort behind port [sim_port], in one of several modes."""

    def __init__(self, checkout, sim_port, internal_port, evidence, events):
        self.checkout, self.sim_port, self.internal_port = checkout, sim_port, internal_port
        self.evidence, self.events = evidence, events
        self.bridge = None
        self.bridge_dir = None
        self.proxy = None
        self.relay = None
        self.relay_busy = False
        self.hold_kill_ms = 300
        self.background = set()
        self.mode = "down"
        # Numbering continues after a restart, so no simulator log is overwritten.
        existing = evidence / "bridge"
        self.seq = len(list(existing.iterdir())) if existing.is_dir() else 0

    async def _spawn(self, args, log_dir, label):
        log_dir.mkdir(parents=True, exist_ok=True)
        err = (log_dir / f"{label}.stderr").open("wb")
        proc = await asyncio.create_subprocess_exec(
            sys.executable, "-B", *args, stdout=asyncio.subprocess.PIPE, stderr=err,
            start_new_session=True)
        err.close()
        try:
            line = await asyncio.wait_for(proc.stdout.readline(), 90)
        except asyncio.TimeoutError:
            line = b""
        address = line.decode(errors="replace").strip()
        if not address.startswith("127.0.0.1:"):
            await self._reap(proc, signal.SIGKILL)
            raise RuntimeError(f"{label} did not start ({address!r}); see {log_dir}")
        return proc, address

    async def _reap(self, proc, sig=signal.SIGTERM):
        if proc is None or proc.returncode is not None:
            return
        with suppress(ProcessLookupError):
            os.killpg(proc.pid, sig)
        try:
            await asyncio.wait_for(proc.wait(), 5)
        except asyncio.TimeoutError:
            with suppress(ProcessLookupError):
                os.killpg(proc.pid, signal.SIGKILL)
            await proc.wait()

    async def _start_bridge(self, port, label):
        self.seq += 1
        self.bridge_dir = self.evidence / "bridge" / f"{self.seq:02d}-{label}"
        self.bridge, address = await self._spawn(
            [str(HARNESS / "bridge.py"), str(self.checkout), "--port", str(port),
             "--log-dir", str(self.bridge_dir)], self.bridge_dir, "bridge")
        self.events("bridge_started", pid=self.bridge.pid, address=address,
                    log_dir=str(self.bridge_dir))

    async def stop(self):
        if self.relay is not None:
            self.relay.close()
            with suppress(Exception):
                await asyncio.wait_for(self.relay.wait_closed(), 5)
            self.relay = None
        await self._reap(self.proxy)
        await self._reap(self.bridge)
        self.proxy = None
        self.bridge = None
        self.mode = "down"

    async def set_mode(self, words):
        await self.stop()
        name = words[0] if words else ""
        if name == "down":
            pass
        elif name == "clean":
            await self._start_bridge(self.sim_port, "clean")
        elif name == "chaos":
            seed = int(words[1])
            fault = words[2] if len(words) > 2 else "none"
            frame = int(words[3]) if len(words) > 3 else 1
            if fault not in FAULTS or not 0 <= seed < 10_000 or not 1 <= frame <= 64:
                raise ValueError("bad chaos arguments")
            label = f"chaos-s{seed}-{fault}-f{frame}"
            await self._start_bridge(self.internal_port, label)
            self.proxy, address = await self._spawn(
                [str(HARNESS / "chaos_proxy.py"), "--upstream-port", str(self.internal_port),
                 "--port", str(self.sim_port), "--log", str(self.bridge_dir / "proxy.jsonl"),
                 "--seed", str(seed), "--fault", fault, "--frame", str(frame)],
                self.bridge_dir, "proxy")
            self.events("proxy_started", pid=self.proxy.pid, address=address, seed=seed,
                        fault=fault, frame=frame)
        elif name == "hold-ati":
            self.hold_kill_ms = int(words[1]) if len(words) > 1 else 300
            if not 0 <= self.hold_kill_ms <= 10_000:
                raise ValueError("hold kill delay out of range")
            await self._start_bridge(self.internal_port, "hold-ati")
            self.relay = await asyncio.start_server(self._relay, "127.0.0.1", self.sim_port)
            self.events("relay_started", port=self.sim_port, kill_after_ati_ms=self.hold_kill_ms)
        else:
            raise ValueError(f"unknown mode {name!r}")
        self.mode = " ".join(words)
        return self.mode

    async def kill(self):
        proc = self.bridge
        if proc is None or proc.returncode is not None:
            raise RuntimeError("no running bridge")
        os.killpg(proc.pid, signal.SIGKILL)
        await proc.wait()
        self.events("bridge_killed", pid=proc.pid, signal="SIGKILL", mode=self.mode)
        self.bridge = None
        self.mode += " (bridge killed)"
        return proc.pid

    def stat(self):
        if self.bridge_dir is None:
            return "no-bridge"
        log = self.bridge_dir / "simulator.log"
        text = log.read_text(errors="replace") if log.exists() else ""
        counts = {}
        for command in re.findall(r"<- '([a-z]+[0-9]?)", text):
            counts[command] = counts.get(command, 0) + 1
        ecu = len(re.findall(r"^ECU request ", text, re.M))
        body = " ".join(f"{k}={v}" for k, v in sorted(counts.items()))
        proxy = self.bridge_dir / "proxy.jsonl"
        extra = _proxy_stat(proxy) if proxy.exists() else ""
        return f"bridge={self.bridge_dir.name} ecu_requests={ecu} {body} {extra}".strip()

    async def _relay(self, reader, writer):
        """Forward both ways; after the client's `ati`, swallow the replies."""
        if self.relay_busy:
            writer.close()
            return
        self.relay_busy = True
        held = False
        log = (self.bridge_dir / "relay.jsonl").open("a", buffering=1)

        def note(direction, data, **info):
            log.write(json.dumps({"t": _now(), "dir": direction, "hex": data.hex(), **info}) + "\n")

        upstream = None
        try:
            up_reader, upstream = await asyncio.open_connection("127.0.0.1", self.internal_port)

            async def kill_later():
                await asyncio.sleep(self.hold_kill_ms / 1000)
                with suppress(RuntimeError):
                    await self.kill()

            async def to_bridge():
                nonlocal held
                tail = b"\n"
                while data := await reader.read(4096):
                    seen = tail + data
                    if not held and re.search(rb"(^|\n)ati", seen):
                        held = True
                        self.events("relay_holding", reason="client sent ati",
                                    kill_after_ms=self.hold_kill_ms)
                        killer = asyncio.create_task(kill_later())
                        self.background.add(killer)
                        killer.add_done_callback(self.background.discard)
                    tail = seen[-8:]
                    note("to_bridge", data)
                    upstream.write(data)
                    await upstream.drain()

            async def to_client():
                while data := await up_reader.read(4096):
                    if held:
                        note("swallowed", data)
                        continue
                    note("to_client", data)
                    writer.write(data)
                    await writer.drain()

            tasks = [asyncio.create_task(to_bridge()), asyncio.create_task(to_client())]
            done, pending = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
            for task in pending:
                task.cancel()
            await asyncio.gather(*tasks, return_exceptions=True)
            self.events("relay_closed", held=held)
        except Exception as error:  # noqa: BLE001 - evidence, not control flow
            self.events("relay_error", detail=str(error))
        finally:
            for stream in (writer, upstream):
                if stream is not None:
                    stream.close()
            log.close()
            self.relay_busy = False


class Service:
    def __init__(self, args):
        self.args = args
        self.evidence = Path(args.evidence)
        (self.evidence / "screens").mkdir(parents=True, exist_ok=True)
        self.events = Events(self.evidence / "events.jsonl")
        self.results = (self.evidence / "results.jsonl").open("a", buffering=1)
        self.token = Path(args.token_file).read_text().strip()
        self.backend = Backend(Path(args.checkout).expanduser(), args.sim_port,
                               args.internal_port, self.evidence, self.events)
        self.adb = AdbShell(args.adb_host, args.adb, args.serial, self.events)
        self.phase = args.phase
        # Numbering continues after a restart, so no screenshot is overwritten.
        self.shots = len(list((self.evidence / "screens").glob("*.png")))
        self.last_ui = "none"
        self.logcat = None
        self.background = set()

    async def screenshot(self, name):
        """Captured on the phone now, copied off later (SHOTS pull).

        Moving each PNG over USB at once coincided with resets of the debug
        link, and a reset drops every adb reverse and with it the app's
        socket to the simulator; the copy waits until no session needs it."""
        self.shots += 1
        safe = re.sub(r"[^A-Za-z0-9_.-]", "_", name)[:80]
        remote = f"{SHOT_DIR}/{self.shots:03d}-{safe}.png"
        rc, _ = await self.adb.run(f"mkdir -p {SHOT_DIR} && screencap -p {remote}", timeout=30)
        if rc != 0:
            raise RuntimeError(f"screencap failed rc={rc}")
        self.events("screenshot", name=name, path=remote, deferred=True)
        return Path(remote)

    async def pull_shots(self):
        _, out = await self.adb.run(f"ls {SHOT_DIR} 2>/dev/null")
        names = [n for n in out.split() if re.fullmatch(r"\d{3}-[A-Za-z0-9_.-]+\.png", n)]
        pulled = 0
        for name in names:
            _, data = await self._adb_bytes("exec-out", "cat", f"{SHOT_DIR}/{name}")
            if not data.startswith(b"\x89PNG\r\n\x1a\n"):
                self.events("screenshot_pull_failed", name=name, bytes=len(data))
                continue
            (self.evidence / "screens" / name).write_bytes(data)
            await self.adb.run(f"rm -f {SHOT_DIR}/{name}")
            pulled += 1
        self.events("screenshots_pulled", count=pulled, listed=len(names))
        return pulled, len(names)

    async def launch(self):
        return await self.adb.run(
            f"monkey -p {PACKAGE} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1")

    async def _force_stop_relaunch(self, delay_ms):
        await asyncio.sleep(0.05)  # let the reply leave first
        rc, _ = await self.adb.run(f"am force-stop {PACKAGE}")
        self.events("force_stopped", rc=rc)
        await asyncio.sleep(delay_ms / 1000)
        rc, _ = await self.launch()
        self.events("relaunched", rc=rc)

    # -- the system file dialog ------------------------------------------------

    async def _screen(self):
        for _ in range(4):
            _, out = await self.adb.run(
                f"uiautomator dump {UI_DUMP} >/dev/null 2>&1; cat {UI_DUMP}; rm -f {UI_DUMP}",
                timeout=45)
            start = out.find("<?xml")
            if start >= 0:
                with suppress(ET.ParseError):
                    return Screen(ET.fromstring(out[start:].strip()))
            await asyncio.sleep(0.7)
        raise RuntimeError("uiautomator dump failed")

    async def _docs_focused(self):
        _, out = await self.adb.run("dumpsys window | grep -c 'mCurrentFocus=.*documentsui'")
        words = out.split()
        return bool(words) and words[-1].isdigit() and int(words[-1]) > 0

    async def _wait_docs(self, present, seconds):
        deadline = time.monotonic() + seconds
        while True:
            try:
                if await self._docs_focused() == present:
                    return True
            except (RuntimeError, asyncio.TimeoutError) as error:
                # A USB reset ends the adb shell; the dialog stays open.
                self.events("ui_retry", reason=str(error))
                await asyncio.sleep(2)
            if time.monotonic() > deadline:
                return False
            await asyncio.sleep(0.4)

    async def _tap(self, point, what):
        try:
            await self.adb.run(f"input tap {point[0]} {point[1]}")
        except (RuntimeError, asyncio.TimeoutError) as error:
            self.events("ui_retry", reason=str(error), tap=what)
            await asyncio.sleep(2)
            return
        self.events("ui_tap", what=what, x=point[0], y=point[1])
        await asyncio.sleep(1.2)  # let the dialog settle before the next dump

    async def ui(self, action, name):
        """Downloads > telltale-dev1, then choose [name] or press Save."""
        name = _safe_name(name)
        if not await self._wait_docs(True, 25):
            return "ERR the system file dialog did not open"
        for step in range(16):
            try:
                screen = await self._screen()
            except (RuntimeError, asyncio.TimeoutError) as error:
                self.events("ui_retry", reason=str(error), step=step)
                await asyncio.sleep(2)
                continue
            if not screen.docs:
                await asyncio.sleep(0.8)
                continue
            if screen.drawer:
                if "Downloads" not in screen.roots:
                    return "ERR the dialog lists no Downloads root"
                await self._tap(screen.roots["Downloads"], "root Downloads")
            elif screen.in_folder and action == "pick":
                if name not in screen.titles:
                    await asyncio.sleep(1.0)  # the list may still be loading
                    continue
                with suppress(RuntimeError, asyncio.TimeoutError):
                    await self.screenshot(f"dialog-pick-{name}")
                await self._tap(screen.titles[name], f"file {name}")
                if not await self._wait_docs(False, 12):
                    again = await self._screen()
                    if again.select_button:
                        await self._tap(again.select_button, "Select")
                    if not await self._wait_docs(False, 12):
                        return f"ERR the dialog stayed open after choosing {name}"
                return f"OK picked {name} steps={step + 1}"
            elif screen.in_folder and action == "save":
                if screen.save_button is None:
                    await asyncio.sleep(1.0)
                    continue
                field = screen.name_field
                with suppress(RuntimeError, asyncio.TimeoutError):
                    await self.screenshot(f"dialog-save-{name}")
                await self._tap(screen.save_button, "Save")
                if not await self._wait_docs(False, 20):
                    return f"ERR the dialog stayed open after Save (name field {field!r})"
                return f"OK saved name_field={field} matches={field == name} steps={step + 1}"
            elif screen.in_folder and action == "save-over":
                # Choose an existing file as the destination, as a user who
                # taps it in the list does; accept the overwrite prompt.
                if name not in screen.titles:
                    await asyncio.sleep(1.0)
                    continue
                # An entry under the save bar or the navigation bar is not
                # tapped: once such a tap reached the Recents button. Scroll
                # the list up first.
                bar = screen.save_button[1] - 120 if screen.save_button else 1900
                if screen.titles[name][1] >= bar:
                    await self.adb.run("input swipe 540 1500 540 800 400")
                    await asyncio.sleep(1.0)
                    continue
                with suppress(RuntimeError, asyncio.TimeoutError):
                    await self.screenshot(f"dialog-save-over-{name}")
                await self._tap(screen.titles[name], f"existing file {name}")
                prompt = "none"
                for _ in range(12):
                    await asyncio.sleep(0.8)
                    try:
                        if not await self._docs_focused():
                            _, focus = await self.adb.run(
                                "dumpsys window | grep -c 'mCurrentFocus=.*telltale.rig'")
                            back = focus.split()[-1:] == ["1"]
                            if not back:
                                return (f"ERR the dialog closed but the app is not in "
                                        f"front after choosing {name}")
                            return (f"OK replaced-target {name} prompt={prompt} "
                                    f"steps={step + 1}")
                        again = await self._screen()
                    except (RuntimeError, asyncio.TimeoutError) as error:
                        self.events("ui_retry", reason=str(error))
                        continue
                    if again.confirm_button:
                        with suppress(RuntimeError, asyncio.TimeoutError):
                            await self.screenshot(f"dialog-overwrite-{name}")
                        prompt = "confirmed"
                        await self._tap(again.confirm_button, "overwrite OK")
                    elif again.save_button and again.name_field == name and prompt == "none":
                        prompt = "save-pressed"
                        await self._tap(again.save_button, "Save over")
                return f"ERR the dialog stayed open after choosing {name} prompt={prompt}"
            elif screen.in_downloads and FOLDER in screen.titles:
                await self._tap(screen.titles[FOLDER], f"folder {FOLDER}")
            elif screen.show_roots:
                await self._tap(screen.show_roots, "Show roots")
            else:
                await asyncio.sleep(1.0)
        return f"ERR could not reach {FOLDER} in the dialog"

    # -- files the journeys wrote ---------------------------------------------

    async def _adb_bytes(self, *words, timeout=120):
        proc = await asyncio.create_subprocess_exec(
            *SSH, self.args.adb_host, " ".join([self.args.adb, "-s", self.args.serial, *words]),
            stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.DEVNULL)
        out, _ = await asyncio.wait_for(proc.communicate(), timeout)
        return proc.returncode, out

    async def _exists(self, path, app=False):
        prefix = f"run-as {PACKAGE} " if app else ""
        _, out = await self.adb.run(f"{prefix}ls -l {path} 2>/dev/null | wc -l")
        words = out.split()
        return bool(words) and words[-1].isdigit() and int(words[-1]) > 0

    async def _pull(self, name, where):
        """Saved copy and app copy of [name] into evidence/files."""
        files = self.evidence / "files"
        files.mkdir(exist_ok=True)
        got = {}
        for label, path, app in (("saved", f"{SHARED_DIR}/{name}", False),
                                 ("app", f"{APP_DIRS[where]}/{name}", True)):
            if not await self._exists(path, app=app):
                got[label] = None
                continue
            words = ("exec-out", "run-as", PACKAGE, "cat", path) if app else ("exec-out", "cat", path)
            _, data = await self._adb_bytes(*words)
            (files / (f"app-{name}" if app else name)).write_bytes(data)
            got[label] = data
        return got

    async def file_cmd(self, words):
        sub = words[0] if words else ""
        if sub == "pull" and len(words) == 3 and words[2] in APP_DIRS:
            name = _safe_name(words[1])
            got = await self._pull(name, words[2])
            saved, app = got["saved"], got["app"]
            describe = lambda d: ("missing" if d is None else
                                  f"{len(d)}:{hashlib.sha256(d).hexdigest()}")
            head = [] if saved is None else [
                line.decode(errors="replace") for line in saved.split(b"\n")[:3]]
            rows = None if saved is None else saved.rstrip(b"\n").count(b"\n") + 1
            extra = ""
            if saved is not None and name.endswith(".csv"):
                extra = " " + _csv_summary(saved.decode(errors="replace"))
            return (f"OK saved={describe(saved)} app={describe(app)} "
                    f"equal={saved is not None and saved == app} lines={rows} "
                    f"head_b64={_b64json(head)}{extra}")
        if sub == "shared-sha" and len(words) == 2:
            name = _safe_name(words[1])
            if not await self._exists(f"{SHARED_DIR}/{name}"):
                return "OK missing"
            # A USB reset makes adb fail with no output: never hash that.
            for _ in range(3):
                rc, data = await self._adb_bytes("exec-out", "cat", f"{SHARED_DIR}/{name}")
                if rc == 0:
                    return f"OK bytes={len(data)} sha256={hashlib.sha256(data).hexdigest()}"
                self.events("adb_retry", command="shared-sha", rc=rc)
                await asyncio.sleep(2)
            return f"ERR adb failed reading {name} (rc={rc})"
        if sub == "app-ls" and len(words) == 2 and words[1] in APP_DIRS:
            _, out = await self.adb.run(f"run-as {PACKAGE} ls -1 {APP_DIRS[words[1]]} 2>&1")
            names = [w for w in out.split() if SAFE_NAME.fullmatch(w)]
            return f"OK count={len(names)} names={','.join(names)}"
        if sub == "saved" and len(words) == 2:
            name = _safe_name(words[1])
            return f"OK present={await self._exists(f'{SHARED_DIR}/{name}')}"
        if sub == "cache" and len(words) == 1:
            _, out = await self.adb.run(f"run-as {PACKAGE} find cache -type f 2>/dev/null")
            paths = [p for p in out.split() if p.startswith("cache/")]
            picker = [p for p in paths if p.startswith("cache/file_picker/")]
            _, dirs = await self.adb.run(
                f"run-as {PACKAGE} find cache/file_picker -mindepth 1 2>/dev/null | wc -l")
            entries = dirs.split()[-1] if dirs.split() else "?"
            return (f"OK cache_files={len(paths)} file_picker_files={len(picker)} "
                    f"file_picker_entries={entries} picker={','.join(picker)[:300]}")
        if sub == "rom-check" and len(words) == 3:
            image, manifest = _safe_name(words[1]), _safe_name(words[2])
            for name in (image, manifest):
                await self._pull(name, "exports")
            files = self.evidence / "files"
            upstream = Path(self.args.checkout).expanduser().parent
            proc = await asyncio.create_subprocess_exec(
                sys.executable, "-B", str(HERE / "dev1_rom_fixture.py"), "check",
                self.args.rom_fixture, str(files / image),
                "--manifest", str(files / manifest),
                "--app-image", str(files / f"app-{image}"),
                "--app-manifest", str(files / f"app-{manifest}"),
                "--oracle-upstream", str(upstream),
                stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.STDOUT)
            out, _ = await asyncio.wait_for(proc.communicate(), 600)
            text = out.decode(errors="replace")
            (files / "rom-check.txt").write_text(text)
            last = text.strip().splitlines()[-1] if text.strip() else "no output"
            return f"OK rc={proc.returncode} {last}"
        raise ValueError(f"bad FILE command {' '.join(words)[:60]!r}")

    async def handle(self, words):
        head = words[0] if words else ""
        if head == "PING":
            return "OK pong"
        if head == "UI" and len(words) == 3 and words[1] in ("pick", "save", "save-over"):
            reply = await self.ui(words[1], words[2])
            self.last_ui = f"{words[1]} {words[2]} -> {reply}"
            return reply
        if head == "UI" and words[1:] == ["last"]:
            # The phone asks again when its own socket was cut while the app
            # was behind the dialog (battery saver ends a background app's
            # LAN sockets; a USB reset ends adb reverse).
            return f"OK last {self.last_ui}"
        if head == "FILE":
            return await self.file_cmd(words[1:])
        if head == "PHASE?":
            return f"OK {self.phase}"
        if head == "PHASE" and len(words) == 2 and re.fullmatch(r"[a-z0-9-]{1,40}", words[1]):
            self.phase = words[1]
            self.events("phase", phase=self.phase)
            return f"OK {self.phase}"
        if head == "LOG":
            self.events("device_log", text=" ".join(words[1:]))
            return "OK"
        if head == "RESULT" and len(words) >= 3 and words[2] in ("PASS", "FAIL", "MISS"):
            record = {"t": _now(), "phase": words[1], "verdict": words[2],
                      "detail": " ".join(words[3:])}
            self.results.write(json.dumps(record, ensure_ascii=False) + "\n")
            self.events("result", **record)
            return "OK"
        if head == "MODE":
            return f"OK {await self.backend.set_mode(words[1:])}"
        if head == "KILL":
            return f"OK killed pid={await self.backend.kill()}"
        if head == "STAT":
            return f"OK {self.backend.stat()}"
        if head == "SHOT" and len(words) == 2:
            path = await self.screenshot(words[1])
            return f"OK {path.name}"
        if head == "SHOTS" and words[1:] == ["pull"]:
            pulled, listed = await self.pull_shots()
            return f"OK pulled={pulled} listed={listed}"
        if head == "ADB" and len(words) >= 2:
            action = words[1]
            ms = int(words[2]) if len(words) > 2 else 0
            if not 0 <= ms <= 60_000:
                raise ValueError("delay out of range")
            if action == "wake":
                await self.adb.run("input keyevent KEYCODE_WAKEUP")
                return "OK"
            if action == "home":
                await self.adb.run("input keyevent KEYCODE_HOME")
                return "OK"
            if action == "home_return":
                await self.adb.run("input keyevent KEYCODE_HOME")
                await asyncio.sleep(ms / 1000)
                await self.launch()
                return "OK"
            if action == "screen_cycle":
                await self.adb.run("input keyevent KEYCODE_SLEEP")
                await asyncio.sleep(ms / 1000)
                await self.adb.run("input keyevent KEYCODE_WAKEUP")
                return "OK"
            if action == "force_stop_relaunch":
                task = asyncio.create_task(self._force_stop_relaunch(ms))
                self.background.add(task)
                task.add_done_callback(self.background.discard)
                return "OK scheduled"
        raise ValueError(f"unknown command {' '.join(words)[:60]!r}")

    async def client(self, reader, writer):
        try:
            raw = await asyncio.wait_for(reader.readline(), 15)
            words = raw.decode(errors="replace").strip().split()
            if not words or words[0] != self.token:
                self.events("control_refused", words=len(words))
                writer.write(b"ERR token\n")
                return
            started = time.monotonic()
            try:
                reply = await self.handle(words[1:])
            except Exception as error:  # noqa: BLE001 - reported to the phone
                reply = f"ERR {type(error).__name__}: {error}"
            self.events("control", command=" ".join(words[1:])[:300], reply=reply[:300],
                        ms=round((time.monotonic() - started) * 1000))
            writer.write((reply.replace("\n", " ") + "\n").encode())
            await writer.drain()
        except Exception as error:  # noqa: BLE001
            self.events("control_error", detail=str(error))
        finally:
            writer.close()

    async def _adb_host(self, *words, timeout=30):
        proc = await asyncio.create_subprocess_exec(
            *SSH, self.args.adb_host, " ".join([self.args.adb, "-s", self.args.serial, *words]),
            stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.STDOUT)
        out, _ = await asyncio.wait_for(proc.communicate(), timeout)
        return proc.returncode, out.decode(errors="replace")

    async def keep_link(self, stop):
        """A USB reset of the phone drops every `adb reverse`; put them back."""
        wanted = {f"tcp:{port}" for port in self.args.reverse_ports}
        while not stop.is_set():
            try:
                rc, out = await self._adb_host("reverse", "--list")
                present = set(re.findall(r"(tcp:\d+) tcp:\d+", out))
                missing = sorted(wanted - present)
                if rc == 0 and missing:
                    for local in missing:
                        await self._adb_host("reverse", local, local)
                    self.events("reverse_restored", missing=missing)
            except Exception as error:  # noqa: BLE001 - keep watching
                self.events("reverse_check_error", detail=str(error))
            with suppress(asyncio.TimeoutError):
                await asyncio.wait_for(stop.wait(), 2)

    async def keep_logcat(self, stop):
        """Logcat over adb ends with every USB reset; resume it."""
        while not stop.is_set():
            with (self.evidence / "logcat.txt").open("ab") as log:
                self.logcat = await asyncio.create_subprocess_exec(
                    *SSH, self.args.adb_host,
                    f"{self.args.adb} -s {self.args.serial} wait-for-device logcat -v threadtime -T 1",
                    stdout=log, stderr=asyncio.subprocess.DEVNULL)
            await self.logcat.wait()
            if not stop.is_set():
                self.events("logcat_restart", rc=self.logcat.returncode)
                await asyncio.sleep(1)

    async def _lan_relay(self, reader, writer, port):
        """One LAN connection from the phone, piped to 127.0.0.1:[port].

        Like `adb reverse`, a connection is accepted and then closed at once
        when nothing listens locally. Only the phone's address is served."""
        peer = writer.get_extra_info("peername")
        if not peer or peer[0] not in self.args.lan_allow:
            self.events("lan_refused", peer=str(peer), port=port)
            writer.close()
            return
        try:
            up_reader, up_writer = await asyncio.open_connection("127.0.0.1", port)
        except OSError as error:
            self.events("lan_no_upstream", port=port, detail=str(error))
            writer.close()
            return

        async def pipe(source, sink):
            with suppress(ConnectionError, OSError):
                while data := await source.read(65536):
                    sink.write(data)
                    await sink.drain()

        tasks = [asyncio.create_task(pipe(reader, up_writer)),
                 asyncio.create_task(pipe(up_reader, writer))]
        done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        if tasks[0] in done and not tasks[1].done():
            # The phone closed first: pass the end on, let the rest drain.
            with suppress(Exception):
                up_writer.write_eof()
            with suppress(asyncio.TimeoutError):
                await asyncio.wait_for(asyncio.shield(tasks[1]), 5)
        for task in tasks:
            task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)
        for stream in (writer, up_writer):
            stream.close()

    async def run(self):
        stop = asyncio.Event()
        loop = asyncio.get_running_loop()
        for sig in (signal.SIGTERM, signal.SIGINT):
            loop.add_signal_handler(sig, stop.set)
        await self.adb.start()
        watchers = [asyncio.create_task(self.keep_logcat(stop)),
                    asyncio.create_task(self.keep_link(stop))]
        server = await asyncio.start_server(self.client, "127.0.0.1", self.args.control_port)
        lan = []
        if self.args.lan_listen:
            for port in (self.args.sim_port, self.args.control_port):
                lan.append(await asyncio.start_server(
                    lambda r, w, port=port: self._lan_relay(r, w, port),
                    self.args.lan_listen, port))
        self.events("serving", control_port=self.args.control_port, sim_port=self.args.sim_port,
                    phase=self.phase, pid=os.getpid(), lan=self.args.lan_listen,
                    lan_allow=self.args.lan_allow)
        if self.args.mode:
            await self.backend.set_mode(self.args.mode.split())
        try:
            await stop.wait()
        finally:
            server.close()
            for relay in lan:
                relay.close()
            await self.backend.stop()
            if self.logcat is not None and self.logcat.returncode is None:
                self.logcat.terminate()
            await asyncio.gather(*watchers, return_exceptions=True)
            await self.adb.close()
            self.events("stopped")


def _ssh_adb(args, *adb_args, check=True, capture=True):
    command = " ".join([args.adb, "-s", args.serial, *adb_args])
    result = subprocess.run([*SSH, args.adb_host, command], capture_output=capture, text=True,
                            timeout=600)
    if check and result.returncode:
        raise SystemExit(f"failed ({result.returncode}): {command}\n{result.stdout}{result.stderr}")
    return result


def device(args):
    ports = [int(p) for p in args.ports]
    if any(not 1024 <= p <= 65535 for p in ports):
        raise SystemExit("ports must be 1024-65535")
    if args.action == "install":
        apk = Path(args.apk).resolve()
        aapt = sorted(Path.home().glob("Library/Android/sdk/build-tools/*/aapt2"))
        if not aapt:
            raise SystemExit("aapt2 not found; cannot prove the APK's package")
        package = subprocess.run([str(aapt[-1]), "dump", "packagename", str(apk)],
                                 capture_output=True, text=True, check=True).stdout.strip()
        if package != PACKAGE:
            raise SystemExit(f"refusing to install {package!r}; only {PACKAGE} is allowed")
        remote = f"{args.remote_dir}/{args.name or apk.name}"
        subprocess.run(["scp", "-q", "-o", "BatchMode=yes", str(apk), f"{args.adb_host}:{remote}"],
                       check=True, timeout=600)
        local = remote.replace("/", "\\")
        result = _ssh_adb(args, "install", "-r", "-t", local, check=False)
        if result.returncode or "Success" not in result.stdout:
            # A streamed install of a large debug APK failed here once with an
            # empty reason; the push install of the same file succeeded.
            print(f"streamed install failed: {result.stdout.strip()} {result.stderr.strip()}")
            result = _ssh_adb(args, "install", "-r", "-t", "--no-streaming", local)
        print(result.stdout.strip())
        print(_ssh_adb(args, "shell", "pm", "path", PACKAGE).stdout.strip())
        info = _ssh_adb(args, "shell", "dumpsys", "package", PACKAGE).stdout
        print("\n".join(line.strip() for line in info.splitlines()
                        if "versionName" in line or "lastUpdateTime" in line or "firstInstallTime" in line))
    elif args.action == "uninstall-rig":
        print(_ssh_adb(args, "uninstall", PACKAGE, check=False).stdout.strip())
    elif args.action == "reverse-add":
        for port in ports:
            _ssh_adb(args, "reverse", f"tcp:{port}", f"tcp:{port}")
        print(_ssh_adb(args, "reverse", "--list").stdout.strip())
    elif args.action == "reverse-remove":
        for port in ports:
            _ssh_adb(args, "reverse", "--remove", f"tcp:{port}", check=False)
        print("remaining:", _ssh_adb(args, "reverse", "--list").stdout.strip() or "none")
    elif args.action == "launch":
        print(_ssh_adb(args, "shell", "monkey", "-p", PACKAGE, "-c",
                       "android.intent.category.LAUNCHER", "1").stdout.strip())
    elif args.action == "force-stop":
        _ssh_adb(args, "shell", "am", "force-stop", PACKAGE)
    elif args.action == "wake":
        _ssh_adb(args, "shell", "input", "keyevent", "KEYCODE_WAKEUP")
    elif args.action == "push-shared":
        # Synthetic inputs for the system file dialog. A file adb writes is
        # not flagged as a download, so the dialog's Downloads root would not
        # list it until MediaStore scans it again.
        _ssh_adb(args, "shell", "mkdir", "-p", SHARED_DIR)
        for item in args.file or []:
            path = Path(item).resolve()
            name = _safe_name(path.name)
            remote = f"{args.remote_dir}/{name}"
            subprocess.run(["scp", "-q", "-o", "BatchMode=yes", str(path),
                            f"{args.adb_host}:{remote}"], check=True, timeout=600)
            _ssh_adb(args, "push", remote.replace("/", "\\"), f"{SHARED_DIR}/{name}")
            _ssh_adb(args, "shell", "content", "call", "--uri", "content://media",
                     "--method", "scan_file", "--arg", f"/storage/emulated/0/Download/{FOLDER}/{name}")
        print(_ssh_adb(args, "shell", "ls", "-la", SHARED_DIR).stdout.strip())
    elif args.action == "clean-shared":
        _ssh_adb(args, "shell", "rm", "-rf", SHARED_DIR, check=False)
        _ssh_adb(args, "shell", "content", "call", "--uri", "content://media",
                 "--method", "scan_file", "--arg", f"/storage/emulated/0/Download/{FOLDER}",
                 check=False)
        left = _ssh_adb(args, "shell", "ls", "-la", SHARED_DIR, check=False)
        print("shared folder:", (left.stdout + left.stderr).strip() or "gone")
        rows = _ssh_adb(args, "shell", f"\"content query --uri content://media/external/file "
                        f"--projection _id:_data --where \\\"_data LIKE '%/Download/{FOLDER}%'\\\"\"",
                        check=False)
        print("MediaStore rows:", rows.stdout.strip() or "none")


async def client(args):
    token = Path(args.token_file).read_text().strip()
    reader, writer = await asyncio.open_connection("127.0.0.1", args.control_port)
    writer.write(f"{token} {' '.join(args.words)}\n".encode())
    await writer.drain()
    print((await asyncio.wait_for(reader.readline(), 120)).decode().strip())
    writer.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--token-file", help="required by serve and client")
    parser.add_argument("--control-port", type=int, default=35190)
    parser.add_argument("--adb-host", default=os.environ.get("DEV1_ADB_HOST", ""),
                        help="ssh host the phone is attached to (or DEV1_ADB_HOST)")
    parser.add_argument("--adb", default=DEFAULT_ADB,
                        help="adb on that host (or DEV1_ADB; default: adb)")
    parser.add_argument("--serial", default=os.environ.get("DEV1_SERIAL", ""),
                        help="the phone's adb serial (or DEV1_SERIAL)")
    sub = parser.add_subparsers(dest="command", required=True)
    serve = sub.add_parser("serve")
    serve.add_argument("--checkout", required=True, help="bisak/openport-j2534 checkout")
    serve.add_argument("--evidence", required=True)
    serve.add_argument("--sim-port", type=int, default=35100)
    serve.add_argument("--internal-port", type=int, default=35110)
    serve.add_argument("--phase", default="s1")
    serve.add_argument("--mode", default="clean")
    serve.add_argument("--reverse-ports", type=int, nargs="*", default=[35100, 35190, 35000],
                       help="adb reverse ports restored after a USB reset")
    serve.add_argument("--rom-fixture", default="/private/tmp/telltale-dev1/rom-fixture",
                       help="where dev1_rom_fixture.py make wrote the synthetic ROM")
    serve.add_argument("--lan-listen", help="also serve the simulator and control ports on "
                       "this LAN address (phone over Wi-Fi instead of adb reverse)")
    serve.add_argument("--lan-allow", nargs="*", default=[],
                       help="the only peer addresses the LAN relay serves")
    one = sub.add_parser("client")
    one.add_argument("words", nargs="+")
    dev = sub.add_parser("device")
    dev.add_argument("action", choices=("install", "uninstall-rig", "reverse-add", "reverse-remove",
                                        "launch", "force-stop", "wake", "push-shared",
                                        "clean-shared"))
    dev.add_argument("ports", nargs="*", default=[])
    dev.add_argument("--file", action="append", help="push-shared: a file to push")
    dev.add_argument("--apk")
    dev.add_argument("--name")
    dev.add_argument("--remote-dir", default="D:/Projects/scratch/telltale-dev1")
    args = parser.parse_args()
    if args.command in ("serve", "client") and not args.token_file:
        parser.error("--token-file is required for serve and client")
    if args.command in ("serve", "device") and not (args.adb_host and args.serial):
        parser.error("--adb-host and --serial are required for serve and device "
                     "(or set DEV1_ADB_HOST and DEV1_SERIAL)")
    if args.command == "serve":
        asyncio.run(Service(args).run())
    elif args.command == "client":
        asyncio.run(client(args))
    else:
        device(args)


if __name__ == "__main__":
    main()
