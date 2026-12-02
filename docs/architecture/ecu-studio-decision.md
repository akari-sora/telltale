# Architecture Decision Record: ECU Studio

- **Status**: Accepted for software development. No live ECU programming capability is adopted.
- **Parent Issue**: [#135](https://gitlab.com/aa22396584/telltale/-/work_items/135); this record is the deliverable of [#136](https://gitlab.com/aa22396584/telltale/-/work_items/136)
- **Software Baseline**: `cd125d67` (main, 2026-12-02): `flutter analyze` 0 issues, `flutter test` 4627 passed / 23 skipped, `python3 -m unittest discover -s test/tool` exit 0
- **Date**: 2026-12-02
- **Scope**: Where ECU Studio code lives, how a Tactrix OpenPort 2.0 reaches the app without root or a PC, which existing contracts it reuses, and where the line for ECU programming is drawn. Source and licence evidence is in [the source ledger](../ecu-studio/source-ledger.md). What has and has not been run is in [the qualification matrix](../ecu-studio/qualification-matrix.md).

Every number in this record that was not measured in this repository is marked **NOT MEASURED**. No adapter, ECU or vehicle was connected while this record was written.

---

## 1. Context

Telltale reads vehicles through ELM327-style adapters. One controller, `ObdSession`, owns the whole chain: transport, `Elm327Client`, `PollingEngine` (`lib/state/obd_session.dart`). Issue #9 put a typed boundary above it, `DiagnosticLink` (`lib/diagnostics/diagnostic_link.dart`), with one implementation, `Elm327DiagnosticLink`.

The epic asks for a second kind of adapter (OpenPort 2.0 over Android USB Host), exact ECU identification, enhanced logging, ROM backup, an offline ROM editor, and a programming workflow that is simulated first and qualified on hardware later. The first target is the first-generation Toyota GT86 / Subaru BRZ / Scion FR-S engine ECU.

Facts about the repository that constrain the design:

| Fact | Where |
|---|---|
| Every connection becomes `Elm327Client(transport, ...)`; `PollingEngine` requires an `Elm327Client`. | `lib/state/obd_session.dart`, `lib/obd/polling_engine.dart` |
| A CAN I/O contract exists (`CanPduBackend`, `CanIoCoordinator`) with no implementation in `lib/`. It admits only UDS `22`, `19 02`, `19 0A`. | `lib/diagnostics/can/` |
| `OperationRisk.program` exists. Its authorisation flag `programRecipeAuthorized` is never set to true anywhere in `lib/`. | `lib/diagnostics/availability.dart` |
| A capability marked `stateChange` or `program` can never be `usable` in the published capability list. | `tool/workshop/validate_capabilities.py` |
| Changes under `lib/obd/` are limited to an explicit allowlist. | `test/tool/test_car_hardware_contract.py` (AA05-35) |
| Every file under `lib/` is digest-bound in the privacy audit receipt. | `docs/privacy/sdk-audit-receipt.json` |
| There is no USB code, permission or dependency anywhere in the Android project. | `android/` |

---

## 2. Decisions

### 2.1 OpenPort is a second `DiagnosticLink`, not a second ELM transport

**Adopted.** `OpenPortDiagnosticLink` implements the existing `DiagnosticLink`. Identity reading, enhanced logging and the read side of ROM tooling are written against `DiagnosticLink`, so they also work over the existing ELM327 link wherever the request is one ELM can carry.

**Rejected: adding OpenPort as an `ObdTransport` under `Elm327Client`.** The OpenPort wire protocol is a numbered ASCII command line with interleaved binary frames; it is not ELM AT commands, and `Elm327Client` would have to pretend it is. #137 forbids exactly this.

**Rejected: implementing the existing `CanPduBackend` for OpenPort in this slice.** That contract is deliberately limited to three UDS read shapes for the SocketCAN lane (#14). ECU Studio needs J1979 service 09 and Subaru SSM address reads, which that contract refuses by design. Widening it would change #14's reviewed boundary. If #14 later needs an OpenPort backend, the adapter session (§2.3) is the place to add one.

### 2.2 Protocol in Dart, USB in a thin Kotlin byte owner

Three layouts were compared.

| Layout | Protocol code | Reuse on desktop | Native surface to review | Per-frame cost |
|---|---|---|---|---|
| **A. Kotlin USB byte pipe + Dart protocol (adopted)** | Dart, tested by `flutter test` | The same Dart code can sit on a serial node on macOS/Linux/Windows | One class that owns the device and moves bytes | One platform-channel hop per batch of USB packets. **NOT MEASURED.** |
| B. Kotlin USB + Kotlin protocol, Pigeon to Dart | Kotlin, JVM unit tests | None | Whole driver | No hop for framing. **NOT MEASURED.** |
| C. Rust or C core through JNI/FFI | Rust/C | Yes | Toolchain, NDK build, FFI bindings | Lowest in theory. **NOT MEASURED.** |

A is adopted because it adds the least new machinery to a codebase whose diagnostic stack, tests and gates are all Dart, and because nothing measured says the platform-channel hop is a problem. The existing ADR for #9 reached the same conclusion for ELM for the same reason.

What the Kotlin side must still do itself, because Dart cannot do it late:

1. **Keep reads continuously posted on its own thread.** The cable holds about 1.1 KB of unread records and then drops CAN frames without marking the loss (upstream measurement, see ledger S-01). A Dart isolate that is busy for a frame must not be able to cause that.
2. **Write a command line and its payload as one transfer.** A payload that follows its line by about 15 ms is rejected (S-01).
3. **Report exactly what happened to a write**: nothing left, all left, or unknown.

**Revisit trigger:** a measured frame loss or latency problem at the platform-channel hop on an identified phone. The first fallback is moving only the inbound frame splitter into Kotlin (layout B for receive), not a rewrite.

**No USB serial library is added.** `usb-serial-for-android` (MIT) is the right tool for #54, where the adapter may be any of several UART bridge chips. The OpenPort needs none of that: upstream drives it by claiming the CDC data interface and using its two bulk endpoints, with no CDC control request (S-01, `src/op_usb.c`). Matching is by vendor id, product id **and** interface/endpoint shape, so the FTDI vendor id `0x0403` alone never selects a driver.

### 2.3 One adapter session at a time

`ObdSession` stays the single owner of ELM connections. ECU Studio's OpenPort session is a peer for a physically different adapter, and the two are mutually exclusive: ECU Studio refuses to open an OpenPort while an ELM session is connected. A car has one diagnostic connector, and two testers on one bus is the multi-tester hazard the existing ownership rules exist to prevent.

This is the one place where ECU Studio does not yet plug into the existing chain, and it has a cost that is stated in the qualification matrix: OpenPort signals do not appear on the existing dashboard and are not written by the existing telemetry recorder in this slice. Doing that properly means letting `PollingEngine` or a sibling drive a non-ELM link and letting a `Pid` carry a non-J1979 request, both of which live under `lib/obd/` and need the AA05-35 allowlist extended in a reviewed change. It was not done by building a second dashboard or recorder beside the first.

### 2.4 The link is not a raw-transmit console

`OpenPortDiagnosticLink` checks every request against a closed list before any byte is written: J1979 read services, UDS `22` / `19 02` / `19 0A`, and Subaru SSM `AA` and `A8`. Session control, security access, download, transfer, routine control, write and reset services are refused inside the link. The adapter command builder can emit only an allowlisted set of adapter verbs; the bootloader verb, pin-voltage output and periodic messages cannot be expressed.

### 2.5 Programming: architecture and simulator now, no wire backend

The programming workflow is built as a state machine (`lib/ecu_studio/flash/`) that talks to a `ProgrammingBackend` interface. **The only backend in this repository is a simulated ECU.** No production code path constructs a backend that can reach an adapter, so "zero programming bytes in a production build" is a property of what is compiled in, not of a flag.

Not implemented, on purpose:

- the security-access exchange for the first target ECU,
- the erase, write and verify wire sequences,
- a readback of flash memory from a real ECU (on this ECU family the readback is reached through the same programming session, see ledger F-03).

These wait for the bench and recovery gates (#143, #144) and the human approvals in #22 and #145. The reasons are in §4.

### 2.6 Profiles grant operations one by one, and never by pattern

An ECU profile describes one exact tuple and grants each of six operations separately (`EcuStudioOperation`), each with its own qualification tier. The tier scale is the existing `EvidenceQualificationTier`; no second scale is defined. Calibration ids match exactly; wildcards and prefixes are rejected at parse time. A calibration id match is a candidate, not an identification: hardware, market, year and transmission are not observable over service 09. An unknown ECU keeps generic reads.

### 2.7 ROM files are user data, never bundled

The app ships no ROM image, no ECU definition file and no logger definition. Users import their own. The reasons are in the ledger: the two definition repositories named in #135 carry no licence, and ROM images are the manufacturer's software.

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
| `lib/state/ecu_studio_*.dart`, `lib/ui/screens/ecu_studio/` | Riverpod controllers and screens | all |

Everything under `lib/ecu_studio/` is engine code: no Flutter UI imports and no user-facing sentences, the same rule `lib/obd` and `lib/diagnostics` follow.

Nothing under `lib/obd/` is changed.

---

## 4. Why programming stops at the simulator

1. **The project's own rule.** #22: "Missing evidence means disabled, not a warning-checkbox override." #135: "No live flash capability in production until independently qualified exact tuple and human-reviewed #22 approval." There is no qualified tuple.
2. **Nothing here has touched hardware.** The upstream description of the first target's programming flow (ledger F-03) is one project's implementation. Shipping an untested port of an erase/write sequence is the outcome CONTRIBUTING.md warns about: a plausible wrong byte is worse than no byte, and here the cost of a wrong byte is an ECU.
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
- A valid ROM checksum means the file is internally consistent. It does not mean the file is safe, authentic or legal to use.
- A ROM file exported by a desktop tool may contain bytes that were never read from the ECU. The backup manifest records which bytes those are and can never mark such a file as a complete device readback.
- The simulator's results are labelled as simulated everywhere they are shown or stored and can never satisfy a live gate.
- This record grants no emissions, safety, immobiliser or security-bypass function, and none is implemented.

---

## 7. Rollback and compatibility

ECU Studio is additive. It adds files under new directories, two direct dependencies that were already locked transitively (`crypto`, `xml`), one optional `uses-feature` and one screen reached from Settings. It changes no existing transport, no persisted setting and no export format. Removing it means deleting those directories, the route and the manifest entry.

---

## 8. Revisit triggers

1. A measured bottleneck at the platform-channel hop (§2.2).
2. Bench evidence for the first target tuple under #143, which reopens §2.5.
3. A reviewed extension of the `lib/obd/` allowlist to let dashboard and recorder consume a non-ELM link (§2.3).
4. A licence change or a rights finding for any source in the ledger.
