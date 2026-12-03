# Documentation

This index separates instructions from evidence. Verification documents record
what a specific test or review established, with its limits; they are **not**
certifications of an adapter, diagnosis, repair, vehicle, or safety outcome.

## User guides

- [Hardware compatibility](hardware-compatibility.md) — field-observed adapter
  combinations, purchase-link disclosures, and the limits of each observation.
- [Field guide](field-guide.zh-TW.md) — choosing a transport, collecting useful
  evidence, and troubleshooting safely at the vehicle (Traditional Chinese).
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
- [Privacy policy](../PRIVACY.md) — local data, permissions, diagnostic exports,
  and the user-controlled sharing boundary.
- [Changelog](../CHANGELOG.md) — user-visible changes and version history.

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

## Localization

- [Localization working documents](i18n/README.md) — the glossary, the
  do-not-translate list and the hedge register that a translation is reviewed
  against, plus what is checked automatically and what is not.

## Maintainer documents

- [Release guide](maintainers/release.md) — signing, build identities, artifacts,
  release checks, and public-mirror workflow.
- [Contributing guide](../CONTRIBUTING.md) — toolchain, test rules, and pull
  request expectations.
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
