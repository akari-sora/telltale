from __future__ import annotations

import asyncio
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import textwrap
import unittest

from tool.ecu_studio.openport_harness.bridge import Bridge
from tool.ecu_studio.openport_harness.chaos_proxy import Fault, Proxy, host_record
from tool.ecu_studio.openport_harness.ecu_model import CONFIG, ScriptedEcu


class EcuTest(unittest.TestCase):
    def setUp(self):
        self.ecu = ScriptedEcu(CONFIG.read_bytes(), drop_every=0, delay=0)
        self.config = json.loads(CONFIG.read_bytes())

    def test_identity_wire_layout_and_fixture_only_identifiers(self):
        info = self.config["mode09"]
        vin = info["vin"]
        self.assertEqual(len(vin), 17)
        self.assertIn("SIM", vin)
        self.assertNotIn(vin[8], "0123456789X")
        self.assertEqual(self.ecu(b"\x09\x02"), b"\x49\x02\x01" + vin.encode())
        mask = int.from_bytes(self.ecu(b"\x09\0")[2:], "big")
        self.assertEqual([n for n in range(1, 33) if mask & 1 << (32 - n)], info["supported"])
        ids = info["calibration_ids"]
        self.assertEqual(self.ecu(b"\x09\x04"), bytes([0x49, 4, len(ids)]) +
                         b"".join(s.encode().ljust(16, b"\0") for s in ids))
        for profile in (CONFIG.parents[3] / "assets/ecu_studio/profiles").glob("*.json"):
            self.assertTrue(set(ids).isdisjoint(json.loads(profile.read_bytes())["calibration_ids"]))
        self.assertEqual(self.ecu(b"\x09\x06"), bytes([0x49, 6, len(info["cvns"])]) +
                         bytes.fromhex("".join(info["cvns"])))
        name = b"\x49\x0a\x01" + info["acronym"].encode().ljust(4, b"\0") + b"-"
        self.assertEqual(self.ecu(b"\x09\x0a"), name + info["name"].encode().ljust(15, b"\0"))

    def test_pids_cycle_in_request_order_and_refuse_atomically(self):
        mode = self.config["mode01"]
        mask = int(mode["bitmaps"]["00"], 16)
        self.assertEqual({n for n in range(1, 33) if mask & 1 << (32 - n)},
                         {0x20, *(int(k, 16) for k in mode["samples"])})
        for key, bits in mode["bitmaps"].items():
            self.assertEqual(self.ecu(bytes.fromhex("01" + key)), bytes.fromhex("41" + key + bits))
        self.assertEqual(self.ecu(b"\x01\x05\x04"), b"\x7f\x01\x31")
        for tick in range(4):
            expected = b"\x41"
            for key in ("0D", "05", "0C"):
                samples = mode["samples"][key]
                expected += bytes.fromhex(key + samples[tick % len(samples)])
            self.assertEqual(self.ecu(b"\x01\x0d\x05\x0c"), expected)
        self.assertEqual(self.ecu(b"\x09\x05"), b"\x7f\x09\x12")
        self.assertEqual(self.ecu(b"\x01\x05\x05"), b"\x7f\x01\x12")

    def test_ssm_snapshots_change_together_and_refuse_unknowns(self):
        ssm = self.config["ssm"]
        self.assertEqual(self.ecu(b"\xaa"),
                         bytes.fromhex("EA" + ssm["ecu_tag"] + ssm["rom_id"] + ssm["capabilities"]))
        keys = list(reversed(ssm["ram"]))
        request = b"\xa8\0" + bytes.fromhex("".join(keys))
        self.assertEqual(self.ecu(request + b"\xff\xff\xff"), b"\x7f\xa8\x31")
        for i in range(3):
            self.assertEqual(self.ecu(request), b"\xe8" + bytes(ssm["ram"][a][i] for a in keys))
        for short in (b"\xa8", b"\xa8\0", b"\xa8\0\x01", b"\xa8\x01\x01\x02\x03"):
            self.assertEqual(self.ecu(short), b"\x7f\xa8\x12")
        for other in (b"", b"\xaa\x01", b"\xb0", b"\xff"):
            self.assertIsNone(self.ecu(other))

    def test_drop_every_nth_counts_requests_without_advancing_the_sensor(self):
        ecu = ScriptedEcu(drop_every=2, delay=0)
        samples = self.config["mode01"]["samples"]["05"]
        for index, expected in enumerate((samples[0], None, samples[1], None)):
            with self.subTest(index=index):
                answer = ecu(b"\x01\x05")
                self.assertEqual(answer, None if expected is None else bytes.fromhex("4105" + expected))


class BridgeTest(unittest.TestCase):
    @staticmethod
    def echo_sim(root):
        sim = root / "tests/sim/openport_sim.py"
        sim.parent.mkdir(parents=True)
        sim.write_text(textwrap.dedent("""\
            import os, pty
            from pathlib import Path
            master, slave = pty.openpty()
            os.write(master, b"aro\\r\\n")
            Path(__file__).with_suffix(".pid").write_text(str(os.getpid()))
            print(os.ttyname(slave), flush=True)
            while True:
                os.write(master, os.read(master, 1024))
        """))
        return sim

    def test_exclusive_loopback_pty_and_child_cleanup(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            self.echo_sim(root)
            with Bridge(root, root / "logs") as bridge:
                address = ("127.0.0.1", bridge.port)
                with socket.create_connection(address, timeout=2) as first:
                    first.sendall(b"\r\n\0abc")
                    with first.makefile("rb") as received:
                        self.assertEqual(received.readline(), b"aro\r\n")
                        self.assertEqual(received.read(6), b"\r\n\0abc")
                    with socket.create_connection(address, timeout=2) as second:
                        self.assertEqual(second.recv(1), b"")
                    first.sendall(b"x")
                    self.assertEqual(first.recv(1), b"x")
            self.assertIsNotNone(bridge.child.poll())
            with self.assertRaises(OSError):
                socket.create_connection(address, timeout=1)

    def test_runner_hard_timeout_reaps_peer_and_simulator(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            sim = self.echo_sim(root)
            flutter = root / "flutter"
            flutter.write_text(f"#!{sys.executable}\n" + textwrap.dedent("""\
                import os, time
                from pathlib import Path
                Path(__file__).with_suffix(".pid").write_text(str(os.getpid()))
                time.sleep(60)
            """))
            flutter.chmod(0o700)
            cmd = [sys.executable, "-B", str(CONFIG.with_name("run_harness.py")),
                   str(root), "--scenario", "clean", "--timeout", "1"]
            env = dict(os.environ, PATH=str(root) + os.pathsep + os.environ["PATH"])
            result = subprocess.run(cmd, capture_output=True, text=True, env=env, timeout=8)
            self.assertEqual(result.returncode, 1, result.stderr)
            self.assertIn("hard timeout", result.stderr)
            self.assertEqual(result.stdout.splitlines(), ["FAIL clean", "SUMMARY 0 passed, 1 failed, 1 total"])
            for program in (sim, flutter):
                with self.assertRaises(ProcessLookupError):
                    os.kill(int(program.with_suffix(".pid").read_text()), 0)


def end_record(payload):
    body = b"\x40\0\0\0\x09\0\0\x07\xe8" + payload
    return b"ar6" + bytes([len(body)]) + body


class ProxyTest(unittest.IsolatedAsyncioTestCase):
    async def replay(self, records, fault, *, split=False, seed=3):
        async def send(_, writer):
            data = b"".join(records)
            blocks = (bytes([b]) for b in data) if split else [data]
            try:
                for block in blocks:
                    writer.write(block)
                    await writer.drain()
                    await asyncio.sleep(0)
            finally:
                writer.close()
                await writer.wait_closed()

        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "proxy.jsonl"
            async with await asyncio.start_server(send, "127.0.0.1", 0) as upstream:
                port = upstream.sockets[0].getsockname()[1]
                async with Proxy(port, path, seed=seed, fault=fault, max_jitter_ms=0) as proxy:
                    reader, client = await asyncio.open_connection("127.0.0.1", proxy.port)
                    try:
                        result = await asyncio.wait_for(reader.read(), 2)
                    finally:
                        client.close()
                        await client.wait_closed()
            self.assertFalse(proxy.errors)
            events = [json.loads(line) for line in path.read_text().splitlines()]
            return result, [e["data_hex"] for e in events if e["direction"] == "to_client"]

    async def test_host_payloads_may_contain_delimiters(self):
        reader = asyncio.StreamReader()
        tail = b"\x00\r\n" * 4
        reader.feed_data(b"atf6 3 64 4 123\r\n" + tail + b"att6 5 64 100 124\r\n" + tail[:5])
        reader.feed_eof()
        self.assertEqual((await host_record(reader))[1], tail)
        self.assertEqual((await host_record(reader))[1], tail[:5])

    async def test_seed_replays_writes_independent_of_tcp_reads(self):
        start = b"ar6\x09\x80\0\0\0\x03\0\0\x07\xe8"
        records = [b"aro 123\r\n", start, end_record(b"\x49\x04" + b"S" * 75)]
        one = await self.replay(records, Fault(), seed=14)
        two = await self.replay(records, Fault(), split=True, seed=14)
        other = await self.replay(records, Fault(), seed=5)
        self.assertEqual(one, two)
        self.assertEqual(one[0], b"".join(records))
        self.assertNotEqual(one[1], other[1])
        self.assertTrue(all(1 <= len(bytes.fromhex(chunk)) <= 64 for chunk in one[1]))

    async def test_whole_answer_faults_preserve_segmented_record_boundaries(self):
        announcement = end_record(b"")
        first = end_record(b"\x49\x02\x01SIM")
        records = [announcement[:4] + b"\x80" + announcement[5:],
                   first[:4] + b"\0" + first[5:], end_record(b"ULATRZTEST0001")]
        answer = b"".join(records)
        ack, following = b"aro 901\r\n", end_record(b"\x41\x05\x50")
        replay, _ = await self.replay([*records, ack, following], Fault("late-duplicate"))
        self.assertEqual(replay, answer + ack + answer + following)
        changed, _ = await self.replay(records, Fault("wrong-responder"))
        self.assertEqual(changed, b"".join(r[:9] + b"\0\0\x07\xe9" + r[13:] for r in records))
        negative = end_record(b"\x7f\x09\x12")
        for original in (records, [negative]):
            pending, _ = await self.replay(original, Fault("pending", delay_ms=1))
            self.assertEqual(pending, end_record(b"\x7f\x09\x78") + b"".join(original))

    async def test_targeted_faults_touch_only_the_chosen_answer(self):
        a, b, c = (end_record(bytes([0x41, key, 0x20])) for key in (5, 12, 13))
        altered = b[:-1] + b"\x21"
        wrong = b[:9] + b"\0\0\x07\xe9" + b[13:]
        for kind, expected in {
            "drop": a + c, "duplicate": a + b + b + c, "corrupt": a + altered + c,
            "wrong-responder": a + wrong + c, "pending": a + end_record(b"\x7f\x01\x78") + b + c,
            "late-duplicate": a + b + b + c, "close": a + b[:8],
        }.items():
            with self.subTest(kind=kind):
                # An intervening ACK distinguishes an immediate and a late duplicate.
                ack = b"aro 500\r\n"
                expected = expected.replace(c, ack + c)
                if kind == "late-duplicate":
                    expected = a + b + ack + b + c
                result, _ = await self.replay([a, b, ack, c], Fault(kind, 2, delay_ms=1))
                self.assertEqual(result, expected)
