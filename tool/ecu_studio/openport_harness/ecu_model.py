"""Synthetic read-only ECU for openport_sim.py --ecu-model FILE:ScriptedEcu:JSON.

The hook accepts and returns application bytes. The loopback fault proxy handles
faults requiring multiple answers or a different CAN source. A sample advances
on a successful read, so the same request sequence replays the same drive.
"""
from collections import Counter
import json
import math
import os
from pathlib import Path
import time


CONFIG = Path(__file__).with_name("ecu_config.json")


class ScriptedEcu:
    def __init__(self, image=None, log=None, *, drop_every=None, delay=None):
        config = json.loads(CONFIG.read_bytes() if image is None else image)
        self.identity = config["mode09"]
        self.bitmaps = {int(k, 16): bytes.fromhex(v)
                        for k, v in config["mode01"]["bitmaps"].items()}
        self.samples = {int(k, 16): [bytes.fromhex(v) for v in values]
                        for k, values in config["mode01"]["samples"].items()}
        ssm = config["ssm"]
        self.init = bytes.fromhex("EA" + ssm["ecu_tag"] + ssm["rom_id"] + ssm["capabilities"])
        self.ram = {int(k, 16): v for k, v in ssm["ram"].items()}
        self.tick = Counter()
        self.requests = 0
        self.log = log or (lambda message: None)
        self.drop_every = int(os.getenv("OPENPORT_HARNESS_DROP_EVERY", "0")
                              if drop_every is None else drop_every)
        self.delay = float(os.getenv("OPENPORT_HARNESS_ANSWER_DELAY", "0")
                           if delay is None else delay)
        if self.drop_every < 0 or not math.isfinite(self.delay) or self.delay < 0:
            raise ValueError("invalid ECU fault setting")

    def __call__(self, request):
        self.requests += 1
        self.log(f"ECU request {self.requests} {request.hex()}")
        if self.drop_every and self.requests % self.drop_every == 0:
            self.log(f"ECU dropped {self.requests}")
            return None
        if not request:
            return None
        service = request[0]
        if service == 0x09:
            reply = self._info(request)
        elif service == 0x01:
            reply = self._current(request)
        elif request == b"\xaa":
            reply = self.init
        elif service == 0xa8:
            reply = self._read_ram(request)
        else:
            return None
        if self.delay and reply is not None:
            time.sleep(self.delay)
        return reply

    def _info(self, request):
        if len(request) != 2:
            return b"\x7f\x09\x12"
        selector = request[1]
        fields = self.identity
        if selector == 0:
            mask = sum(1 << (32 - key) for key in fields["supported"])
            items = mask.to_bytes(4, "big")
        elif selector == 2:
            items = b"\x01" + fields["vin"].encode("ascii")
        elif selector == 4:
            ids = fields["calibration_ids"]
            items = bytes([len(ids)]) + b"".join(key.encode("ascii").ljust(16, b"\0") for key in ids)
        elif selector == 6:
            cvns = fields["cvns"]
            items = bytes([len(cvns)]) + bytes.fromhex("".join(cvns))
        elif selector == 10:
            items = (b"\x01" + fields["acronym"].encode("ascii").ljust(4, b"\0")
                     + b"-" + fields["name"].encode("ascii").ljust(15, b"\0"))
        else:
            return b"\x7f\x09\x12"
        return bytes([0x49, selector]) + items

    def _current(self, request):
        pids = request[1:]
        if not 1 <= len(pids) <= 6 or len(set(pids)) != len(pids):
            return b"\x7f\x01\x12"
        if not all(pid in self.bitmaps or pid in self.samples for pid in pids):
            return b"\x7f\x01\x31"
        if any(pid in self.bitmaps for pid in pids) and not all(pid in self.bitmaps for pid in pids):
            return b"\x7f\x01\x12"
        reply = bytearray([0x41])
        for pid in pids:
            reply.append(pid)
            if pid in self.bitmaps:
                reply.extend(self.bitmaps[pid])
            else:
                series = self.samples[pid]
                reply.extend(series[self.tick[pid] % len(series)])
                self.tick[pid] += 1
        return bytes(reply)

    def _read_ram(self, request):
        body = request[2:]
        if request[1:2] != b"\0" or not body or len(body) % 3:
            return b"\x7f\xa8\x12"
        addresses = [int.from_bytes(body[i:i + 3], "big") for i in range(0, len(body), 3)]
        if any(address not in self.ram for address in addresses):
            return b"\x7f\xa8\x31"
        cycle = self.tick["ram"]
        self.tick["ram"] += 1
        return b"\xe8" + bytes(self.ram[a][cycle % len(self.ram[a])] for a in addresses)
