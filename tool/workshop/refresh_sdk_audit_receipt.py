#!/usr/bin/env python3
"""Recompute the source-digest manifest in docs/privacy/sdk-audit-receipt.json.

The receipt lists a SHA-256 for every file under its audited roots (lib/,
pubspec.yaml, pubspec.lock, android/app/build.gradle.kts). Any change to one
of those files makes tool/workshop/validate_privacy_contract.py report
`audit.source_drift` until the manifest is recomputed.

This script recomputes exactly what the validator compares:

  * `audited_sources`        path -> SHA-256 of the bytes on disk
  * `audited_sources_count`  number of entries
  * the count quoted in `scope_and_limitations`
  * `target_lock_sha256`     SHA-256 of pubspec.lock
  * `target_source_lock_sha256` in docs/privacy/data-flow-inventory.json
  * the `pubspec.yaml` source binding of the same audit flow in that file

It refuses to write when a prohibited SDK pattern from the receipt matches any
audited file, or when a file is not UTF-8: those are findings, not drift, and
the receipt must not be made to agree with them. It changes no other field
and does not touch the source bindings the data-flow inventory keeps for
individually reviewed files under lib/ and tool/: a mismatch there means a
reviewed file changed, and that needs a person to look at the flow it backs.

Usage:
    python3 tool/workshop/refresh_sdk_audit_receipt.py          # rewrite
    python3 tool/workshop/refresh_sdk_audit_receipt.py --check  # exit 1 on drift
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RECEIPT = ROOT / "docs/privacy/sdk-audit-receipt.json"
INVENTORY = ROOT / "docs/privacy/data-flow-inventory.json"
LOCK = ROOT / "pubspec.lock"
COUNT_IN_SCOPE_RE = re.compile(r"bounded to \d+ source file digests")
LOCK_FIELD_RE = re.compile(r'("target_source_lock_sha256":\s*")[0-9a-f]{64}(")')
PUBSPEC_BINDING_RE = re.compile(
    r'("path":\s*"pubspec\.yaml",\s*"symbol":\s*"[^"]*",\s*"sha256":\s*")'
    r'[0-9a-f]{64}(")'
)


def scan(roots: list[str], patterns: list[str]) -> tuple[dict[str, str], list[str]]:
    compiled = [
        re.compile(rf"(?:\b|_){re.escape(p)}(?:\b|_)", re.IGNORECASE)
        for p in patterns
        if isinstance(p, str) and p.strip()
    ]
    sources: dict[str, str] = {}
    problems: list[str] = []

    def take(path: Path) -> None:
        rel = path.relative_to(ROOT).as_posix()
        data = path.read_bytes()
        sources[rel] = hashlib.sha256(data).hexdigest()
        try:
            text = data.decode("utf-8")
        except UnicodeDecodeError:
            problems.append(f"{rel}: not UTF-8 (audit.source_encoding_error)")
            return
        for pattern in compiled:
            if pattern.search(text):
                problems.append(
                    f"{rel}: matches prohibited SDK pattern {pattern.pattern!r}"
                )

    for root in sorted(roots):
        path = ROOT / root
        if path.is_file():
            take(path)
        elif path.is_dir():
            for directory, dirs, files in os.walk(path):
                dirs.sort()
                for name in sorted(files):
                    take(Path(directory) / name)
        else:
            problems.append(f"{root}: audited root is missing")
    return sources, problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--check",
        action="store_true",
        help="report drift and exit 1 instead of rewriting",
    )
    args = parser.parse_args()

    receipt_text = RECEIPT.read_text(encoding="utf-8")
    receipt = json.loads(receipt_text)
    sources, problems = scan(
        receipt["audited_roots"], receipt["prohibited_sdk_patterns"]
    )
    if problems:
        for problem in problems:
            print(f"REFUSED: {problem}", file=sys.stderr)
        return 2

    lock_sha = hashlib.sha256(LOCK.read_bytes()).hexdigest()
    inventory_text = INVENTORY.read_text(encoding="utf-8")
    inventory_locks = LOCK_FIELD_RE.findall(inventory_text)
    if len(inventory_locks) != 1:
        print(
            "REFUSED: expected exactly one target_source_lock_sha256 in "
            f"{INVENTORY.relative_to(ROOT)}, found {len(inventory_locks)}",
            file=sys.stderr,
        )
        return 2
    if not COUNT_IN_SCOPE_RE.search(receipt.get("scope_and_limitations", "")):
        print(
            "REFUSED: scope_and_limitations no longer quotes the digest count",
            file=sys.stderr,
        )
        return 2

    old_sources = receipt["audited_sources"]
    added = sorted(set(sources) - set(old_sources))
    removed = sorted(set(old_sources) - set(sources))
    changed = sorted(
        path
        for path in set(sources) & set(old_sources)
        if sources[path] != old_sources[path]
    )
    lock_changed = receipt["target_lock_sha256"] != lock_sha
    if len(PUBSPEC_BINDING_RE.findall(inventory_text)) != 1:
        print(
            "REFUSED: expected exactly one pubspec.yaml source binding in "
            f"{INVENTORY.relative_to(ROOT)}",
            file=sys.stderr,
        )
        return 2
    new_inventory_text = LOCK_FIELD_RE.sub(
        lambda match: f"{match.group(1)}{lock_sha}{match.group(2)}", inventory_text
    )
    new_inventory_text = PUBSPEC_BINDING_RE.sub(
        lambda match: f"{match.group(1)}{sources['pubspec.yaml']}{match.group(2)}",
        new_inventory_text,
    )
    drift = bool(
        added or removed or changed or lock_changed
        or new_inventory_text != inventory_text
    )

    print(
        f"audited files: {len(sources)} "
        f"(+{len(added)} added, -{len(removed)} removed, ~{len(changed)} changed); "
        f"pubspec.lock {'changed' if lock_changed else 'unchanged'}"
    )
    if args.check:
        for label, paths in (("added", added), ("removed", removed), ("changed", changed)):
            for path in paths:
                print(f"  {label}: {path}")
        return 1 if drift else 0
    if not drift:
        return 0

    receipt["audited_sources"] = dict(sorted(sources.items()))
    receipt["audited_sources_count"] = len(sources)
    receipt["target_lock_sha256"] = lock_sha
    receipt["scope_and_limitations"] = COUNT_IN_SCOPE_RE.sub(
        f"bounded to {len(sources)} source file digests",
        receipt["scope_and_limitations"],
    )
    trailing_newline = "\n" if receipt_text.endswith("\n") else ""
    RECEIPT.write_text(
        json.dumps(receipt, indent=2, ensure_ascii=False) + trailing_newline,
        encoding="utf-8",
    )
    INVENTORY.write_text(new_inventory_text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
