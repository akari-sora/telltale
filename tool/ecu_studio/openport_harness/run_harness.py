#!/usr/bin/env python3
"""Run opt-in OpenPort journeys against a separate, unmodified upstream checkout."""

from __future__ import annotations

import argparse
import asyncio
from contextlib import AsyncExitStack, suppress
from dataclasses import dataclass
import json
import math
import os
from pathlib import Path
import signal
import sys
import tempfile

from bridge import Bridge, HERE
from chaos_proxy import Fault, Proxy

ROOT = HERE.parents[2]
PEER = "test/ecu_studio/harness/journeys.dart"
CONFIG = HERE / "ecu_config.json"


@dataclass(frozen=True)
class Case:
    name: str
    flags: tuple[str, ...] = ()
    seed: int | None = None
    fault: str = "none"
    frame: int = 1
    drop_every: int = 0
    answer_delay: float = 0


def matrix():
    return [
        Case("clean"),
        Case("identity"),
        *(Case(f"chaos-{seed:02d}", seed=seed) for seed in range(20)),
        Case("no-ack", ("--no-ack",)),
        Case("startup-backlog", ("--backlog", "7")),
        Case("reply-near", ("--reply-delay", "0.22")),
        Case("reply-past", ("--reply-delay", "0.40")),
        Case("slow-ecu", answer_delay=0.22),
        Case("response-pending", seed=31, fault="pending"),
        Case("late-duplicate", seed=32, fault="late-duplicate"),
        Case("wrong-responder", seed=33, fault="wrong-responder"),
        Case("logger-close", seed=34, fault="close", frame=3),
        Case("address-denied"),
        Case("drop-every-2", drop_every=2),
        Case("frame-drop", seed=35, fault="drop"),
        Case("frame-duplicate", seed=36, fault="duplicate"),
        Case("frame-corrupt", seed=37, fault="corrupt"),
    ]


async def run_flutter(port, name, config, log):
    env = dict(os.environ, OPENPORT_HARNESS_PORT=str(port), OPENPORT_HARNESS_CONFIG=str(config),
               OPENPORT_HARNESS_SCENARIO="chaos" if name.startswith("chaos-") else name)
    with log.open("wb") as output:
        child = await asyncio.create_subprocess_exec(
            "flutter", "test", "--no-pub", "--reporter", "expanded", PEER,
            cwd=ROOT, env=env, stdout=output, stderr=output, start_new_session=True)
        try:
            return await child.wait()
        finally:
            if child.returncode is None:
                with suppress(ProcessLookupError):
                    os.killpg(child.pid, signal.SIGKILL)
                await child.wait()


def check_wire(case, directory, config):
    lines = (directory / "simulator.log").read_text().splitlines()
    sent = [line for line in lines if "<- 'att6 " in line]
    if not sent:
        raise ValueError("simulator observed no diagnostic transmission")
    if case.name == "drop-every-2" and "ECU dropped 2" not in lines:
        raise ValueError("second ECU request was not dropped")
    if case.name == "address-denied":
        address = config["ssm"]["parameters"][0]["address"]
        expected = bytes.fromhex("a800" + address).hex()
        model = [line.split()[-1] for line in lines if line.startswith("ECU request ")]
        if len(sent) != 1 or model != [expected]:
            raise ValueError(f"expected only the authorized control read, saw {model}")


async def journey(case, checkout, directory, config_path, config):
    peer_log = directory / "flutter.log"
    with Bridge(checkout, directory, flags=case.flags, drop_every=case.drop_every,
                answer_delay=case.answer_delay, config=config_path) as bridge:
        async with AsyncExitStack() as stack:
            port = bridge.port
            proxy = None
            if case.seed is not None:
                fault = Fault(case.fault, case.frame, wrong_id=int(config["can"]["other_response"], 16))
                proxy = await stack.enter_async_context(
                    Proxy(port, directory / "proxy.jsonl", seed=case.seed, fault=fault))
                port = proxy.port
            code = await run_flutter(port, case.name, config_path, peer_log)
        if code:
            tail = peer_log.read_text(errors="replace").splitlines()
            raise RuntimeError("\n".join(tail[-34:]))
        if proxy is not None:
            if proxy.errors:
                raise ValueError(f"proxy error: {proxy.errors}")
            if case.fault != "none" and proxy.injected != 1:
                raise ValueError(f"fault applied {proxy.injected} times")
            if case.name.startswith("chaos-") and (not proxy.splits or not proxy.coalesced):
                raise ValueError("seed failed to exercise both fragmentation and coalescing")
        check_wire(case, directory, config)


async def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout", type=Path, help="bisak/openport-j2534 checkout")
    parser.add_argument("--scenario", action="append", choices=[c.name for c in matrix()])
    parser.add_argument("--config", type=Path, default=CONFIG)
    parser.add_argument("--logs", type=Path, help="retain logs in a new subdirectory here")
    parser.add_argument("--timeout", type=float, default=60, help="hard seconds per case, compilation included")
    args = parser.parse_args()
    if not math.isfinite(args.timeout) or args.timeout <= 0:
        parser.error("timeout must be positive and finite")
    config_path = args.config.resolve()
    config = json.loads(config_path.read_bytes())
    cases = [c for c in matrix() if not args.scenario or c.name in args.scenario]
    passed = 0
    task = asyncio.current_task()
    asyncio.get_running_loop().add_signal_handler(signal.SIGTERM, task.cancel)
    async with AsyncExitStack() as stack:
        if args.logs is None:
            base = Path(stack.enter_context(tempfile.TemporaryDirectory(prefix="openport-harness-")))
        else:
            args.logs.mkdir(parents=True, exist_ok=True)
            base = Path(tempfile.mkdtemp(dir=args.logs, prefix="openport-harness-"))
            print(f"Logs in {base}", file=sys.stderr)
        for case in cases:
            try:
                await asyncio.wait_for(journey(case, args.checkout, base / case.name,
                                               config_path, config), args.timeout)
            except Exception as error:
                print(f"FAIL {case.name}", flush=True)
                print(f"{case.name}: {str(error) or 'hard timeout'}", file=sys.stderr, flush=True)
            else:
                passed += 1
                print(f"PASS {case.name}", flush=True)
    print(f"SUMMARY {passed} passed, {len(cases) - passed} failed, {len(cases)} total")
    return int(passed != len(cases))


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
