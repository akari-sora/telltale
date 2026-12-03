# ECU profile qualification checklist

Use one copy of this checklist for one exact ECU tuple. It lists, in order,
what has to exist before an ECU Studio profile may grant each operation for
that tuple, the evidence each step needs, who approves it, and the
[qualification matrix](qualification-matrix.md) rows the evidence is recorded
in. It follows the profile rules in `lib/ecu_studio/identity/` and
[the decision record](../architecture/ecu-studio-decision.md) §2.6 and §4.

This checklist grants nothing by itself. A qualified profile revision must have its reviewed hash compiled into the app (rule 5). The generic-read and unknown-ECU logging exceptions are described in steps 1 and 2. Completing a
step for one tuple says nothing about any other tuple, and no support claim is
made for a tuple until its own rows have passed.

Status on 2026-12-03, branch `feat/ecu-studio`:

- No real ECU tuple has completed qualification. Every row requiring a genuine OpenPort, bench ECU or vehicle remains BLOCKED or NOT_RUN.
- The software oracles, mutation tests and S21+ rig runs are recorded in the matrix. N-137-5 and N-142-2 are partial. Network simulation and synthetic ROMs do not satisfy a hardware or owner-ROM prerequisite.
- The bundled candidate profile `subaru_zn6_fa20_denso_sh72531_candidate`
  lists no calibration ID, so it cannot match a vehicle
  ([source ledger](source-ledger.md), F-14).

## How to read it

- **Code** lines say what the app itself checks. File references are to
  `lib/` on the date above.
- **Checklist** lines are human gates that the code cannot check. Both have to
  hold before a grant is made.
- A matrix row counts only when its status is PASS, with the command or method
  and the result recorded in the matrix.
  - FAIL stops the step.
  - PARTIAL, PENDING, NOT_RUN or BLOCKED leaves a prerequisite open. RECORDED identifies a historical software run. Missing evidence means
    disabled, not a warning-checkbox override (#22, decision record §4).

### Roles

| Role | Who | What they sign |
|---|---|---|
| Owner | The person who owns the vehicle or the bench ECU | Written approval for each read or write on their vehicle or ECU; they also supply their own ROM file |
| Bench observer | A second person at the bench who is not operating the session | Observes and countersigns each bench run |
| Wiring approver | A person competent to approve the bench harness and supply | Approves the rig before power is applied (B-143-1) |
| Independent reviewer | Someone who did not write the profile revision or collect its evidence | Checks the evidence against the matrix and the profile diff, and recomputes the profile hash |
| Maintainer | The project maintainer | Decisions under #22 and #143, such as building a wire backend or carrying security access |

Every approval in this checklist is written and dated. It names the tuple and
the matrix rows it covers, and it is kept with the evidence. A request in an
issue, or a reaction to one, is not an approval (V-145-1).

## Rules for every step

1. **One profile, one exact tuple, one grant per operation.** An operation
   missing from a profile's `operations` is not granted
   (`ecu_profile.dart:314`). Holding one grant never implies another
   (`lib/ecu_studio/core/ecu_operation.dart`).

2. **No grant is inferred from a calibration ID prefix, a file name or a model
   family.**
   - Calibration IDs are stored only as exact values. The parser accepts
     letters, digits, `_`, `-` and single interior spaces, up to 16 characters.
     `*`, `?`, `%`, `.` and other pattern characters are rejected as
     `wildcardCalibrationId` (`ecu_profile.dart:708-714`).
   - A vehicle matches a profile only on an exact calibration ID reported by
     the profile's own response address (`ecu_profile_registry.dart:6-8`,
     `:424`).
   - The `family` field groups profiles for display. Matching and eligibility
     never read it.
   - The ROM workspace never picks a profile from a file or its name: the
     user's choice is a statement of intent.
   - An empty list of calibration IDs, part numbers, markets, model years or
     transmissions means "unknown", never "all". A profile with no calibration
     ID can never match a vehicle (`ecu_profile.dart:122`, `:160-161`,
     `:279-281`).

3. **A calibration ID match is a candidate, not an identification**
   (decision record §2.6).
   - An exact match also needs the facts service 09 cannot read: hardware part
     number, market, model year and transmission. Each must be confirmed by a
     person with its provenance (`ecuLabelInspection`, `vehicleDocument`,
     `manufacturerRecord` or `operatorStatement`; `ecu_profile_registry.dart:78`),
     against a value the profile lists.
   - A confirmed fact that the profile contradicts gives "unknown", not
     "candidate".
   - This build has no screen to enter those facts
     (`lib/state/ecu_studio/ecu_studio_identity.dart:84` matches without
     them). The hub cannot reach an exact match for a vehicle.

4. **Tiers and evidence.**
   - The tier scale is the existing `EvidenceQualificationTier` (decision
     record §2.6): `syntheticFixture` < `needsSource` < `needsBench` <
     `benchQualified` < `vehicleQualified` (`ecu_profile.dart:249-255`).
   - The parser refuses a grant at `needsBench` or above that carries no
     evidence claim, and a grant at `benchQualified` or above that carries no
     `confirmed` claim. Every claim must cite a source the profile lists with
     its revision and licence (`missingEvidence`, `unlistedSource`;
     `ecu_profile.dart:1137-1163`).
   - A profile cannot mix fixture grants with real ones, and a fixture profile
     never authorises a vehicle operation. A revision descended from a fixture
     must stay a fixture (`fixtureStatusShed`).
   - A profile may list an operation at a tier below the one the code
     requires. That records where the evidence stands and allows nothing.
     For example, the bundled candidate profile lists `rom_backup`,
     `bench_program` and `live_program` at `needsSource`.

5. **Trust.** A revision is trusted only if its canonical hash, and the hash of
   every revision it supersedes, is in the reviewed set compiled into the app
   (`ecu_profile_registry.dart:211-220`). Adding a JSON file to the assets is
   not enough.

6. **An update never silently broadens rights.**
   - Each later revision must name the one before it in `supersedes`.
   - Revoked and superseded revisions never match. Withdrawing a revision does
     not bring back the one it replaced.
   - At load time, a revision is refused if it does either of these to a
     programming-class grant (`rom_backup`, `bench_program`, `live_program`)
     without a new `confirmed` evidence claim whose claim ID is unused in the
     whole lineage (`ecu_profile.dart:335-405`):
     - raises the grant to a higher tier;
     - applies it to a wider or different tuple: a new calibration ID, part
       number, market, model year or transmission, or a changed family, MCU,
       addressing or ROM geometry.
   - One refused revision stops the whole profile set from loading
     (`ecu_profile_registry.dart:250`, `:353`). The software evidence for these
     refusals is matrix row S-146-1.
   - The loader does not run this comparison for `enhanced_logging` or
     `offline_edit`. This checklist applies the same rule to them by review:
     the independent reviewer refuses a revision that widens either without new
     evidence.

7. **Identity is bound to the connection.** The operation check compares the snapshot’s connection generation with the active link. Generic reads need no profile grant. Enhanced logging requires a complete and consistent current identity and the decision in rule 8. Backup, bench and vehicle programming also need live-vehicle origin, an exact trusted match and exactly one distinct valid VIN from an attributable responder. The hub cannot supply the operator facts needed for an exact match. See `operation_eligibility.dart:105` and `ecu_identity_reader.dart:200`.

8. **Logging enforces the same decision in the hub and logger.** Before probing or starting a run, the controllers check enhanced-logging eligibility. A veto permits no probe or logged read. A change of identity, registry, link or grant can stop the run and withdraw its selected addresses. Demo, replay and imported snapshots cannot authorize logging. Only the flagged rig build has the network peer. Its identity is marked simulated and matched only against the synthetic reference profile. See `lib/state/ecu_studio/logger_ecu_controller.dart:120`, `logger_run_controller.dart:259` and ADR §2.6.

## Step 0. Record the exact tuple

| Element | Where it is recorded | How it is established | Rows |
|---|---|---|---|
| ECU hardware part number | Profile `hardware.part_numbers`, with `hardware.mcu` | The ECU label or a dealer or manufacturer record. An operator statement alone does not meet V-138-2. | V-138-2 |
| Market | Profile `applicability.markets` | A vehicle document or dealer record | V-138-2 |
| Model year | Profile `applicability.model_years` | A vehicle document | V-138-2 |
| Transmission | Profile `applicability.transmissions` (`manual` or `automatic`) | A vehicle document or the label | V-138-2 |
| ECU software: calibration ID | Profile `calibration_ids`, together with the `addressing.response_id` of the ECU that reports it | A Mode 09 read on the vehicle, compared with the label or record | V-138-1, V-138-2 |
| Calibration verification number (CVN) | The evidence record only; not a profile field | Mode 09 read | V-138-1 |
| Adapter model and firmware | The evidence record of every row. For programming, also the adapter allow-list of the programming requirements (`lib/ecu_studio/flash/programming_requirements.dart:137-139`; an empty list allows no adapter). | The firmware identity line the app reads (`ati`) | B-137-1, B-137-3 |
| Phone model and Android version | The evidence record of every N, B and V row. Android 8.0 or later is required for the physical OpenPort link. | — | N-137-6, every N, B and V row |
| App build | The evidence record of every row: version name, versionCode and commit | — | every row |

**The tuple is the whole combination.** Any row recorded with a different
adapter, firmware, phone, Android version or app build must be run again
before a grant covers that combination. A different calibration ID, part
number, market, model year or transmission is a different tuple: it starts
again at step 0.

**Keep private material private.** Raw captures, VINs and ROM images are
never committed. Public rows record hashes, lengths, field shapes and result
lines (V-138-1 method; [source ledger](source-ledger.md) §3).

**Approvals:**

- the owner, in writing and dated, for the stationary identity read
  (V-138-1);
- the independent reviewer, who checks the label or record against the
  profile fields (V-138-2).

## Step 1. Generic OBD reads (`generic_obd_read`)

**Code.** No profile grant is consulted. Any ECU keeps generic reads (decision
record §2.6). The eligibility check returns before it looks at a profile, and
needs only an identity read on the current connection
(`operation_eligibility.dart:120`).

**Checklist,** before the tuple's link is recorded as qualified for reads:

- B-137-1, B-137-2 and B-137-3 PASS with this adapter, firmware and phone.
- V-138-1 PASS on this vehicle.
- A phone on Android 7.0 or 7.1 cannot be part of a tuple: the open is refused
  (N-137-6).
- Once per app build: N-137-5 PASS (existing ELM327 connections unaffected).

**Approvals:** the owner (written, dated) for the vehicle read; the
independent reviewer.

**Profile entry.** Optional. A `generic_obd_read` entry may record the tier
the rows support and their evidence. It allows nothing the app does not
already allow.

## Step 2. Enhanced logging (`enhanced_logging`)

**Code.** The current registry must have evaluated the current complete identity, with no VIN conflict. An ECU for which the registry finds no matching profile may log only supported signals resolved from the imported definition, using the selected target and addresses. A candidate or exact match on a vehicle must be current, trusted and grant `enhanced_logging` at `needsBench` or above. A revoked or superseded match, ambiguity, a stale lookup or loss of the registry blocks the run. The network rig uses the synthetic reference grant at `syntheticFixture` and marks its CSV as simulated. See `operation_eligibility.dart:125` and rule 8.

**Checklist:**

- Before `needsBench`: step 1 is complete. The SSM request layout and address
  pair for this ECU have been reviewed against a source (ledger F-10) and cited
  as evidence claims.
- Before `benchQualified`: PASS on B-139-1, on B-139-2 (against the budget the
  row declares before the run) and on B-137-4.
- Before `vehicleQualified`: V-139-3 PASS. The run is stationary with the
  engine idling, under a separate owner approval, and never while driving.
- A logging rate may be stated only as the B-139-2 result for this tuple.

**Approvals:** the bench observer for each B row; the owner, in a separate
dated written approval, for V-139-3; the independent reviewer.

## Step 3. ROM backup (`rom_backup`)

**Code.** All of these:

- an exact match;
- exactly one valid VIN;
- a trusted, current profile;
- a tier of `benchQualified` or above with a `confirmed` claim
  (`operation_eligibility.dart:130`);
- rule 6.

**Not possible on this branch.** The app has no flash-read wire sequence
(decision record §2.5; matrix, "Known software scope limits"). On the first
target the readback runs inside a programming session after security access
(ledger F-03), so building it is a decision under #143. The security-access
question is open in ledger §5.

**Checklist:**

- V-138-2 PASS (the exact tuple is confirmed).
- The maintainer's dated written decision under #143 to build a read path for
  this tuple, including the security-access decision (ledger §5, item 1).
- B-143-1 PASS (rig inventory, wiring approval, measured supply).
- B-140-1 PASS: two independent reads, with SHA-256 and byte differences
  compared against a desktop read of the same unit, over the intervals both
  tools read.
- S-140-2 PASS on the app build.
- V-140-3 covers the owner’s own vehicle. It remains BLOCKED on B-140-1, the bench/recovery gates and separate dated written vehicle approval under #145.

**Approvals:** the maintainer; the wiring approver; the bench observer; the
owner of the bench ECU; the independent reviewer; a dated written approval of
the grant.

## Step 4. Offline edit (`offline_edit`)

**Code.** The chosen profile must be current in the bundled set, not revoked,
and list `offline_edit`. There is no tier minimum and no vehicle
(`operation_eligibility.dart:250`).

The ROM workspace then also needs two things:

- the file length must equal the profile's ROM size;
- a definition that matches the file.

It keeps every table that touches a `protected`, `unreadable_over_obd` or
`checksum_table` region view only
(`lib/ecu_studio/rom/workspace/rom_workspace.dart`, `TableAccessReason`). The
profile's `rom_geometry` therefore decides where an edit can land.

**Checklist.** Because the code sets no tier minimum, even the first grant
lets a user edit. The checklist therefore asks for evidence at every tier:

- Before any grant, at `needsSource`: the ROM geometry (total size and
  regions) is cited from a source, and S-141-1 is PASS on the app build.
  Ledger F-02 is such a citation for SH72531; it is a source claim, not a
  measurement.
- Before `needsBench`:
  - the geometry has been reviewed against the source;
  - N-141-2 PASS with the owner's own legally obtained ROM and definition for
    this exact calibration ID. N-141-2 needs an existing grant to edit with,
    which is why it comes after the first grant.
- Before `benchQualified`: the geometry agrees with a real readback of this
  tuple (B-140-1).
- Establish the checksum layout and byte coverage against the owner’s matching image before relying on them for this tuple. S-141-4 tested recomputation of both tables for two TD-D FA20 definitions on generated images. N-141-3 used a synthetic ROM and definition. Neither closes N-141-2. A definition without a checksum table can export with checksums unchanged and a review block. An unconfirmed declared layout refuses export.
- Whatever this grant says, an export is never eligible for programming
  review on this branch (matrix, "Known software scope limits").

**Approvals:** the owner, who supplies their own file and confirms their right
to use it; the independent reviewer.

## Step 5. Bench programming (`bench_program`)

**Code.** Everything step 3 requires. In addition, the programming preflight
(`lib/ecu_studio/flash/programming_preflight.dart`, `PreflightBlocker`)
refuses unless all of these hold:

- programming requirements exist for this exact profile revision, and their
  digest is in the reviewed set;
- the adapter and firmware are on the requirements' allow-list;
- a recovery recipe was validated for this profile;
- the image is the one that was reviewed;
- a backup that was read twice with identical results is present;
- the supply and stationary readings are fresh and in range;
- the link is held exclusively.

**Simulator only on this branch.** The requirements accept one checksum table (`programming_requirements.dart:153`). They cannot describe validation of both FA20 tables. The programming backend and its recovery recipes operate only on a synthetic model (decision record §2.5).

**Checklist:**

- Steps 0 and 3 are complete for this tuple.
- The maintainer's dated written decision to build a wire backend for this
  exact tuple (B-143-2 prerequisite; #22).
- PASS on B-143-1 and B-143-2.
- B-144-1 PASS: recovery on the bench, following a written fault plan, for
  each interruption class the recovery recipe claims.
- S-142-1 and N-142-2 PASS on the app build.

**Approvals:** the maintainer; the wiring approver; the bench observer,
present for every run; the owner of the sacrificial ECU; the independent
reviewer; a dated written approval of the grant.

## Step 6. In-vehicle programming (`live_program`)

**Code.** All of these:

- an exact match;
- exactly one valid VIN;
- a trusted, current profile;
- a tier of `vehicleQualified` with a `confirmed` claim
  (`operation_eligibility.dart:134`);
- the preflight from step 5;
- rule 6.

**Not possible on this branch.** No live ECU programming capability is
adopted (decision record, status line).

**Checklist:**

- Steps 0 to 5 are complete for this exact tuple.
- An independent review of the whole evidence set.
- The owner's dated written approval for the exact vehicle.
- The #22 approval, reviewed by a person.
- #145 closed.
- V-145-1 PASS: a technician-supervised pilot on the exact vehicle.

**Approvals:** the owner; the supervising technician; the independent
reviewer; the maintainer (#22). No consent is inferred from an issue
(V-145-1).

## Recording a grant

1. Write a new revision. Increment `revision` and name the previous revision
   in `supersedes`.
2. Set `qualification` to the highest tier the PASS rows support, and never
   higher.
3. Write one evidence claim per supporting result:
   - `claim`: lowercase letters, digits and `_`, up to 64 characters. It must
     be new to the lineage when it supports a raised or widened
     programming-class grant.
   - `status`: `confirmed` only for a PASS row; otherwise `inferred` or
     `unverified`.
   - `source_url`: an https URL.
   - `source_revision`: the commit at which the row shows PASS.
   - `source_path`: the matrix file and row ID, or the evidence file.

   List that source with its revision and licence in `sources`.
4. Recompute `canonical_hash`. The independent reviewer recomputes it
   separately and adds it to the reviewed set in a reviewed change. Until
   then, the revision is not trusted.
5. Run the identity tests in `test/ecu_studio/identity/` (profile, registry
   and eligibility).
6. To withdraw a grant, set `is_revoked` to `true` or publish a narrower
   revision.

## Sign-off sheet

Copy this table for each tuple and fill in every cell. Write "—" only where a
row does not apply, with the reason.

| Item | Value |
|---|---|
| Profile ID and revision | |
| ECU hardware part number (source) | |
| Market (source) | |
| Model year (source) | |
| Transmission (source) | |
| Calibration ID and response address | |
| Adapter model and firmware | |
| Phone model and Android version | |
| App version, versionCode and commit | |

| Step | Matrix rows and status | Approvals (name, role, date) | Tier granted | Profile hash |
|---|---|---|---|---|
| 0. Tuple | V-138-1, V-138-2 | | — | |
| 1. Generic reads | B-137-1, B-137-2, B-137-3, V-138-1, N-137-5 | | | |
| 2. Enhanced logging | B-139-1, B-139-2, B-137-4, V-139-3 | | | |
| 3. ROM backup | V-138-2, B-143-1, B-140-1, S-140-2, V-140-3 if on a vehicle | | | |
| 4. Offline edit | N-141-2, S-141-1, B-140-1 (geometry) | | | |
| 5. Bench programming | B-143-1, B-143-2, B-144-1, S-142-1, N-142-2 | | | |
| 6. In-vehicle programming | all of the above, V-145-1 | | | |
