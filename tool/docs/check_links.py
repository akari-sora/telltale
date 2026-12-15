#!/usr/bin/env python3
"""Check the relative links in this repository's Markdown files.

Every tracked ``*.md`` file is read. For each inline link, image, reference
definition and ``<img src>`` it checks that

* a relative target exists as a tracked file or directory, and
* a ``#fragment`` pointing into a Markdown file matches one of its headings.

External links (``https://…``, ``mailto:…``) are not fetched: this check is
offline and deterministic so that it can run in the merge gate. Code spans and
fenced code blocks are skipped, because a path written as code is not a link.

Usage::

    python3 tool/docs/check_links.py            # check the repository
    python3 tool/docs/check_links.py --list-external   # print external URLs

Exit status is 0 when nothing is broken and 1 otherwise. Standard library
only.
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import unicodedata
import urllib.parse
from pathlib import Path
from typing import Iterable, NamedTuple

ROOT = Path(__file__).resolve().parents[2]

# Directories that never hold project documentation. Only used when the tree
# is not a git checkout; inside one, `git ls-files` decides.
_SKIP_DIRS = {".git", ".dart_tool", ".pub-cache", "build", "Pods", "node_modules"}

_FENCE = re.compile(r"^\s*(```|~~~)")
_CODE_SPAN = re.compile(r"`[^`]*`")
_INLINE = re.compile(r"\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)")
_REFERENCE = re.compile(r"^\s{0,3}\[[^\]]+\]:\s*<?(\S+?)>?(?:\s+\"[^\"]*\")?\s*$")
_IMG_TAG = re.compile(r"<img[^>]+src=\"([^\"]+)\"")
_HEADING = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
_HTML_ANCHOR = re.compile(r"<[^>]+\s(?:name|id)=\"([^\"]+)\"")
_SCHEME = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:")
_LINE_FRAGMENT = re.compile(r"^l\d+(-l?\d+)?$")


class Broken(NamedTuple):
    file: str
    line: int
    target: str
    reason: str

    def __str__(self) -> str:
        return f"{self.file}:{self.line}: {self.target}  [{self.reason}]"


def tracked_files(root: Path) -> list[str]:
    """Paths relative to ``root``, with forward slashes."""
    try:
        out = subprocess.run(
            ["git", "-C", str(root), "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
            check=True,
            capture_output=True,
        ).stdout.decode("utf-8")
        files = [name for name in out.split("\0") if name]
        if files:
            return files
    except (OSError, subprocess.CalledProcessError):
        pass
    files = []
    for folder, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d not in _SKIP_DIRS]
        for name in names:
            files.append(Path(folder, name).relative_to(root).as_posix())
    return files


def _plain_heading(text: str) -> str:
    text = re.sub(r"<[^>]+>", "", text)
    text = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", text)
    return text.replace("`", "").replace("*", "").strip().lower()


def heading_slugs(text: str) -> set[str]:
    """The fragment a heading gets on GitHub/Codeberg and on GitLab.

    The two differ only in how runs of hyphens are treated (GitLab collapses
    them). The repository is read on both, so either spelling is accepted.
    """
    kept = []
    for ch in _plain_heading(text):
        category = unicodedata.category(ch)
        if ch in " -":
            kept.append("-")
        elif ch == "_" or category[0] in "LN" or category in ("Mn", "Mc"):
            kept.append(ch)
    github = "".join(kept)
    gitlab = re.sub(r"-{2,}", "-", github).strip("-")
    return {github, gitlab}


def anchors_of(markdown: str) -> set[str]:
    found: set[str] = set()
    seen: dict[str, int] = {}
    in_fence = False
    for line in markdown.split("\n"):
        if _FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        heading = _HEADING.match(line)
        if heading:
            for slug in heading_slugs(heading.group(2)):
                count = seen.get(slug, 0)
                seen[slug] = count + 1
                found.add(slug if count == 0 else f"{slug}-{count}")
        found.update(_HTML_ANCHOR.findall(line))
    return found


def _targets(markdown: str) -> Iterable[tuple[int, str]]:
    in_fence = False
    for number, line in enumerate(markdown.split("\n"), 1):
        if _FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        visible = _CODE_SPAN.sub("", line)
        for match in _INLINE.finditer(visible):
            yield number, match.group(1)
        reference = _REFERENCE.match(visible)
        if reference:
            yield number, reference.group(1)
        for match in _IMG_TAG.finditer(line):
            yield number, match.group(1)


def check(root: Path = ROOT) -> tuple[list[Broken], set[str], int, int]:
    """Returns (broken links, external URLs, Markdown files read, links seen)."""
    files = tracked_files(root)
    tracked = set(files)
    directories = {""}
    for name in files:
        parent = os.path.dirname(name)
        while parent:
            directories.add(parent)
            parent = os.path.dirname(parent)

    cache: dict[str, set[str]] = {}

    def anchors(name: str) -> set[str]:
        if name not in cache:
            cache[name] = anchors_of((root / name).read_text(encoding="utf-8"))
        return cache[name]

    broken: list[Broken] = []
    external: set[str] = set()
    links = 0
    markdown_files = sorted(name for name in files if name.lower().endswith(".md"))
    for name in markdown_files:
        text = (root / name).read_text(encoding="utf-8")
        for number, target in _targets(text):
            links += 1
            if _SCHEME.match(target):
                if target.startswith(("http://", "https://")):
                    external.add(target)
                elif target.lower().startswith("file:"):
                    # A path on the author's machine: dead for every reader,
                    # and it publishes a local directory layout.
                    broken.append(Broken(name, number, target, "local file link"))
                continue
            path, _, fragment = target.partition("#")
            path = urllib.parse.unquote(path)
            if path == "":
                destination = name
            elif path.startswith("/"):
                destination = os.path.normpath(path.lstrip("/"))
            else:
                destination = os.path.normpath(
                    os.path.join(os.path.dirname(name), path)
                )
            destination = destination.replace(os.sep, "/")
            if destination == ".":
                destination = ""
            if destination.startswith(".."):
                broken.append(Broken(name, number, target, "leaves the repository"))
                continue
            if destination not in tracked and destination.rstrip("/") not in directories:
                broken.append(Broken(name, number, target, "no such tracked file"))
                continue
            if fragment and destination.lower().endswith(".md"):
                wanted = urllib.parse.unquote(fragment).lower()
                if wanted not in anchors(destination) and not _LINE_FRAGMENT.match(wanted):
                    broken.append(Broken(name, number, target, "no such heading"))
    return broken, external, len(markdown_files), links


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument(
        "--root", type=Path, default=ROOT, help="repository root (default: this checkout)"
    )
    parser.add_argument(
        "--list-external",
        action="store_true",
        help="print the external URLs found, one per line, and exit",
    )
    args = parser.parse_args(argv)
    broken, external, files, links = check(args.root)
    if args.list_external:
        print("\n".join(sorted(external)))
        return 0
    for item in broken:
        print(item)
    print(
        f"{files} Markdown files, {links} links, {len(broken)} broken, "
        f"{len(external)} external URLs not fetched"
    )
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
