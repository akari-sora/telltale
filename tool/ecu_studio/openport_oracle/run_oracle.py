#!/usr/bin/env python3
"""Opt-in oracle run for the OpenPort 2.0 driver.

Runs the Dart adapter (lib/ecu_studio/openport) against an INDEPENDENT
simulator of the cable: tests/sim/openport_sim.py of bisak/openport-j2534.
The simulator is not part of this repository and is never copied into it;
pass the path of an upstream checkout:

    python3 tool/ecu_studio/openport_oracle/run_oracle.py /path/to/openport-j2534

What happens, per scenario:
  1. the simulator is started as a child process (python3 -I) and prints the
     path of its pty;
  2. this script opens that pty in raw mode and bridges it to a TCP socket on
     127.0.0.1 (an ephemeral port);
  3. `flutter test test/ecu_studio/openport/support/oracle_peer.dart` is run
     with OPENPORT_ORACLE_PORT and OPENPORT_ORACLE_SCENARIO set; it drives the
     adapter through the socket.

The exit status is 0 only if every scenario passed. `flutter` must be on PATH.
POSIX only (the simulator uses a pty here).
"""
import os
import select
import socket
import subprocess
import sys
import termios
import threading
import tty

REPO_ROOT = os.path.dirname(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
)
PEER = "test/ecu_studio/openport/support/oracle_peer.dart"

# 17 synthetic VIN characters, TELLTALE0TEST0001, as hex.
SYNTHETIC_VIN_HEX = "54454c4c54414c45305445535430303031"

SCENARIOS = [
    (
        "answers",
        [
            "--tx-done",
            "--no-default-ecu",
            "--respond", "0902=490201" + SYNTHETIC_VIN_HEX,
            "--respond", "22f190=62f190+gen300",
            "--respond", "22f191=62f191+gen4092",
        ],
    ),
    ("single_frame", ["--tx-done", "--no-default-ecu", "--respond", "0100=4100be1fa813"]),
    ("no_ack", ["--tx-done", "--no-default-ecu", "--no-ack"]),
]


def bridge(pty_fd, connection, stop):
    """Copies bytes both ways until either side closes."""
    try:
        while not stop.is_set():
            readable, _, _ = select.select([pty_fd, connection], [], [], 0.05)
            if pty_fd in readable:
                data = os.read(pty_fd, 4096)
                if not data:
                    return
                connection.sendall(data)
            if connection in readable:
                data = connection.recv(4096)
                if not data:
                    return
                os.write(pty_fd, data)
    except OSError:
        return


def run_scenario(sim_script, name, sim_args, log_dir):
    log_path = os.path.join(log_dir, "openport_sim_%s.log" % name) if log_dir else None
    command = [sys.executable, "-I", sim_script] + sim_args
    if log_path:
        command += ["--log", log_path]
    sim = subprocess.Popen(command, stdout=subprocess.PIPE, text=True)
    stop = threading.Event()
    listener = None
    pty_fd = None
    try:
        pty_path = sim.stdout.readline().strip()
        if not pty_path.startswith("/dev/"):
            print("simulator did not report a pty: %r" % pty_path)
            return False
        pty_fd = os.open(pty_path, os.O_RDWR | os.O_NOCTTY)
        tty.setraw(pty_fd, termios.TCSANOW)

        listener = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        listener.bind(("127.0.0.1", 0))
        listener.listen(1)
        port = listener.getsockname()[1]

        def serve():
            listener.settimeout(120)
            try:
                connection, _ = listener.accept()
            except OSError:
                return
            with connection:
                connection.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
                bridge(pty_fd, connection, stop)

        thread = threading.Thread(target=serve, daemon=True)
        thread.start()

        env = dict(os.environ)
        env["OPENPORT_ORACLE_PORT"] = str(port)
        env["OPENPORT_ORACLE_SCENARIO"] = name
        result = subprocess.run(["flutter", "test", "--no-pub", "--reporter", "expanded", PEER], cwd=REPO_ROOT, env=env)
        print("scenario %s: %s" % (name, "PASS" if result.returncode == 0 else "FAIL"))
        return result.returncode == 0
    finally:
        stop.set()
        if listener is not None:
            listener.close()
        sim.terminate()
        try:
            sim.wait(timeout=5)
        except subprocess.TimeoutExpired:
            sim.kill()
        if pty_fd is not None:
            try:
                os.close(pty_fd)
            except OSError:
                pass


def main():
    if len(sys.argv) not in (2, 3):
        print(__doc__)
        print("usage: run_oracle.py <openport-j2534 checkout> [<dir for simulator logs>]")
        return 2
    sim_script = os.path.join(os.path.abspath(sys.argv[1]), "tests", "sim", "openport_sim.py")
    if not os.path.isfile(sim_script):
        print("not found: %s" % sim_script)
        return 2
    log_dir = os.path.abspath(sys.argv[2]) if len(sys.argv) == 3 else None
    if log_dir and not os.path.isdir(log_dir):
        print("not a directory: %s" % log_dir)
        return 2
    passed = True
    for name, sim_args in SCENARIOS:
        passed = run_scenario(sim_script, name, sim_args, log_dir) and passed
    print("oracle: %s" % ("ALL PASS" if passed else "FAILED"))
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
