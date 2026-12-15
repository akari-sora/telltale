## What this changes

<!-- What a user or a maintainer would notice, in a sentence or two. Link the issue: Closes #123 -->

## Why

## What I verified

- [ ] `flutter analyze` — no issues
- [ ] `flutter test` — green, skip count as CONTRIBUTING.md expects
- [ ] Walked the screens I touched (the Demo simulator runs every screen with no hardware)
- [ ] `lib/obd/` touched → ran the Ircama oracle
- [ ] Socket framing, timeouts, or initialisation touched → ran the TCP chaos oracle
- [ ] BLE transport touched → ran the bridge/probe unit tests
- [ ] User-visible text touched → updated every `lib/l10n/app_*.arb`, and the README pair if it is quoted there
- [ ] Docs touched → `python3 tool/docs/check_links.py`

<!-- Delete the lines that do not apply rather than ticking them. -->

## What I did not verify

<!-- "Not tested against real hardware" is a normal and useful sentence. An unstated gap is the problem, not the gap. -->

## Notes for the reviewer

<!-- Anything that looks wrong but is deliberate, and any test whose expectation changed and why. -->
