# Architecture Decision Record: ECU Studio

- **Status**: Accepted for software development. No live ECU programming capability is adopted.
- **Parent Issue**: [#135](https://gitlab.com/aa22396584/telltale/-/work_items/135); this record is the deliverable of [#136](https://gitlab.com/aa22396584/telltale/-/work_items/136)
- **Software Baseline**: `cd125d65` (main, 2026-12-02). The main baseline recorded 4,627 Flutter tests passed, 23 skipped, and Python discovery exit 0. Branch evidence is recorded separately in the matrix.
- **Date**: 2026-12-02, evidence updated 2026-12-03
- **Scope**: Where ECU Studio code lives, how a Tactrix OpenPort 2.0 reaches the app without root or a PC, which existing contracts it reuses, and where the line for ECU programming is drawn. Source and licence evidence is in [the source ledger](../ecu-studio/source-ledger.md). What has and has not been run is in [the qualification matrix](../ecu-studio/qualification-matrix.md).

Hardware performance figures from upstream are attributed. Telltale’s adapter latency and vehicle performance are **NOT MEASURED**. No adapter, ECU or vehicle was connected while this record was written.

---

## 1. Context

Telltale reads vehicles through ELM327-style adapters. One controller, `ObdSession`, owns the whole chain: transport, `Elm327Client`, `PollingEngine` (`lib/state/obd_session.dart`). Issue #9 put a typed boundary above it, `DiagnosticLink` (`lib/diagnostics/diagnostic_link.dart`), whose original implementation was `Elm327DiagnosticLink`.

The epic asks for a second kind of adapter (OpenPort 2.0 over Android USB Host), exact ECU identification, enhanced logging, ROM backup, an offline ROM editor, and a programming workflow that is simulated first and qualified on hardware later. The first target is the first-generation Toyota GT86 / Subaru BRZ / Scion FR-S engine ECU.

Facts about the repository that constrain the design:

| Fact | Where |
|---|---|
| Every connection managed by `ObdSession` becomes `Elm327Client(transport, ...)`; `PollingEngine` requires an `Elm327Client`. | `lib/state/obd_session.dart`, `lib/obd/polling_engine.dart` |
| A CAN I/O contract exists (`CanPduBackend`, `CanIoCoordinator`) with no implementation in `lib/`. It admits only UDS `22`, `19 02`, `19 0A`. | `lib/diagnostics/can/` |
| `OperationRisk.program` exists. Its authorisation flag `programRecipeAuthorized` is never set to true anywhere in `lib/`. | `lib/diagnostics/availability.dart` |
| A capability marked `stateChange` or `program` can never be `usable` in the published capability list. | `tool/workshop/validate_capabilities.py` |
| Changes under `lib/obd/` are limited to an explicit allowlist. | `test/tool/test_car_hardware_contract.py` (AA05-35) |
| Every file under `lib/` is digest-bound in the privacy audit receipt. | `docs/privacy/sdk-audit-receipt.json` |
| The Android app declares USB Host as optional. Its Kotlin owner requests permission for the selected OpenPort device. | `android/app/src/main/AndroidManifest.xml`, `usb/AndroidUsbHost.kt` |

---

## 2. Decisions

### 2.1 OpenPort is a second `DiagnosticLink`, not a second ELM transport

**Adopted.** `OpenPortDiagnosticLink` implements the existing `DiagnosticLink`. Identity and enhanced logging use the link owned by the ECU Studio session. The app’s ELM session builds its link inside `PollingEngine` and does not lend it to those tools. Production code has no flash-read wire path. Identity has been exercised over scripted links and over the rig network simulator on Android. Sharing the ELM link would require the reviewed `lib/obd/` change described in §2.3.

**Rejected: adding OpenPort as an `ObdTransport` under `Elm327Client`.** The OpenPort wire protocol is a numbered ASCII command line with interleaved binary frames; it is not ELM AT commands, and `Elm327Client` would have to pretend it is. #137 forbids exactly this.

**Rejected: implementing the existing `CanPduBackend` for OpenPort in this slice.** That contract is deliberately limited to three UDS read shapes for the SocketCAN lane (#14). ECU Studio needs J1979 service 09 and Subaru SSM address reads, which that contract refuses by design. Widening it would change #14's reviewed boundary. If #14 later needs an OpenPort backend, the adapter session (§2.3) is the place to add one.

### 2.2 Protocol in Dart, USB in a thin Kotlin byte owner

Three layouts were compared.

| Layout | Protocol code | Reuse on desktop | Native surface to review | Per-frame cost |
|---|---|---|---|---|
| **A. Kotlin USB byte pipe + Dart protocol (adopted)** | Dart, tested by `flutter test` | The same Dart code can sit on a serial node on macOS/Linux/Windows | A Kotlin owner for permission, reads, writes and release | One platform-channel hop per batch of USB packets. **NOT MEASURED.** |
| B. Kotlin USB + Kotlin protocol, Pigeon to Dart | Kotlin, JVM unit tests | None | Whole driver | No hop for framing. **NOT MEASURED.** |
| C. Rust or C core through JNI/FFI | Rust/C | Yes | Toolchain, NDK build, FFI bindings | Lowest in theory. **NOT MEASURED.** |

A is adopted because it adds the least new machinery to a codebase whose diagnostic stack, tests and gates are all Dart, and because nothing measured says the platform-channel hop is a problem. The existing ADR for #9 reached the same conclusion for ELM for the same reason.

What the Kotlin side must still do itself, because Dart cannot do it late:

1. **Keep reads posted independently of the UI.** S-01 observed silent frame loss at about 1.1 KB unread on one cable. B-137-4 and B-139-2 would measure whether Android delivery keeps up.
2. **Write a command line and its payload as one transfer.** A payload that follows its line by about 15 ms is rejected (S-01).
3. **Report exactly what happened to a write**: nothing left, all left, or unknown.

**Revisit trigger:** a measured frame loss or latency problem at the platform-channel hop on an identified phone. The first fallback is moving only the inbound frame splitter into Kotlin (layout B for receive), not a rewrite.

**No USB serial library is added.** `usb-serial-for-android` (MIT) is the right tool for #54, where the adapter may be any of several UART bridge chips. The OpenPort needs none of that: upstream drives it by claiming the CDC data interface and using its two bulk endpoints, with no CDC control request (S-01, `src/op_usb.c`). Matching is by vendor id, product id **and** interface/endpoint shape, so the FTDI vendor id `0x0403` alone never selects a driver.

### 2.3 One adapter session at a time

`ObdSession` stays the single owner of ELM connections. ECU Studio's OpenPort session is a peer for a physically different adapter, and the two are mutually exclusive: ECU Studio refuses to open an OpenPort while an ELM session is connected. A car has one diagnostic connector, and two testers on one bus is the multi-tester hazard the existing ownership rules exist to prevent.

This is the one place where ECU Studio does not yet plug into the existing chain, and it has a cost that is stated in the qualification matrix: OpenPort signals do not appear on the existing dashboard and are not written by the existing telemetry recorder in this slice. Doing that properly means letting `PollingEngine` or a sibling drive a non-ELM link and letting a `Pid` carry a non-J1979 request, both of which live under `lib/obd/` and need the AA05-35 allowlist extended in a reviewed change. It was not done by building a second dashboard or recorder beside the first.

### 2.4 The link is not a raw-transmit console

`OpenPortDiagnosticLink` checks every request against a closed list before any byte is written: J1979 read services, UDS `22` / `19 02` / `19 0A`, and Subaru SSM `AA` and `A8`. Session control, security access, download, transfer, routine control, write and reset services are refused inside the link. The adapter command builder can emit only an allowlisted set of adapter verbs; the bootloader verb, pin-voltage output and periodic messages cannot be expressed.

A physical read is refused temporarily if an ECU still owes an indistinguishable reply. The logger marks the sample stale and the identity reader has a bounded retry. A no-write timeout and a write of unknown outcome have separate results. Kotlin checks a revocable permit immediately before transfer. Attribution no longer relies on FIFO order of ECU answers within the 5 s bound. USB reclaim and host write/withdraw ordering still require measurement (B-137-2/3).

### 2.4a Wire fault model (closed list)

**The one rule.** Anything the link cannot place is shown as uncertain or incomplete, never as fresh or complete:

- An identity read that saw such a reply ends incomplete, with no VIN confirmed.
- A held-back, cut-short or unplaced read is a stale or failed sample, never a value.

**Why the list is closed.** Replies carry no request tag. An `E8` echoes no address, and a `7F` names only the service. So more attribution logic cannot close an open-ended list of faults. Each fault below is in one of three groups:

- tolerated, by a named mechanism;
- assumed absent, until a qualification row (`docs/ecu-studio/qualification-matrix.md`) measures it;
- a limit of the protocol itself.

**Tolerated** (code in `lib/ecu_studio/openport/`, `lib/ecu_studio/platform/openport_usb_platform.dart` and `android/app/src/main/kotlin/com/cbstudio/telltale/usb/OpenPortIoOwner.kt`):

| Fault | Mechanism |
|---|---|
| An ECU answers after its window, within 5 s | The unanswered request reserves its reply forms at that ECU for `OpenPortAdapter.replyLifetime`: 5 s, the ISO 15765-4 P2*CAN maximum. Every addressed ECU without a credited final answer is reserved, also one whose message had begun. Nothing releases a reservation early. A physical request of the same service waits (`reply_reserved`). A broadcast credits nothing that a reservation held at its admission would accept; its result is uncertain. |
| A reply between requests | It falls outside every exchange window and is discarded. That ECU's field shows no value. |
| Response pending (`7F xx 78`) | The window extends up to the pending window. If the answer never comes, the result is uncertain, not silence. |
| A message cut short, malformed, oversize or over a limit | Counted, and the result is uncertain. A frame with no source id counts, and so does an announced message of fewer than eight bytes. The message's remaining frames are discarded through its END, on that opening only. A later exchange in which that discard consumes a frame is incomplete as well, since the frame may have been its own answer. That exchange takes the discard flags as they stand when its `aro` opens the window. |
| A message that is not an answer (wrong service or echo) | Ignored when the request went to one ECU and that ECU answered. Uncertain otherwise. |
| A link lost mid-exchange; a reconnect | The cable state ends with the opening. The new opening's numbered `atz` and `ata` close every channel and clear every discard flag. Guards and reservations carry over to every later opening and pipe of the process. |
| The first opening of a process | After its boundary, it discards one reply lifetime of input before any read is admitted. So does an opening that native reports as handed over from another Flutter engine of the process. |
| Two pipes or buses in one process | One reservation store serves them all. Nothing releases early, so one bus cannot clear another bus's debt. Another Flutter engine has its own store; native names the handoff, and the new owner drains as on a first opening. |
| A write whose outcome is unknown | It is reported unknown, never "not sent". The session ends, and the addressed ECUs are reserved. |
| Less than 1 ms left, or the native cutoff passing before the first transfer | No write, and a typed no-write timeout. Native checks the cutoff again under its permit lock and takes the transfer's budget after that check. A native completion after Dart's cutoff is an unknown outcome, judged on Dart's clock when the completion arrives. |
| A read still queued in Android when its grant is revoked | It is withdrawn under a native write permit, checked immediately before bulk OUT. The withdrawal is confirmed only after any older write in its transfer has settled, and the logger reports its stop after that. After a close, a write already in bulk OUT counts as settled only once its writer has returned or the handle release is confirmed. A stop during the init `AA` withdraws it too. Repeated stops, and the session's retirement or disposal, wait for the same confirmation. If native cannot confirm, the pipe is retired; its closure is published after native answers the release and says whether native confirmed it. |
| Inbound slicing of a large chunk | A read is admitted only after slicing ends. Attribution inside an exchange reads no clock: it uses the reservations held at admission. A window that closes while bytes are still being sliced is incomplete. |

**Assumed never to happen**, until the named row passes:

| Assumption | Row |
|---|---|
| No ECU answer reaches the host more than 5 s after its exchange ended. | B-137-3, B-139-1 |
| This app is the only requester on the bus. | B-137-3, B-139-1 |
| No frame of an earlier opening arrives after a new opening's numbered `atz` and `ata` answers, also across a powered USB re-claim. | B-137-2, B-137-3 |
| No ECU answer reaches the host before the cable's `aro` for its request. | B-137-3 |
| On Android, `write` and `withdrawWrites` reach the native owner in the order sent, and a withdrawal is confirmed within the channel timeout. | B-137-2, B-137-3 |
| Slicing and the platform-channel hop keep up under load, so the cable's ~1.1 KB of unread records never overflows. | B-137-4, B-139-2 |
| Every legislated responder answers mode 09 within the window, with the standard field widths. | V-138-1 |

**Protocol limits.** No software can tell these on this untagged protocol, so the one rule cannot reach them:

- A duplicated final frame may arrive after the next request of the same service and reply width was sent. It is taken as that request's answer. No history is kept for it.

### 2.5 Programming: architecture and simulator now, no wire backend

The programming workflow is built as a state machine (`lib/ecu_studio/flash/`) over a backend seam that is private to its library (`_ProgrammingBackend` in `simulation/simulated_backend.dart`); the only class that implements it is the final `SimulatedBackend`. **The only backend in this repository is a simulated ECU.** No production code path constructs a backend that can reach an adapter, so "zero programming bytes in a production build" is a property of what is compiled in, not of a flag. The simulator screen runs its rehearsals under two operations of their own, `simulatedBackup` and `simulatedProgram`, which never touch the wire, never write flash and are never listed among the real operations on the hub.

Not implemented, on purpose:

- the security-access exchange for the first target ECU,
- the erase, write and verify wire sequences,
- a readback of flash memory from a real ECU (on this ECU family the readback is reached through the same programming session, see ledger F-03).

The app stores a synthetic journal and a checkpoint of the interrupted model in Application Support. A provisioning marker distinguishes lost history from first use. A force-stop can leave the outcome unknown. Relaunch restores observation only. A demonstrated simulated recipe must be applied explicitly and observed again to resolve the journal. A hide or pause during programming stops before the next step and records recovery required. The profile has no recipe for that interruption. Confirming **Archive simulated history and start over** preserves the unresolved history and creates a fresh rehearsal. The screen explains a refused start. The running-clock regression checks that a fresh observation permits a simulated programming start and a future-dated one still blocks it.

These wire operations wait for the bench and recovery gates (#143, #144) and the human approvals in #22 and #145. The reasons are in §4.

### 2.6 Profiles grant operations one by one, and never by pattern

An ECU profile describes one exact tuple and grants each of the six real operations separately (`EcuStudioOperation`; the enum's two further values, `simulatedBackup` and `simulatedProgram`, exist only for the simulator and carry no wire or flash effect), each with its own qualification tier. The tier scale is the existing `EvidenceQualificationTier`; no second scale is defined. Calibration ids match exactly; wildcards and prefixes are rejected at parse time. A calibration id match is a candidate, not an identification: hardware, market, year and transmission are not observable over service 09. An unknown ECU keeps generic reads.

Read-only SSM logging requires a complete, consistent identity from the current connection. An unknown ECU can retain bounded diagnostics (#146) because the logger resolves each selected signal against its reviewed definition and the ECU's SSM ID, and the link admits only the selected physical target and addresses (#139). A matching profile must grant enhanced logging at its required tier. Ambiguity, revocation, or loss of the current identity or registry closes the gate. The hub, probe and logger start share the decision. A lost identity, link or permission to log stops the run and withdraws its address grant. Only the flagged Android rig build can select **Simulated OpenPort (network)**. The rig network adapter labels its peer as simulated and uses only the synthetic reference profile for matching. Its identity can support generic reads and enhanced logging. Rig CSV filenames carry `simulated-rig-network` and the first line identifies the network simulator, even when the optional ECU ID is omitted. Backup, bench programming and vehicle programming still require a live vehicle identity and their existing grants.

### 2.7 ROM files are user data, never bundled

Users supply their own ROM, ECU definition and logger definition. The development oracle compiles and runs pinned RomRaider against generated images and separately checked-out community definitions. No community definition, real ROM or upstream program is distributed with the app.

The offline workspace can recompute every supported checksum table declared by a matched RomRaider definition, including a `Switch` whose name begins with `checksum fix` (case-insensitive). On generated images with the TD-D ZA1JA01N and ZA1J700K definitions, RomRaider validated both rewritten tables. A declaration inherited only from the base is insufficient. The tested 16-bit `beforeram` definition decodes at zero RAM offset but supplies no checksum table. Its export carries `checksumsNotUpdated` and a programming-review blocker. The resolver follows RomRaider’s 2D axis replacement and count rules for the tested definitions and refuses conflicting siblings. The matrix records the early-axis count exception. Programming requirements express a single checksum layout, so even the simulator path cannot describe the two-table FA20 check. Every workspace export remains ineligible for programming review.

A ROM save stages the image and manifest, flushes them and publishes each file by rename under the shared export lock. The list checks the pair’s length, digest and declared fill. Mobile users can save either member through a system dialog. Android verifies the destination by read-back, while iOS reports handover. Desktop users access the Documents export folder. Shared-folder races, provider behavior and picker-copy retention are detailed in the [qualification matrix](../ecu-studio/qualification-matrix.md).

### 2.8 Verification record

The [qualification matrix](../ecu-studio/qualification-matrix.md) distinguishes the protocol oracle, the bisak scenario harness, the RomRaider oracle and guard mutations from the S21+ rig runs. Neither level qualifies an OpenPort or ECU.

**OpenPort link.** Five rounds of independent Codex review culminated in this full-review verdict (`r11-delta-round4/RESULT.md`):

> HOLD — A broadcast identity read can hide a conflicting VIN and report a complete result. Android can also confirm withdrawal before an old USB write starts its transfer.

The final pass fixed six rows, classified the late duplicate as a protocol limit, and assigned the remaining timing assumptions to hardware qualification. The subsequent blocker-only check against §2.4a (`r13-link-final/RESULT.md`) returned:

> BLOCKERS INSIDE THE MODEL

All eight findings were fixed with regression tests in A-openport, “Post-review fixes (r13)”. That frozen revision received no further independent review.

**ROM export/save.** The final check (`r13b-rom-export-final/RESULT.md`) returned:

> BLOCKERS

FIX-U-ROM round 3 records tested changes to V5 (validate and return the same buffers), V1 (untouched destination) and V2 (access check before rename or handover). No independent re-review followed. The matrix lists the remaining frozen limits.

**Logger/simulator.** RV-3-sim-log-final recorded:

> **NO BLOCKER.**

D1, a simulated supply drop with no way forward, was fixed afterwards. The fix-sl-3 sweep covered 49 fault selections and 180 restart paths in total, without a further independent review. DEV-1 round 2b separately records the on-phone pause behavior of the in-app model.

---

## 3. Module map

| Path | Owns | Issue |
|---|---|---|
| `lib/ecu_studio/core/` | Operation enum, address intervals, the byte-pipe interface, SHA-256 helper | #136 |
| `lib/ecu_studio/openport/` | Wire codec, adapter session, `OpenPortDiagnosticLink` | #137 |
| `android/app/src/main/kotlin/.../usb/` | USB device ownership, permission, read loop, single-transfer writes | #137 |
| `lib/ecu_studio/identity/` | Service 09 decoding, identity snapshot, profile schema and registry, eligibility | #138, #146 |
| `lib/ecu_studio/ssm/` | SSM read codec, logger definitions, bounded logger, CSV | #139 |
| `lib/ecu_studio/rom/image/` | ROM image, backup manifest with byte coverage, comparison, checksum table | #140, #141 |
| `lib/ecu_studio/rom/definition/` | Definition XML, inheritance, scaling expressions, table decode/encode | #141 |
| `lib/ecu_studio/flash/` | Workflow state machine, backend interface, simulated ECU, journal, fault oracle | #142, #144 |
| `lib/state/ecu_studio/`, `lib/ui/screens/ecu_studio/` | Riverpod controllers and screens | all |

The engine owns wire and file formats, including the rig-origin CSV marker. Riverpod controllers and the localized screens present the results.

Nothing under `lib/obd/` is changed.

---

## 4. Why programming stops at the simulator

1. **The project's own rule.** #22: "Missing evidence means disabled, not a warning-checkbox override." #135: "No live flash capability in production until independently qualified exact tuple and human-reviewed #22 approval." There is no qualified tuple.
2. **No OpenPort or ECU was connected.** The upstream description of the first target's programming flow (ledger F-03) is one project's implementation. Shipping an untested port of an erase/write sequence is the outcome CONTRIBUTING.md warns about: a plausible wrong byte is worse than no byte, and here the cost of a wrong byte is an ECU.
3. **Recovery is unproven.** #144 blocks direct flashing until a recovery path has been demonstrated on a sacrificial ECU. None has.
4. **Security access needs a decision by a person.** Entering a programming session on this ECU family means answering a seed with a key computed from tables embedded in the tool (ledger F-03). #142 excludes "generic security access or forced unlock"; whether the owner-authorised, single-profile case is acceptable to ship is a rights and policy question recorded as open in the ledger, not one this record settles.

What is delivered instead is everything around that gap: the state machine with every uncertain state named, the simulated ECU with a fault matrix, the image and checksum tooling, and the eligibility rules that keep the gap closed until evidence exists.

---

## 5. Corrections to the research in #135

| Research statement | What the cited sources show | Status |
|---|---|---|
| A flash read "may require ... temporary RAM-resident code". | The one open implementation for this MCU family uploads no kernel. After security access it issues a jump to code already in the ECU and reads or writes through it (ledger F-03). | Source claim, not verified on hardware |
| Endpoint and descriptor details are candidates. | Confirmed on a physical cable by an upstream project: `0403:cc4d`, CDC data interface, bulk OUT `0x02`, bulk IN `0x82`, 64-byte packets (ledger S-01). | Upstream-measured, not measured here |
| Variants `CC4B` / `CC4C` unconfirmed. | `CC4B` is the bootloader after a firmware-update command; `CC4C` is reported for a cable with a microSD card inserted, with no serial link (ledger S-01). The app matches neither. | Upstream-reported |
| A simplified `ar`/len/timestamp frame layout. | The frame has a status byte whose bits mark start, end, loopback, transmit indication and 29-bit ids; long replies arrive in chunks that each repeat the CAN id (ledger S-01). | Upstream-measured |
| 1,310,720-byte image, 32 KiB prefix. | The open implementation's block table is `0x0000..0x8000`, `0x8000 + 0x137F00`, `0x13FF00 + 0x100`, total 1,280 KiB (ledger F-02). Which bytes a readback really returns is not established. | Source claim |
| 100 Hz logging, 45-52 s flash. | No measurement exists in any cited source for this ECU with this adapter on Android. | **NOT MEASURED** |

---

## 6. Capability and safety boundary

- A connected OpenPort does not imply that any ECU command is available or safe.
- An identified calibration id does not identify hardware, stock condition or tune vendor.
- A matching checksum establishes agreement between the checked bytes and the stored value under that convention. It establishes neither authenticity nor safe or lawful use.
- A ROM file exported by a desktop tool may contain bytes that were never read from the ECU. The manifest can record declared coverage or mark provenance unknown. Importing even a matching manifest cannot establish that this app performed a device readback.
- The simulator identifies its results as simulated in the UI and journal. A synthetic result cannot satisfy a live gate.
- This record grants no emissions, safety, immobiliser or security-bypass function, and none is implemented.

---

## 7. Rollback and compatibility

ECU Studio has its own routes, an opt-in preference, native USB and Android document channels, ROM and CSV exports, and local simulator history. The existing ELM dashboard and recorder keep their own transport and formats. Switching Studio off closes its session. Previously saved files and simulator history remain subject to the retention rules in the [user guide](../ecu-studio/user-guide.md#files-and-how-to-delete-them).

---

## 8. Revisit triggers

1. A measured bottleneck at the platform-channel hop (§2.2).
2. Bench evidence for the first target tuple under #143, which reopens §2.5.
3. A reviewed extension of the `lib/obd/` allowlist to let dashboard and recorder consume a non-ELM link (§2.3).
4. A licence change or a rights finding for any source in the ledger.
