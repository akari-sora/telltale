# Documentation link check

`check_links.py` reads every Markdown file in the checkout and reports each
relative link, image or heading fragment that does not resolve. It needs only
Python 3 and the standard library, and it makes no network request.

```bash
python3 tool/docs/check_links.py              # exit 0 when nothing is broken
python3 tool/docs/check_links.py --list-external   # print the external URLs it saw
```

The full gate runs it through `test/tool/test_docs_links.py`
(`python3 -m unittest discover -s test/tool -p 'test_*.py'`), which also pins
the checker's own behaviour and requires every guide directly under `docs/` to
be linked from [docs/README.md](../../docs/README.md).

## What it checks

- A relative link or image must point at a file or directory in the checkout
  (tracked files, plus new files that are not ignored).
- A `#fragment` on a Markdown target must match a heading in that file. Both
  the GitHub/Codeberg and the GitLab spelling are accepted, because the
  repository is read on all three; `#L12`-style line fragments are let through.
- A link may not climb out of the repository.
- A `file:` link is refused. It names a path on the author's machine, so it is
  dead for every reader and publishes a local directory layout.
- Links inside code spans and fenced blocks are not links and are ignored.

## What it does not check

External `http(s)` URLs are collected, not fetched: a network check would make
the gate fail for reasons that have nothing to do with the change under review.
Use `--list-external` when you want to check them by hand. It also does not
judge whether the text of a link still describes its target.
