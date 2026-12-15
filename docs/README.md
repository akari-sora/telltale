# Documentation

This index separates instructions from evidence. Verification documents record
what a specific test or review established, with its limits; they are **not**
certifications of an adapter, diagnosis, repair, vehicle, or safety outcome.

## User guides

- [Hardware compatibility](hardware-compatibility.md) — field-observed adapter
  combinations, purchase-link disclosures, and the limits of each observation.
- [Field guide](field-guide.md) and [繁體中文](field-guide.zh-TW.md) — choosing a
  transport, collecting useful evidence, and troubleshooting safely at the vehicle.
- [Free APK Android Auto installation](android-auto/free-apk-installation.md) —
  missing-launcher FAQ, the tested KingInstaller classic method, signature and
  permission precautions, and the limits of the Note9 / 1.0.19 observation
  (English / Traditional Chinese).
- [Powertrain battery profiles](powertrain-battery-profiles.md) — schema-v3
  catalog coverage, installable community and pollable-experimental maps
  labelled unverified, the Mode 21 one-shot laboratory, source and
  installability labels, consent gates, provenance, and physical-validation
  boundaries.
- [ECU Studio user guide](ecu-studio/user-guide.md) and [繁體中文](ecu-studio/user-guide.zh-TW.md) — Android read-only identity and logging, mobile and desktop ROM exports, file retention, and how to resume observation or archive an interrupted simulated run. A Galaxy S21+ exercised simulated data. The physical OpenPort, ECU and vehicle paths await qualification.
- [Platform support](platform-support.md) — what each platform build can do:
  transports, Android Auto, Wear OS, desktop and iOS limits.
- [Wear OS edition](wearos.md) — the standalone watch build, its design
  decisions and its limits (Traditional Chinese).
- [File sharing](file-sharing.md) — how exports are handed to the operating
  system on each platform, and what the receiving app then owns
  (English / Traditional Chinese).
- [Telemetry session format](telemetry-session-format.md) — the recorded
  session file, and the CSV and JSON exports meant for other tools
  (English / Traditional Chinese).
- [Privacy policy](../PRIVACY.md) — local data, permissions, diagnostic exports,
  and the user-controlled sharing boundary.
- [Changelog](../CHANGELOG.md) — user-visible changes and version history.

## Architecture

- [Architecture overview](architecture/README.md) — which directory owns what,
  how a reading travels from the adapter to the screen, and where to start for
  a given change.
- [ELM session pipeline](architecture/elm-session-pipeline.md) — how the ELM327
  client decides a reply is complete.
- [DiagnosticLink decision](architecture/diagnostic-link-decision.md) — the
  boundary between diagnostic operations and the adapter.
- [Design](../DESIGN.md) — the visual design source of truth for the phone app
  and the Android for Cars screens.

## Engineering evidence

- [Test evidence](verification/test-evidence.md) — test layers, external
  oracles, and what each layer can and cannot prove.
- [Verification rig matrix](verification/rig-matrix.md) — every repository rig,
  identified commercial simulator options, protocol coverage, and evidence
  boundaries.
- [Device verification](verification/device-verification.md) — bounded physical
  device, transport, and platform observations.
- [Review log](verification/review-log.md) — consolidated review findings and
  remediation status.
- [ECU Studio decision record](architecture/ecu-studio-decision.md),
  [source ledger](ecu-studio/source-ledger.md) and
  [qualification matrix](ecu-studio/qualification-matrix.md) — the OpenPort
  2.0 fault model, sources and licences, software oracles and independent review verdicts, S21+ rig build results, and the outstanding bench and vehicle checks.
- [ECU profile qualification checklist](ecu-studio/profile-qualification-checklist.md)
  — evidence and approvals for one exact ECU tuple, including which operations
  require a profile grant and when generic reads or bounded logging remain available
  on an unknown ECU. Each step names its matrix rows.
- [Protocol deviations](protocol-deviations.zh-TW.md) — standards research and
  implementation decisions that affect hardware behaviour (Traditional Chinese).
- [Vehicle data sources](vehicle-data-sources.md) — official offline snapshots,
  reproducibility hashes, per-field semantics, market coverage, and known gaps.
- [Torque PID dialect](compatibility/torque-pid-dialect.md) — which wiki
  functions, operators, and columns this formula engine actually implements.
- [Workshop pilot](verification/workshop-pilot.md) — what software tests can
  release and what still waits on field logs.
- [Connection triage for issue 106](verification/issue106-connection-triage.md)
  — the characterised disconnect cases and their fixtures.
- [EEA 2019/631 characterization](catalog/eea-2019-631-characterization.md) —
  the reviewed decision not to bundle a European identity snapshot.
- [Active-test decision](workshop/active-tests/DECISION.md) — the profile
  schema, codecs and capability discovery for workshop service recipes.
- [Provenance and licence inventory](provenance/README.md) — sources, licences
  and admissibility of public, packaged and reference artifacts.
- [Policy and data-flow contract](privacy/policy-data-flow-contract.md) and
  [public artifact boundary](privacy/public-artifact-boundary.md) — what the
  privacy policy claims against what the code does, and what may appear in a
  published artifact.

The dated records beside these files in `verification/` (merge-request
sign-offs, device probes, gate reports) are kept as written. Each describes one
commit on one date; none is a statement about the current build.

### Android Auto and Android Automotive

Status in every record below is the status on its date. Google's category
review is unresolved, and no record establishes behaviour on a physical head
unit or vehicle unless it says so.

- [AA-00 eligibility](android-auto/aa-00-eligibility.md) — scope and the
  isolation contract for the car experience.
- [AA-04 planning and DHU walkthrough](android-auto/aa-04-planning-and-dhu-walkthrough.md)
  and [AA-05 specification](android-auto/aa-05-planning-and-spec.md) — Desktop
  Head Unit walkthrough, Android Automotive integration and alerts
  (Traditional Chinese).
- [AA-06 verification report](android-auto/aa-06-verification-report.md) —
  the Desktop Head Unit end-to-end acceptance record (Traditional Chinese).
- AA-07 — [category fit](android-auto/aa-07/category-fit.md),
  [Play review matrix](android-auto/aa-07/play-review-matrix.md),
  [production promotion plan](android-auto/aa-07/production-promotion-plan.md)
  and [reviewer guide](android-auto/aa-07/reviewer-guide.md).
- [AA-08 specification](android-auto/aa-08-specification.md) and
  [runner evidence boundary](verification/aa08-runner-evidence.md) — the
  driving-safety rules and the layered test gates (specification in
  Traditional Chinese).
- [AA-09 metric graphics](android-auto/aa-09-graphics-verification.md),
  [AA-10 grid dashboard](android-auto/aa-10-grid-dashboard.md) (superseded)
  and [AA-11 pane dashboard](android-auto/aa-11-pane-dashboard.md) — the Home
  screen's history and its current form.

### Head-up display

- [HUD-01 specification](hud/hud-01-specification.md) and
  [Android acceptance evidence](hud/hud01_android_acceptance_evidence.md) —
  the phone HUD foundation and its device record (partly Traditional Chinese).

## Tools and rigs

Each rig states what it exercises and what it cannot establish. The
[rig matrix](verification/rig-matrix.md) compares them.

- [Full gate](../tool/ci/README.md) — the required CI job and how it is run.
- [Public oracle workshop](../tool/workshop/README.md) — the token-free oracle
  matrix for a clean public checkout.
- [OBD TCP chaos rig](../tool/obd_test_rig/README.md) — a proxy that fragments
  replies and injects connection faults in front of an ELM327 emulator.
- [BLE test rig](../tool/ble_test_rig/README.md) — a macOS peripheral that
  bridges a real GATT link to the emulator.
- [Field Bluetooth verification](../tool/field_bt_verify/README.md) — the
  command to run when a physical adapter is within reach of the phone.
- [iOS Simulator Wi-Fi oracle](../tool/ios_wifi_oracle/README.md) — the iOS
  build against the emulator over TCP.
- [Powertrain battery TCP rig](../tool/powertrain_battery_rig/README.md) and
  [powertrain evidence matrix](../tool/powertrain_evidence/README.md) — a
  deterministic simulator for one catalogued profile, and research tooling
  that the app does not read.
- [Telemetry lifecycle rig](../tool/telemetry_lifecycle_rig/README.md) and
  [telemetry memory rig](../tool/telemetry_memory_rig/README.md) — recording
  across Android process death, and memory sampling on a physical phone.
- [i18n verify](../tool/i18n_verify/README.md) — ARB comparison without
  Flutter.
- [Desktop packaging](../tool/packaging/README.md) — unsigned archives for CI
  artifacts and sideloading.
- [Documentation link check](../tool/docs/README.md) — the checker that keeps
  the links in these documents resolving.

## Localization

- [Localization working documents](i18n/README.md) — the glossary, the
  do-not-translate list and the hedge register that a translation is reviewed
  against, plus what is checked automatically and what is not.

## Maintainer documents

- [Release guide](maintainers/release.md) — signing, build identities, artifacts,
  release checks, and public-mirror workflow.
- [Contributing guide](../CONTRIBUTING.md) — where issues and merge requests
  go, toolchain, test rules, and merge request expectations.
- [F-Droid maintainer notes](fdroid.md) — how F-Droid builds from the GitLab
  repository and where its listing material comes from.
- [Store listing material](../store/README.md) — the source of the Google Play
  listing assets (Traditional Chinese).
- [USABILITY-R2 implementation plans](workshop/usability-r2/README.md) — the
  per-issue plans for that work.
- [Remaining human-only steps](maintainers/remaining-human.md) — a snapshot
  dated 2026-09-06; check it against the release guide before relying on it.
- [Security policy](../SECURITY.md) — private vulnerability reporting and
  sensitive-data handling.
- [Code of Conduct](../CODE_OF_CONDUCT.md) — participation and reporting rules.

## Historical reviews

These snapshots preserve review context; use the current review log for present
status.

- [Round 4](verification/history/review-round-4.md)
- [Round 5](verification/history/review-round-5.md)
- [Round 6](verification/history/review-round-6.md)
- [Round 7](verification/history/review-round-7.md)
