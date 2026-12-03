"""Exercise the guard runner without a Flutter SDK, Gradle, hardware, or network."""

import contextlib
import importlib.util
import io
import json
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from unittest import mock


TOOL = (Path(__file__).resolve().parents[2] / "tool/ecu_studio/guard_mutations"
        / "run_guard_mutations.py")
spec = importlib.util.spec_from_file_location("ecu_guard_runner", TOOL)
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)

FAKE = r"""
import json
import os
from pathlib import Path
import signal
import sys
import time

mode = sys.argv[1]
changed = b"broken" in Path("source").read_bytes()
with Path("calls").open("a") as calls:
    print("mutated" if changed else "clean", file=calls)
def emit(kind, **data):
    print(json.dumps(dict(type=kind, **data)))
if mode == "bad-control":
    sys.exit(3)
if mode == "bad-restored" and len(Path("calls").read_text().splitlines()) >= 3:
    sys.exit(4)
if changed:
    if mode == "crash":
        os.kill(os.getppid(), signal.SIGKILL)
        until = time.monotonic() + 4
        while not Path("release").exists() and time.monotonic() < until:
            time.sleep(0.01)
        sys.exit(1)
    if mode == "sleep":
        time.sleep(20)
    if mode.startswith("compile-"):
        print("lib/sim.dart:4:9: Error: Not a type" if mode == "compile-dart"
              else "> Task :app:compileFieldDebugKotlin FAILED")
        sys.exit(1)
emit("testStart", test={"id": 1, "name": "fixture preserves the guard"})
if changed and mode not in ("pass", "sleep"):
    is_assertion = mode != "runtime"
    emit("error", testID=1, isFailure=is_assertion,
         error="Expected: safe\n  Actual: unsafe" if is_assertion else "StateError: dependency failed")
    emit("testDone", testID=1, result="failure" if is_assertion else "error",
         hidden=False, skipped=False)
    emit("done", success=False)
    sys.exit(1)
emit("testDone", testID=1, result="success", hidden=False, skipped=False)
emit("done", success=True)
"""


class GuardMutationsTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        base = Path(self.temp.name)
        self.root = base / "clone"
        self.root.mkdir()
        self.target = self.root / "source"
        self.original = b"prefix\r\nguarded\r\nsuffix\r\n"
        self.target.write_bytes(self.original)
        self.target.chmod(0o740)
        self.fake = self.root / "fake.py"
        self.fake.write_text(FAKE)
        self.catalog = base / "catalog.json"
        self.out = base / "evidence"

    def configure(self, mode="assert", entries=None):
        entries = entries if entries is not None else [("M1", "guarded")]
        command = [sys.executable, str(self.fake), mode]
        mutants = [dict(id=mid, guard="Keep the guard.", why="Fixture violation.",
                        file="source", old=old, new="broken", test="target")
                   for mid, old in entries]
        self.catalog.write_text(json.dumps(dict(mutants=mutants, commands={"target": command})))

    def execute(self, **options):
        with contextlib.redirect_stdout(io.StringIO()) as console:
            rc = runner.run(self.root, self.out, catalog_path=self.catalog, **options)
        [manifest_path] = self.out.glob("*/manifest.json")
        manifest = json.loads(manifest_path.read_text())
        self.assertEqual(console.getvalue().splitlines()[-1], manifest["summary"])
        return rc, manifest

    def test_exact_once_including_overlapping_occurrences(self):
        self.target.write_bytes(b"aaaa\n")
        self.configure(entries=[("missing", "unknown"), ("twice", "aa"), ("overlap", "aaa")])
        rc, manifest = self.execute()
        self.assertNotEqual(rc, 0)
        self.assertEqual(manifest["counts"], {"INVALID": 3})
        self.assertEqual(self.target.read_bytes(), b"aaaa\n")
        self.assertEqual((self.root / "calls").read_text().splitlines(), ["clean", "clean"])

    def test_assertion_evidence_and_byte_exact_restore(self):
        self.configure(entries=[("M1", "guarded"), ("M2", "suffix")])
        rc, manifest = self.execute()
        self.assertEqual(rc, 0)
        self.assertTrue(manifest["verified"])
        self.assertEqual(manifest["counts"], {"KILLED": 2})
        sha = runner.digest(self.original)
        for mutant in manifest["mutations"]:
            self.assertEqual((mutant["before"], mutant["after"]), (sha, sha))
            self.assertEqual(mutant["changed"], runner.digest(
                self.original.replace(mutant["old"].encode(), mutant["new"].encode())))
            self.assertEqual(mutant["observation"]["assertions"][0]["test"], "fixture preserves the guard")
        self.assertEqual(self.target.read_bytes(), self.original)
        self.assertEqual(self.target.stat().st_mode & 0o777, 0o740)
        self.assertEqual((self.root / "calls").read_text().splitlines(),
                         ["clean", "mutated", "mutated", "clean"])

    def test_clean_failure_blocks_all_mutants_on_the_same_command(self):
        self.configure("bad-control", [("M1", "guarded"), ("M2", "suffix")])
        rc, manifest = self.execute()
        self.assertNotEqual(rc, 0)
        self.assertEqual(manifest["counts"], {"INFRA_ERROR": 2})
        self.assertEqual((self.root / "calls").read_text().splitlines(), ["clean", "clean"])
        self.assertEqual(self.target.read_bytes(), self.original)

    def test_restored_control_disqualifies_a_provisional_kill(self):
        self.configure("bad-restored")
        rc, manifest = self.execute()
        self.assertNotEqual(rc, 0)
        self.assertEqual(manifest["counts"], {"INFRA_ERROR": 1})
        self.assertEqual(manifest["mutations"][0]["observation"]["status"], "ASSERTION")

    def test_compile_errors_runtime_errors_and_survivors(self):
        base = self.out
        for mode, outcome in [("compile-dart", "INVALID"), ("compile-kotlin", "INVALID"),
                              ("runtime", "INFRA_ERROR"), ("pass", "SURVIVED")]:
            with self.subTest(mode=mode):
                self.configure(mode)
                self.out = base / mode
                rc, manifest = self.execute()
                self.assertNotEqual(rc, 0)
                self.assertEqual(manifest["counts"], {outcome: 1})
                self.assertEqual(self.target.read_bytes(), self.original)

    def test_timeout_restores_before_post_control(self):
        self.configure("sleep")
        rc, manifest = self.execute(timeout=1)
        self.assertNotEqual(rc, 0)
        self.assertEqual(manifest["counts"], {"TIMEOUT": 1})
        self.assertEqual(manifest["restored_controls"]["command-01"]["status"], "PASS")
        self.assertEqual(self.target.read_bytes(), self.original)

    def test_dry_run_does_not_install_a_mutant_or_invoke_tests(self):
        self.configure()
        rc, manifest = self.execute(dry=True)
        self.assertEqual(rc, 0)
        self.assertEqual(manifest["counts"], {"DRY_RUN": 1})
        self.assertFalse(manifest["verified"])
        self.assertFalse((self.root / "calls").exists())
        self.assertEqual(self.target.read_bytes(), self.original)

    def test_shared_trees_and_symlinks_are_refused_before_any_write(self):
        for shared in runner.SHARED:
            with self.subTest(shared=shared), self.assertRaisesRegex(ValueError, "shared tree"):
                runner.run(shared, self.out)
        alias = self.root / "alias"
        alias.symlink_to(runner.SHARED[0])
        with self.assertRaisesRegex(ValueError, "shared tree"):
            runner.run(alias, self.out)
        with self.assertRaisesRegex(ValueError, "escapes"):
            runner.inside(self.root, "../outside")
        self.assertFalse(self.out.exists())

    def test_sigkill_restores_even_if_different_selection_or_evidence_path(self):
        self.configure("crash")
        child = (
            "import sys; from pathlib import Path; "
            "sys.path.insert(0, sys.argv[1]); import run_guard_mutations as r; "
            "r.run(Path(sys.argv[2]), Path(sys.argv[3]), catalog_path=Path(sys.argv[4]))"
        )
        result = subprocess.run([sys.executable, "-B", "-c", child, str(TOOL.parent),
                                 str(self.root), str(self.out), str(self.catalog)],
                                capture_output=True, timeout=8)
        self.assertEqual(result.returncode, -signal.SIGKILL)
        self.assertIn(b"broken", self.target.read_bytes())
        marker = self.root / runner.RECOVERY / "M1.json"
        self.assertTrue(marker.exists())
        # The test subprocess still holds the clone lock after its runner dies.
        with self.assertRaisesRegex(RuntimeError, "another runner"):
            with runner.exclusive(self.root):
                self.fail("recovery started before the test process exited")
        (self.root / "release").touch()
        deadline = time.monotonic() + 5
        while True:
            try:
                with runner.exclusive(self.root):
                    break
            except RuntimeError:
                if time.monotonic() >= deadline:
                    self.fail("the fake command did not release its clone lock")
                time.sleep(0.01)
        self.configure(entries=[("M2", "suffix")])
        self.out = self.out.parent / "after-crash"
        rc, manifest = self.execute(only=["M2"])
        self.assertEqual(rc, 0)
        self.assertEqual(manifest["recovered"][0]["id"], "M1")
        self.assertFalse(marker.exists())
        self.assertEqual(self.target.read_bytes(), self.original)

    def test_restore_verifies_the_actual_written_bytes_and_keeps_recovery_evidence(self):
        state = self.root / runner.RECOVERY
        state.mkdir()
        changed = b"broken"
        marker = runner.prepare(state, {"file": "source", "id": "M1"},
                                self.original, changed, 0o740)
        self.target.write_bytes(changed)
        with mock.patch.object(runner, "atomic_write", return_value=None):
            with self.assertRaisesRegex(RuntimeError, "restore SHA-256 mismatch"):
                runner.restore(self.root, marker)
        self.assertTrue(marker.exists())
        self.assertEqual(marker.with_suffix(".bak").read_bytes(), self.original)
        marker.with_suffix(".bak").write_bytes(b"damaged backup")
        with self.assertRaisesRegex(RuntimeError, "backup SHA-256 mismatch"):
            runner.restore(self.root, marker)
        self.assertEqual(self.target.read_bytes(), changed)

    def test_stale_gradle_xml_cannot_kill_a_mutation(self):
        results = self.root / "build/app/test-results/testFieldDebugUnitTest"
        results.mkdir(parents=True)
        stale = results / "TEST-com.cbstudio.telltale.usb.Fake.xml"
        stale.write_text('<testsuite><testcase name="old"><failure type="java.lang.AssertionError"/>'
                         '</testcase></testsuite>')
        gradle = self.root / "gradlew"
        gradle.write_text("#!/bin/sh\nexit 1\n")
        gradle.chmod(0o700)
        result = runner.run_test(self.root, ["./gradlew"], self.root / "failed", 5)
        self.assertEqual(result["status"], "INFRA_ERROR")
        self.assertEqual(result["assertions"], [])
        self.assertFalse(stale.exists())

    def test_widget_exception_wrapper_alone_is_not_assertion_evidence(self):
        start = {"type": "testStart", "test": {"id": 1, "name": "locked route"}}
        error = {"type": "error", "testID": 1, "isFailure": True,
                 "error": "Test failed. See exception logs above."}
        finish = {"type": "testDone", "testID": 1, "result": "failure"}
        done = {"type": "done", "success": False}
        for detail, expected in [("The following StateError was thrown", 0),
                                 ("The following TestFailure was thrown", 1)]:
            with self.subTest(detail=detail):
                diagnostic = {"type": "print", "testID": 1, "message": detail}
                log = "\n".join(map(json.dumps, [start, diagnostic, error, finish, done]))
                count, failures, success = runner.flutter_tests(log)
                self.assertEqual(count, 1)
                self.assertEqual(len(failures), expected)
                self.assertIs(success, False)


if __name__ == "__main__":
    unittest.main()
