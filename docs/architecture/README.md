# Architecture overview

A map of the source tree for someone opening the repository for the first
time: which directory owns what, how a reading travels from the adapter to the
screen, and where each rule that shapes the code is written down. It describes
the layout of the code. It is not evidence that any adapter, vehicle or
platform works; that lives under [verification](../verification/test-evidence.md).

The decision records in this folder go deeper on three areas:

- [ELM session pipeline](elm-session-pipeline.md) — how the ELM327 client
  decides a reply is complete, and why an earlier shape dropped healthy links.
- [DiagnosticLink decision](diagnostic-link-decision.md) — the boundary between
  diagnostic operations and the adapter, and why the ELM-backed stack stays
  in-process Dart.
- [ECU Studio decision](ecu-studio-decision.md) — the OpenPort 2.0 fault model
  and what ECU Studio may and may not do.

## One reading, from the socket to the screen

```text
adapter ──bytes──▶ ObdTransport ──▶ Elm327Client ──▶ PollingEngine ──▶ ObdSession (Riverpod) ──▶ screens
                   lib/obd/         lib/obd/          lib/obd/          lib/state/                lib/ui/
                   transport/       elm327_client     polling_engine    obd_session
                        │                │                                   │
                        └──── Transcript (raw bytes, lib/obd/transcript) ────┘──▶ car / HUD / recorder
```

1. **Transport** (`lib/obd/transport/`). Bluetooth Classic, Bluetooth LE,
   Wi-Fi TCP and the built-in Demo simulator all implement `ObdTransport`.
   A transport moves bytes and reports link failures; it knows nothing about
   ELM327.
2. **ELM327 client** (`lib/obd/elm327_client.dart`). Owns everything above the
   byte link: the AT handshake, prompt framing, the adapter error matrix,
   multi-frame reassembly and the stall watchdog. The adapter is half-duplex,
   so commands are serialised; one is in flight at a time.
3. **Polling engine** (`lib/obd/polling_engine.dart`). Takes the
   highest-priority batch from the scheduler, sends it, splits the reply into
   per-PID slices, evaluates each formula and publishes a snapshot. A PID the
   vehicle rejects is struck off so the loop stops paying for it.
4. **Session state** (`lib/state/obd_session.dart`). One controller owns the
   whole chain — transport, client and engine — because their lifetimes are
   identical. Screens read it through Riverpod providers.
5. **Consumers.** The phone and desktop screens (`lib/ui/`), the Android Auto
   and Android Automotive projection (`lib/car/`), the HUD (`lib/hud/`) and
   the telemetry recorder (`lib/telemetry/`) all read the same session state.
   None of them talks to the adapter directly.

The **transcript** (`lib/obd/transcript.dart`) is recorded at the transport
boundary, before parsing, so that when the parser is the thing that is wrong
the record still shows what the adapter actually sent.

## Source tree

### `lib/`

| Directory | What it owns |
|---|---|
| `lib/obd/` | The OBD-II stack: transports, the ELM327 client, ISO-TP reassembly, CAN addressing, the polling engine, PID definitions and the formula engine (`pid/`), fault-code decoding (`dtc/`), freeze frame, readiness, Mode 06 (`mode06/`), derived physics (`physics/`), powertrain-battery profiles (`powertrain_battery/`), the vehicle catalogs (`vehicle_catalog/`) and the transcript. No Flutter widgets. |
| `lib/diagnostics/` | `DiagnosticLink`, the boundary diagnostic operations are written against, its ELM327 implementation, connection-layer reporting, UDS codecs and the transaction engine (`uds/`), raw CAN contracts (`can/`) and the workshop service recipes (`service_recipes/`). |
| `lib/state/` | Riverpod controllers: the connection lifecycle (`obd_session.dart`), fault-code scan results held for the life of a connection (`dtc_scan.dart`), the PID registry, settings, telemetry recording and trends, sharing, and the locks that stop two operations using the adapter or a file at once. |
| `lib/ui/` | Screens (`screens/connect`, `dashboard`, `dtc`, `performance`, `pids`, `settings`, `telemetry`, `hud`, `workshop`, `ecu_studio`), shared widgets and gauges (`widgets/`), the adaptive layout helpers (`adaptive/`), the app shell (`shell.dart`) and the Wear OS shell (`wear/`). |
| `lib/car/` | The Android Auto and Android Automotive projection: turns session state into the frames and fault-code reports the native car app displays. The native side is `android/car-core` and `android/automotive`. |
| `lib/hud/` | The head-up display mode: frame projection, render throttling and the display session. |
| `lib/telemetry/` | Recorded telemetry sessions: the on-disk format, writer, reader, store, exporter and timeline downsampling. The format is specified in [telemetry-session-format.md](../telemetry-session-format.md). |
| `lib/trips/` | Trip accumulation from live telemetry. |
| `lib/ecu_studio/` | ECU Studio: the OpenPort 2.0 adapter, ECU identity, SSM logging, ROM images and definitions, and the programming state machine with its simulated backend. See the [user guide](../ecu-studio/user-guide.md) and the [qualification matrix](../ecu-studio/qualification-matrix.md) for what has been exercised. |
| `lib/core/` | Platform seams and shared helpers with no OBD knowledge: the serial and Wi-Fi routing platform channels, sharing and storage, field-evidence text, licences, themes and the affiliate disclosure data. |
| `lib/l10n/` | The ARB files for every interface language and the locale-resolution code. `app_en.arb` is the template (`l10n.yaml`); `generated/` is checked in. Working rules are in [i18n/README.md](../i18n/README.md). |
| `lib/app.dart`, `lib/main.dart` | Startup, the router and the root widget. |

### Outside `lib/`

| Path | What it holds |
|---|---|
| `test/` | Unit and widget tests, the external oracles (`emulator_integration_test.dart` against Ircama's ELM327-emulator, `chaos_oracle_test.dart`) and the documentation contracts that pin wording in the READMEs and guides. `test/tool/` holds the Python tests the gate runs. |
| `integration_test/` | Journeys that need a device, an emulator or one of the rigs. |
| `tool/` | Rigs and scripts: the BLE and OBD test rigs, the field Bluetooth verifier, CI entry points (`tool/ci/`), catalog updaters, packaging and release scripts, and the documentation link checker (`tool/docs/`). Each rig has its own README. |
| `android/` | The Android host: `app` (the phone app, with Wear OS, field and rig source sets), `car-core` (the Android for Cars screens, with its own JVM tests) and `automotive`. |
| `ios/`, `macos/`, `linux/`, `windows/` | The other platform hosts. What each one can do is in [platform-support.md](../platform-support.md). |
| `pigeons/` | The typed platform-channel definitions for the car projection. |
| `assets/` | Fonts, icons, licences, the powertrain-battery catalog, service recipes and the vehicle catalogs. |
| `docs/` | This documentation. The index is [docs/README.md](../README.md). |
| `store/`, `fastlane/` | Store listing text and metadata. |

## Rules the code is built around

These are stated in full where they are enforced; this is only where to look.

- **A reading that cannot be justified is not shown.** A plausible wrong
  number is worse than no number, so a value that could not be read or decoded
  is reported as unknown rather than filled with a default. See
  [CONTRIBUTING.md](../../CONTRIBUTING.md).
- **Silence is not a clean result.** A controller that did not answer has not
  reported "no fault codes". `lib/state/dtc_scan.dart` keeps "answered with
  no codes", "answered in part" and "nobody answered" apart, and the
  fault-code screen words each one differently.
- **A result never outlives its connection.** Scan results and live values are
  cleared the moment the session stops being connected, so a verdict about one
  vehicle is never shown against the next.
- **A clear command is sent once.** Repeating a global clear resets emissions
  readiness on controllers that already cleared, so an unconfirmed clear leads
  to a rescan, never to a second send.
- **Evidence is recorded before it is interpreted.** The transcript is taken at
  the transport boundary, and the transport label in its header stays in one
  fixed language so two exports can be compared whatever the phone was set to.
- **User-visible text lives in the ARB files**, and a translation is reviewed
  against the [glossary](../i18n/glossary.md) and the
  [hedge register](../i18n/hedge-register.md) so that a qualifier such as
  "could not be confirmed" is not translated away.

## Where to start for a given change

| You want to change | Start in | Then read |
|---|---|---|
| How a reply from the adapter is framed or timed | `lib/obd/elm327_client.dart` | [ELM session pipeline](elm-session-pipeline.md); run the Ircama oracle and the TCP chaos oracle named in [CONTRIBUTING.md](../../CONTRIBUTING.md) |
| A transport (Classic, BLE, Wi-Fi) | `lib/obd/transport/` | [Test evidence](../verification/test-evidence.md) and the [rig matrix](../verification/rig-matrix.md) |
| A PID or its formula | `lib/obd/pid/` | [Torque PID dialect](../compatibility/torque-pid-dialect.md) |
| Fault-code scanning or clearing | `lib/state/dtc_scan.dart`, `lib/obd/dtc/` | [Protocol deviations](../protocol-deviations.zh-TW.md) |
| A powertrain-battery profile | `lib/obd/powertrain_battery/`, `assets/powertrain_battery/` | [Powertrain battery profiles](../powertrain-battery-profiles.md) |
| A vehicle catalog | `lib/obd/vehicle_catalog/`, `tool/update_*_vehicle_catalog.py` | [Vehicle data sources](../vehicle-data-sources.md) |
| The Android Auto screens | `lib/car/`, `android/car-core/` | [DESIGN.md](../../DESIGN.md) and the `docs/android-auto/` records |
| Any text a user sees | `lib/l10n/app_*.arb` | [Localization working documents](../i18n/README.md) |
