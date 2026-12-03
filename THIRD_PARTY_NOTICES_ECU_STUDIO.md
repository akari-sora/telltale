# ECU Studio third-party notices

ECU Studio adapts protocol knowledge, algorithms and test bytes from the open
source projects below. No upstream file is copied whole, and no upstream
binary, kernel, ROM image or definition file is bundled. Source comments and
the pins below identify the adapted material.

Telltale is distributed under the GNU General Public License version 3 (the
in-app licence entry appends the full text from `assets/licenses/GPL-3.0.txt`). The sources below are GPL-3.0-or-later,
GPL-3.0 or GPL-2.0-or-later; Telltale uses each under GPL version 3.

Telltale claims no upstream review, endorsement or testing. "Tactrix" and
"OpenPort" name the target hardware.

## openport-j2534

- Repository: https://github.com/bisak/openport-j2534
- Pinned commit: `343fc1b56691c7a28d098c065386459676ab68a0`
- Copyright 2026 Biser Atanasov. Licensed under the GNU General Public
  License, version 3 or (at your option) any later version.
- Used for: the OpenPort 2.0 USB wire protocol as documented in
  `docs/PROTOCOL.md`, and literal frames from `tests/unit/test_frames.c` and
  `tests/unit/test_golden.c` reproduced as test fixtures. Development tools run
  the pinned upstream cable simulator as a peer, including for the Android
  network rig. The app does not include that simulator.

## FastECU

- Repository: https://github.com/miikasyvanen/FastECU
- Pinned commit: `7361fafc6583ed0772b2c8e5b3a10bcbad09d590`
- Copyright the FastECU authors. Licensed under the GNU General Public
  License version 3 unless otherwise specified (`README.md`).
- Used for: the Subaru/Denso checksum table algorithm
  (`modules/checksum/checksum_ecu_subaru_denso_sh7xxx.cpp`) and the SH72531
  flash block geometry (`kernelmemorymodels.h`). Its security-access and
  flash-programming sequences are not used.

## RomRaider

- Repository: https://github.com/RomRaider/RomRaider
- Pinned commit: `9ee89f863c653105c673c694216128b8a426c352`
- Copyright (C) 2006 onwards RomRaider.com. Licensed under the GNU General
  Public License version 2 or (at your option) any later version.
- Used for: ROM definition and logger definition XML semantics, table
  orientation and scaling rules, and the SSM-over-CAN read request layout
  (`src/main/java/com/romraider/io/protocol/ssm/iso15765/SSMProtocol.java`).
- The development oracle compiles and runs the pinned RomRaider code on
  generated images. It reads TD-D/SubaruDefs and callistoprime/brz-defs XML
  from separate checkouts and makes a temporary derivative of one TD-D file.
  RomRaider binaries, community definitions and that derivative are not
  distributed. See the [source ledger](docs/ecu-studio/source-ledger.md).

## tuneforge

- Repository: https://github.com/firefighter-19/tuneforge
- Pinned commit: `2c384000883c9ec84e8834e1973208faa2616b30`
- Copyright the tuneforge contributors. Licensed under the GNU General Public
  License version 2 or (at your option) any later version (`Cargo.toml`).
- Used for: a second, independent reading of definition and checksum rules
  (`crates/tuneforge-defs`, `crates/tuneforge-rom`). Its kernel crate is not
  used.
