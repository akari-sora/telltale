"""Keep the Markdown documentation navigable.

The first test is the gate: no tracked Markdown file may link to a path or a
heading that does not exist. The rest pin the checker itself, so that a change
which makes it blind (skipping every link, accepting every anchor) fails here
instead of passing the gate silently.
"""

import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
_SPEC = importlib.util.spec_from_file_location(
    "check_links", ROOT / "tool/docs/check_links.py"
)
check_links = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(check_links)


def _tree(files: dict) -> Path:
    root = Path(tempfile.mkdtemp(prefix="telltale-links-"))
    for name, text in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
    return root


class RepositoryLinksTest(unittest.TestCase):
    def test_no_markdown_link_in_the_repository_is_broken(self):
        broken, _external, files, links = check_links.check(ROOT)
        self.assertGreater(files, 50, "the checker stopped finding the docs")
        self.assertGreater(links, 300, "the checker stopped finding links")
        self.assertEqual([], [str(item) for item in broken])

    def test_docs_index_reaches_every_guide_it_should(self):
        index = (ROOT / "docs/README.md").read_text(encoding="utf-8")
        for path in sorted((ROOT / "docs").glob("*.md")):
            if path.name == "README.md":
                continue
            with self.subTest(doc=path.name):
                self.assertIn(
                    f"]({path.name})",
                    index,
                    f"docs/{path.name} is not linked from docs/README.md",
                )


class CheckerBehaviourTest(unittest.TestCase):
    def _broken(self, files: dict) -> list:
        root = _tree(files)
        broken, _external, _files, _links = check_links.check(root)
        return [(item.file, item.target, item.reason) for item in broken]

    def test_missing_file_is_reported_with_its_line(self):
        root = _tree({"README.md": "intro\n\nsee [guide](docs/missing.md)\n"})
        broken, _external, _files, _links = check_links.check(root)
        self.assertEqual(1, len(broken))
        self.assertEqual(("README.md", 3), (broken[0].file, broken[0].line))

    def test_relative_path_is_resolved_from_the_linking_file(self):
        files = {
            "docs/a/page.md": "[up](../../test/thing.dart) [wrong](test/thing.dart)\n",
            "test/thing.dart": "",
        }
        self.assertEqual(
            [("docs/a/page.md", "test/thing.dart", "no such tracked file")],
            self._broken(files),
        )

    def test_heading_fragments_are_checked(self):
        files = {
            "a.md": "[ok](b.md#second-part) [bad](b.md#third-part) [self](#here)\n\n# Here\n",
            "b.md": "# Title\n\n## Second part\n",
        }
        self.assertEqual([("a.md", "b.md#third-part", "no such heading")], self._broken(files))

    def test_repeated_headings_get_numbered_fragments(self):
        files = {
            "a.md": "[one](b.md#notes) [two](b.md#notes-1) [three](b.md#notes-2)\n",
            "b.md": "## Notes\n\n## Notes\n",
        }
        self.assertEqual([("a.md", "b.md#notes-2", "no such heading")], self._broken(files))

    def test_non_latin_headings_and_both_hyphen_rules_are_accepted(self):
        files = {
            "a.md": "[zh](b.md#驗證邊界) [hub](b.md#a--b) [lab](b.md#a-b)\n",
            "b.md": "## 驗證邊界\n\n## A / B\n",
        }
        self.assertEqual([], self._broken(files))

    def test_code_is_not_a_link_and_fences_hide_headings(self):
        files = {
            "a.md": "`[x](nowhere.md)`\n\n```\n[y](nowhere.md)\n# Not a heading\n```\n\n[z](#not-a-heading)\n",
        }
        self.assertEqual([("a.md", "#not-a-heading", "no such heading")], self._broken(files))

    def test_images_reference_definitions_and_directories(self):
        files = {
            "a.md": (
                "![shot](img/one.png) <img src=\"img/two.png\">\n"
                "[dir](img/) [ref]\n\n[ref]: img/three.png\n"
            ),
            "img/one.png": "",
        }
        self.assertEqual(
            [
                ("a.md", "img/two.png", "no such tracked file"),
                ("a.md", "img/three.png", "no such tracked file"),
            ],
            self._broken(files),
        )

    def test_external_links_are_collected_not_fetched(self):
        root = _tree({"a.md": "[site](https://example.invalid/x) [mail](mailto:a@example.invalid)\n"})
        broken, external, _files, _links = check_links.check(root)
        self.assertEqual([], broken)
        self.assertEqual({"https://example.invalid/x"}, external)

    def test_a_link_out_of_the_repository_is_refused(self):
        self.assertEqual(
            [("a.md", "../outside.md", "leaves the repository")],
            self._broken({"a.md": "[out](../outside.md)\n"}),
        )

    def test_a_link_to_a_file_on_the_authors_machine_is_refused(self):
        self.assertEqual(
            [("a.md", "file:///Users/someone/project/b.md", "local file link")],
            self._broken(
                {"a.md": "[b](file:///Users/someone/project/b.md)\n", "b.md": "# B\n"}
            ),
        )

    def test_command_line_exit_status_follows_the_result(self):
        script = str(ROOT / "tool/docs/check_links.py")
        clean = _tree({"a.md": "[b](b.md)\n", "b.md": "# B\n"})
        dirty = _tree({"a.md": "[b](c.md)\n"})
        ok = subprocess.run(
            ["python3", script, "--root", str(clean)], capture_output=True, text=True
        )
        bad = subprocess.run(
            ["python3", script, "--root", str(dirty)], capture_output=True, text=True
        )
        self.assertEqual(0, ok.returncode, ok.stdout + ok.stderr)
        self.assertEqual(1, bad.returncode, bad.stdout + bad.stderr)
        self.assertIn("a.md:1: c.md", bad.stdout)


if __name__ == "__main__":
    unittest.main()
