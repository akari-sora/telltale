# ECU Studio source, licence and claim ledger

Deliverable of [#136](https://gitlab.com/aa22396584/telltale/-/work_items/136). Reviewed 2026-12-02 against the commits pinned below. Telltale is GPL-3.0-or-later (`LICENSE`).

This is an engineering record, not legal advice. A licence file in a repository states the terms its author offers; it does not prove the author had the right to publish everything in it. Where that matters it is said in the row.

**How to reproduce a row:** `git clone <url> && git -C <dir> checkout <commit>`, then open the cited path. Nothing from these repositories is vendored into Telltale.

## 1. Sources

Status words: **adopted** (logic or fixtures adapted, with attribution in the file that uses them), **reference** (read for facts, nothing copied), **excluded** (must not be copied or bundled).

| Id | Repository | Commit | Licence as found | Status | Used for |
|---|---|---|---|---|---|
| S-01 | [bisak/openport-j2534](https://github.com/bisak/openport-j2534) | `343fc1b56691c7a28d098c065386459676ab68a0` | GPL-3.0-or-later (`LICENSE`, `NOTICE`, SPDX headers) | adopted | OpenPort wire protocol (`docs/PROTOCOL.md`), literal test frames (`tests/unit/test_frames.c`, `test_golden.c`), fuzz corpus, the cable simulator as an independent peer |
| S-02 | [roffe/libj2534_openport2](https://github.com/roffe/libj2534_openport2) | `c3afa71636e0d3694d0e2387ed050a48eefd4e49` | Apache-2.0 (`LICENSE`, `NOTICE`) | reference | Cross-check of command grammar (`RE_NOTES.md`). Where it disagrees with S-01, S-01's measured reading is used (S-01 `docs/PROTOCOL.md` §13 lists the disagreements) |
| S-03 | [miikasyvanen/FastECU](https://github.com/miikasyvanen/FastECU) | `7361fafc6583ed0772b2c8e5b3a10bcbad09d590` | GPL-3.0 (`LICENSE`; `README.md:22` "unless otherwise specified") | adopted in part | Checksum table algorithm (`modules/checksum/checksum_ecu_subaru_denso_sh7xxx.cpp`), SH72531 block geometry (`kernelmemorymodels.h:226-230,578`). Its security-access and flash sequences are **excluded** (§3) |
| S-04 | [RomRaider/RomRaider](https://github.com/RomRaider/RomRaider) | `9ee89f863c653105c673c694216128b8a426c352` | GPL-2.0-or-later (per-file headers; `license.txt`) | adopted in part | Definition XML semantics, table orientation and scaling rules, SSM-over-CAN request layout (`src/main/java/com/romraider/io/protocol/ssm/iso15765/SSMProtocol.java`) |
| S-05 | [firefighter-19/tuneforge](https://github.com/firefighter-19/tuneforge) | `2c384000883c9ec84e8834e1973208faa2616b30` | GPL-2.0-or-later (`Cargo.toml:22`, `LICENSE`); kernel crate GPL-3.0-or-later | adopted in part | Second, independent reading of definitions and checksums (`crates/tuneforge-defs`, `crates/tuneforge-rom`). Its `tuneforge-kernel` crate is **excluded** (§3) |
| S-06 | [fenugrec/npkern](https://github.com/fenugrec/npkern), [rimwall/npkern](https://github.com/rimwall/npkern) | `00c0415f72badb46c7dc4b96314c5a9ffad72d0c`, `cfcb337c9e5e27ad542dd129b382028407f16baa` | GPL-3.0 (`COPYING.txt`) | reference | Background only. These kernels target SH705x; the first target here is SH72531 and S-03 uploads no kernel for it (F-03) |
| S-07 | [mik3y/usb-serial-for-android](https://github.com/mik3y/usb-serial-for-android) | `18be5076eac9609e05fc6f8eb8364c4c97a34695` | MIT (`LICENSE.txt`) | reference | Not added. Its `UsbId.java:19` maps vendor `0x0403` to FTDI; ECU Studio matches the OpenPort by product id and interface shape instead (ADR §2.2). Remains the candidate for #54 |
| S-08 | [MCU-Innovations/opta-j2534-rs](https://github.com/MCU-Innovations/opta-j2534-rs) | `97745698a8acafd055288a842c07b5b15ab0709f` | **No licence file, no `license` key in any `Cargo.toml`** | excluded | Nothing. S-01 cites it as agreeing on status bits; that agreement is taken from S-01 |
| S-09 | [dschultzca/j2534](https://github.com/dschultzca/j2534) | `678252bbd0492f48df5e2d94e89cb5485b76d02f` | No licence file. A source comment says "free to use this software for any purpose, but please keep acknowledge where it came from" (`j2534/j2534.c:5-6`) | excluded | Nothing. An informal permission note is not a licence this project can rely on |
| S-10 | [TD-D/SubaruDefs](https://github.com/TD-D/SubaruDefs) | `c6f66c952aad2ce1884baa7f4d454acca8713feb` | **No licence** | excluded | Nothing bundled. Looked at only to confirm which XML attributes real files use |
| S-11 | [callistoprime/brz-defs](https://github.com/callistoprime/brz-defs) | `9652a58f1dddbaac167f50dece7b5f5fb1af1d09` | **No licence**; repository archived | excluded | Nothing bundled. Its README states that two of its four definitions are incomplete with mostly incorrect addresses, which is why a definition is never treated as verified because it parses |
| S-12 | Tactrix EcuFlash, OpenFlash Tablet, EcuTek, vendor `op20pt32.dll` | n/a | Proprietary | excluded | Nothing. No vendor binary, header or kernel was read or copied for this work. They remain the authorised-tool handoff path of #22 |
| S-13 | Renesas SH72531 hardware manual, SAE J1979/J2534, ISO 15765/14229 | n/a | Publisher terms | reference | Not obtained in this session. Protocol layouts used here are the ones the open implementations above already implement; the standards are named for later lawful verification |

## 2. Claims and how far each is supported

Levels: **upstream-measured** (the source reports a measurement on physical hardware), **source claim** (an implementation does this; nobody in this project has seen it work), **not established**. Nothing below was measured on Telltale's own hardware: no adapter, ECU or vehicle was connected.

| Id | Claim | Evidence | Level |
|---|---|---|---|
| F-01 | The OpenPort 2.0 enumerates as `0403:cc4d`, CDC class, data interface with bulk OUT `0x02` / bulk IN `0x82`, 64-byte packets. | S-01 `docs/PROTOCOL.md` §1; S-02 `RE_NOTES.md` §1 | upstream-measured, two sources |
| F-02 | SH72531 flash blocks: `0x000000`+`0x8000`, `0x008000`+`0x137F00`, `0x13FF00`+`0x100`; total 1,280 KiB = 1,310,720 bytes. | S-03 `kernelmemorymodels.h:226-230`, `:578` | source claim |
| F-03 | For `sub_ecu_denso_sh72531_can`, S-03 identifies the ECU (SSM `AA`, service 09), requests a seed, sends a key computed from embedded tables, then sends a "jump to on-board kernel" request and reads, erases and writes through that kernel. No kernel binary for SH72531 is in its `kernels/` directory. | S-03 `modules/ecu/flash_ecu_subaru_denso_sh72531_can.cpp:139-`, `:572`, `:671-679`, `:851`, `:1365`, `:1476`; `kernels/` listing | source claim |
| F-04 | S-03 labels this protocol "Subaru Legacy/Outback 2014-2018 CAN (Denso SH72531R/1.3MB)" with alias `subarubrz`, read yes, write yes, test-write no. | S-03 `config/protocols.cfg:853-868`; `README.md:58` | source claim. It is **not** evidence that a 2015 GT86 ECU behaves the same |
| F-05 | The cable drops CAN frames without a mark once about 1.1 KB is unread. | S-01 `docs/PROTOCOL.md` §1 "The cable discards frames a host does not collect" | upstream-measured (macOS, firmware 1.17.4877) |
| F-06 | A payload sent about 15 ms after its command line is rejected (`are 10`). | S-01 `docs/PROTOCOL.md` §2 | upstream-measured |
| F-07 | The cable performs ISO 15765 segmentation and flow control itself; replies arrive as an announcement plus chunks of up to 70 data bytes, each repeating the CAN id. | S-01 `docs/PROTOCOL.md` §5, §7.3, §7.6 | upstream-measured |
| F-08 | A diagnostic request must be padded to 8 bytes or some vehicles ignore it. | S-01 `docs/PROTOCOL.md` §11 | upstream-measured (one vehicle) |
| F-09 | The checksum table holds 12-byte entries (start, end, value), value = `0x5AA5A55A` minus the sum of big-endian 32-bit words. | S-03 `modules/checksum/checksum_ecu_subaru_denso_sh7xxx.cpp:13-110`; S-05 `crates/tuneforge-rom/src/checksum/` | source claim, two implementations. Table address and entry count for any given calibration: **not established** |
| F-10 | SSM over CAN reads a list of 3-byte addresses with `A8 00 ...` to `0x7E0`, answer `E8 ...`. | S-04 `SSMProtocol.java` (`READ_ADDRESS_COMMAND`, `ADDRESS_SIZE = 3`, comment "000007E0 A8 padding [address1] ...") | source claim |
| F-11 | Whether the first 32 KiB is returned by a readback, zero-filled by desktop tools, or protected. | Research note in #135 only | not established |
| F-12 | Real flash duration and achievable logging rate on Android with this adapter. | None | not established (NOT MEASURED) |
| F-13 | Recovery after an interrupted write. | None | not established. Blocks direct flashing (#144) |
| F-14 | Which first-generation GT86/BRZ/FR-S calibration ids, markets, years and transmissions share one ECU profile. | None verified | not established. The bundled candidate profile therefore lists no calibration id and can match nothing |

## 3. Excluded from the app, with reasons

| What | Why |
|---|---|
| S-03's seed/key tables and its erase/write sequences | Unverified on hardware here; the bench and recovery gates (#143, #144) are not passed; shipping a security-access implementation is an open rights and policy decision (§5) |
| S-05 `crates/tuneforge-kernel` (`seed_key.rs`, `tools/`, `kernels/*.bin`) | Its top-level README describes the seed/key round keys as extracted from captures of vendor-tool sessions and the dump flow as using an "encrypted kernel"; `kernels/openecu_can_v1.07_encrypted.bin` carries no separate licence or origin statement. Not redistributable on this project's evidence |
| Kernel binaries from S-03 `kernels/` and S-06 | None is for SH72531; not needed, not bundled |
| Any ROM image | The manufacturer's software. Never committed, never bundled, never uploaded |
| Definition and logger XML from S-10, S-11, RomRaider's download site | No licence (S-10, S-11) or not reviewed. Users import their own files; import records the file's SHA-256 and nothing is sent anywhere |
| Vendor DLLs, headers and drivers (S-12) | Proprietary |

GPL-2.0-**only** code would not be combinable with GPL-3.0-or-later. None of the adopted sources is GPL-2.0-only: S-04 and S-05 are "or later" (checked in the per-file header and `Cargo.toml` respectively).

Separating a component into another process or APK does not by itself change its licence obligations and is not used here as a workaround for anything.

## 4. Notices for adopted material

Each file that adapts logic or reproduces test bytes from S-01, S-03, S-04 or S-05 names the repository, commit and upstream path in its leading comment. No upstream file is copied whole. When a release first ships ECU Studio, the application licence screen needs entries for S-01, S-03, S-04 and S-05; that is tracked in the qualification matrix as a release prerequisite, because `lib/core/licenses/` currently registers only the powertrain-battery sources.

## 5. Open rights and policy questions

These need a person. None blocks the software delivered so far.

1. **Security access for an owner's own ECU.** Open implementations exist (S-03). Whether Telltale should carry one for an exactly identified, bench-qualified profile is a decision for the maintainer under #22, after #143.
2. **Provenance of S-01's protocol knowledge.** Its `NOTICE` states the protocol was established by observing a physical cable and by running the vendor driver as a black box, with no vendor code copied. Telltale relies on that statement and on the document being a description of observed behaviour.
3. **Trademarks.** "Tactrix" and "OpenPort" are used only to name the compatible hardware.
4. **Taiwan regulatory context** (§6).

## 6. Taiwan regulatory pointers

Looked up 2026-12-02 through a web search restricted to official domains. The statute texts themselves were **not** read line by line in this session, so the descriptions below are search summaries to be checked against the linked primary text before any distribution of a programming feature. Not legal advice.

| Topic | Primary source to read | What the search indicated |
|---|---|---|
| Emission control equipment on vehicles | [空氣污染防制法](https://law.moj.gov.tw/LawClass/LawAll.aspx?pcode=O0020001) (Air Pollution Control Act), articles cited by the search: 36, 37, 44, 45, 66 | Owners must keep emission control equipment working and may not remove or modify it other than with certified equipment; administrative fines apply |
| What counts as emission control equipment | [移動污染源空氣污染防制設備管理辦法](https://law.moj.gov.tw/LawClass/LawAll.aspx?pcode=O0020025) | The search result lists the on-board diagnostic system and the electronic control unit among the covered equipment |
| Emission standards and in-use inspection | [移動污染源空氣污染物排放標準](https://law.moj.gov.tw/LawClass/LawAll.aspx?pcode=O0020003) | In-use vehicles are subject to periodic and unscheduled inspection; OBD is required equipment |
| Equipment changes and registration | [道路交通安全規則](https://law.moj.gov.tw/LawClass/LawAll.aspx?pcode=K0040013) articles 23, 24 and Annex 15; [公路局 設備變更](https://www.thb.gov.tw/cp.aspx?n=468) | Listed equipment changes need type-approval body review and registration. The search found no provision that names ECU software specifically |

Consequences already built into the design: no emissions- or safety-defeat function exists, the editor does not ship tunes, and the documentation makes no claim that a modified calibration is legal to use on the road.
