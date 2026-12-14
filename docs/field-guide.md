# Field guide: your first session at the vehicle

Read this page before you take Telltale to a real vehicle for the first time.
It is written for someone standing next to the car with only a phone.

This is the English edition of [上車前速查](field-guide.zh-TW.md). The
Traditional Chinese edition is the reference: the repository's tests check its
wording against the app, and where the two editions differ, that one governs.
Text in **bold quotation marks** below is what the app shows with the interface
set to English.

Nothing here certifies an adapter, a vehicle or a repair. The limits of what has
been observed are in [Hardware compatibility](hardware-compatibility.md) and
[Test evidence](verification/test-evidence.md).

---

## Before you leave (do this at home)

1. **Only a Bluetooth Classic adapter is paired in the system Bluetooth
   settings first.** The app cannot start Classic pairing for you; most pairing
   codes are `1234` or `0000`. An adapter whose box says BLE, 4.0 or 5.0 is
   **not paired**: choose Bluetooth LE in the app and scan for it there.
2. Install the build you intend to use. The maintainer APK on GitLab, GitHub
   community builds and Google Play are different release and signing lines,
   and one cannot be assumed to install over another. If the signature does not
   match, keep the app you have and export anything you need first: uninstalling
   deletes the data on the phone. If the app is installed but missing from the
   Android Auto launcher, read
   [Free APK Android Auto installation](android-auto/free-apk-installation.md)
   at home, not in the car.
3. Open the app, choose **"Demo simulator"**, then **"Start the simulator"**,
   and check that the dashboard moves and a fault-code scan runs. This needs no
   vehicle and no adapter. It confirms the app is installed and draws.

   **It does not show that things will go smoothly at the vehicle.** The
   simulator uses no Bluetooth, no real socket, no protocol negotiation and no
   checksums, and it has no second controller. Those are the places where
   things go wrong. So when something fails at the vehicle, a working simulator
   does not put the fault in the adapter or the car. **Export the transcript
   and bring it back**; that is what tells them apart.
4. *(Optional, for more confidence.)* Run an emulated adapter on a computer and
   connect the phone to it over Wi-Fi. This crosses a real network, a real
   socket and real protocol negotiation, which is closer to the vehicle than
   the simulator:

   ```bash
   python3 -m venv /tmp/elmvenv
   /tmp/elmvenv/bin/pip install setuptools==80.10.2 wheel==0.45.1
   env -u GITHUB_RUN_NUMBER /tmp/elmvenv/bin/pip install \
     --no-build-isolation ELM327-emulator==3.0.5
   /tmp/elmvenv/bin/pip check
   # -b is required: without a batch file this CLI exits when stdin reaches EOF
   /tmp/elmvenv/bin/python -m elm -n 35000 -s car -b /tmp/elm_batch.out &
   ipconfig getifaddr en0    # macOS; on Linux use `hostname -I`
   ```

   The last line prints the address the phone connects to: in the app, choose
   Wi-Fi and enter `<that address>:35000`. The emulator answers a VIN and moves
   the gauges. It returns no fault codes; that is its limit, not a fault in the
   app.

One adapter model has a recorded connection to a real vehicle. Its details,
the purchase-link disclosure and the limits of that single observation are in
[Hardware compatibility](hardware-compatibility.md).

---

## At the vehicle

**Turn the ignition on and leave the engine off.** The adapter needs power to
be seen, and most controllers will not clear fault memory with the engine
running.

1. Plug the adapter into the OBD socket (under the dashboard on the driver's
   side, usually below the steering column or at the lower edge of the centre
   console).
2. If you are not sure which connection to choose, tap **"Not sure which to
   pick?"** at the top of the connection screen. It asks three questions about
   things you can see: whether a new network appeared in the Wi-Fi list,
   whether the box says BLE, 4.0 or 5.0, and whether it is an older 2.0 or 3.0
   adapter. You do not need the words SPP or GATT.
   **An adapter marked BLE, 4.0 or 5.0 is always Bluetooth LE, and is not
   paired in system settings.** It may appear in the system pairing list, but
   that route does not work.
3. Pick the adapter from the list.

### The paired list is full of headphones

That is expected. The list comes from the phone, not from the app, so
headphones, the car's head unit and laptops are all in it. Names that look like
adapters (`OBDII`, `OBDLink`, `Vgate`, `V-LINK`, `ELM327` and similar) are
sorted first.

**If you pick the wrong device, press "Cancel" rather than waiting for it to
fail.** You can pick another straight away.

Cancel stops the current step only. A Bluetooth connection attempt cannot be
interrupted once the system has it, so the previous attempt can run for up to
twelve more seconds. If you pick another device in that time, the screen shows
**"Stopping the previous connection, one moment…"** with the name of the device
you just chose. That is normal; wait and it connects. Only after about twenty
seconds does it say **"The previous connection is still being stopped and the
adapter has not been released yet. Wait a few seconds and try again."** Do what
it says.

### With a Wi-Fi adapter: join its hotspot, and the app handles the rest

The adapter's hotspot has no internet, so Android may route traffic over mobile
data, while the adapter's address exists only on that Wi-Fi network. **On
Android the app binds its socket to the Wi-Fi route at the moment it opens the
connection**, even when the system has marked the network as having no
internet, and restores routing straight afterwards. The phone's other traffic
is not affected. Normally all you do is join the adapter's hotspot.

Two kinds of message are worth recognising:

- **"The phone is not on any Wi-Fi network, so there is no route to the
  adapter. Connect to the adapter's Wi-Fi hotspot, then try again."** Join the
  hotspot in system settings and come back. Related messages name their own
  cause (for example, the phone is on more than one Wi-Fi network and none is
  clearly the adapter's). Act on the cause in the sentence, not on the adapter.
- A message that begins **"Nothing answered at that address."** The Wi-Fi is
  connected but no adapter is listening there. Check the address and port: `192.168.0.10:35000` is the
  most common default, and a few adapters use `192.168.4.1`.

If Android asks whether to stay on a Wi-Fi network that has no internet,
**choose to stay connected**. That is asked once; afterwards Android remembers
that you accepted the network and stops trying to leave it. With the binding in
place this no longer decides success, but it steadies the system's behaviour.

If you still suspect traffic is leaving over mobile data (an older build of the
app, or a message that points at routing):

| What to do | How often |
|---|---|
| In the phone's Wi-Fi settings, turn off the option that switches to mobile data on a poor connection (on Samsung: Connections → Wi-Fi → ⋮ → Intelligent Wi-Fi → Switch to mobile data) | Once |
| Turn mobile data off from quick settings | Every time; last resort |

**If it still will not connect, export the transcript** (Settings →
**"Diagnostic transcript"** → **"Export transcript"**). It shows which step the
connection stopped at.

### When it will not connect

For a Bluetooth Classic adapter, the failure message lists the outcome of each
of the three connection methods the app tried: an encrypted serial connection,
an unencrypted one, and a direct connection to channel 1. Failure is declared
only after all three.

Press **"Export transcript"** to bring back every byte of the exchange. It is
worth far more than the sentence on the screen. The **"With hex"** version is
more complete and a little larger.

Rule out the two most common causes first. The Traditional Chinese edition
takes these from the troubleshooting list published by the Car Scanner app,
whose user base is far larger than this project's:

1. **The wrong device was picked.** A head unit, headphones or something else
   was chosen from the list. Telltale sorts likely adapters first and remembers
   the one you used last, but the list itself still comes from the phone.
2. **The adapter is faulty.** Trying the same adapter in another vehicle, or
   with another app, is the quickest way to tell.

| What you see | Try this first |
|---|---|
| No device found at all | Is the ignition on? Is the light on the adapter lit? |
| Connected, but no readings | Start the engine. Some vehicles do not power the OBD socket with the ignition at ON |
| Disconnects after a few seconds | The adapter is loose. Push it in firmly |
| Repeated timeouts | Unplug the adapter, wait ten seconds, plug it back in, then restart the app |

---

## Readings

The row at the top of the dashboard describes the connection itself: **PIDs/s**
(how many values were read in the last second), the polling mode (whether
requests are being batched) and **voltage**.

- Voltage should be 12.0–12.8 V with the engine off and 13.5–14.5 V with it
  running. Below 12 V with an engine that will not start usually points at the
  battery.
- PIDs/s in single digits is usually the adapter, not the vehicle. It is a rate
  observed over the last second, not a promise about latency or accuracy.
- A greyed-out gauge means the vehicle does not have that PID, or it was not
  read this time. The app asks again after a few minutes; if the vehicle can
  answer, the number comes back by itself.

**"Estimated values"** (horsepower, torque, fuel use) are calculated from the
vehicle profile in Settings. The closer displacement, mass and volumetric
efficiency are to the actual vehicle, the more those numbers mean. Left
unfilled, they are a relative trend and nothing more.

---

## Spend a minute checking the adapter is not misleading you

The app can check whether the adapter's **description of itself** is
consistent; the result is written at the top of the exported transcript. It
**cannot know whether the numbers the adapter reports are true**. That takes a
second, independent measurement.

Once connected and before you start diagnosing, make these five comparisons.
Each takes a few seconds:

| Compare | Expect | A bad sign |
|---|---|---|
| **Voltage** (engine off, then running) | 12.0–12.8 V, then 13.5–14.5 V | The same number in both states |
| **Coolant temperature** (cold start) | Starts near air temperature and climbs slowly | Around 90 °C from the moment you connect, and steady |
| **Intake air temperature** (after standing overnight) | Close to the air temperature | Far from it, or never changing |
| **Engine speed** (blip the throttle) | Rises and falls with the engine sound | Does not move, or does not match the sound |
| **Road speed** (driving, against the speedometer) | **Slightly lower** than the speedometer, by 1–3 km/h | Identical, far off, or not moving |

The road-speed row deserves an explanation. A speedometer is not allowed to
under-read, so manufacturers set it slightly high; the OBD value is closer to
the true speed. **The app reading a little below the speedometer is normal.
Reading exactly the same is the suspicious case.** Have a passenger make this
comparison, not the driver.

If any of these is wrong, **do not trust the numbers on the screen yet**.
Export the transcript and bring it back.

The original ELM327 manufacturer closed in 2022, and nearly every ELM327 on the
market is a clone. **That does not mean it cannot be used**; most work. It does
mean what it says about itself cannot be taken on trust, which is why the
comparisons above are worth making.

---

## Fault codes

**Scan** reads three categories: Mode 03 stored, Mode 07 pending and Mode 0A
permanent. Each code is labelled with the controller that reported it (`7E8`,
`7E9` and so on).

### Reading the verdict line

| The screen says | What it means |
|---|---|
| **"None of the controllers that answered reported a fault code."** | Every module that replied reported none. **It does not mean every module on the vehicle was asked.** |
| **"Partially unconfirmed"** | Some categories could not be read. The verdict is incomplete |
| A category could not be confirmed | Do not read it as "no problem" |

If the fault lamp on the dashboard is lit and the app reports no fault codes,
**believe the dashboard**, and export the transcript. This usually means a
controller sits behind a gateway where a functional request does not reach it.

### Freeze frame: look at this first when there is a fault code

When there is a fault code, a card titled **"The vehicle at the moment of the
fault"** appears at the top of the scan result: the engine speed, coolant
temperature, load, intake temperature, fuel trims and other values the
controller recorded at the instant it confirmed that fault.

It is the only data in the app from the time the fault was happening. Every
other number is the vehicle's state **now**, parked, when the problem is
usually not occurring. The first is what a repair needs.

- The card says **which fault code** it belongs to. Three codes still give only
  one freeze frame, and pairing it with the wrong code sends you after the
  wrong part.
- If the card is absent **and the screen does not say a freeze frame was not
  read**, this controller stored none, or does not support Mode 02. That is not
  a fault and it does not mean the vehicle is healthy. The data simply is not
  there.
- **"This scan did not read a freeze frame — that does not mean the vehicle has
  none."** is a **read failure**: a timeout, an adapter that did not answer, or
  a scan that ran out of time. The vehicle very likely has one. **Rescan before
  you clear.** Clearing destroys the record you have not read yet, permanently.
- A line saying further items **"have no conversion formula in this app"**
  means the vehicle reported values this app cannot convert, so they are not
  listed. A rescan will not change that. Professional scan tools show them.
- A line saying items **"did not come back this time"** is a **read failure**,
  not a limit of the app: usually the scan ran out of time or that controller
  did not answer. **A rescan** usually reads them. The two lines mean different
  things: the first stays the same after a rescan, the second does not.

**Clearing fault codes destroys the freeze frame with them, and it cannot be
read again until the fault recurs.** So the order is: read the freeze frame,
export the transcript, then decide whether to clear.

### Emissions readiness

The row of chips under the fault-lamp card shows each emissions monitor: `✓`
complete, `…` not complete, `—` this vehicle does not have it.

A chip labelled **"Unknown monitor"** means the vehicle reported a monitor this
app has no name for. That can only happen on a diesel; all eight bits a petrol
vehicle uses have names here. It still counts toward the number of unfinished
monitors: having no name for it is no reason to treat it as complete.

**"Gasoline particulate filter (GPF)"** is listed in many OBD reference tables
online as "A/C refrigerant". That is wrong. The bit was reserved and undefined
in J1979 for years and was only recently assigned to the GPF. Only newer
direct-injection petrol vehicles have it.

### Clearing

**Clearing resets emissions readiness.** The vehicle has to complete a full
round of self-diagnosis again before it can pass an inspection, usually several
days of normal driving. Do not clear casually before an inspection.

After a clear the result stays on the screen; it does not disappear by itself.
Do what it says:

| The screen says | What to do |
|---|---|
| **"The clear command was sent."** | Done. The app rescans by itself |
| **"At least one controller reported the clear finished, and the rest could not be confirmed."** | **Do not press again.** Rescan to see the result |
| A controller refused or did not answer, and the message ends **"Do not send another global clear"** | **Do not press again.** Another controller may already have cleared. Rescan |
| **"The clear command was sent, but the reply was damaged in transit"** | **Do not press again.** Rescan to see the result |
| **"Nothing answered after the clear was sent"** | **Do not press again.** Rescan to check |
| The connection dropped after the clear was sent | **Do not press again.** Reconnect, then scan to check |
| Responses in the clear reply **"could not be attributed"** | **Do not press again.** Something was cleared, but it is not known by which controller |
| A controller accepted the clear but has not yet reported it finished | Wait a few seconds, then rescan |
| **"refused the clear because the vehicle state does not allow it"** | Ignition ON, **engine stopped**, then try again |
| **"does not support Mode 04 clear"** | That controller needs manufacturer or dealer equipment |
| **"requires security access before it will clear"** | That controller needs manufacturer or dealer equipment |
| **"is busy"** | Wait a few seconds and try again |
| **"refused the clear (reason code …)"** | A manufacturer-specific refusal. Bring the code back with the transcript |
| The clear failed before it was sent | The command never reached the vehicle. Try again |
| **"The clear failed; no controller accepted the command. You can try again."** | Trying again is safe |

**The button is the verdict on this clear.** Whenever any controller may
already have cleared, **"Clear"** turns into a greyed-out **"Rescan first"**,
because sending a second vehicle-wide clear makes controllers that already
finished reset readiness again, costing another drive cycle for nothing.
Conversely, a button you can still press means nothing was cleared **this
time**, and trying again is safe. When a message tells you to try again, the
button can be pressed.

**After a rescan the button returns, and it is then no longer the verdict on
the previous clear.** The scan result is. The warning changes to **"The
previous clear could not be fully confirmed. What follows is the actual state
after this rescan."** to remind you that something was cleared earlier.
Pressing again still resets the controllers that already finished; the
difference is that you are now deciding from a fresh scan, not resending
blindly.

---

## What to bring back

Whether or not it went well: Settings → **"Diagnostic transcript"** →
**"With hex"**. The exported file is headed `Telltale OBD 工作階段紀錄 v1`
("Telltale OBD session transcript v1"). Its header is written in Chinese
whatever the interface language, so that two exports can be compared, and it
states `實體證據狀態：未驗證`: physical-evidence status unverified. The file
alone must not be treated as validation of a physical adapter or vehicle. It
records, without being asked:

- the app version, phone model, Android and SDK version, and the session time
  in UTC;
- the displacement, mass, volumetric efficiency, fuel and drivetrain set at the
  time;
- the connection type and the adapter's name and identifier or Wi-Fi address;
  for BLE also the scan RSSI, the MTU attempt, the service and characteristic
  UUIDs actually used, and notify or indicate;
- what the adapter reported about itself, the protocol, `ATDPN`, the bus type,
  and the raw OBD traffic.

While connected to a real adapter, the same section offers **"Field event
markers"**: **"Ignition on"**, **"Engine started"**, **"Throttle blip"** and
**"Road test started"**. The simulator disables them. Each press puts an event
on the same timeline as the raw data and attempts to save at once; if it could
only be kept in memory, the app says so and tells you to export now. **Press
only when the vehicle is fully stopped; while moving, leave it to a
passenger.** The app going to the background, returning to the foreground, a
user interruption and an unexpected adapter disconnect are marked
automatically.

When a long connection reaches the size limit, the app keeps the first 200
handshake entries and the most recent traffic, and marks in between how many
entries were dropped and over what time range. A truncated transcript is never
presented as complete. For anything that "would not read" or "could not be
determined", this file is worth more than any description.

**This is raw diagnostic evidence, not an anonymous report.** A Mode 09 reply
may contain the VIN, and the header may identify the adapter or the phone. The
app does not upload it anywhere. Whether a system backup includes app files
depends on the phone's settings. It is sent only when you open the share sheet
yourself, and only to the app you choose. Check the contents before posting it
publicly. See the [privacy policy](../PRIVACY.md).

In the share sheet, **choose Gmail, a cloud drive, or any app that accepts an
attachment**. On Samsung phones, do not use **Save** inside Quick Share: it
saves a link, does not take files, and reports that it cannot save text. That
is a limit of that button, not a failed export. (Observed on a Galaxy S24
Ultra with One UI Quick Share; the same share sent to Gmail arrived as a
176 KB `.txt` attachment.)

### If the app itself dies

During a normal foreground connection the app attempts an automatic save to the
phone every 30 seconds. If the last save succeeded, then after a crash, the
system closing the app or the phone losing power, usually only about the last
30 seconds are missing; it can be more if the system delayed the save or
storage failed. The next time you open the app, **"Transcript from the previous
connection"** appears at the top of the connection screen. **"Export"** sends
it like any other, with `-recovered` added to the file name.

There is one automatically saved transcript, and the next connection overwrites
it. **A simulator session never overwrites one from a real vehicle.** So if
something went wrong at the vehicle and you start the simulator at home to
check the app, the vehicle's transcript is still there.

The app cannot record the adapter's case or LED, the dashboard, or a noise you
heard. Photograph or film those, and note roughly when the problem happened. If
you have a computer with you, `adb logcat` is additional evidence, not a
substitute for the export.

**"Manual command"** accepts read-only queries (`ATI`, `ATDPN`, `ATRV`, `0100`,
`03` and similar). A clear cannot be sent from there. It goes through the
button on the fault-code screen, where all the safety checks are.
