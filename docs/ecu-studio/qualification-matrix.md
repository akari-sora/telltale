# ECU Studio qualification matrix

Status date: 2026-12-03. Branch `feat/ecu-studio`.

This page records what has and has not been run for ECU Studio (#135–#146).
It is an evidence map, not a compatibility list and not a certification of an
adapter, ECU, vehicle or programming outcome. Decisions are in
[the ADR](../architecture/ecu-studio-decision.md); sources and licences are in
[the source ledger](source-ledger.md).

A result applies only to the surface and build named in its row. The Galaxy S21+ runs used a rig build and simulated peers. Every check requiring a genuine OpenPort, its USB path, a bench ECU or a vehicle is still outstanding.

## Status words

| Word | Meaning |
|---|---|
| PASS | Met the stated criterion on the named surface. The row identifies the run and its evidence. |
| PARTIAL | Only the named cases ran or met the criterion. This does not close the row. |
| PENDING | Reserved for the final software checks on a named commit. |
| RECORDED | A software report exists for the stated snapshot. Its observations and exceptions are identified below. |
| FAIL | Run; did not meet its criterion. |
| NOT_RUN | Could be run with what exists; has not been. |
| BLOCKED | Cannot be run until the named prerequisite exists. Missing hardware or a missing human approval is a named gap, not a failure. |

## Evidence levels

| Level | Surface | Establishes | Does **not** establish |
|---|---|---|---|
| S | `flutter test`, JVM unit tests, Python tool tests on a development machine | Codec, state machine, gate and fail-closed behaviour against literal, independent and fault-injected inputs | Any USB, adapter firmware, CAN timing, ECU or vehicle behaviour |
| N | A physical Android phone with no diagnostic adapter attached. DEV-1 used rig builds with a socket to a simulator, an ELM emulator, Demo, or the in-app programming model. | Android UI, storage, picker, lifecycle and the specified simulated exchanges on that build | Android USB Host transfers, adapter firmware, physical CAN timing, an ECU or vehicle |
| B | Identified bench hardware, isolated from a vehicle. Adapter-only tests need a genuine OpenPort. ECU tests also need the named ECU, harness and measured supply. | The hardware and software tuple exercised by that row | A different tuple or a vehicle |
| V | The one owner-approved vehicle, stationary, under a written plan | That one tuple of vehicle, ECU, adapter, firmware, phone and build | Any other car, "all first-generation cars", or any write unless #145 is closed |

## Hardware, bench and vehicle rows

The development session that produced this branch had no OpenPort 2.0, no
bench ECU and no vehicle connected. Every row in this section that needs one
is BLOCKED or NOT_RUN.

### #137 USB Host transport and protocol codec

| ID | Level | What is checked | Status | Prerequisite | Method |
|---|---|---|---|---|---|
| B-137-1 | B | Enumeration: vendor/product `0403:cc4d`, CDC data interface, bulk OUT `0x02`, bulk IN `0x82`, 64-byte packets, compared with ledger S-01 | BLOCKED | A genuine OpenPort 2.0 (provenance recorded) | Compare the phone’s USB descriptors (including `adb shell dumpsys usb`) against S-01. The panel shows candidate names and reasons for refusal. |
| B-137-2 | B | Permission grant, denial and revocation, detach, powered reclaim, two devices and rejection of unrelated FTDI hardware | BLOCKED | Genuine adapter and an unrelated USB device | Trace two openings. Test the assumption that no old frame follows the new numbered `atz`/`ata` replies. Trace Android `write` and `withdrawWrites` ordering and whether withdrawal is confirmed within the channel timeout. |
| B-137-3 | B | Firmware identity, filters, single- and multi-frame exchanges, and ordering across opens | BLOCKED | Genuine adapter and bench ECU or instrumented CAN node | With this app the sole requester, correlate USB and CAN captures. Record ECU reply order, whether any answer precedes its `aro` or arrives more than 5 s after exchange end, and whether an old frame crosses the acknowledged reset/reclaim. Check native write/withdraw order and confirmation time. |
| B-137-4 | B | One-hour fixed-rate soak and receive-buffer loss | BLOCKED | Adapter and bench ECU | Compare bus and host counts to detect silent loss. Test whether inbound slicing and the platform-channel hop keep up before the cable’s reported ~1.1 KB buffer overflows. Record missed frames, outstanding exchanges and PSS each minute. |
| N-137-5 | N | Existing ELM paths and Demo | PARTIAL | DEV-1 R1, Wi-Fi emulator APK `de28fc73`, Demo APK `8c870a0c`; DEV-1 R3 r3e `67debbd9` | Studio **off** on a clean rig install (R1). Wi-Fi ELM TCP exercised dashboard, recording, export/delete and resume. Demo exercised recording, replay and export. Studio **on** (R3, committed code): Demo and Wi-Fi ELM each reached a live dashboard and were live again after pause and resume. With Studio on, recording, export and transcript journeys were not repeated. BLE, Classic, USB ELM, a real ELM and comparison with a pre-branch build were not run. |
| N-137-6 | B (historical row ID) | Android 7.0/7.1 refuses a USB open with `bounded_wait_unavailable` because bounded request waits need API 26 | NOT_RUN | Android API 24/25 phone and genuine OpenPort | The Android host contains this check. JVM fakes and the Android 15 network rig do not exercise it. Confirm the refusal before a write. |
| N-137-7 | N | Consent, simulated discovery, channel, identity and recovery after a socket interruption | PASS | DEV-1 r2a/r2h (s1), r2e/r2g (s4); R3 r3a (s1), r3c (s4) | The rig showed its simulated origin. A missing bitmap left identity incomplete. A mid-answer socket close interrupted the read, and the next clean session obtained the fixture fields. R1 s4 exposed P1. R2 repeated the P1 case, a silent responder and seed 3. R3 (committed code): a re-read 0.8 s after a silent read was incomplete (`uncertainReply`), never fresh or complete. The functional `09 00` request is still sent, and a reply inside the window is credited to no responder. A read 6 s after the silent one was complete. After a mid-answer close, reconnecting took 7.5 s, so that window could not be entered; the reservation belongs to the closed link. |

### #138 Identity and profiles

| ID | Level | What is checked | Status | Prerequisite | Method |
|---|---|---|---|---|---|
| V-138-1 | V | Mode 09 VIN, calibration IDs, CVNs and ECU name on the owner-approved stationary 2015 GT86 | NOT_RUN | Written approval and a capture with known responder addresses | Compare raw field widths, responder set and timing with the decoder and its window. An independent capture can establish field shapes. Verify on the app/adapter tuple that every legislated responder answers within the window. Keep VINs and raw PDUs private. |
| V-138-2 | V | Exact tuple of the candidate profile `subaru_zn6_fa20_denso_sh72531_candidate`: hardware part number, market, transmission, ECU software id | BLOCKED | V-138-1 plus independent confirmation from a dealer record or the ECU label | Until then the profile stays `candidate` and grants no programming operation. |

### #139 SSM-over-CAN telemetry

| ID | Level | What is checked | Status | Prerequisite | Method |
|---|---|---|---|---|---|
| B-139-1 | B | SSM init `AA` → `EA` and an address read `A8 00 …` → `E8` on a Denso ECU through the OpenPort link | BLOCKED | Genuine adapter and bench ECU | Use one requester at a time. Capture request and reply order and test the 5 s bound after each exchange, including unanswered reads. Compare raw values in a separate RomRaider session on the same ECU. |
| B-139-2 | B | Benchmark against the budget below, declared before any run: samples per second, p50/p95 cycle latency and failed cycles for 8, 16, 20 and 32 addresses over 10 and 60 minutes | BLOCKED | B-139-1 | Compare bus and host counts to test whether slicing and channel delivery keep up without unread-buffer overflow. No logging rate is promised anywhere in the app or docs until this row has a result. Budget (declared 2026-12-03 by the development session; the owner may tighten it before the run, never loosen it after): a run passes when failed cycles are at most 1 % and no run stops on its own failure budget; p95 cycle latency is at most three times p50; every gap longer than 2 s appears as a gap in the CSV; app memory (PSS) grows by at most 20 MB between minute 5 and the end of the 60-minute run; `framesOutsideExchange` stays 0 or each count is explained. Recorded, not judged: samples per second per signal, p50/p95, phone CPU, adapter firmware, and bus load when a CAN analyzer is present. |
| V-139-3 | V | Stationary read-only logging on the vehicle, engine idling, phone not handled while driving | BLOCKED | B-139-1 and separate owner approval | Never while driving. |
| N-139-4 | N | Rig SSM values, local CSV publication, Android Save a copy and deletion | PASS | DEV-1 r2d/r2h, R3 r3c; DocumentsUI and network simulator | Both R2 runs exceeded 63 s. On r2h the host matched all 8,184 bytes of the 545-row rig-labelled CSV. In-app deletion left the saved copy. R3 (committed code) passed the same 31 checks with the copy read back unchanged. When one SSM answer was withheld, readings showed "No value" until the next value 5.1 s later, which was normal; no fresh value appeared inside the window. One R3 attempt ended when Android cut the app's Wi-Fi socket while the app sat behind the system dialog for 15.6 s. That was the rig's network link, not the logger. No hardware logging rate or other provider was tested. |

### #140 ROM backup

| ID | Level | What is checked | Status | Prerequisite | Method |
|---|---|---|---|---|---|
| B-140-1 | B | Two independent flash reads of a bench ECU, SHA-256 and byte differences compared with a desktop read of the same unit | BLOCKED | Adapter, bench ECU, and a lawful read path. **The flash-read wire sequence is not implemented on this branch** (ADR §2.5); this row also needs that decision reversed through #143. | Compare only intervals both tools actually read; record adapter, firmware, profile, timing and limits. |
| S-140-2 | S | Import of a desktop-made backup, byte coverage, partial and corrupt files | PASS | — | Full gate on `e2030ab5` ([Software evidence](#software-evidence)). `test/ecu_studio/rom/image/`: coverage tiling, short and partial reads stay partial and unverified, impossible lengths refused. `test/ecu_studio/rom/workspace/rom_workspace_test.dart`: a desktop import of unknown provenance, and a manifest that is absent, of another length or hash, or with a broken fill claim. Synthetic images only. |
| V-140-3 | V | Backup read of the owner's own vehicle ECU | BLOCKED | B-140-1, the bench and recovery gates (#143, #144), and dated written owner approval under #145. **Not implemented on this branch:** the read is reached through the same programming session as a write (ADR §2.5). | Only after B-140-1 passes on a bench ECU of the exact tuple; never as an experiment on the daily-use ECU. |

### #141 Offline ROM studio

| ID | Level | What is checked | Status | Prerequisite | Method |
|---|---|---|---|---|---|
| S-141-1 | S | Definitions, scaling, checksum tables and diffs on synthetic images | PASS | — | Full gate on `e2030ab5` ([Software evidence](#software-evidence)). `test/ecu_studio/rom/definition/` (definition XML, tables, scaling expressions), `test/ecu_studio/rom/image/rom_checksum_test.dart` (with upstream vectors), `rom_compare_test.dart` and `test/ecu_studio/rom/romraider_compat_test.dart`. S-141-4 compares the same surfaces with RomRaider itself. Synthetic images only. |
| N-141-2 | N | Owner's own legally obtained ROM and definition: unchanged import → export byte-exact; one table edit changes only that table and the checksum slots | NOT_RUN | The owner's file, kept outside the repository | Load in the app, export, `cmp` against the original; record only hashes and changed offsets. |
| N-141-3 | N | Synthetic ROM edit, export and Android Save a copy | PASS | DEV-1 r2g, s5 | DocumentsUI saved both the 64 KiB image and manifest. The host checked both copies, the unchanged input and exactly three changed bytes. RomRaider read 6,500 rpm and validated the checksum table. The ROM and XML were generated. R3 (committed code) repeated the copy into a new document on r3a, r3c and r3e, with 17/17 host checks and RomRaider each time. It also chose an existing non-empty document and confirmed DocumentsUI's overwrite prompt. The app refused with "this app never writes over a document", and that document's host hash stayed the same, 65,536 bytes. Two of that phase's checks failed only because the test's copy of a supervisor reply was lost when Android cut the app's Wi-Fi socket behind the dialog. The supervisor log and the host hash show the outcome. N-141-2 and cloud providers remain untested. |

### #142 Programming workflow simulator and Android lifecycle

| ID | Level | What is checked | Status | Prerequisite | Method |
|---|---|---|---|---|---|
| S-142-1 | S | State machine, journal, no blind retry, no replay after process death, simulated faults | PASS | — | Full gate on `e2030ab5` ([Software evidence](#software-evidence)). `test/ecu_studio/flash/`: restart is validated into each recorded phase, a damaged journal is outcome-unknown, no fault ends in a success state, no forbidden recovery advice. `test/ecu_studio/state/simulator/`: an interrupted flash stays unresolved across observations and relaunches, the recipe is journaled before its model change and never replayed, a pause stops the run, and each of 49 fault selections has exactly one recovery outcome after restart. The synthetic model only. |
| N-142-2 | N | Android lifecycle and recovery of the in-app programming simulator | PARTIAL | DEV-1 R1, R2 and R2b, builds below | R1 force-stop at prepared persisted an unknown outcome, but Start could not reach erase. R2 force-stop in erase showed unknown on relaunch, zero calls for 10 s, then Observe → Apply simulated recipe → Observe resolved it. Home and screen-off **failed** to stop erase (P4). R2b stopped on Home in erase, Home in write, and screen-off/on in write, before the first block write. The journal required recovery and nothing resumed. After a pause, Observe offered external service and archive only (P5). Force-stop in write, relaunch, recipe and observation passed separately. R3 (committed code): Home 700 ms into writing stopped the run in the background with 30 blocks written. The journal required recovery, and there were 0 calls in the 10 s after return. After relaunch, Observe offered external service and archive only (P5), and archive freed the simulator. Force-stop during writing, then relaunch, recipe and Observe ended in "Simulated recovery recorded". USB permission revocation, a long OS freeze and physical power loss were not phone-tested. |

### #143 Sacrificial bench, #144 recovery, #145 vehicle pilot

| ID | Level | What is checked | Status | Prerequisite |
|---|---|---|---|---|
| B-143-1 | B | Rig inventory, wiring approval, measured supply voltage and current, equipment manifest | BLOCKED | A sacrificial ECU, bench supply, harness, observer, and a person who approves the wiring |
| B-143-2 | B | Authorised programming of the exact bench tuple and post-programming readback | BLOCKED | B-143-1, B-140-1, a human decision to implement a wire backend. **No wire programming backend exists on this branch;** the only backend is simulated. |
| B-144-1 | B | Interrupted-write recovery on the bench, following a written fault plan | BLOCKED | B-143-2. Recovery after an interrupted write is not established by any cited source (ledger). |
| V-145-1 | V | Technician-supervised pilot on the exact vehicle | BLOCKED | B-143-2, B-144-1, independent review, dated written approval. No user consent is inferred from an issue. |

### #146 Second profile

| ID | Level | What is checked | Status |
|---|---|---|---|
| S-146-1 | S | Synthetic second profile reuses the stack; unknown profile has no programming authority; revoked, ambiguous and broadened profiles refused | PASS: full gate on `e2030ab5` ([Software evidence](#software-evidence)). `test/ecu_studio/identity/`: the synthetic reference ECU exercises the second-family path; unknown, ambiguous, revoked and superseded identities; silently broadened programming rights are rejected; an apparent unknown cannot hide revocation. |

## Evidence notes

### Phone builds and observations (level N)

DEV-1 used a Galaxy S21+ (SM-G9960), Android 15 / API 35, Flutter 3.47.0 and debug rig APKs. The OpenPort peer was the pinned bisak simulator plus a scripted ECU over TCP. The programming screen used its own local model. The unmodified Play app was outside the run. Hashes below are SHA-256 prefixes of the tested `lib/` manifest subset and APKs.

| DEV-1 run | Source and APKs | What the record shows |
|---|---|---|
| R1 | Source `14bc88b2fc50`. Device APKs b1 `488d26e7`, b2 `269b0d00`, b3 `8697897e`. Separate Wi-Fi and Demo APKs in N-137-5. | s1 passed 29 checks. The synthetic VIN was malformed. s4 exposed P1 after mid-answer disconnect. P2 prevented a simulated run on a running clock and P3 left the refusal unexplained. The only lifecycle interruption exercised in R1 was a force-stop in the prepared state. Wi-Fi and Demo each passed two tests. |
| R2 tree A | Source `edfb90ae67c8`. r2a `4ea78995` (s1), r2d `29a2c946` (s3), r2e `8c119ff3` (s4/s6). | Consent/identity, logger export and the targeted P1 retest passed. Force-stop during erase recovered in the model. Home and screen-off let it continue despite the phase runner reporting PASS. |
| R2 tree B | Source `000de1f84e81`. r2g `423da291` (s4/s5/s6), r2h `7b1601fb` (s1/s3). | s1 29/29, s3 31/31, s4 25/25, s5 19/19 plus 17 host checks. P4 remained in s6. These APKs included ROM save round 2 and predate the r13b fixes. |
| R2b counted run | Source `39b86fa8fb55`, b3 `8ac6ab62`. b1/b2 stopped in the test setup between pauses. | The three pauses passed 25 checks. After a pause and relaunch 9/10 passed. The failed expectation asked for a recipe for `programmingInProgress`, which the model deliberately lacks. Archive worked. A separate force-stop during writing gave unknown outcome and passed all 10 recovery checks. |
| R3 committed code | Commit `e2030ab5` (`f6a392aa` after the history rewrite in [Software evidence](#software-evidence)): `lib/` tree `49f09ec2` and `android/` tree `ecda1b2d`, identical to `aa57361c`; `lib/` file hash `09589fc8c099`. r3a `b32cae57` (fresh install), r3c `f56cf86c`, r3e `67debbd9`. These builds differ only in the device test file. | s1 passed 29 checks, s3 31 and s4 19, including the 5 s window. s5 copied into a new document on all three builds. In V1 the app refused an existing non-empty document; see N-141-3. s6 passed 9, 10 and 10 checks, and s7 passed Demo and Wi-Fi ELM with Studio on. First attempts that failed through the test's own driving or Android's background Wi-Fi cut were rerun. |

The device entry point is [the rig integration test](../../integration_test/ecu_studio_device_test.dart). R1–R2b hashes identify software snapshots. R3 ran the `lib/` and `android/` trees that this branch ends with; no build of it was released.

### Development-machine evidence (level S)

| ID | Surface | Status | Observations on the recorded sources |
|---|---|---|---|
| S-137-8 | [OpenPort protocol oracle](../../tool/ecu_studio/openport_oracle/run_oracle.py) | RECORDED | A-openport’s post-r13 run passed answers, single-frame and no-ack against bisak’s simulator. The two implementations share upstream protocol assumptions. |
| S-137-9 | [OpenPort scenario harness](../../tool/ecu_studio/openport_harness/run_harness.py) | RECORDED | H-A recorded 35/36, with functional identity failing. The post-r13 run recorded 36/36, including scripted reads, logging, injected faults and seeded stream splits. A socket substitutes for USB. |
| S-141-4 | [RomRaider oracle](../../tool/ecu_studio/romraider_oracle/run_oracle.py) | RECORDED | H-B established the comparison. After the E2 fixes it recorded `SUMMARY FINDING 8, PASS 229, REFUSAL 131`, exit 1, zero FAIL records. Four findings concern two leaves missing checksum declarations, four concern RomRaider’s unsigned 32-bit conversion. It compiled pinned RomRaider and compared generated images using real community and test definitions. EcuFlash XML and real calibrations were outside the comparison. |
| S-146-2 | [Guard mutation catalogue](../../tool/ecu_studio/guard_mutations/mutants.json) | RECORDED | GM-1’s final batches killed 44, 33 and 30 distinct mutants (107 total) with failing assertions and clean/restored controls. These are results on their batch snapshots. They measure sensitivity to those changes only. |

### Independent review record

**OpenPort link, frozen.** The independent Codex reviews ran five rounds. The last full review (`r11-delta-round4/RESULT.md`) reported:

> HOLD — A broadcast identity read can hide a conflicting VIN and report a complete result. Android can also confirm withdrawal before an old USB write starts its transfer.

The final pass fixed six rows, classified the indistinguishable duplicate as a protocol limit, and mapped timing and ordering assumptions to hardware checks. The blocker-only check against ADR §2.4a (`r13-link-final/RESULT.md`) returned:

> BLOCKERS INSIDE THE MODEL

A-openport’s “Post-review fixes (r13)” records all eight fixes with regression tests. The frozen revision received no subsequent independent review.

**ROM export/save, frozen.** The final check (`r13b-rom-export-final/RESULT.md`) returned:

> BLOCKERS

FIX-U-ROM round 3 records V5 pair validation and reuse of the checked bytes, V1 handling of untouched documents, and V2 access checks at handover/rename. The fixes have regression tests and no subsequent independent review. The remaining limitations appear below.

**Logger/simulator.** RV-3-sim-log-final’s verdict was:

> **NO BLOCKER.**

It also recorded D1, a simulated supply drop that left no way forward. The subsequent fix-sl-3 sweep covered 49 fault selections across 180 restart paths in total. D1’s fix was not independently re-reviewed. DEV-1 round 2b separately exercised the later pause fix and recovery headline.

## Known software scope limits of this branch

These limits apply even when the software or phone cases above pass.

- OpenPort signals do not appear on the existing dashboard and are not written by the existing telemetry recorder; the logger has its own CSV export (ADR §2.3).
- The identity read and the logger run only on the OpenPort session; the app offers no path to run them over the existing ELM327 adapter (ADR §2.1).
- The app never reads ROM from a physical ECU. The workspace can import a backup made with a desktop tool. A ROM export is never eligible for flash review (ADR §2.5, #140).
- The only programming backend uses the synthetic model. No programming wire sequence is implemented for a real ECU (ADR §2.5).
- A matched RomRaider declaration at zero effective RAM offset can supply multiple checksum tables. RomRaider `Switch` tables whose names start with `checksum fix` (case-insensitive) can supply the layout. The ZA1JA01N and ZA1J700K TD-D definitions each recomputed both tables (17 and 2 slots) on generated images. An inherited-only declaration in the tested callistoprime leaves is refused. The tested 16-bit A4SG900C `beforeram` definition can decode supported tables at zero offset. With no checksum declaration its export sets `checksumsNotUpdated` and blocks programming review. Mixed address spaces at nonzero offset are refused. The simulator’s programming requirements describe only **one** checksum table and cannot represent the two-table FA20 layout.
- 2D definitions use RomRaider’s single inherited numeric axis and the parent count at the point the axis is parsed. Conflicting sibling addresses and data/axis overlaps are refused. An early axis never redeclared after a parent count appears can keep a different count or be refused. E2 found no instance of that edge in its scan of 144 community XML files.
- No Android foreground service keeps an ECU Studio session or logging run alive; Android may stop it when the app is in the background, and nothing resumes by itself.
- Android 7.0 and 7.1 refuse to open an OpenPort (N-137-6).
- The app has no screen where an owner records the parts of the exact tuple that service 09 cannot report (ECU hardware part number, market, model year, transmission). An identity can therefore match a profile only as a candidate, and every real backup or programming operation stays refused whatever a profile grants.
- Offline editing is allowed under a candidate profile that grants `offline_edit`. Editing is confined to the definition's editable tables and says nothing about whether a calibration is safe; an exported file is never eligible for programming review.

- On the first channel opening in a process and after a Flutter-engine handoff, reads wait 5 s. Each ECU without an accepted final answer is reserved for a full 5 s, even after a cut-off answer. A physical read of the same service can be held, logger values go stale and identity can report “temporarily refused”. A broadcast can withhold the answer and end uncertain. An unanswered follow-up broadcast can renew the reservation. Inside the model, an unplaceable reply leaves identity incomplete or a logger sample stale. A duplicated final reply of the same shape during the next request is indistinguishable. Hardware timing and reclaim assumptions are in the B and V rows above.
- Withdrawing the logger’s address grant can refuse another queued read. Disposal and re-creation of the session before the logger stop arrives is untested. If a transfer is already under way, a late completion can leave its outcome unknown.
- Immediately after a simulator pause stop, the two Preflight buttons can still appear enabled (DEV-1 O3). The engine refuses with `priorSessionUnresolved`. That button press was not device-tested. Pause during programming records `programmingInProgress`; only archiving opens a new rehearsal. A recipe for an unknown outcome applies only to the synthetic model.
- CSVs are flushed to staging and published by rename under the app’s shared export lock. Android apps cannot rely on hard links. If the directory sync after rename fails, a complete CSV can be listed while the screen reports failure. An interrupted older or unrecorded stage may remain.

The following limits are recorded in FIX-U-ROM, “Known limitations (frozen)”. ROM images and manifests are staged and renamed individually. The list presents only complete pairs that passed validation.

| Limit | Observable effect |
|---|---|
| V3, desktop publication | On Windows/Linux another program can create a destination between the name check and rename during save or recovery. Its file can be replaced. The app serializes its own writers. On Windows/Linux the screen’s shared “private” notice can still appear alongside the Documents location. |
| V3, desktop deletion | A file swapped in under the same name between checking and rollback or deletion can be removed. |
| V4, desktop staging | A matching `.staging` record and file hash in shared Documents are trusted during recovery. Identical bytes restored by another program can be removed as part of that save. |
| V1, Android provider | The empty-document probe and write are separate calls. Concurrently added data can be overwritten. A refused write leaves the document untouched. Failure during write or read-back can trigger deletion of the selected document, including a pre-existing empty one. Cleanup can fail. |
| V2, access switched off | The app checks access immediately before the final rename and provider handover. An Android write already handed to the channel or an iOS save dialog already open can finish afterwards. |
| V7, Android provider open | A provider open in progress cannot be cancelled. On engine detach only streams that have opened can be closed. |
| Android process death | A destination may remain partial if the app dies before read-back. The app keeps no destination record for later cleanup. |
| V8, iOS picker | The plugin can remove a same-named item in the app’s shared temporary directory before the app receives a pick. ECU Studio leaves incoming picker copies there. |
| V8, Android picker | The plugin can reuse a millisecond-named cache directory. Only the exact returned cache paths are eligible for cleanup. Other copies can remain. |
| U11, Android input length | The provider is copied to its end before the app’s size cap. An early end can be mistaken for a complete file of the shorter length. |
| U12, Android selection | A lost member of a multi-file pick can go undetected if the initial cache directory listing fails. |
| U12, iOS selection | The plugin can silently omit a failed member. The app receives only the remaining files. |
| Export listing cost | The first listing or a change can hash each ROM on the UI isolate (up to 8 MiB per image). The cache uses names, sizes and modification times. Copy verifies the bytes again. |

## Software evidence

The repository's full CI gate, run once on the final code commit of this
branch. It is software evidence (level S) only: it proves nothing about an
adapter, an ECU or a car, and it is not Android device acceptance.

- **Commit:** `aa57361c6bc49efc4273e0df1e9a91f9d84b3455` (tree
  `309681a45c1194554d4d870db0a2bbd2ba9b133a`). This matrix section was
  added in the commit after it; no code changed.
- **Machine:** a development Mac (Apple M4 Max, macOS) in a clean detached
  worktree of that commit (`git status` empty before the run), Flutter
  3.47.0 / Dart 3.13 as pinned by `.fvmrc`, JDK and Android SDK of that
  machine.
- **Command:** `bash tool/ci/full_gate.sh`, 2026-12-03 19:21:47–19:34:49
  CST, exit code 0. All 29 steps exited 0: source, flutter-config, sdk,
  sdk-pin, pub-get, car-pigeon-codegen, arb-locales, analyze, python-tools,
  python-aa08-pytest, python-mode08, car-core-unit, car-field-unit,
  car-proto-unit, car-field-projected-build, car-projected-build,
  car-aaos-build, car-field-manifest, car-field-release-manifest,
  car-rig-manifest, car-wear-manifest, car-manifest-isolation,
  foldable-quality, flutter-tests, mode08-required, ws10-s1-required,
  ws10-s2-step1-native, l10n-required, apk-build.
- **Result lines:**
  - `flutter analyze`: `No issues found! (ran in 3.8s)`
  - `flutter test` (whole project): `03:29 +6870 ~23: All tests passed!` —
    the 23 skips are the same count as on the pre-branch commit `cd125d6`
    (`+4627 ~23: All tests passed!` with the same gate on the same machine).
  - foldable quality gate: `00:05 +40: All tests passed!`
  - `python3 -m unittest discover -s test/tool -p 'test_*.py'`:
    `Ran 949 tests … OK`; `pytest` AA-08 set: `20 passed`
  - Android unit tests (`:app:testFieldDebugUnitTest` and the others):
    `BUILD SUCCESSFUL`
  - final line: `All gate commands and required replay passed. This is NOT
    Android device acceptance.`
- **Second run, cold, on `e2030ab518831e1a58563868708b3e93a4a2e44c`** (the
  documentation commit that first added this section; code identical to
  `aa57361c`): a newly created detached worktree, 2026-12-03
  19:44:55–19:58:56 CST, exit code 0, all 29 steps exited 0. `flutter test`:
  `03:39 +6870 ~23: All tests passed!`. Android unit tests: `BUILD
  SUCCESSFUL in 21s`, with 220 of 241 tasks executed rather than reused.
- **Android JVM tests repeated:** `./android/gradlew -p android
  :app:testFieldDebugUnitTest --tests "com.cbstudio.telltale.*"
  --rerun-tasks`, 10 runs, 10 passed. Each run executed 200 tests in 18
  classes with 0 failures, including `OpenPortIoOwnerTest`, which had failed
  once in an earlier run that day.
- **Linux runner:** the merge-request pipeline (GitLab, Linux container) on
  the next commit failed three logger export tests. Their file saver followed
  the operating system of the machine running the tests, and Linux refuses
  Save a copy by design. The test harness now pins the saver to the
  file_picker path those tests exercise; the app did not change. On macOS,
  pinning the harness to Linux reproduces the same three failures.
- **History rewrite:** after these runs, the branch history was rewritten
  from the commit that added the device tools onwards, to remove one
  developer's machine names and paths from those tools' defaults. No code
  changed. The runs above name the commits as they were then: `aa57361c` is
  now `205692b3923aeac14443e303d1c81f59935bea9c`, and `e2030ab5` is now
  `f6a392aa2b9b83be0febdcd7ca465fa80dd060ed`. The `lib/` tree (`49f09ec2`)
  and the `android/` tree (`ecda1b2d`) are unchanged.
- **Later commits** change only documentation and tests. The merge request
  gives the gate result for the final commit.
- **Not covered by the gate:** the OpenPort harness, the protocol oracle,
  the RomRaider oracle and the guard mutation suite (rows S-137-8, S-137-9,
  S-141-4, S-146-2 above record their own runs), and every row that needs
  a phone, an OpenPort, a bench ECU or a vehicle.
