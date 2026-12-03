#!/usr/bin/env python3
"""Expose the independent simulator's raw pty on one loopback TCP port."""

from __future__ import annotations

import argparse
from contextlib import ExitStack
import math
import os
from pathlib import Path
import select
import signal
import socket
import socketserver
import subprocess
import sys
import termios
import threading
import time
import tty

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "openport_oracle"))
from run_oracle import bridge as pump_pty


def _read_pty(child, timeout=5):
    deadline = time.monotonic() + timeout
    line = bytearray()
    while b"\n" not in line and len(line) < 1024:
        left = deadline - time.monotonic()
        if left <= 0 or not select.select([child.stdout], [], [], left)[0]:
            raise TimeoutError("simulator did not announce its pty")
        chunk = os.read(child.stdout.fileno(), 1024)
        if not chunk:
            break
        line.extend(chunk)
    path = os.fsdecode(bytes(line.partition(b"\n")[0].rstrip(b"\r")))
    if not path.startswith("/dev/") or b"\n" not in line:
        raise RuntimeError(f"simulator failed to start (pty announcement {path!r})")
    return path


def _stop_child(child):
    child.terminate()
    try:
        child.wait(2)
    except subprocess.TimeoutExpired:
        child.kill()
        child.wait()


class _Server(socketserver.ThreadingTCPServer):
    daemon_threads = False
    allow_reuse_address = True


class Bridge:
    """One powered simulator per context. Concurrent clients are turned away."""

    def __init__(self, checkout, log_dir, *, port=0, flags=(), drop_every=0,
                 answer_delay=0, config=HERE / "ecu_config.json"):
        self.script = Path(checkout).resolve() / "tests/sim/openport_sim.py"
        self.log_dir = Path(log_dir)
        self.config = Path(config).resolve()
        self.port = port
        self.flags = list(flags)
        self.drop_every = drop_every
        self.answer_delay = answer_delay

    def __enter__(self):
        if not self.script.is_file():
            raise FileNotFoundError(self.script)
        if self.drop_every < 0 or self.answer_delay < 0 or not math.isfinite(self.answer_delay):
            raise ValueError("invalid ECU fault setting")
        self.log_dir.mkdir(parents=True, exist_ok=True)
        with ExitStack() as stack:
            errors = stack.enter_context((self.log_dir / "simulator.stderr").open("wb"))
            model = f"{HERE / 'ecu_model.py'}:ScriptedEcu:{self.config}"
            args = [sys.executable, "-I", "-B", str(HERE / "sim_pty.py"), str(self.script), *self.flags,
                    "--no-default-ecu", "--tx-done", "--ecu-model", model,
                    "--log", str(self.log_dir / "simulator.log")]
            env = dict(os.environ, OPENPORT_HARNESS_DROP_EVERY=str(self.drop_every),
                       OPENPORT_HARNESS_ANSWER_DELAY=str(self.answer_delay))
            self.child = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=errors, env=env)
            stack.callback(self.child.stdout.close)
            stack.callback(_stop_child, self.child)
            fd = os.open(_read_pty(self.child), os.O_RDWR | os.O_NOCTTY)
            stack.callback(os.close, fd)
            tty.setraw(fd, termios.TCSANOW)
            stop = threading.Event()
            active = threading.Lock()

            class Client(socketserver.BaseRequestHandler):
                def handle(handler):
                    if not active.acquire(blocking=False):
                        return
                    try:
                        peer = handler.request
                        peer.settimeout(2)
                        peer.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
                        pump_pty(fd, peer, stop)
                    finally:
                        active.release()

            server = stack.enter_context(_Server(("127.0.0.1", self.port), Client))
            self.port = server.server_address[1]
            worker = threading.Thread(target=server.serve_forever, args=(0.05,))
            worker.start()
            stack.callback(worker.join)
            stack.callback(server.shutdown)
            # Release a PTY write blocked on a simulator that stopped reading.
            stack.callback(self.child.terminate)
            stack.callback(stop.set)
            self._resources = stack.pop_all()
        return self

    def __exit__(self, *exc):
        return self._resources.__exit__(*exc)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
        epilog="Extra arguments go to openport_sim.py, e.g. --no-ack, --backlog 7 or --rx-framing measured.")
    parser.add_argument("checkout", type=Path)
    parser.add_argument("--port", type=int, default=0, help="0 selects an available port")
    parser.add_argument("--log-dir", type=Path, required=True)
    parser.add_argument("--config", type=Path, default=HERE / "ecu_config.json")
    parser.add_argument("--drop-every", type=int, default=0, metavar="N")
    parser.add_argument("--answer-delay", type=float, default=0, metavar="SECONDS")
    args, flags = parser.parse_known_args()
    stop = threading.Event()
    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, lambda *_: stop.set())
    with Bridge(args.checkout, args.log_dir, port=args.port, config=args.config,
                drop_every=args.drop_every, answer_delay=args.answer_delay, flags=flags) as bridge:
        print(f"127.0.0.1:{bridge.port}", flush=True)
        while not stop.wait(0.25):
            if bridge.child.poll() is not None:
                raise RuntimeError("simulator exited")


if __name__ == "__main__":
    main()
