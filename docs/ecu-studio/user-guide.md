# ECU Studio user guide

[繁體中文](user-guide.zh-TW.md)

ECU Studio is an experimental feature you turn on in Settings. The offline ROM workspace and programming simulator need no vehicle. On an Android phone or tablet with USB host support, the app also offers ECU identification and a read-only logger for a Tactrix OpenPort 2.0.

**No genuine OpenPort, bench ECU or vehicle was connected during development.** A Galaxy S21+ ran a test build against a network simulator. It also exercised Android’s file dialogs and the in-app programming simulator. Only the flagged Android rig build offers **Simulated OpenPort (network)**. Google Play and field builds use USB for the OpenPort link. See the [qualification matrix](qualification-matrix.md).

## What it does and does not do

It does:

- find an OpenPort 2.0 attached to the phone, ask Android for access, identify
  the adapter and open a CAN channel (ISO 15765, 11-bit CAN, 500 kbit/s only);
- over that OpenPort link, read the identity an engine ECU reports through
  OBD service 09 (Mode 09): VIN, calibration IDs, calibration verification
  numbers (CVNs) and ECU name;
- log values through Subaru SSM address reads, using a logger definition file
  you supply, and export a session as CSV;
- open a ROM file and definition files you supply, show and edit calibration
  tables on a working copy, compare two files, and export the result as a new
  file;
- rehearse a programming workflow on a synthetic ECU and keep a local record of an interrupted rehearsal.

It does not:

- change data on a real ECU. The adapter link refuses session control, security
  access, download, transfer, routine control, write and reset requests before
  a byte is sent ([ADR §2.4](../architecture/ecu-studio-decision.md));
- read an ECU's flash memory. There is no flash-read sequence on this branch
  ([ADR §2.5](../architecture/ecu-studio-decision.md));
- program an ECU. The only programming backend in the app is the simulator;
- ship any ROM image, ECU definition file or logger definition file;
- show OpenPort values on the main dashboard or write them to the telemetry
  recorder ([ADR §2.3](../architecture/ecu-studio-decision.md));
- read vehicle speed, or lock any screen while the vehicle is moving.

## Requirements

- **An Android phone or tablet with USB host (OTG) support** for the physical adapter link. Other platforms show the offline tools. The Settings switch alone does not check whether an Android phone has OTG hardware.
- **Android 8.0 or later for the adapter link.** On Android 7.0 and 7.1 the app
  refuses to open an OpenPort, because the bounded USB wait it depends on needs
  Android 8.0. The screen then shows the general message "The USB device could
  not be opened. Reconnect it." Reconnecting will not help on those versions.
  The rest of Telltale still supports Android 7.0. This refusal has not been
  run on an Android 7 phone (matrix row N-137-6).
- **A genuine Tactrix OpenPort 2.0 in normal mode.** The app can open only a USB
  device that reports the expected vendor and product IDs and interface layout. A cable in bootloader mode, or one with a microSD card
  inserted (storage mode), is refused with its own message. No clone was
  examined, and no genuine cable was either.
- **A USB OTG cable or adapter** between the phone and the OpenPort.
- **No ELM327 session at the same time.** A car has one diagnostic connector.
  ECU Studio will not open an OpenPort while Telltale is connected to an ELM327
  adapter, and closes its own session if an ELM327 connection starts.

The ROM workspace and the simulator need no adapter and no vehicle.

## Turning ECU Studio on

1. Open **Settings** and scroll to **Experimental**.
2. Switch on **ECU Studio (experimental)**.
3. Read the dialog. It says that ECU Studio has not been verified with a
   physical adapter or ECU, that vehicle access is read-only, and that ECU
   programming is unavailable. Tap **Enable read-only access** to continue, or
   **Cancel**.
4. Tap **Open ECU Studio**, which appears under the switch once it is on.

Switching **ECU Studio (experimental)** off closes any open adapter session.
If the setting could not be saved, the app says so; check the switch again
after restarting the app.

On Android the hub asks you to park before using the adapter. ECU Studio cannot read vehicle speed or lock the screen automatically. On a computer or iOS device, open the hub for the offline tools.

## Connecting the adapter

Use this only with the vehicle parked. Connect the OpenPort to the vehicle and
to the phone, then, in the **USB adapter** panel:

1. Tap **Find USB devices**. Only devices that report OpenPort-family USB IDs
   are listed; other USB devices on the phone are not shown. A listed device
   the app cannot use, for example one in bootloader or storage mode, is shown
   with the reason instead of a button. If nothing is found, the panel says
   "No OpenPort devices found. Check the USB cable."
2. Tap **Request access to** followed by the device name. Android shows its own
   USB permission prompt; answer it. Android may ask again after the cable is
   unplugged and plugged back in.
3. The panel shows "Opening and identifying the adapter", then "Adapter
   identified" and the adapter firmware version.
4. Tap **Open CAN channel**. When the panel shows "CAN channel open", the
   identity read and the logger become available.

When you open the first CAN channel after launching the app, allow an extra five seconds before reading. The same wait applies when a different part of the app takes over the USB connection. This gives replies from the previous connection time to clear.

**Read adapter pin 16** shows the voltage the adapter reports on OBD pin 16,
with the time it was measured. It is the adapter's own reading and was not
compared with a meter.

**Close session** releases the adapter. Leaving the ECU Studio hub also closes
the session, and Android may end a session while the app is in the background.
If a USB step fails, the panel shows what happened and what to try, for
example "USB permission denied. Select the device again to request access." A
message that "A command may have been sent" means the app could not confirm
whether a command reached the adapter; check the adapter before starting a new
session.

## Identifying the ECU

With the CAN channel open, tap **Read ECU identity** in the **ECU identity**
panel. The app asks every ECU that answers for service 09 data and lists, per
responding address: **Vehicle identification number (VIN)**, **Calibration
IDs**, **Calibration verification numbers (CVNs)** and **ECU name**, each with
a status such as "Value received", "No value reported" or "Unsupported by this
ECU".

- The identity read runs only over the OpenPort session opened in ECU Studio.
  ECU Studio cannot run it, or the logger, over Telltale's ELM327 connection.
- If the connection breaks partway through a reply, the app can hold the same read from that ECU for up to five seconds. Identity can say the read was temporarily refused. A request sent to all ECUs can return an uncertain or incomplete result. Wait for the earlier reply to expire before reading again.
- The VIN is shown masked. Switch on **Reveal VIN** to see it in full.
- The identity is kept in memory only and is not written to a file.
- A calibration ID match is a candidate, not an identification. Hardware part
  number, market, model year and transmission cannot be read through service
  09. When a candidate profile matches, the panel lists them as still
  unconfirmed.

The **ECU profile** panel shows how the identity compares with the profiles
bundled with the app. In this build one bundled profile is a candidate for the
first-generation GT86 / BRZ / FR-S engine ECU that lists no calibration ID, so
it cannot match any vehicle; the other is a synthetic test profile
([source ledger](source-ledger.md), F-14). On a real ECU, expect
"Profile unknown".

The **Operation eligibility** panel lists each operation with "Allowed by
profile rules" or "Blocked by profile rules" and the reasons. It is a record of
what the profile rules permit. It does not add a programming function: there is
none to enable.

## Logging (read-only)

Open **Diagnostic logger** from **Studio tools**. It can be opened only while
the CAN channel is open. The screen is titled "SSM logger (read-only)".

Read the ECU identity on this connection first. Logging needs a complete read with no VIN conflict. If the profile is unknown, the logger can still use supported signals in your definition. A matching profile must permit enhanced logging. A revoked or ambiguous profile, or a lost identity or registry, blocks logging. Losing that permission during a run stops it.

**Never use the logger while driving.** The screen says to use it only while
the vehicle is stationary. Logging runs only while this screen is open: it
stops when you leave the screen or the app goes to the background.

1. **Import a logger definition.** The app ships none. Choose a RomRaider-style
   `logger.xml` file that you supply. The screen shows the file name, the first
   12 digits of its SHA-256 and how many entries were parsed, or why the file
   was not imported.
2. **Connect to the ECU for logging.** This sends one SSM init request through
   the open adapter session to the engine ECU address shown on screen (request
   `0x7E0`, response `0x7E8`; it cannot be changed). The screen then shows the
   ECU ID returned, how many entries of the definition the ECU supports, and
   the unavailable entries grouped by reason.
3. **Choose parameters.** Only parameters the ECU reported as supported can be
   chosen, up to the limit shown on screen (24 in this build). The selection
   cannot change while logging.
4. **Start logging** and **Stop logging.** Each value shows whether it was read
   in the last cycle. **Measured in this session** shows samples per second,
   request latency, failed reads and skipped cycles for this run only.

No logging rate is promised. The figures on screen are measurements of the
current run, not a specification, and no rate has been measured with an
adapter and ECU (matrix row B-139-2).

A held-back read leaves the displayed sample stale. Its old value is not a fresh reading. If logging stops, the screen gives the reason, for example "Too many read
requests failed in a row." or "A different ECU answered than the one the
parameters were chosen for. Nothing was read. Connect to the ECU again."

### Exporting a log

Samples are kept in memory only, up to a fixed number (5,000 in this build);
older samples are dropped and the drop is counted on screen. Nothing is saved
unless you tap **Export a CSV file**.

- The file is named `ssm-log-<UTC date and time>.csv`, with a numeric suffix when needed. Its first column is
  `Time (msec)`, counted from the first exported row.
- The file contains no VIN. The ECU ID is written only if you switch on
  **Include the ECU ID in the file** before exporting.
- In the rig test build a log from the simulated adapter is named `ssm-log-simulated-rig-network-…csv`. Its first line is `# Source: simulated adapter (rig build, network simulator)`, even with the ECU ID left out.
- The app writes the complete CSV to a temporary file before moving it into the list. If it reports a storage failure after that move, check the list. The complete file may already be there.

The export goes into the app's private storage. **Exported logs in this app**,
at the bottom of the logger screen, lists saved files, including earlier runs. If the connection closes while this screen is open, the list is still available.

- **Save a copy** opens Android’s system dialog for one CSV. The app reads it back and checks the length and SHA-256. A cloud provider may still be uploading the saved copy.
- **Delete** asks first, then removes the log from the app's storage. Copies
  you saved elsewhere are not affected.

See [Files and how to delete them](#files-and-how-to-delete-them) for where the
file goes.

## ROM workspace (offline)

Open **Offline ROM workspace** from **Studio tools**. It needs no adapter.
Opening, editing and comparing files happen on your device. If you choose a cloud destination when saving a copy, its provider can transfer that copy off the device.

**Use only files you own and are entitled to use.** A ROM image is the
manufacturer's software. The app ships no ROM image and no definition file:
the public definition collections the project looked at carry no licence
([source ledger](source-ledger.md), S-10 and S-11), and some definitions in
circulation are known to be incomplete or wrong. A definition is never treated
as verified because it parses.

1. **Open ROM file.** Files up to 8 MiB are accepted. The screen shows the
   file name, its length and its SHA-256. **Copy the full hash** puts the hash on the system clipboard. An imported
   file is marked "Imported file. Which of its bytes were really read from an
   ECU is not known."
2. **Open backup manifest** (optional). A manifest is the JSON file this app
   writes next to an export. The app checks that it matches the ROM file
   (length, hash and declared fill bytes) and shows what it states about where
   the bytes came from. The app cannot check that statement.
3. **Choose ECU profile.** Your choice is your statement of which ECU the file
   is for; the app does not detect it from the file or its name. If the file
   length differs from the profile's ROM size, tables stay view only.
4. **Import definition files** (RomRaider or EcuFlash XML). One definition may
   need several files because definitions inherit from each other. If several
   definitions are found, **Choose definition**; the app does not choose for
   you. A definition whose size or internal ID does not match the file leaves
   the tables view only.
5. **Calibration tables** lists each table as "Can be edited", "View only" or
   "Cannot be shown", with the reason. Open a table, select a cell, enter a
   value and tap **Write to working copy**. The app shows the value actually
   stored after rounding. **Undo the last edit** and **Redo the undone edit**
   are available.
6. **Review changes and export** lists the changed cells before and after, the
   byte ranges that differ from the opened file, and the checksum status.
   **Export to a new file**, then **Write the new files**, saves an image and matching manifest under `ecu_studio/exports/` in Documents. The workspace writes edits to a new image and leaves the opened input alone.
7. **Exported files in this app** lists completed pairs from this and earlier visits, even with no ROM open. On Android and iOS, **Save a copy** handles one file at a time. Save both to keep the manifest with its image. **Delete** on either member asks for confirmation and removes **both** from the app’s export folder. Separately saved copies stay where you put them.

The list checks each image against its manifest, including its length, SHA-256 and declared fill bytes. Incomplete or damaged pairs are hidden. Checking many large images can briefly slow the first listing or a refresh after files change.

**Compare with another file** compares the opened file, as opened, with a
second file byte by byte, and names the tables that touch each differing
range.

**Checksums.** The app never guesses where a checksum table is. It recomputes
the checksum entries only when the matched RomRaider definition and selected profile let it confirm the layout against the file.

- Nothing declares a checksum table. The review page says "This app does not
  know where this ROM's checksum table is. Checksums are not checked and are
  not updated." An export keeps the old checksum values, which may no longer
  agree with your edits.
- A checksum table is declared but cannot be confirmed, or a checksum value
  would land in bytes that must not change. Nothing can be exported.
- When all declared tables are confirmed, the export recomputes and checks them all. This includes both `Checksum Fix` tables in the tested TD-D FA20 definitions ZA1JA01N and ZA1J700K. Those tests used generated images. A checksum table named only in the inherited base can block export.

The tested 16-bit definition with `beforeram` tables can be read when its RAM offset is zero. It supplies no checksum table, so its export says the checksums were not updated and cannot enter programming review. A 2D table with conflicting axis addresses is unavailable. Check that the definition matches your particular file.

A matching checksum tells you that the covered bytes agree with the stored value. It cannot establish whether a calibration is authentic, safe or legal to use.

**The workspace is held in memory.** The opened files and any edits you have
not exported are not kept when you leave the ROM workspace or the app closes.
Export first if you want to keep an edit.

### "Not eligible for programming review"

The review page ends with a verdict. On this branch every export carries the
verdict "This export is not eligible for programming review." and lists why.

Programming review is the check that a future programming workflow would apply
before considering an image at all. Every export on this branch is ruled out
by where its bytes came from. One of these always applies:

- the file came without a backup manifest, so nothing states where its bytes
  came from;
- a manifest is open but does not describe this file; or
- the manifest matches the file, but the app has not itself read the image
  from an ECU, and only such a read counts. No flash read exists on this
  branch ([ADR §2.5](../architecture/ecu-studio-decision.md)), so this
  always applies when the manifest matches.

Other reasons can be listed too, for example that checksums were not updated.
Even an export with no listed reason would not be permission to program, and
the app cannot program an ECU.

An export does not establish whether a modified calibration can legally be used on a public road. For Taiwan, §6 of the [source ledger](source-ledger.md) lists the primary texts and the scope of the earlier review.

## Programming workflow simulator

Open **Simulated ECU, no adapter traffic** from **Studio tools**. The screen,
"Programming workflow simulator", is a rehearsal of the steps and safeguards
around programming. It runs against a simulated ECU built from a synthetic
reference profile. It uses no adapter and no vehicle, and nothing in it
programs a real ECU.

- **Simulated setup** shows the simulated image to be written.
- **Simulated preflight inputs** lets you switch on a failing input, such as
  "Vehicle reported as moving" or "No backup supplied", to see how the
  preflight blocks.
- **Simulated fault for the next programming run** injects one fault, such as a
  lost link or a supply drop, at a chosen step.
- Run **Preflight: simulated backup read** or **Preflight: simulated programming**, then **Give consent (simulated)** and **Start simulated run**. The screen explains a refused start. Compare the read-only journal with what the model actually received.

**Keep the app open and the screen on during simulated programming.** Pressing Home, switching apps or turning off the screen can stop the rehearsal before its next step. During erase or write the journal records “recovery required”. Coming back does not resume the run. Choose **Observe simulated ECU**. The simulated profile has no demonstrated recipe for an interruption recorded as “programming in progress”, so it shows “external service required”. To run another rehearsal, confirm **Archive simulated history and start over**. This keeps the interrupted history and starts a new simulation. Field recovery after an interrupted real programming session has never been demonstrated.

If Android force-stops the process mid-run, reopening can show **Outcome unknown (simulated)**. The app restores the saved model for observation only. Choose **Observe simulated ECU**. If a recipe is offered, choose **Apply simulated recipe**, then observe again to record the result. If observation offers no usable recipe, use the archive action when shown. **Reset simulation** can clear a closed rehearsal. It cannot clear an unresolved one. The journal, checkpoint and archived runs survive leaving the screen.

## What has not been verified on hardware

The S21+ tests exercised a phone, a rig build and simulated data. No check involving a physical USB OpenPort, adapter firmware, bench ECU or vehicle has passed. No vehicle logging rate, programming outcome or recovery procedure has been established. The [qualification matrix](qualification-matrix.md) identifies the builds, scenarios and open checks. The [decision record](../architecture/ecu-studio-decision.md) explains the design limits.

## Files and how to delete them

| What | Where | Kept until |
|---|---|---|
| The **ECU Studio (experimental)** switch | App preferences | Remembered across launches until changed or app data is cleared |
| Adapter session, vehicle identity, logger samples and unexported ROM edits | Memory | Limited to the connection or workspace. Export anything you need to keep before leaving. |
| Exported logs | Documents, `ecu_studio/logs/` | Delete the CSV in **Exported logs in this app**. |
| Exported ROM images and manifests | Documents, `ecu_studio/exports/` | Delete either member in **Exported files in this app** to remove the pair. |
| Simulator journal, model checkpoint and recipe history | Application Support, `ecu-studio-simulator/` | Survive relaunch. Reset can clear a closed rehearsal. Confirmed archives stay in dated folders and have no individual in-app delete action. |
| Copies you save elsewhere | The location you chose | Remain there until deleted there, including after deleting the in-app export. |

**Saving a copy on a phone.** On Android the export folder is private to the app. In the system save dialog choose a new name. The app leaves a document alone if it contains data or cannot be checked. It checks the saved length and SHA-256 before reporting a verified copy. Another app writing between the empty check and the write could have its data overwritten. If a provider stalls while opening the document, the app cannot cancel that open. If a write or its read-back fails, the app may remove the document it tried to write, even if you selected an existing empty file. A refused write leaves the document where it is. An empty or partial file can remain. After process death the app cannot find it to clean it up.

On iOS the dialog hands the file to the destination. The app cannot verify the destination by reading it back. It tries to remove its own outgoing temporary folder afterwards. Switching ECU Studio off cannot recall an Android write already handed to the provider or an iOS save dialog already open. A cloud destination may continue uploading after either dialog closes.

**Desktop exports.** Save a copy is offered only on Android and iOS. On Windows and Linux, copy completed exports from `Documents/ecu_studio/exports/`. The screen can also call these files private, but other programs with access to your Documents folder can read or change them. On macOS the same folder is under the sandboxed app’s Documents. This build has read-only access to files selected outside its sandbox. On Windows or Linux, let the app finish saving, recovering or deleting an export before changing its files in another program. A same-named replacement can be overwritten or deleted. Leave the hidden `.staging` records alone. Recovery treats matching files as part of the earlier save, even if you restored them yourself.

**Files you pick.** Android tries to remove only the exact temporary cache files returned by the picker after use or refusal. Two picks can share a cache folder. Unreturned files, including copies left by a failed dialog, can remain until the system clears the cache. A provider may end its stream early, making a shortened ROM appear complete. Check the displayed size and SHA-256 against your source. When importing several definitions, check the returned files. Android can miss a dropped member if its initial cache listing failed. The iOS picker can silently skip an individual file or replace a same-named item in the app’s shared temporary folder. ECU Studio leaves incoming iOS picker copies for system cleanup.

**Interrupted saves and history.** An interrupted export may leave temporary bytes. A later export can recover a recorded ROM pair or clean recorded CSV staging. The temporary CSV can contain an ECU ID if you included it. Older files without a matching record can remain. Simulator files contain synthetic data. A separate provisioning marker helps the app distinguish lost history from first use. Archiving preserves the unresolved record, and switching ECU Studio off does not delete it.

On Android, **Settings → Apps → Telltale → Storage → Clear cache** removes leftover picker copies. **Clear storage** or uninstalling removes local app data, including private exports and simulator archives, along with other Telltale data. On iOS, deleting the app and its data removes local copies. Copies saved elsewhere and files in shared desktop Documents have their own retention. System backups may include Documents, preferences and Application Support, including temporary CSVs and simulator archives. Earlier backups can survive deletion. The Play build uses USB for ECU Studio vehicle access. Only the flagged rig build connects to a simulated OpenPort over TCP. See the [privacy policy](../../PRIVACY.md).

## Licences

ECU Studio adapts protocol knowledge, algorithms and test bytes from four
open-source projects: openport-j2534, FastECU, RomRaider and tuneforge. No
upstream file is copied whole, and no upstream binary, ROM image or definition
file is bundled.

- In the app: **Settings**, **Open source and data licences**, entry
  **Telltale ECU Studio sources**.
- In the repository:
  [THIRD_PARTY_NOTICES_ECU_STUDIO.md](../../THIRD_PARTY_NOTICES_ECU_STUDIO.md),
  and the [source ledger](source-ledger.md) for every source looked at,
  including those that were excluded and why.

"Tactrix" and "OpenPort" name the target hardware. Telltale claims no review, endorsement or testing by these projects or companies.
