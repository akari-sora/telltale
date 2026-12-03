#!/usr/bin/env python3
"""Seeded loopback TCP fault proxy for the read-only OpenPort harness."""

from __future__ import annotations

import argparse
import asyncio
from contextlib import suppress
from dataclasses import dataclass
import json
from itertools import accumulate
from pathlib import Path
import random
import signal


def chunks(data, rng):
    offset = 0
    while offset < len(data):
        size = rng.randint(1, 64)
        yield data[offset:offset + size]
        offset += size


async def host_record(reader):
    """Read one command and its binary tail regardless of TCP packet splits."""
    line = await reader.readuntil(b"\n")
    fields = line.split()
    length = 0
    if fields and fields[0].startswith(b"att"):
        length = int(fields[1])
    elif fields and fields[0].startswith(b"atf"):
        parts = {1: 2, 2: 2, 3: 3}[int(fields[1])]
        length = parts * int(fields[3])
    if not 0 <= length <= 4100:
        raise ValueError("unexpected host payload size")
    return line, await reader.readexactly(length)


async def device_record(reader):
    head = await reader.readexactly(3)
    if head[:2] != b"ar":
        raise ValueError(f"unexpected simulator record {head!r}")
    if head[2:3].isdigit():
        length = await reader.readexactly(1)
        return head + length + await reader.readexactly(length[0])
    return head + await reader.readuntil(b"\n")


async def device_message(reader):
    records = [await device_record(reader)]
    if records[0].startswith(b"ar6") and records[0][4:5] == b"\x80":
        # The fixture's measured form repeats the CAN id on each chunk.
        # Keep its announcement and continuations for whole-answer faults.
        while True:
            record = await device_record(reader)
            records.append(record)
            if not record.startswith(b"ar6") or record[4:5] != b"\x00":
                break
    return records


@dataclass(frozen=True)
class Fault:
    """Frame selects a 1-based channel-6 ECU END record, excluding TX indications."""
    kind: str = "none"
    frame: int = 1
    delay_ms: int = 240
    wrong_id: int = 0x7e9

    kinds = ("none", "drop", "duplicate", "corrupt", "close", "pending",
             "late-duplicate", "wrong-responder")

    def __post_init__(self):
        if (self.kind not in self.kinds or self.frame < 1 or self.delay_ms < 0
                or not 0 <= self.wrong_id <= 0x7ff):
            raise ValueError("invalid response fault")


class Proxy:
    def __init__(self, upstream_port, log_path, *, seed=0, port=0, fault=Fault(),
                 max_jitter_ms=2):
        if max_jitter_ms < 0:
            raise ValueError("negative jitter")
        self.upstream_port = upstream_port
        self.log_path = Path(log_path)
        self.seed = seed
        self.port = port
        self.fault = fault
        self.max_jitter_ms = max_jitter_ms
        self.client = None
        self.errors = []
        self.injected = 0
        self.splits = 0
        self.coalesced = 0
        self.sequence = 0

    def event(self, direction, data=b"", **info):
        self.sequence += 1
        record = dict(seq=self.sequence, direction=direction, data_hex=data.hex(), **info)
        self.log.write(json.dumps(record) + "\n")

    async def __aenter__(self):
        self.log = self.log_path.open("w", buffering=1)
        try:
            self.server = await asyncio.start_server(self._serve, "127.0.0.1", self.port)
        except BaseException:
            self.log.close()
            raise
        self.port = self.server.sockets[0].getsockname()[1]
        return self

    async def __aexit__(self, *_):
        self.server.close()
        await self.server.wait_closed()
        if self.client:
            self.client.cancel()
            await asyncio.gather(self.client, return_exceptions=True)
        self.log.close()

    async def _serve(self, reader, writer):
        if self.client is not None:
            writer.close()
            return
        self.client = asyncio.current_task()
        pumps = []
        upstream = None
        try:
            incoming, upstream = await asyncio.open_connection("127.0.0.1", self.upstream_port)
            pumps = [asyncio.create_task(self._requests(reader, upstream)),
                     asyncio.create_task(self._responses(incoming, writer))]
            done, _ = await asyncio.wait(pumps, return_when=asyncio.FIRST_COMPLETED)
            for task in done:
                task.result()
        except (ConnectionError, asyncio.IncompleteReadError):
            pass
        except Exception as error:
            self.errors.append(str(error))
            self.event("error", detail=str(error))
        finally:
            for task in pumps:
                task.cancel()
            await asyncio.gather(*pumps, return_exceptions=True)
            for stream in (writer, upstream):
                if stream:
                    stream.close()
                    with suppress(ConnectionError):
                        await stream.wait_closed()
            self.client = None

    async def _write(self, writer, direction, parts, rng):
        # Partition protocol units, never recv() results. A write spanning the
        # join records an actual coalescence. Each direction owns its RNG.
        data = b"".join(parts)
        joins = list(accumulate(map(len, parts)))[:-1]
        offset = 0
        for block in chunks(data, rng):
            end = offset + len(block)
            if any(offset < join < end for join in joins):
                self.coalesced += 1
            if offset:
                self.splits += 1
            pause = rng.randint(0, self.max_jitter_ms)
            writer.write(block)
            await writer.drain()
            self.event(direction, block, delay_ms=pause)
            if pause:
                await asyncio.sleep(pause / 1000)
            offset = end

    async def _requests(self, reader, writer):
        rng = random.Random(self.seed * 2)
        while True:
            parts = await host_record(reader)
            await self._write(writer, "to_bridge", parts, rng)

    async def _responses(self, reader, writer):
        rng = random.Random(self.seed * 2 + 1)
        ordinal = 0
        previous = None
        while True:
            records = await device_message(reader)
            parts, record = records[:-1], records[-1]
            if record.startswith(b"ar6") and record[4:5] in (b"\x40", b"\xc0") and len(record) > 13:
                ordinal += 1
                selected = ordinal == self.fault.frame
                if previous is not None:
                    self.event("fault", b"".join(previous), kind="late-duplicate", before=ordinal)
                    await self._write(writer, "to_client", previous, rng)
                    previous = None
                    self.injected += 1
                if selected:
                    kind = self.fault.kind
                    if kind == "late-duplicate":
                        previous = records
                    elif kind != "none":
                        self.injected += 1
                        self.event("fault", record, kind=kind, frame=ordinal)
                        if kind == "drop":
                            if parts:
                                await self._write(writer, "to_client", parts, rng)
                            continue
                        if kind == "duplicate":
                            await self._write(writer, "to_client", [*parts, record], rng)
                            parts = []
                        elif kind == "corrupt":
                            record = record[:-1] + bytes([record[-1] ^ 1])
                        elif kind == "close":
                            await self._write(writer, "to_client", [*parts, record[:8]], rng)
                            return
                        elif kind == "wrong-responder":
                            other = self.fault.wrong_id.to_bytes(4, "big")
                            parts = [part[:9] + other + part[13:] for part in parts]
                            record = record[:9] + other + record[13:]
                        elif kind == "pending":
                            first = next(part for part in records if len(part) > 13)
                            sid = first[14] if first[13] == 0x7f else (first[13] - 0x40) & 0xff
                            frame = record[:3] + b"\x0c\x40" + first[5:13] + bytes([0x7f, sid, 0x78])
                            await self._write(writer, "to_client", [frame], rng)
                            await asyncio.sleep(self.fault.delay_ms / 1000)
            await self._write(writer, "to_client", [*parts, record], rng)


async def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upstream-port", type=int, required=True)
    parser.add_argument("--port", type=int, default=0)
    parser.add_argument("--log", type=Path, required=True)
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--jitter-ms", type=int, default=2)
    parser.add_argument("--fault", choices=Fault.kinds, default="none")
    parser.add_argument("--frame", type=int, default=1, help="1-based ECU END record")
    parser.add_argument("--pending-ms", type=int, default=240)
    parser.add_argument("--wrong-id", type=lambda s: int(s, 16), default=0x7e9)
    args = parser.parse_args()
    stop = asyncio.Event()
    for sig in (signal.SIGINT, signal.SIGTERM):
        asyncio.get_running_loop().add_signal_handler(sig, stop.set)
    fault = Fault(args.fault, args.frame, args.pending_ms, args.wrong_id)
    async with Proxy(args.upstream_port, args.log, port=args.port, seed=args.seed,
                     fault=fault, max_jitter_ms=args.jitter_ms) as proxy:
        print(f"127.0.0.1:{proxy.port}", flush=True)
        await stop.wait()


if __name__ == "__main__":
    asyncio.run(main())
