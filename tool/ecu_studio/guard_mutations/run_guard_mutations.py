#!/usr/bin/env python3
"""Run ECU Studio's targeted guard mutations serially in a disposable copy."""

import argparse
from collections import Counter
from contextlib import contextmanager
import fcntl
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET


CATALOG = Path(__file__).with_name("mutants.json")
# Working checkouts are never mutated: the one this runner lives in, and any
# listed in GUARD_MUTATIONS_PROTECTED (separated by os.pathsep). Run the
# runner from your checkout against a disposable copy.
SHARED = (Path(__file__).resolve().parents[3],
          *(Path(p) for p in
            os.environ.get("GUARD_MUTATIONS_PROTECTED", "").split(os.pathsep)
            if p))
RECOVERY = ".guard-mutation-recovery"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def outside_shared(path):
    resolved = path.expanduser().resolve()
    for shared in SHARED:
        protected = shared.resolve()
        if resolved == protected or protected in resolved.parents:
            raise ValueError(f"refusing shared tree: {resolved}")
        # samefile also recognises differently cased names on APFS.
        if protected.exists() and any(p.exists() and p.samefile(protected)
                                      for p in (resolved, *resolved.parents)):
            raise ValueError(f"refusing shared tree: {resolved}")
    return resolved


def inside(root, relative):
    root = root.resolve()
    path = (root / relative).resolve()
    if Path(relative).is_absolute() or root not in path.parents:
        raise ValueError(f"path escapes the isolated copy: {relative}")
    return outside_shared(path)


@contextmanager
def exclusive(root):
    fd = os.open(root, os.O_RDONLY)
    try:
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise RuntimeError(f"another runner owns {root}") from error
        try:
            yield fd
        finally:
            fcntl.flock(fd, fcntl.LOCK_UN)
    finally:
        os.close(fd)


def sync_directory(directory):
    fd = os.open(directory, os.O_RDONLY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def atomic_write(path, data, mode=0o600):
    fd, tmp = tempfile.mkstemp(prefix=".guard-", dir=path.parent)
    try:
        with os.fdopen(fd, "wb") as stream:
            os.fchmod(stream.fileno(), mode)
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(tmp, path)
        sync_directory(path.parent)
    finally:
        Path(tmp).unlink(missing_ok=True)


def write_json(path, value):
    atomic_write(path, (json.dumps(value, indent=2, ensure_ascii=False) + "\n").encode())


def prepare(state, mutant, original, changed, mode):
    mid = mutant["id"]
    atomic_write(state / (mid + ".bak"), original)
    marker = state / (mid + ".json")
    write_json(marker, dict(file=mutant["file"], original=digest(original),
                            changed=digest(changed), mode=mode))
    return marker


def restore(root, marker):
    info = json.loads(marker.read_text())
    path = inside(root, info["file"])
    backup = marker.with_suffix(".bak")
    original = backup.read_bytes()
    if digest(original) != info["original"]:
        raise RuntimeError(f"backup SHA-256 mismatch for {marker.stem}; marker retained")
    current = digest(path.read_bytes())
    if current not in (info["changed"], info["original"]):
        raise RuntimeError(f"unexpected contents in {path}; backup and marker retained")
    if current != info["original"]:
        atomic_write(path, original, info["mode"])
    restored = digest(path.read_bytes())
    if restored != info["original"]:
        raise RuntimeError(f"restore SHA-256 mismatch for {path}; marker retained")
    marker.unlink()
    sync_directory(marker.parent)
    backup.unlink()
    return dict(id=marker.stem, file=info["file"], before=info["original"],
                changed=info["changed"], after=restored)


def recover(root, state):
    records = [restore(root, marker) for marker in sorted(state.glob("*.json"))]
    # A crash before publishing the marker or after verified restoration can
    # leave a backup. Neither window permits a source mutation without a marker.
    for backup in state.glob("*.bak"):
        backup.unlink()
    return records


def flutter_tests(log):
    names, errors, printed_assertions, finished = {}, {}, set(), {}
    suites, test_suites = {}, {}
    done = None
    for line in log.splitlines():
        if not line.startswith("{"):
            continue
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if not isinstance(event, dict):
            continue
        kind = event.get("type")
        tid = event.get("testID")
        if kind == "suite":
            suite = event["suite"]
            suites[suite["id"]] = suite.get("path")
        elif kind == "testStart":
            test = event["test"]
            names[test["id"]] = test["name"]
            test_suites[test["id"]] = test.get("suiteID")
        elif kind == "print":
            if re.search(r"The following (?:TestFailure|assertion) was thrown", event["message"]):
                printed_assertions.add(tid)
        elif kind == "error":
            message = event["error"]
            # testWidgets wraps uncaught exceptions in a generic TestFailure.
            # For that wrapper, require the framework's original assertion.
            wrapper = "Test failed. See exception logs above" in message
            if ((event.get("isFailure") is True and not wrapper) or tid in printed_assertions or
                    re.search(r"\b(?:AssertionError|Failed assertion):", message)):
                errors[tid] = message[:700]
        elif kind == "testDone" and not event.get("hidden") and not event.get("skipped"):
            finished[tid] = event["result"]
        elif kind == "done":
            done = event.get("success")
    assertions = [dict(test=names[tid], suite=suites.get(test_suites[tid]), message=errors[tid])
                  for tid in errors
                  if tid in names and finished.get(tid) in ("failure", "error")
                  and not names[tid].startswith("loading ")]
    return len(finished), assertions, done


def gradle_reports(root):
    task = "test-results/testFieldDebugUnitTest"
    for folder in ("build/app", "android/app/build"):
        directory = inside(root, f"{folder}/{task}")
        yield from directory.glob("TEST-com.cbstudio.telltale.usb.*.xml")


def junit_tests(root, evidence):
    count, assertions, failures = 0, [], 0
    for path in sorted(gradle_reports(root)):
        shutil.copyfile(path, evidence / path.name)
        tree = ET.parse(path)
        for case in tree.iter("testcase"):
            if case.find("skipped") is not None:
                continue
            count += 1
            for failure in list(case.findall("failure")) + list(case.findall("error")):
                failures += 1
                if re.search(r"Assertion(?:FailedError|Error)|ComparisonFailure",
                             failure.get("type", "")):
                    assertions.append(dict(test=case.get("classname", "") + "#" + case.get("name", ""),
                                           message=failure.get("message", "")[:700]))
    return count, assertions, failures == 0


COMPILE = re.compile(
    r"\.dart:\d+:\d+: Error:|Compilation failed for testPath=|"
    r"^e: (?:file:|.*\.kt:)|:compile[\w]*Kotlin FAILED|Kotlin compilation failed|"
    r"Compilation error\. See log for more details", re.M)
INFRA = re.compile(r"OutOfMemoryError|Gradle build daemon disappeared|No space left on device|"
                   r"Could not resolve all (?:files|artifacts)|Failed to download", re.I)


def run_test(root, command, evidence, timeout, lock_fd=None):
    evidence.mkdir()
    write_json(evidence / "command.json", command)
    log_path = evidence / "output.log"
    gradle = Path(command[0]).name == "gradlew"
    env = os.environ.copy()
    if gradle:
        # Missing XML forces this task to execute; old failures cannot be credited.
        for path in gradle_reports(root):
            path.unlink()
        env["GRADLE_OPTS"] = env.get("GRADLE_OPTS", "") + " -Dorg.gradle.caching=false"
    start = time.monotonic()
    result = dict(command=command, evidence=str(evidence), exit=None, assertions=[], tests=0)
    with log_path.open("wb") as out:
        try:
            proc = subprocess.Popen(command, cwd=root, env=env, stdout=out,
                                    stderr=subprocess.STDOUT, start_new_session=True,
                                    pass_fds=() if lock_fd is None else (lock_fd,))
        except OSError as error:
            out.write(str(error).encode())
            result.update(status="INFRA_ERROR", reason=str(error))
        else:
            try:
                result["exit"] = proc.wait(timeout=timeout)
            except BaseException as error:
                # Stop children before returning the source file to the clean state.
                try:
                    os.killpg(proc.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
                proc.wait()
                if not isinstance(error, subprocess.TimeoutExpired):
                    raise
                result.update(status="TIMEOUT", reason=f"exceeded {timeout:g}s")
    result["seconds"] = round(time.monotonic() - start, 3)
    if "status" not in result:
        log = log_path.read_text(encoding="utf-8", errors="replace")
        try:
            count, assertions, success = (junit_tests(root, evidence) if gradle else flutter_tests(log))
            result.update(tests=count, assertions=assertions)
            if result["exit"] != 0 and INFRA.search(log):
                result.update(status="INFRA_ERROR", reason="build infrastructure failed")
            elif result["exit"] != 0 and COMPILE.search(log):
                result.update(status="COMPILE", reason="compiler rejected the sources")
            elif result["exit"] == 0 and count and success is True and not assertions:
                result.update(status="PASS", reason=f"{count} tests passed")
            elif result["exit"] != 0 and success is False and assertions:
                result.update(status="ASSERTION", reason=assertions[0]["test"])
            else:
                result.update(status="INFRA_ERROR", reason="no completed pass or verified assertion failure")
        except (ET.ParseError, ValueError, KeyError, OSError) as error:
            result.update(status="INFRA_ERROR", reason=f"invalid test evidence: {error}")
    write_json(evidence / "result.json", result)
    return result


def measure(root, state, mutant, command, evidence, control, dry, timeout, lock_fd):
    result = {key: mutant[key] for key in ("id", "guard", "file", "old", "new", "why", "test")}
    result.update(command=command, before=None, after=None, line=None)
    evidence.mkdir()
    write_json(evidence / "command.json", command)
    if not dry and control["status"] != "PASS":
        return dict(result, outcome="INFRA_ERROR", reason="clean control: " + control["reason"])
    path = inside(root, mutant["file"])
    if not path.is_file():
        return dict(result, outcome="INVALID", reason="target file is missing")
    original = path.read_bytes()
    old, new = mutant["old"].encode(), mutant["new"].encode()
    result["before"] = digest(original)
    pos = original.find(old)
    if not old or old == new or pos == -1 or original.find(old, pos + 1) != -1:
        return dict(result, outcome="INVALID", reason="replacement needs exactly one nonempty, changing match")
    result["line"] = original.count(b"\n", 0, pos) + 1
    if dry:
        return dict(result, outcome="DRY_RUN", reason="exact match; no tests executed")
    changed = original[:pos] + new + original[pos + len(old):]
    result["changed"] = digest(changed)
    mode = stat.S_IMODE(path.stat().st_mode)
    marker = prepare(state, mutant, original, changed, mode)
    try:
        atomic_write(path, changed, mode)
        if digest(path.read_bytes()) != result["changed"]:
            raise RuntimeError(f"mutation write did not verify for {path}")
        observation = run_test(root, command, evidence / "test", timeout, lock_fd)
        result.update(observation=observation, reason=observation["reason"])
        result["outcome"] = {"PASS": "SURVIVED", "ASSERTION": "KILLED", "COMPILE": "INVALID",
                             "TIMEOUT": "TIMEOUT", "INFRA_ERROR": "INFRA_ERROR"}[observation["status"]]
    finally:
        try:
            record = restore(root, marker)
        except (OSError, RuntimeError, ValueError) as error:
            result.update(outcome="INFRA_ERROR", reason=str(error))
            write_json(evidence / "result.json", result)
            raise
        result["after"] = record["after"]
        write_json(evidence / "restore.json", record)
    return result


def run(root, out, only=None, dry=False, timeout=600, catalog_path=CATALOG):
    root = outside_shared(root)
    # The command inherits the lock so a SIGKILL of the runner cannot allow a
    # new run to restore sources while the previous test is still using them.
    with exclusive(root) as lock_fd:
        state = inside(root, RECOVERY)
        state.mkdir(exist_ok=True)
        recovered = recover(root, state)
        catalog_bytes = catalog_path.read_bytes()
        catalog = json.loads(catalog_bytes)
        mutants = catalog["mutants"]
        ids = [m["id"] for m in mutants]
        if len(ids) != len(set(ids)) or any(not re.fullmatch(r"[\w-]+", mid) for mid in ids):
            raise ValueError("invalid or duplicate mutant ID in catalog")
        if only:
            unknown = set(only) - set(ids)
            if unknown:
                raise ValueError("unknown mutant IDs: " + ", ".join(sorted(unknown)))
            mutants = [m for m in mutants if m["id"] in only]
        if not math.isfinite(timeout) or timeout <= 0:
            raise ValueError("timeout must be positive and finite")
        out = outside_shared(out)
        out.mkdir(parents=True, exist_ok=True)
        evidence = Path(tempfile.mkdtemp(prefix="run-", dir=out))
        manifest = dict(repo_root=str(root), catalog_sha256=digest(catalog_bytes),
                        runner_sha256=digest(Path(__file__).read_bytes()),
                        dry_run=dry, recovered=recovered, controls={},
                        mutations=[], restored_controls={}, complete=False, verified=False)
        manifest_path = evidence / "manifest.json"
        write_json(manifest_path, manifest)
        print(f"evidence {evidence}", flush=True)
        commands = {m["test"]: catalog["commands"][m["test"]] for m in mutants}
        distinct = dict.fromkeys(tuple(command) for command in commands.values())
        keys = {command: f"command-{n:02d}" for n, command in enumerate(distinct, 1)}

        def controls(stage, output):
            if dry:
                return
            for command, key in keys.items():
                result = run_test(root, list(command), evidence / f"{stage}-{key}", timeout, lock_fd)
                output[key] = result
                write_json(manifest_path, manifest)
                print(f"{stage} {key} {result['status']} ({result['tests']} tests)", flush=True)

        controls("clean", manifest["controls"])
        for mutant in mutants:
            command = commands[mutant["test"]]
            key = keys[tuple(command)]
            folder = evidence / mutant["id"]
            try:
                result = measure(root, state, mutant, command, folder, manifest["controls"].get(key),
                                 dry, timeout, lock_fd)
            except (OSError, RuntimeError, ValueError) as error:
                manifest["aborted"] = dict(id=mutant["id"], reason=str(error))
                write_json(manifest_path, manifest)
                raise
            result["control"] = key
            manifest["mutations"].append(result)
            write_json(folder / "result.json", result)
            write_json(manifest_path, manifest)
        controls("restored", manifest["restored_controls"])
        for result in manifest["mutations"]:
            post = manifest["restored_controls"].get(result["control"])
            if post and post["status"] != "PASS" and result["outcome"] in ("KILLED", "SURVIVED"):
                result.update(outcome="INFRA_ERROR", reason="restored control: " + post["reason"])
                write_json(evidence / result["id"] / "result.json", result)
            print(f"{result['id']} {result['outcome']}  {result['reason']}", flush=True)
        counts = Counter(row["outcome"] for row in manifest["mutations"])
        manifest["counts"] = dict(counts)
        manifest["complete"] = True
        manifest["verified"] = not dry and bool(mutants) and counts["KILLED"] == len(mutants)
        summary = (f"guard mutations: {counts['KILLED']} killed, {counts['SURVIVED']} survived, "
                   f"{counts['INVALID']} invalid, {counts['TIMEOUT']} timeout of {len(mutants)}")
        manifest["summary"] = summary
        write_json(manifest_path, manifest)
        print(summary, flush=True)
        return 0 if manifest["verified"] or (dry and counts["DRY_RUN"] == len(mutants)) else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo-root", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--only", nargs="+", metavar="ID")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--timeout", type=float, default=600, metavar="SECONDS")
    args = parser.parse_args()
    try:
        return run(args.repo_root, args.out, args.only, args.dry_run, args.timeout)
    except (ValueError, RuntimeError, OSError) as error:
        print(f"guard mutations aborted: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
