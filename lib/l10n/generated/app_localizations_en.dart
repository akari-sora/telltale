// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get adapterErrorActivityAlert => 'Bus activity alert.';

  @override
  String get adapterErrorBufferFull => 'The adapter\'s buffer overflowed.';

  @override
  String get adapterErrorBus => 'Bus error; the wiring may be the cause.';

  @override
  String get adapterErrorBusBusy => 'The bus is busy.';

  @override
  String get adapterErrorBusInit => 'Bus initialisation failed.';

  @override
  String get adapterErrorCan => 'CAN bus error.';

  @override
  String get adapterErrorData => 'The data that arrived is not correct.';

  @override
  String get adapterErrorFeedback => 'Signal feedback error.';

  @override
  String get adapterErrorInternal => 'Adapter internal error.';

  @override
  String get adapterErrorLowPowerAlert =>
      'The adapter is about to enter low-power mode.';

  @override
  String get adapterErrorLowVoltageReset => 'Low voltage reset the adapter.';

  @override
  String get adapterErrorNoData =>
      'No reply arrived — it may be temporary silence, or the vehicle may not support this.';

  @override
  String get adapterErrorStopped => 'The transfer was interrupted.';

  @override
  String get adapterErrorUnableToConnect =>
      'Cannot reach the ECU. Check that the ignition is on.';

  @override
  String get adapterErrorUnknownCommand =>
      'The adapter does not support this command.';

  @override
  String get appTagline => 'Live vehicle telemetry';

  @override
  String get appTitle => 'Telltale';

  @override
  String get appearanceSectionTitle => 'Appearance';

  @override
  String get connectActivityAbortingPreviousConnection =>
      'Stopping the previous connection, one moment…';

  @override
  String get connectAnswerBleWithClassic =>
      'Choose Bluetooth LE. It does not need pairing first — scan for it inside the app. Even if it appears in the system Bluetooth pairing list, do not pair it; that route does not work. If the scan finds nothing, the 4.0 on the box was only the chip spec — use Bluetooth Classic instead.';

  @override
  String get connectAnswerBleWithoutClassic =>
      'Choose Bluetooth LE. It does not need pairing first — scan for it inside the app. Even if it appears in the system Bluetooth pairing list, do not pair it; that route does not work. If the scan finds nothing, check that the adapter has power, or try Wi‑Fi instead; this host does not offer Bluetooth Classic.';

  @override
  String get connectAnswerClassic =>
      'Choose Bluetooth Classic. Pair it in system settings first; the app cannot pair it for you. The code is usually 1234 or 0000.';

  @override
  String get connectAnswerWifiDesktop =>
      'Choose Wi-Fi. Connect this device to that network first, then come back and enter the address.';

  @override
  String get connectAnswerWifiPhone =>
      'Choose Wi-Fi. Join that network on the phone first, then come back and enter the address.';

  @override
  String get connectBleBody =>
      'A BLE adapter does not need to be paired first. Search, then pick your device — common names are OBDII, V-LINK, Vgate or IOS-Vlink.';

  @override
  String connectBleEmptyScan(String next) {
    return 'The scan finished without finding a BLE adapter. Check in order: is the light on the adapter lit — most OBD sockets are unpowered until the ignition is at ON; then range, so sit in the car before scanning. $next A BLE adapter does not need, and should not have, pairing in system settings; that route does not work.';
  }

  @override
  String get connectBleEmptyScanNextClassic =>
      'Last, check the spec on the box: if it says 2.0 or 3.0 that is Bluetooth Classic, which never appears in this list, so use Bluetooth Classic above instead.';

  @override
  String get connectBleEmptyScanNextWifi =>
      'Last, check the spec on the box: if it says 2.0/3.0, or Wi‑Fi only, try Wi‑Fi instead (this host does not offer Bluetooth Classic).';

  @override
  String get connectBlePermissionDeniedForever =>
      'Bluetooth permission is permanently denied. The system will not ask again, so turn it on in app settings.';

  @override
  String get connectBlePermissionNeeded =>
      'Bluetooth permission is needed to search.';

  @override
  String get connectBleScan => 'Search for BLE devices';

  @override
  String get connectBleScanning => 'Searching…';

  @override
  String get connectBleUnavailableHost =>
      'Bluetooth LE is not available on this host yet';

  @override
  String get connectBluetoothOff =>
      'Bluetooth is off. Turn Bluetooth on in system settings first.';

  @override
  String get connectBluetoothPermissionDeniedForever =>
      'Bluetooth permission is permanently denied. Turn it on in system settings, then try again.';

  @override
  String get connectBluetoothPermissionNeededForPairedList =>
      'Bluetooth permission is needed to list paired adapters.';

  @override
  String get connectBody =>
      'Plug in an ELM327 adapter and switch the ignition on, or use the built-in simulator.';

  @override
  String get connectCancel => 'Cancel';

  @override
  String get connectClassicEmptyLinuxPort =>
      'No Bluetooth serial port (/dev/rfcomm*) found. Pair the ELM327 with BlueZ first, then create an RFCOMM TTY with rfcomm bind (or the equivalent) and try again.';

  @override
  String get connectClassicEmptyPaired =>
      'No paired adapter found. Pair it in the system Bluetooth settings first (the code for most ELM327s is 1234 or 0000).';

  @override
  String get connectClassicEmptyWindowsPort =>
      'No Bluetooth serial port (COMx) found. Pair the ELM327 in the Windows Bluetooth settings first, and check that Device Manager shows “Standard Serial over Bluetooth link”.';

  @override
  String get connectClassicListLinuxPort =>
      'This lists the Bluetooth serial ports BlueZ has bound (/dev/rfcomm* or the equivalent). An empty list means the system has not created an RFCOMM node yet, not that the app is broken.';

  @override
  String get connectClassicListPaired =>
      'This lists every device paired with the system — headphones and speakers included, with the ones that look like adapters first. If you pick the wrong one, press Cancel rather than waiting for it to fail; you can pick another straight away.';

  @override
  String get connectClassicListWindowsPort =>
      'This lists the COM ports associated with Bluetooth (“Standard Serial over Bluetooth link”). An empty list means the system has not created a virtual serial port yet, not that the app is broken.';

  @override
  String get connectClassicUnavailableHost =>
      'Bluetooth Classic (SPP) is currently available on Android, macOS (IOBluetooth RFCOMM), Windows (COM) and Linux (/dev/rfcomm*)';

  @override
  String get connectClassicUnavailableIos =>
      'iOS does not open Bluetooth SPP to third-party apps';

  @override
  String get connectConnect => 'Connect';

  @override
  String get connectDemoBody =>
      'Simulates a 2.0 L turbocharged four-cylinder engine through idle, acceleration, cruise and deceleration cycles, with signals that stay physically related to each other (engine speed drops on a gearshift while road speed keeps rising). Fault codes, VIN reads and fastMode batch queries all work in full.';

  @override
  String get connectDemoStart => 'Start the simulator';

  @override
  String get connectHandshakeTitle => 'ELM327 initialisation';

  @override
  String get connectHandshakeTitleLastAttempt =>
      'ELM327 initialisation (last attempt)';

  @override
  String get connectHeadline => 'Choose a connection';

  @override
  String get connectIssueAdapterAcceptedThenSilent =>
      'The adapter accepted the connection but answered nothing in time. Usually it is not powered yet — most OBD sockets only supply power with the ignition on — or another app is already connected to it, in which case close that one and try again.';

  @override
  String connectIssueAdapterSilentOnReset(String command) {
    return 'The adapter did not answer the reset command ($command). This device may not be an ELM327 adapter, or the connection may have gone to the wrong device.';
  }

  @override
  String get connectIssueAdapterStoppedResponding =>
      'The adapter stopped responding and the connection has been dropped.';

  @override
  String get connectIssueConnectionSetupFailed =>
      'The connection failed while it was being established. Check that the adapter has power and is nearby, then try again. The full error is kept in the log below.';

  @override
  String get connectIssueHandshakeIncomplete =>
      'Initialisation did not pass. The adapter may not be compatible.';

  @override
  String connectIssueHandshakeStepFailed(String command, String reason) {
    return 'Initialisation failed at $command ($reason). Check that the adapter is seated properly and the vehicle\'s ignition is on.';
  }

  @override
  String get connectIssuePreviousConnectionStillAborting =>
      'The previous connection is still being stopped and the adapter has not been released yet. Wait a few seconds and try again.';

  @override
  String get connectLastAdapterConnect => 'Connect now';

  @override
  String get connectLastAdapterForget => 'Forget';

  @override
  String get connectLastAdapterTitle => 'Last adapter used';

  @override
  String get connectOpenAppSettings => 'Open app settings';

  @override
  String get connectOpenSystemSettings => 'Open system settings';

  @override
  String get connectOpeningConnection => 'Opening the connection…';

  @override
  String get connectPairedPill => 'Paired';

  @override
  String get connectQuestionBle =>
      'Does the box, the shop listing or the device name say BLE, 4.0 or 5.0?';

  @override
  String get connectQuestionClassic =>
      'Neither — an older one, with 2.0 or 3.0 printed on the box?';

  @override
  String get connectQuestionWifiDesktop =>
      'Is there a new network in the Wi-Fi list on the system (something like V-LINK or WiFi_OBDII)?';

  @override
  String get connectQuestionWifiPhone =>
      'Is there a new network in the Wi-Fi list on the phone (something like V-LINK or WiFi_OBDII)?';

  @override
  String get connectSearchAgain => 'Search again';

  @override
  String connectSignalStrength(int bars, int total) {
    return 'Signal strength $bars/$total';
  }

  @override
  String get connectTranscriptKept =>
      'The full transcript of this attempt was kept. Bringing that back helps more than a one-line message.';

  @override
  String get connectTransportBleDescription =>
      'GATT UART — a newer low-energy adapter';

  @override
  String get connectTransportBleTitle => 'Bluetooth LE';

  @override
  String get connectTransportClassicDescription =>
      'RFCOMM / SPP — the most common budget ELM327';

  @override
  String get connectTransportClassicTitle => 'Bluetooth Classic';

  @override
  String get connectTransportDemoDescription =>
      'A built-in simulated ECU — the whole app with no hardware';

  @override
  String get connectTransportDemoTitle => 'Demo simulator';

  @override
  String get connectTransportWifiDescription =>
      'A TCP port, usually 192.168.0.10:35000';

  @override
  String get connectTransportWifiTitle => 'Wi-Fi';

  @override
  String get connectWhichIntro =>
      'Never mind the words SPP and GATT. Go by what your adapter does once it is plugged in:';

  @override
  String get connectWhichNoteGuessing =>
      'Guessing wrong costs nothing — if it will not connect, come back and try another. If you are really stuck, use the Demo simulator at the bottom to confirm the app itself is working.';

  @override
  String get connectWhichNoteIos =>
      'An iPhone can only use Wi-Fi or BLE — an ordinary Bluetooth ELM327 does not work at all on iOS. That is an OS limit, and no other app gets around it.';

  @override
  String get connectWhichTitle => 'Not sure which to pick?';

  @override
  String get connectWifiHostLabel => 'IP address';

  @override
  String get connectWifiHostRequired => 'Enter the IP address of the adapter.';

  @override
  String get connectWifiInstructionsDesktop =>
      'Connect this computer to the Wi-Fi hotspot the adapter broadcasts first, then enter its address. If the system warns that the network cannot reach the internet, choose to stay on it. Desktop systems usually treat the hotspot as the default route; the Android Wi-Fi route binding is not needed.';

  @override
  String get connectWifiInstructionsPhone =>
      'Join the Wi-Fi hotspot the adapter broadcasts on the phone first, then enter its address. If the system asks whether to stay on a Wi-Fi network that cannot reach the internet, choose to stay on it. On Android, Telltale tries to pin its traffic to the Wi-Fi route while connected, so mobile data does not take it away.';

  @override
  String connectWifiPortInvalid(String value, int min, int max) {
    return '“$value” is not a valid port. The range is $min–$max.';
  }

  @override
  String get connectWifiPortLabel => 'Port';

  @override
  String connectWifiPortRequired(int port) {
    return 'Enter the port (most adapters use $port).';
  }

  @override
  String get dashboardBatchedPolling => 'Batched polling';

  @override
  String get dashboardBatchingEnabled => 'Batching enabled';

  @override
  String get dashboardChoosePids => 'Choose PIDs';

  @override
  String get dashboardEmptyBody =>
      'Pick the signals you want to watch on the PID page and they will appear here.';

  @override
  String get dashboardEmptyTitle => 'The dashboard is empty';

  @override
  String get dashboardGenericObd => 'Generic OBD';

  @override
  String get dashboardLocalRecordings => 'Local recordings';

  @override
  String get dashboardNotConnected => 'Not connected';

  @override
  String get dashboardPollingModeHelpAction => 'About polling mode';

  @override
  String get dashboardPollingModeHelpBatching =>
      'Batching enabled means Telltale may group PID requests into one exchange, to cut the number of round trips: grouped attempts are permitted and nothing has turned grouping off. It is still permission rather than a measurement, because whether a given exchange grouped anything also depends on which PIDs the vehicle has confirmed and on how many are waiting.';

  @override
  String get dashboardPollingModeHelpObserved =>
      'Batched polling means a Mode 01 command this connection actually carried more than one PID. It is a record of that exchange, not a promise that the next one will group, and not a claim about throughput.';

  @override
  String get dashboardPollingModeHelpRate =>
      'PIDs/s is a rate observed over the last second, not a promise about latency, freshness or accuracy. It moves with the adapter, the bus, the ECU, the PIDs you selected, how large each reply is, and any errors.';

  @override
  String get dashboardPollingModeHelpSingle =>
      'Single request mode means each Mode 01 PID is read on its own. Telltale uses it when the bus does not take grouped requests at all, which is every non-CAN vehicle; while no support block has answered yet, because grouping PIDs the vehicle has not confirmed is what makes a reply come back short; and after a grouped request fails to come back in a form it can split apart again, whether truncated, refused because the adapter reported its buffer full, or unanswered. Readings carry on updating, and on its own this is not a connection failure.';

  @override
  String get dashboardPollingModeHelpTitle => 'Polling mode';

  @override
  String get dashboardSingleRequestMode => 'Single request mode';

  @override
  String get dashboardVinRead => 'VIN read';

  @override
  String get dashboardWorkspaceGauges => 'Gauges';

  @override
  String get dashboardWorkspaceTrends => 'Trends';

  @override
  String get datumBadgeCommunityDecode => 'Community decode';

  @override
  String get datumBadgeDemo => 'Simulated';

  @override
  String get datumBadgeEstimated => 'Estimated';

  @override
  String get datumBadgeExperimental => 'Experimental';

  @override
  String get datumBadgeFieldVerified => 'Field-verified';

  @override
  String get datumBadgeInvalid => 'Invalid';

  @override
  String get datumBadgeJustUpdated => 'Just updated';

  @override
  String get datumBadgeOutOfReferenceRange => 'Out of range';

  @override
  String get datumBadgePartial => 'Partial';

  @override
  String get datumBadgeStale => 'Stale';

  @override
  String get datumBadgeTentativeDecode => 'Tentative decode';

  @override
  String get datumBadgeUnverified => 'Unverified';

  @override
  String get datumBadgeUnverifiedOnThisVehicle => 'Unverified on this vehicle';

  @override
  String get datumBadgeUserSupplied => 'User-supplied';

  @override
  String get datumGapModelYearUnknown => 'Model year unknown';

  @override
  String get datumGapNoCatalogMatch => 'No catalog match';

  @override
  String get datumGapVinNotRead => 'VIN not read';

  @override
  String get datumNextStepEstimateOnly =>
      'This affects only the estimate; the other readings still apply.';

  @override
  String get datumNextStepGenericObd =>
      'You can carry on with generic OBD, or choose the vehicle by hand and fill in the parameters.';

  @override
  String get datumNextStepOtherReadings =>
      'The failure affects only this item; the other readings still apply.';

  @override
  String get datumNextStepRawOnly =>
      'The raw reply and the error can be inspected; neither may be read as a normal value.';

  @override
  String get datumReasonAssumptionsUnconfirmed =>
      'The assumptions are unconfirmed; an estimate is still shown.';

  @override
  String get datumReasonBusError => 'Bus error.';

  @override
  String get datumReasonFormulaError => 'Formula error.';

  @override
  String get datumReasonFuelEstimateMissingInputs =>
      'The fuel-use estimate is missing a required input.';

  @override
  String get datumReasonHeaderNotOnThisBus =>
      'The header does not match the bus this vehicle uses.';

  @override
  String get datumReasonHorsepowerEstimateMissingInputs =>
      'The horsepower estimate is missing a required input.';

  @override
  String get datumReasonMalformedPacket =>
      'Malformed packet; only the raw reply can be inspected.';

  @override
  String get datumReasonNoAnswer =>
      'No answer — the app retries in about a minute.';

  @override
  String get datumReasonNoReadingYet => 'No reading yet.';

  @override
  String get datumReasonNonFiniteValue => 'Not a finite number.';

  @override
  String get datumReasonOutOfReferenceRangeKept =>
      'Outside the usual reference range; kept as it was read.';

  @override
  String get datumReasonPidUnsupported =>
      'This vehicle does not support this PID.';

  @override
  String get datumReasonUnsafeService =>
      'This service is not a read-only query.';

  @override
  String get datumReasonUnsafeServiceStopped =>
      'This service is not a read-only query, so it was not sent.';

  @override
  String get datumStatusAssumptions => 'Assumptions';

  @override
  String get datumStatusClose => 'Close';

  @override
  String get datumStatusFollowsData => 'Status follows the data';

  @override
  String get datumStatusDetailsHint => 'Tap for data status details';

  @override
  String get datumStatusUnverifiedExplanation =>
      'Unverified means no real-vehicle comparison for this decoder on your vehicle is documented here. It does not mean the reading is wrong, and it does not certify its accuracy. Freshness and faults are shown separately.';

  @override
  String get datumStatusFormula => 'Formula';

  @override
  String get derivedAirflow => 'Airflow';

  @override
  String get derivedEcuFuelTitle => 'ECU fuel data';

  @override
  String get derivedEcuReported => 'ECU reported';

  @override
  String get derivedEngineHorsepower => 'Engine power';

  @override
  String get derivedEstimatedFuelTitle => 'Estimated fuel use';

  @override
  String get derivedEstimatesDetailsTitle =>
      'Estimate formulas and assumptions';

  @override
  String get derivedEstimatesTitle => 'Estimated values';

  @override
  String get derivedFuelUse => 'Fuel use';

  @override
  String get derivedTorque => 'Torque';

  @override
  String get derivedUnavailableMessage =>
      'Horsepower can only be estimated once vehicle speed and acceleration data arrive';

  @override
  String dtcBothSilentDetail(Object mode) {
    return 'The vehicle did not answer the Mode $mode query, and Mode 03 did not answer either — so there is no telling whether the vehicle lacks support or this connection simply did not read it.';
  }

  @override
  String dtcCategoryFault(Object category) {
    return 'A fault related to $category';
  }

  @override
  String get dtcClear => 'Clear';

  @override
  String get dtcClearCancel => 'Cancel';

  @override
  String get dtcClearConfirm => 'Clear them';

  @override
  String get dtcClearDialogBody =>
      'This erases stored and pending fault codes and turns the fault lamp off, and it also resets emissions readiness — the vehicle has to complete a full round of self-diagnosis again before it can pass an inspection. Permanent fault codes (Mode 0A) cannot be cleared.';

  @override
  String get dtcClearDialogFrameUnread =>
      'This scan did not read a freeze frame — that does not mean the vehicle has none. Rescan first, then decide whether to clear.';

  @override
  String dtcClearDialogFrames(Object codes) {
    return 'The freeze frame for $codes goes with it — the whole record of engine speed, coolant temperature and load at the moment the fault happened — and it cannot be read back until the fault happens again.';
  }

  @override
  String get dtcClearDialogTitle => 'Clear fault codes?';

  @override
  String dtcClearDialogUnanswered(int count, Object categories) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories in this scan did not answer completely',
      one: 'One category in this scan did not answer completely',
    );
    return '$_temp0 ($categories), so there may be fault codes you have not seen. After a clear they can never be read again.';
  }

  @override
  String get dtcClearCancelledBeforeSend =>
      'The clear was cancelled before any command left the app. Rescan, then try again if you still want to clear.';

  @override
  String get dtcClearConfirmed => 'The clear command was sent.';

  @override
  String get dtcClearFailureDoNotRepeat =>
      'A clear may already have reached the vehicle. Do not send another — a second global clear can reset emissions readiness on a controller that may already have cleared. Rescan to see what is left.';

  @override
  String get dtcClearFailureGeneric =>
      'The clear did not finish. Rescan to see the current codes before deciding whether to try again.';

  @override
  String get dtcClearNotAccepted =>
      'The clear failed; no controller accepted the command. You can try again.';

  @override
  String get dtcClearPartiallyConfirmed =>
      'At least one controller reported the clear finished, and the rest could not be confirmed. Do not send another clear — repeating it resets emissions readiness on controllers that already finished. Rescan to see the result.';

  @override
  String get dtcClearPreviousConnectionUnconfirmed =>
      'A previous connection sent a clear whose result was not confirmed. Rescan first, see which codes remain, then decide whether to clear.';

  @override
  String get dtcClearRescanSettled =>
      'The previous clear could not be fully confirmed. What follows is the actual state after this rescan.';

  @override
  String get dtcClearSentUnconfirmed =>
      'The clear command was sent, but the reply was damaged in transit, so it is not known whether the vehicle cleared. Rescan to check; do not send another clear — if it already succeeded, repeating it resets emissions readiness.';

  @override
  String get dtcClearTimeout =>
      'Nothing answered after the clear was sent, so it is not known whether the vehicle cleared. Rescan to check. Do not send another clear blindly.';

  @override
  String get dtcClearUnexpected =>
      'The clear failed, so it is not known whether the vehicle cleared. Rescan to check. Do not send another clear blindly.';

  @override
  String get dtcClearing => 'Clearing…';

  @override
  String get dtcScanDisconnectedMidScan =>
      'The connection dropped during the scan, so this scan did not finish.';

  @override
  String get dtcScanInterrupted =>
      'The scan was interrupted (the app may have been backgrounded, or the connection changed) and did not get a complete result. Scan again.';

  @override
  String get dtcCompleteCleanBody =>
      'That means every controller that replied reported no fault code. It does not mean every module on the vehicle was asked.';

  @override
  String get dtcCompleteCleanTitle =>
      'None of the controllers that answered reported a fault code.';

  @override
  String dtcControllerLabel(Object controller) {
    return 'Controller $controller';
  }

  @override
  String get dtcDismiss => 'Dismiss';

  @override
  String dtcFreezeFrameBody(Object code) {
    return 'The values this controller recorded at the instant $code was confirmed. Clearing fault codes destroys this record with them.';
  }

  @override
  String get dtcFreezeFrameContentsUnknown =>
      'This controller has a freeze frame, but it did not answer the query asking which items are in it, so the contents could not be read. A rescan may work.';

  @override
  String get dtcFreezeFrameNothingDecodable =>
      'This controller has a freeze frame, but none of the items in it are ones this app can decode.';

  @override
  String get dtcFreezeFrameTitle => 'The vehicle at the moment of the fault';

  @override
  String dtcFreezeFrameUndecodable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count further items in this freeze frame have no conversion formula in this app, so they are not listed.',
      one: 'A further item in this freeze frame has no conversion formula in this app, so it is not listed.',
    );
    return '$_temp0';
  }

  @override
  String dtcFreezeFrameUnreadItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items did not come back this time (there may not have been enough time, or the controller did not answer). A rescan may read them.',
      one: 'One item did not come back this time (there may not have been enough time, or the controller did not answer). A rescan may read it.',
    );
    return '$_temp0';
  }

  @override
  String get dtcFreezeFrameUnreadPanel =>
      'This scan did not read a freeze frame — that does not mean the vehicle has none. Rescan first, then decide whether to clear the fault codes, because clearing destroys the record of the moment of the fault permanently. If every scan looks the same, this vehicle may not provide one.';

  @override
  String dtcGroupHeader(Object label, Object mode, int count) {
    return '$label (Mode $mode) · $count';
  }

  @override
  String get dtcHeadline => 'Fault codes';

  @override
  String get dtcListSeparator => ', ';

  @override
  String get dtcManufacturerSpecific =>
      'Manufacturer-specific code — check the service manual for this vehicle';

  @override
  String get dtcMilOff => 'The fault lamp is not lit';

  @override
  String get dtcMilOn => 'The fault lamp is lit';

  @override
  String get dtcMonitorBoostPressure => 'Boost pressure';

  @override
  String get dtcMonitorCatalyst => 'Catalyst';

  @override
  String get dtcMonitorComponents => 'Comprehensive components';

  @override
  String get dtcMonitorEgr => 'EGR / VVT system';

  @override
  String get dtcMonitorEvaporative => 'Evaporative system';

  @override
  String get dtcMonitorExhaustSensor => 'Exhaust sensor';

  @override
  String get dtcMonitorFuelSystem => 'Fuel system';

  @override
  String get dtcMonitorGasolineParticulateFilter =>
      'Gasoline particulate filter (GPF)';

  @override
  String get dtcMonitorHeatedCatalyst => 'Heated catalyst';

  @override
  String get dtcMonitorMisfire => 'Misfire';

  @override
  String get dtcMonitorNmhcCatalyst => 'NMHC catalyst';

  @override
  String get dtcMonitorNoxAftertreatment => 'NOx / SCR aftertreatment';

  @override
  String get dtcMonitorOxygenSensor => 'Oxygen sensor';

  @override
  String get dtcMonitorOxygenSensorHeater => 'Oxygen sensor heater';

  @override
  String get dtcMonitorParticulateFilter => 'Particulate filter';

  @override
  String get dtcMonitorSecondaryAir => 'Secondary air system';

  @override
  String dtcNoDescriptionForSubsystem(Object subsystem) {
    return '$subsystem — this app has no detailed description for this code';
  }

  @override
  String get dtcNotConnectedBody =>
      'Reading fault codes needs a connected ELM327 adapter, or the simulator running.';

  @override
  String get dtcNotConnectedTitle => 'Not connected';

  @override
  String get dtcNotScanned => 'Not scanned yet';

  @override
  String dtcPartialCleanOptionalGaps(int count, Object controllers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count controllers',
      one: 'One controller',
    );
    return 'All three categories were queried to completion. $_temp0 ($controllers) implement neither pending nor permanent fault codes — normal on many vehicles, and also why this cannot be declared a fault-free vehicle.';
  }

  @override
  String get dtcPartialCleanTitle =>
      'The categories that answered reported no fault codes.';

  @override
  String dtcPartialCleanUnanswered(Object categories) {
    return '$categories did not answer, so their state cannot be confirmed — that is not the same as the vehicle having no problem.';
  }

  @override
  String dtcPartialCodesRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fault codes were read',
      one: 'One fault code was read',
    );
    return '$_temp0 before this category stopped, but the coverage is incomplete:';
  }

  @override
  String dtcPartiallyAnsweredDetail(Object message) {
    return 'Only some controllers in this category answered and the rest did not reply, so this cannot stand as a result for the whole vehicle. $message';
  }

  @override
  String get dtcReadFailed => 'Read failed';

  @override
  String dtcReadFailureDetail(Object label, Object mode, Object message) {
    return '$label (Mode $mode): $message';
  }

  @override
  String get dtcReadinessAllComplete =>
      'Every readiness monitor this controller is responsible for is complete.';

  @override
  String dtcReadinessIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count monitors are still unfinished',
      one: '1 monitor is still unfinished',
    );
    return '$_temp0 — an inspection now may not pass.';
  }

  @override
  String get dtcReadinessSaysNothing =>
      'This controller reported no readiness monitors at all — it may not be responsible for emissions monitoring, and that does not mean it is ready.';

  @override
  String get dtcReadinessTitle => 'Emissions readiness';

  @override
  String get dtcRescanFirst => 'Rescan first';

  @override
  String get dtcRetry => 'Retry';

  @override
  String get dtcScanBody =>
      'Reads Mode 03 stored, Mode 07 pending and Mode 0A permanent fault codes.';

  @override
  String get dtcScanTitle => 'Scan the vehicle for fault codes';

  @override
  String get dtcScanning => 'Scanning…';

  @override
  String dtcSelfReportedCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This controller self-reports $count confirmed fault codes.',
      one: 'This controller self-reports 1 confirmed fault code.',
    );
    return '$_temp0';
  }

  @override
  String get dtcSelfReportedNoCodes =>
      'This controller self-reports no confirmed fault codes.';

  @override
  String get dtcSilentCategoryHeadline => 'This category did not answer';

  @override
  String get dtcSilentPendingDetail =>
      'Pending fault codes (Mode 07) did not answer. This ECU may not implement the service, or it may simply not have been read this time — no answer cannot tell the two apart, and must not be taken to mean there are no pending faults. The stored fault-code result is unaffected.';

  @override
  String get dtcSilentPermanentDetail =>
      'Permanent fault codes (Mode 0A) did not answer. This category arrived with the OBD-II generation around 2010, so older vehicles do not always support it — but no answer can equally mean it simply was not read this time, and the two cannot be told apart. The stored fault-code result is unaffected.';

  @override
  String get dtcStartScan => 'Start scan';

  @override
  String dtcStoredSilentDetail(Object mode) {
    return 'The vehicle did not answer the Mode $mode query, so whether it has stored fault codes cannot be confirmed. That is not the same thing as having no fault codes.';
  }

  @override
  String dtcTotalCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
    );
    return '$_temp0';
  }

  @override
  String get dtcUnconfirmed => 'Cannot confirm';

  @override
  String get dtcUnknownError => 'Unknown error';

  @override
  String get dtcUnknownMonitor => 'Unknown monitor';

  @override
  String get dtcVerdictCompleteClean =>
      'No fault codes from the controllers that answered';

  @override
  String get dtcVerdictPartialClean => 'Partially unconfirmed';

  @override
  String get fieldEventBody =>
      'Press only when the vehicle is fully stopped, by a passenger or by an operator who is parked. Events share one timeline with the raw OBD data, and an immediate save is attempted.';

  @override
  String get fieldEventEngineStarted => 'Engine started';

  @override
  String get fieldEventHeading => 'Field event markers';

  @override
  String get fieldEventIgnitionOn => 'Ignition on';

  @override
  String get fieldEventMemoryOnly =>
      'Recorded in this session, but the automatic save failed — export the transcript now.';

  @override
  String fieldEventRecorded(String marker) {
    return 'Recorded and saved: $marker';
  }

  @override
  String get fieldEventRoadTestStarted => 'Road test started';

  @override
  String get fieldEventThrottleBlip => 'Throttle blip';

  @override
  String get fieldEventUnavailable =>
      'There is no live vehicle connection to record against.';

  @override
  String get gaugeNoData => 'No data';

  @override
  String gaugeNoDataBecause(String reason) {
    return 'No data — $reason';
  }

  @override
  String gaugeReadingStale(String reading) {
    return '$reading (data is stale)';
  }

  @override
  String get gaugeUnsupportedByVehicle => 'Not supported by this vehicle';

  @override
  String get handshakeNoteAborted => 'Stopped after an earlier step failed.';

  @override
  String get handshakeNoteEcuRefusedSupportQuery =>
      'The ECU refused the support query (negative response).';

  @override
  String get handshakeNoteEcuSilent => 'The ECU did not answer.';

  @override
  String get handshakeNoteNotAcknowledged =>
      'The adapter did not acknowledge this command.';

  @override
  String get handshakeNoteNotModeOnePositiveReply =>
      'The reply is not a Mode 01 positive response.';

  @override
  String get handshakeNotePidEchoMismatch =>
      'The reply echoes a different PID from the one that was asked for.';

  @override
  String get handshakeNoteSupportMaskTooShort =>
      'The support reply is too short; 41 00 and four more bytes are required.';

  @override
  String get handshakeNoteTimedOut => 'Timed out.';

  @override
  String get handshakeStepAdapterVersion => 'Read the adapter version';

  @override
  String get handshakeStepAdaptiveTiming =>
      'Enable adaptive timing, the setting the datasheet recommends';

  @override
  String get handshakeStepBatteryVoltage => 'Read the battery voltage';

  @override
  String get handshakeStepDeviceIdentity => 'Read the device identifier string';

  @override
  String get handshakeStepEchoOff => 'Turn off command echo';

  @override
  String get handshakeStepLinefeedsOff => 'Turn off linefeeds';

  @override
  String get handshakeStepMemoryOff => 'Turn off memory writes';

  @override
  String get handshakeStepNoReason => 'no response';

  @override
  String get handshakeStepProtocolAuto =>
      'Detect the bus protocol automatically';

  @override
  String get handshakeStepProtocolDescription =>
      'Read the protocol description';

  @override
  String get handshakeStepProtocolNumber => 'Read the protocol number';

  @override
  String get handshakeStepReset => 'Software-reset the adapter';

  @override
  String get handshakeStepResponseTimeout =>
      'Set the response timeout to about 408 ms';

  @override
  String get handshakeStepSpacesOff =>
      'Turn off spaces, cutting a third of the traffic';

  @override
  String get handshakeStepSupportProbe =>
      'Ask which PIDs the ECU supports, proving a vehicle answered';

  @override
  String get languageSaveFailed => 'Could not save the language. Try again.';

  @override
  String get languageSectionTitle => 'Language / 語言';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navDtc => 'Fault codes';

  @override
  String get navPerformance => 'Timing';

  @override
  String get navPid => 'PID';

  @override
  String get navSettings => 'Settings';

  @override
  String get performanceArm => 'Arm the timer';

  @override
  String get performanceDisclaimer =>
      'Times come from the OBD road-speed signal. Most vehicles read 1–3 km/h high on their own speedometer, and the signal updates only about 10–20 times a second, so a result here is indicative only — not equivalent to professional test equipment.';

  @override
  String get performanceHeadline => 'Acceleration test';

  @override
  String get performanceNoSpeedSignal =>
      'There is no valid road-speed signal right now (PID 010D). The acceleration test cannot time a run without it.';

  @override
  String get performanceNotConnectedBody =>
      'The acceleration test needs live road speed. Connect an adapter, or start the built-in simulator.';

  @override
  String get performanceNotConnectedTitle => 'Not connected';

  @override
  String get performancePeakSpeed => 'Peak speed';

  @override
  String get performanceReset => 'Reset';

  @override
  String get performanceSecondsUnit => 'seconds';

  @override
  String get performanceSpeedGaugeLabel => 'Speed';

  @override
  String get performanceSpeedTraceHeading => 'Speed trace';

  @override
  String get performanceSplitsHeading => 'Splits';

  @override
  String get performanceStateAborted =>
      'This run was not completed; below is what was recorded before it stopped';

  @override
  String get performanceStateAwaitingSpeedSignal =>
      'Waiting for a speed signal';

  @override
  String performanceStateAwaitingStandstill(String speed) {
    return 'Come to a complete stop first — now $speed km/h';
  }

  @override
  String performanceStateFinished(int target) {
    return 'Finished 0 → $target km/h';
  }

  @override
  String get performanceStateIdle => 'Pick a target speed, then start';

  @override
  String get performanceStateRunning => 'Timing';

  @override
  String get performanceStateStaged =>
      'Ready — the clock starts when you move off';

  @override
  String get performanceSubhead =>
      'A timed run from a standing start to a target speed';

  @override
  String get performanceTargetSpeedHeading => 'Target speed';

  @override
  String get pidActionCancel => 'Cancel';

  @override
  String get pidActionDelete => 'Delete';

  @override
  String get pidArrangeBody =>
      'Drag to reorder. The dashboard fills left to right and top to bottom, so whatever is first is seen first.';

  @override
  String get pidArrangeEmptyMessage =>
      'Enable a few in the list first, then come back to order them.';

  @override
  String get pidArrangeEmptyTitle => 'No PID is enabled yet';

  @override
  String pidBulkActionAddConfirmed(int count) {
    return 'Add the $count confirmed';
  }

  @override
  String get pidBulkActionAllActive => 'All already enabled';

  @override
  String get pidBulkActionIncomplete => 'Scan data is incomplete';

  @override
  String get pidBulkActionLocked => 'Cannot change while recording';

  @override
  String get pidBulkActionPending => 'Waiting for scan results';

  @override
  String get pidBulkActionZero => 'No confirmed supported PIDs';

  @override
  String pidBulkAddCount(int count) {
    return 'Add $count';
  }

  @override
  String pidBulkAddDialogTitle(int count) {
    return 'Add $count confirmed supported PIDs?';
  }

  @override
  String pidBulkAdded(int count) {
    return 'Added $count confirmed supported PIDs.';
  }

  @override
  String pidBulkUnconfirmedBlocks(int count) {
    return '$count support blocks are still unconfirmed — this adds only the items with positive evidence.';
  }

  @override
  String pidBulkWillAdd(int count) {
    return 'Will add $count. The more PIDs are enabled, the less often each one may refresh.';
  }

  @override
  String pidCapabilityConfirmedCount(int confirmed) {
    return '$confirmed confirmed';
  }

  @override
  String get pidCapabilityCoverageNone =>
      'No contiguous coverage established yet';

  @override
  String pidCapabilityCoverageThroughEnd(String through) {
    return 'Contiguous coverage 01–$through (reached the end)';
  }

  @override
  String pidCapabilityCoverageThroughUnknown(String through) {
    return 'Contiguous coverage 01–$through (unknown beyond)';
  }

  @override
  String get pidCapabilityPhaseAttemptFinished => 'This support scan finished';

  @override
  String get pidCapabilityPhaseInterrupted =>
      'The support scan was interrupted';

  @override
  String get pidCapabilityPhaseNotStarted => 'Scan not started';

  @override
  String get pidCapabilityPhaseRunning =>
      'Confirming what this vehicle supports';

  @override
  String pidCapabilitySemantics(String phase, int confirmed, int unknown) {
    return 'Vehicle-supported PIDs. $phase. $confirmed confirmed. $unknown unknown blocks.';
  }

  @override
  String get pidCapabilityTitle => 'Vehicle-supported PIDs';

  @override
  String pidCapabilityUnknownBlocks(int unknown) {
    return '$unknown unknown blocks';
  }

  @override
  String pidEditorCollision(String name) {
    return 'A custom PID already uses this combination ($name). Use a different mode + PID, header, or name suffix.';
  }

  @override
  String pidEditorDeleteBody(String name) {
    return 'The definition for “$name” is removed, its gauge disappears from the dashboard, and this cannot be undone.';
  }

  @override
  String get pidEditorDeleteTitle => 'Delete this PID?';

  @override
  String get pidEditorDiscard => 'Discard';

  @override
  String get pidEditorDiscardBody =>
      'The changes to this PID have not been saved, and leaving loses them.';

  @override
  String get pidEditorDiscardTitle => 'Discard unsaved changes?';

  @override
  String pidEditorEquationHelper(String valSyntax) {
    return 'A..N map to the response bytes; SIGNED(), ABS(), LOG10(), $valSyntax and BARO are available';
  }

  @override
  String get pidEditorFieldEquation => 'Expression';

  @override
  String get pidEditorFieldHeader => 'CAN header';

  @override
  String get pidEditorFieldMax => 'Maximum';

  @override
  String get pidEditorFieldMin => 'Minimum';

  @override
  String get pidEditorFieldModeAndPid => 'Mode + PID';

  @override
  String get pidEditorFieldName => 'Name';

  @override
  String get pidEditorFieldSample => 'Test response bytes';

  @override
  String get pidEditorFieldShortName => 'Short name (shown on the gauge)';

  @override
  String get pidEditorFieldUnits => 'Units';

  @override
  String get pidEditorHeaderHelper => '7E0 = engine';

  @override
  String get pidEditorKeepEditing => 'Keep editing';

  @override
  String get pidEditorModeAndPidHelper => 'For example 010C or 221101';

  @override
  String get pidEditorSampleHelper =>
      'Enter hex to preview the result as you type';

  @override
  String get pidEditorSave => 'Save';

  @override
  String get pidEditorSectionFormula => 'Formula';

  @override
  String get pidEditorSectionIdentity => 'Identity';

  @override
  String get pidEditorSectionQuery => 'Query';

  @override
  String get pidEditorSectionRangeAndPriority => 'Gauge range and priority';

  @override
  String get pidEditorTitleEdit => 'Edit PID';

  @override
  String get pidEditorTitleNew => 'New custom PID';

  @override
  String pidExportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get pidExportNoCustomPids => 'There are no custom PIDs to export.';

  @override
  String get pidImportNothingToImport => 'No definitions to import.';

  @override
  String pidImportLandedClean(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count custom PIDs.',
      one: 'Imported 1 custom PID.',
    );
    return '$_temp0';
  }

  @override
  String pidImportLandedWithNotes(int count, String notes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count items, $notes.',
      one: 'Imported 1 item, $notes.',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteSkippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows had problems and were skipped',
      one: '1 row had problems and was skipped',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDefaultedRanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows used the default gauge range',
      one: '1 row used the default gauge range',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items replaced existing definitions',
      one: '1 item replaced an existing definition',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDuplicatesInFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows duplicated another row in the file and were skipped',
      one: '1 row duplicated another row in the file and was skipped',
    );
    return '$_temp0';
  }

  @override
  String get pidImportPickerFailed => 'Could not open the file picker.';

  @override
  String get pidImportReadFailed => 'Could not read the file.';

  @override
  String get pidListSeparator => ', ';

  @override
  String get pidManagerActiveOnly => 'Enabled only';

  @override
  String get pidManagerAdd => 'New';

  @override
  String get pidManagerArrangeDashboard => 'Arrange dashboard';

  @override
  String pidManagerCounts(int active, int total) {
    return '$active enabled · $total available';
  }

  @override
  String get pidManagerExportCsv => 'Export custom PIDs';

  @override
  String get pidManagerExportTorqueCsv => 'Export Torque-compatible CSV';

  @override
  String get pidManagerExportHumanReport => 'Export human PID report';

  @override
  String get pidManagerHeadline => 'PID manager';

  @override
  String get pidManagerImportCsv => 'Import CSV';

  @override
  String get pidManagerMoreActions => 'More';

  @override
  String get pidManagerNoMatchMessage =>
      'Try another keyword, or create a custom PID.';

  @override
  String get pidManagerNoMatchTitle => 'No matching PID';

  @override
  String get pidManagerPowertrainBatteryCatalog => 'Powertrain-battery catalog';

  @override
  String get pidManagerSearchHint => 'Search by name or PID code…';

  @override
  String get pidPickCsvDialogTitle => 'Choose a PID definition CSV';

  @override
  String get pidPillCustom => 'Custom';

  @override
  String get pidPillUnsupported => 'Unsupported';

  @override
  String get pidPreviewCannotEvaluate => 'Cannot evaluate';

  @override
  String get pidPreviewResultLabel => 'Result';

  @override
  String pidPreviewSubstituted(double value, String dependencies) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return 'The preview substitutes $valueString for $dependencies; the real value comes from that PID once connected.';
  }

  @override
  String get pidPreviewTitle => 'Live preview';

  @override
  String get pidPriorityHigh => 'High';

  @override
  String get pidPriorityLow => 'Low';

  @override
  String get pidPriorityMedium => 'Medium';

  @override
  String get pidPriorityVeryLow => 'Very Low';

  @override
  String get pidRowEdit => 'Edit';

  @override
  String pidRowShowOnDashboard(String name) {
    return 'Show $name on the dashboard';
  }

  @override
  String pidRowStaleUnits(String units) {
    return '$units · stale';
  }

  @override
  String powertrainAuthorizationGranted(String profile) {
    return 'Battery signals for $profile are on for this connection';
  }

  @override
  String powertrainAuthorizationRefused(String reason) {
    return 'Could not enable: $reason';
  }

  @override
  String get powertrainCancel => 'Cancel';

  @override
  String powertrainCatalogCounts(int profiles, int probeable) {
    return 'Profiles: $profiles · One-shot reads: $probeable';
  }

  @override
  String get powertrainCatalogLoadFailedBody =>
      'Integrity verification did not pass, so no vehicle data is shown or installed.';

  @override
  String get powertrainCatalogLoadFailedTitle =>
      'Offline catalog could not load';

  @override
  String get powertrainCatalogNotVerified =>
      'The catalog has not passed verification, so nothing can be installed.';

  @override
  String get powertrainCatalogRevalidate => 'Verify again';

  @override
  String get powertrainCatalogScopeNote =>
      'The catalog is wide, but “we found data” is not “your car is supported”. Research-only entries never carry a command. Mode 22 experimental entries may be installed and polled, but every value is labelled unverified; Mode 21 experimental is read once per confirmation.';

  @override
  String get powertrainCatalogSearchHint =>
      'Search make, model, variant or market…';

  @override
  String get powertrainCatalogTitle => 'Powertrain battery catalog';

  @override
  String get powertrainChooseCommandNote =>
      'One command per attempt: no scan, no batch, no automatic retry.';

  @override
  String get powertrainChooseCommandTitle =>
      'Choose one pinned read-only query';

  @override
  String get powertrainClose => 'Close';

  @override
  String get powertrainConfirmAccept => 'This is the car';

  @override
  String get powertrainConfirmBody =>
      'Installed profile signals are read only after you confirm this car is that model, and the confirmation lasts for this connection alone.';

  @override
  String get powertrainConfirmButton => 'Confirm vehicle';

  @override
  String get powertrainConfirmDialogBody =>
      'Once confirmed, this profile\'s read-only battery queries are polled for the rest of this connection. The wrong profile can produce numbers that look plausible and are wrong — cancel if you are not sure.';

  @override
  String get powertrainConfirmDialogTitle => 'Confirm the connected vehicle';

  @override
  String get powertrainConfirmTitle =>
      'Vehicle battery signals await confirmation';

  @override
  String get powertrainConnectFirst =>
      'Connect first; experimental authorization is never kept across connections.';

  @override
  String get powertrainConnectionChanged =>
      'The connection changed — confirm the vehicle again for the new connection.';

  @override
  String get powertrainEnableLabInSettings =>
      'Turn on the experimental battery laboratory in Settings first.';

  @override
  String get powertrainEvidencePhysicalVehicle => 'Project vehicle';

  @override
  String get powertrainEvidenceSourceBacked => 'Source data';

  @override
  String get powertrainEvidenceSyntheticRig => 'Synthetic rig';

  @override
  String get powertrainExperimentalDataDisclosure =>
      'This is a candidate read labelled by the source\'s authors, not a manufacturer or cross-model safety guarantee; ELM327 only forwards the command. The raw command and reply stay in the local diagnostic transcript and are not uploaded automatically by this feature; decoded values are never installed as a PID or added to a gauge. Cancelling does not affect ordinary OBD functions.';

  @override
  String get powertrainExperimentalDialogTitle =>
      'One-shot experimental read-only confirmation';

  @override
  String get powertrainExperimentalIdentityAck =>
      'I have checked the market, model and model year the source knows, and I accept the unconfirmed fields';

  @override
  String get powertrainExperimentalParkedAck =>
      'The vehicle is safely parked; I understand this reads once and the number may still not apply';

  @override
  String powertrainExperimentalWireLine(String responder, int bytes) {
    return 'Accepts RX $responder only, payload length $bytes bytes';
  }

  @override
  String get powertrainFieldListSeparator => ', ';

  @override
  String get powertrainFieldMarket => 'Market';

  @override
  String get powertrainFieldModel => 'Model';

  @override
  String get powertrainFieldModelYear => 'Model year';

  @override
  String get powertrainFieldVariant => 'Variant';

  @override
  String get powertrainFilterAll => 'All';

  @override
  String get powertrainIdentityEvidenceExact => 'direct evidence';

  @override
  String get powertrainIdentityEvidenceNone => 'none';

  @override
  String get powertrainIdentityEvidenceSourcePartial => 'partial evidence';

  @override
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed) {
    return 'Source identity evidence: $fields\nUnconfirmed fields: $unconfirmed';
  }

  @override
  String get powertrainIdentityEvidenceUnknown => 'unknown';

  @override
  String get powertrainInstallButton => 'Install battery signals';

  @override
  String get powertrainInstallConfirm => 'Install';

  @override
  String get powertrainInstallDialogTitle =>
      'Install this model\'s battery signals';

  @override
  String get powertrainInstallDisclosureCommunity =>
      'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. The data comes from community sources and has been independently corroborated; it is still not a manufacturer guarantee.';

  @override
  String get powertrainInstallDisclosureExperimental =>
      'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. This is an experimental decode with no independent-corroboration requirement, unverified on this vehicle, and still not a manufacturer guarantee.';

  @override
  String get powertrainInstallDisclosureReady =>
      'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. The source data is fuller; it is still not a manufacturer guarantee.';

  @override
  String get powertrainInstallDisclosureResearchOnly =>
      'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. This entry is for research only and should not be installed.';

  @override
  String get powertrainInstallCatalogShaMissing =>
      'Cannot install: this catalog snapshot has no verified SHA-256, so nothing in it can be trusted.';

  @override
  String get powertrainInstallPersistFailed =>
      'Cannot install: the list of installed profiles could not be saved. Try again; nothing was added to PID management.';

  @override
  String get powertrainInstallProfileNotInCatalog =>
      'Cannot install: that profile is not in the verified catalog.';

  @override
  String get powertrainInstallProfileNotInstallable =>
      'Cannot install: this profile is not in a state that can become live PIDs.';

  @override
  String get powertrainInstallYearOutOfRange =>
      'Cannot install: that model year is outside this profile\'s documented year range.';

  @override
  String get powertrainInstallIdentityAck =>
      'My vehicle matches the market, model and model year above';

  @override
  String get powertrainInstalledRemoveButton => 'Installed · remove signals';

  @override
  String powertrainInstalledSignalsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Installed $count signals. Add them to the dashboard from the PID page; every connection needs a vehicle confirmation.',
      one: 'Installed 1 signal. Add it to the dashboard from the PID page; every connection needs a vehicle confirmation.',
    );
    return '$_temp0';
  }

  @override
  String get powertrainNoMatchBody =>
      'Try a make or model name, or switch to another powertrain type.';

  @override
  String get powertrainNoMatchTitle => 'No matching vehicle';

  @override
  String get powertrainNotInstallableInThisRelease =>
      'Not installable in this release';

  @override
  String powertrainPrimarySource(String name, String license) {
    return 'Primary source: $name ($license)';
  }

  @override
  String get powertrainProbeChecksPassed =>
      'Passed the responder, echo, exact length, formula and range checks.';

  @override
  String get powertrainProbeConnectForOneShot =>
      'Connect for a one-shot read-only query';

  @override
  String get powertrainProbeConnectToTryOnce => 'Connect to try one read first';

  @override
  String get powertrainProbeDidNotFinish =>
      'The one-shot query did not finish; no value was published or kept.';

  @override
  String get powertrainProbeEnableLabFirst =>
      'Turn on the laboratory in Settings first';

  @override
  String get powertrainProbeInProgress => 'Reading once…';

  @override
  String get powertrainProbeNoValuePublished =>
      'No value was published; a structural or decode error is quarantined until you reconnect.';

  @override
  String get powertrainProbeOnceButton => 'Read once only';

  @override
  String get powertrainProbePassedTitle => 'One-shot query passed';

  @override
  String get powertrainProbePickOneRead => 'Pick one command, read once';

  @override
  String get powertrainProbeReconnectFirst => 'Reconnect, then try again';

  @override
  String get powertrainProbeRefusedTitle => 'One-shot query refused';

  @override
  String get powertrainProbeTryOnceFirst => 'Try one read first';

  @override
  String get powertrainProfileNotVerified =>
      'The profile is not in the verified catalog';

  @override
  String get powertrainQuarantinedPill => 'Quarantined · reconnect';

  @override
  String get powertrainRefusedCatalogHashInvalid =>
      'Not authorized: the catalog\'s integrity hash is not valid, so nothing in it can be read.';

  @override
  String get powertrainRefusedCommandNotInProfile =>
      'Not authorized: that command is not one of this verified profile\'s own commands.';

  @override
  String get powertrainRefusedLabClosed =>
      'The experimental battery laboratory was switched off before this read could be authorized.';

  @override
  String get powertrainRefusedProfileFailedValidation =>
      'Not authorized: this profile did not pass catalog validation with the model year you chose.';

  @override
  String get powertrainRefusedProfileNotInCatalog =>
      'Not authorized: this profile is not in the verified catalog.';

  @override
  String get powertrainRefusedProfileNotProbeable =>
      'Not authorized: this profile is not one that can be read once experimentally.';

  @override
  String get powertrainRefusedQuarantinedAfterRejectedRead =>
      'Quarantined for this connection: an earlier one-shot read did not pass its structural checks. Reconnect before trying again.';

  @override
  String get powertrainRefusedNotConnectedOrNotInForeground =>
      'The one-shot read was not started: nothing is connected, or the app was not in the foreground.';

  @override
  String get powertrainRefusedNoLiveAuthorization =>
      'The one-shot read was not started: no single-use authorization is being held. None was given, or it has expired, gone into cooldown, or been quarantined.';

  @override
  String get powertrainRefusedDiscardedAtLifecycleBoundary =>
      'The connection or the foreground state changed while the one-shot read was running, so its answer was discarded instead of shown. Nothing failed, and nothing was kept.';

  @override
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap) {
    return 'Quarantined for this connection: the same command has already been tried $attemptCap times. Reconnect before trying again.';
  }

  @override
  String get powertrainResearchOnlyNeverQueries =>
      'Research only — never queries';

  @override
  String get powertrainRestoreStorageErrorRetry =>
      'A storage error happened while restoring earlier installs. It has been rescheduled — try again.';

  @override
  String powertrainSecondarySource(String name, String license) {
    return 'Independent corroboration: $name ($license)';
  }

  @override
  String powertrainSignalCount(int count) {
    return 'Signals: $count';
  }

  @override
  String powertrainSourceSha256(String hash) {
    return 'Source file SHA-256: $hash…';
  }

  @override
  String get powertrainStatusCommunity => 'Community · unverified';

  @override
  String get powertrainStatusExperimental => 'Experimental · unverified';

  @override
  String get powertrainStatusExperimentalProbeOnly =>
      'Experimental · read once';

  @override
  String get powertrainStatusReady => 'Fuller source data';

  @override
  String get powertrainStatusResearchOnly => 'Research only';

  @override
  String powertrainUninstalledSignalsSnack(String name) {
    return 'Removed the installed signals for $name.';
  }

  @override
  String powertrainVehicleYearFixed(int year) {
    return 'Model year: $year';
  }

  @override
  String get powertrainVehicleYearLabel => 'Model year';

  @override
  String get recommendedPurchaseDisclosure =>
      'This is a maintainer affiliate link; a qualifying purchase may pay the maintainer a commission. It is not an adapter certification or a purchase guarantee. Listing contents and hardware revisions can change, so check the full model number and NCC number before buying. You are also free to look for other sellers yourself.';

  @override
  String get recommendedPurchaseHeading => 'Recommended adapter';

  @override
  String recommendedPurchaseModelLine(String model, String approval) {
    return 'Model $model · NCC $approval';
  }

  @override
  String recommendedPurchaseNoAdapterYet(String store) {
    return 'No adapter yet? See the recommended one on $store';
  }

  @override
  String recommendedPurchaseOpenFailed(String store) {
    return 'Could not open the $store link';
  }

  @override
  String get recommendedPurchaseShortDisclosureAction =>
      'Full disclosure in Settings';

  @override
  String get recommendedPurchaseShortDisclosureLead =>
      'This is an affiliate link, not an adapter certification.';

  @override
  String get recommendedPurchaseStoreShopee => 'Shopee';

  @override
  String recommendedPurchaseViewOnStore(String store) {
    return 'View on $store';
  }

  @override
  String get semanticsFieldSeparator => ', ';

  @override
  String get settingsAdapterConcernsFooter =>
      'These are places where the adapter\'s account of itself does not add up, not evidence that it misread the car. The only way to confirm a value is a second independent measurement (see the field guide).';

  @override
  String get settingsAdapterNoContradictions =>
      'No self-description contradictions found. That only means it is consistent about itself — it is not evidence that the chip is genuine, and not evidence that the numbers it reports are correct. On a clone, the version string is just text somebody chose.';

  @override
  String get settingsAdapterNoVersion => '(no version reported)';

  @override
  String get settingsAdapterSelfReportTitle =>
      'What the adapter says about itself';

  @override
  String get settingsBatteryLabDialogBody =>
      'These are reverse-engineered candidate sources, not manufacturer documentation, and not Telltale support for your vehicle. Even a read-only query can wake a controller; a decoded number may look plausible and still not apply.';

  @override
  String get settingsBatteryLabDialogTitle => 'Turn on the battery laboratory';

  @override
  String get settingsBatteryLabDisableNotSaved =>
      'The battery laboratory is off for this run, but the setting could not be saved; the next launch may show the laboratory again, and every query still needs its own confirmation.';

  @override
  String get settingsBatteryLabEnableNotSaved =>
      'Could not save the battery laboratory setting; it stays off.';

  @override
  String get settingsBatteryLabEvidenceAck =>
      'I understand that the source data and the synthetic tests do not prove this applies to my own vehicle';

  @override
  String get settingsBatteryLabSwitchSubtitle =>
      'Only reveals one-shot read-only queries whose sources are complete and hash-bound. It does not install PIDs, poll, add gauges, or treat research data as support.';

  @override
  String get settingsBatteryLabSwitchTitle =>
      'Battery laboratory (experimental)';

  @override
  String get settingsBatteryLabUnlockReadOnly =>
      'Unlock one-shot read-only queries only';

  @override
  String get settingsBatteryLabWireAck =>
      'I understand this unlocks only one-shot queries at fixed Mode 21/22 addresses from the catalog — not scanning, not a diagnostic session, not security access, not writing, not control';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsCatalogChoose => 'Choose from the official catalog';

  @override
  String get settingsCatalogCorrupt =>
      'The official offline catalog is damaged or could not be loaded; nothing was applied.';

  @override
  String get settingsCatalogNothingApplicable =>
      'This official configuration has no field that can be applied safely to the current formulas; the existing profile is unchanged.';

  @override
  String get settingsCatalogScope =>
      'Official catalogs: U.S. EPA, Taiwan MOEA, Canada NRCan. Each snapshot is that market only, not every brand or year worldwide.';

  @override
  String get settingsCatalogVerifying => 'Verifying the offline catalog…';

  @override
  String get settingsCatalogChooseMarket =>
      'Choose which official catalog to browse';

  @override
  String get settingsCatalogMarketTw => 'Taiwan (MOEA Energy Administration)';

  @override
  String get settingsCatalogMarketUs => 'United States (EPA)';

  @override
  String get settingsTwCertificationYear => 'Certification year';

  @override
  String get settingsTwMake => 'Taiwan make';

  @override
  String settingsTwPickerScope(int firstYear, int lastYear) {
    return 'Taiwan-market certification rows for $firstYear–$lastYear only. The year is the Energy Administration certification calendar year, not a U.S. model year. A matching make/model string is not an EPA configuration.';
  }

  @override
  String get settingsTwPickerTitle => 'Official Taiwan vehicle catalog';

  @override
  String get settingsTwReferenceMassNotCurb =>
      'Reference vehicle mass is not curb mass and is not applied.';

  @override
  String settingsTwWillApplyOnly(String fields) {
    return 'Only $fields will be applied. Reference mass, VE, Cd, frontal area, Crr and transmission efficiency stay unresolved.';
  }

  @override
  String get settingsClose => 'Close';

  @override
  String get settingsConnectionSection => 'Connection';

  @override
  String get settingsDiagnosticsSection => 'Diagnostic transcript';

  @override
  String get settingsDisconnect => 'Disconnect';

  @override
  String settingsDrivetrainEfficiency(int percent) {
    return 'Transmission efficiency $percent %';
  }

  @override
  String settingsEpaApplyFields(int count) {
    return 'Apply $count official fields';
  }

  @override
  String get settingsEpaChooseExact => 'Choose an exact configuration';

  @override
  String get settingsEpaCloseNoFields => 'Close (no fields to apply)';

  @override
  String settingsEpaConfiguration(int epaId) {
    return 'EPA configuration $epaId';
  }

  @override
  String settingsEpaCylinders(int count) {
    return '$count cyl';
  }

  @override
  String get settingsEpaDriveUnknown => 'Drive unknown';

  @override
  String get settingsEpaFuelUnknown => 'Fuel unknown';

  @override
  String get settingsEpaMake => 'EPA make';

  @override
  String get settingsEpaModel => 'Model';

  @override
  String get settingsEpaNoConfigurations =>
      'No configurations available for this model';

  @override
  String get settingsEpaNoSafeFields =>
      'This configuration has no field that can be applied safely to the current formulas; nothing is guessed.';

  @override
  String get settingsEpaPickInOrder =>
      'Choose model year, make and model in order';

  @override
  String settingsEpaPickerScope(int firstYear, int lastYear) {
    return 'U.S.-market snapshot configurations for $firstYear–$lastYear only. Models that share a name still need the model year, transmission, fuel and EPA ID to tell them apart.';
  }

  @override
  String get settingsEpaPickerTitle => 'Official U.S. EPA vehicle catalog';

  @override
  String settingsEpaWillApplyOnly(String fields) {
    return 'Only $fields will be applied. Mass, VE, Cd, frontal area, Crr and transmission efficiency stay unresolved.';
  }

  @override
  String get settingsEpaYear => 'Model year';

  @override
  String get settingsExperimentalSection => 'Experimental';

  @override
  String get settingsFieldDisplacement => 'Displacement';

  @override
  String get settingsFieldDragCoefficient => 'Drag coefficient Cd';

  @override
  String get settingsFieldDrivetrain => 'Drivetrain';

  @override
  String get settingsFieldFrontalArea => 'Frontal area';

  @override
  String get settingsFieldFuel => 'Fuel';

  @override
  String get settingsFieldMass => 'Mass';

  @override
  String get settingsFieldMassWithDriver => 'Mass (with driver)';

  @override
  String get settingsFieldRollingResistance => 'Rolling resistance Crr';

  @override
  String get settingsFieldVolumetricEfficiency => 'Volumetric efficiency VE';

  @override
  String settingsFuelAfrAndDensity(double afr, int density) {
    return 'Air-fuel ratio $afr · density $density g/L';
  }

  @override
  String get settingsFuelAndDrivetrainSection => 'Fuel and drivetrain';

  @override
  String get settingsFuelTypeLabel => 'Fuel type';

  @override
  String get settingsGaugeSkinBody =>
      'Not just a colour change — each one has a different dial face, needle and motion. All of them work on dark and light backgrounds.';

  @override
  String get settingsGaugeSkinTitle => 'Gauge style';

  @override
  String get settingsGoToConnect => 'Go to Connect';

  @override
  String get settingsHeadline => 'Settings';

  @override
  String get settingsLicenseLegalese =>
      'Powertrain battery sources, transformations, and reuse terms are bundled with this app.';

  @override
  String get settingsListSeparator => ', ';

  @override
  String get settingsManualCommandBody =>
      'Send one command straight to the adapter — for example ATI, ATDPN, 0100. It joins the same queue as normal polling and does not jump ahead.';

  @override
  String get settingsManualCommandFieldLabel => 'Command';

  @override
  String get settingsManualCommandNoContent => '(no response content)';

  @override
  String get settingsManualCommandSend => 'Send';

  @override
  String get settingsManualCommandTitle => 'Manual command';

  @override
  String get settingsNotConnected => 'Not connected';

  @override
  String get settingsOpenSourceLicenses => 'Open source and data licences';

  @override
  String get settingsProfileConfirmAfterConnect =>
      'Connect to confirm this vehicle';

  @override
  String get settingsProfileConfirmButton =>
      'Confirm this vehicle for this connection';

  @override
  String get settingsProfileConfirmedButton => 'Confirmed for this connection';

  @override
  String get settingsProfileConfirmedDetail =>
      'The profile is confirmed for this connection. Changing any value, or reconnecting, means confirming again.';

  @override
  String get settingsProfileEstimatesIntro =>
      'Horsepower, torque and fuel use are estimated from these parameters; the closer they are to the actual vehicle, the more the estimates mean.';

  @override
  String get settingsProfileNameProvesNothing =>
      'A brand name or a VIN alone does not establish mass, drag, VE or transmission efficiency.';

  @override
  String get settingsProfileUnconfirmedConnectedDetail =>
      'Not confirmed on this connection. Measured OBD readings are still shown, but values estimated from mass, VE and drag are not.';

  @override
  String get settingsProfileUnconfirmedDisconnectedDetail =>
      'Connect to this vehicle before confirming. Confirmation expires on every reconnect, so one car\'s profile is never applied to the next.';

  @override
  String get settingsProvenanceNoneExact =>
      'No field has been resolved exactly to this vehicle; generic, hand-entered and older source values all still need confirming.';

  @override
  String settingsProvenanceOnlyExact(String fields) {
    return 'Fields with an exact official source: $fields. Every other field still needs confirming one by one.';
  }

  @override
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  ) {
    return 'Provenance: official or manufacturer $official / $total fields · user entered $user / $total · generic default $generic / $total · scientific model $scientific / $total';
  }

  @override
  String settingsProvenancePublishers(String publishers) {
    return 'Sources: $publishers';
  }

  @override
  String settingsProvenanceResolution(
    int exact,
    int sessionConfirmed,
    int unresolved,
    int ambiguous,
    int conflict,
    int total,
  ) {
    return 'Resolution: official exact $exact / $total fields · confirmed this session $sessionConfirmed / $total · unresolved $unresolved / $total · ambiguous $ambiguous / $total · conflicting $conflict / $total';
  }

  @override
  String get settingsStandardsFooter =>
      'This app\'s OBD2 implementation follows public standards including SAE J1979 and the ELM327 datasheet; every formula and AT command that affects hardware behaviour is cross-verified, and the results are recorded in docs/protocol-deviations.zh-TW.md. This app is not affiliated with Torque or Torque Pro.';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'Follow system';

  @override
  String get settingsVehicleProfileSection => 'Vehicle profile';

  @override
  String get settingsVinConflict => 'VIN conflict';

  @override
  String get settingsVinConflictDetail =>
      'Controllers reported different VINs, so the vehicle identity cannot be confirmed; every candidate was discarded.';

  @override
  String get settingsVinNotRead => 'VIN not read yet';

  @override
  String get settingsVinNotReadConnectedDetail =>
      'Mode 09 VIN can be read from the vehicle now; the identity is kept only for this connection. The raw diagnostic transcript may still contain the VIN.';

  @override
  String get settingsVinNotReadDisconnectedDetail =>
      'Once connected, the VIN the vehicle reports about itself can be read; the identity does not carry into the next connection. The raw diagnostic transcript may still contain the VIN.';

  @override
  String get settingsVinRead => 'Read VIN';

  @override
  String get settingsVinReading => 'Reading…';

  @override
  String get settingsVinReportedDetail =>
      'A VIN is what the vehicle reports about itself; it does not verify the model\'s specifications. The identity does not cross connections; the diagnostic transcript may still contain the VIN.';

  @override
  String get settingsVinSimulatorReported => 'Simulator-reported VIN';

  @override
  String get settingsVinUnavailable => 'VIN unavailable';

  @override
  String get settingsVinUnavailableDetail =>
      'The vehicle may not offer one, the reply may have been incomplete, or it was not read on this connection; nothing is guessed and no characters are filled in.';

  @override
  String get settingsVinVehicleReported => 'Vehicle-reported VIN';

  @override
  String get startupCannotComplete => 'Cannot finish startup checks';

  @override
  String get startupChecking =>
      'Checking local share cache and telemetry records';

  @override
  String get startupRestartHint =>
      'Local share cache or telemetry records could not be confirmed. Fully quit and reopen Telltale so the wrong file is not overwritten, deleted, or shared.';

  @override
  String get startupRestartRequired => 'Restart required to continue safely';

  @override
  String get startupRetry => 'Retry';

  @override
  String get startupRetryHint =>
      'Keep Telltale in the foreground, then retry after other file work finishes. Recording, replay, export and delete stay closed until startup completes.';

  @override
  String get telemetryArtifactRestartRequired =>
      'The state of local file work cannot be confirmed. Quit Telltale completely and reopen it before continuing';

  @override
  String get telemetryBlockedByRecorder => 'Stop and save the recording first';

  @override
  String get telemetryCancel => 'Cancel';

  @override
  String get telemetryDamagedCollision =>
      'A finished and an unfinished file share this id — neither was chosen';

  @override
  String get telemetryDamagedCorrupt =>
      'The recording is damaged and cannot be read safely';

  @override
  String telemetryDamagedFileTime(String time) {
    return 'File time $time';
  }

  @override
  String get telemetryDelete => 'Delete';

  @override
  String telemetryDeleteDamagedBody(String id, String time) {
    return 'This deletes $id (file time $time). It cannot be undone.';
  }

  @override
  String get telemetryDeleteDamagedTitle => 'Delete this damaged recording?';

  @override
  String get telemetryDeleteDamagedTooltip => 'Delete damaged recording';

  @override
  String telemetryDeleteFailed(String reason) {
    return 'Delete did not finish: $reason';
  }

  @override
  String get telemetryDeleteNeedsConfirmation => 'Confirm this delete first';

  @override
  String telemetryDeleteSessionBody(String time) {
    return 'This deletes the recording from $time. It cannot be undone.';
  }

  @override
  String get telemetryDeleteSessionTitle => 'Delete this local recording?';

  @override
  String get telemetryDemoData => 'Built-in simulator data';

  @override
  String get telemetryDismissNotice => 'Dismiss';

  @override
  String get telemetryEndedByBackground =>
      'Stopped when Telltale went to the background';

  @override
  String get telemetryEndedByConfigurationChanged =>
      'The PID selection changed';

  @override
  String get telemetryEndedByDisconnect =>
      'Stopped when the connection dropped';

  @override
  String telemetryEndedByDurationLimit(int minutes) {
    return 'Reached the $minutes-minute limit';
  }

  @override
  String get telemetryEndedByLibrarySizeLimit =>
      'Local recording storage is full';

  @override
  String get telemetryEndedByRecoveredAfterInterruption =>
      'Recovered after the last interruption';

  @override
  String get telemetryEndedBySessionReplacement =>
      'The connection session was replaced';

  @override
  String get telemetryEndedBySessionSizeLimit =>
      'This recording reached its size limit';

  @override
  String get telemetryEndedByStorageBackpressure => 'Storage could not keep up';

  @override
  String get telemetryEndedByStorageFailure => 'Saving failed';

  @override
  String get telemetryEndedByUser => 'Stopped by you';

  @override
  String get telemetryExport => 'Export';

  @override
  String get telemetryExportCsv => 'Export CSV';

  @override
  String telemetryExportFailed(String reason) {
    return 'Export did not finish: $reason';
  }

  @override
  String get telemetryExportJson => 'Export JSON';

  @override
  String get telemetryExportSheetTitle => 'Export a local recording';

  @override
  String telemetryGapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gaps',
      one: '1 gap',
    );
    return '$_temp0';
  }

  @override
  String telemetryHistoryEntrySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved groups — replay and export offline',
      one: '1 saved group — replay and export offline',
    );
    return '$_temp0';
  }

  @override
  String telemetryLibraryBytes(String used, int limit) {
    return '$used/$limit MiB';
  }

  @override
  String telemetryLibraryGroupCount(int groups, int limit) {
    return '$groups/$limit groups';
  }

  @override
  String telemetryLibraryOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more groups not shown',
      one: '1 more group not shown',
    );
    return '$_temp0';
  }

  @override
  String telemetryLibraryQuotaSemantics(
    int groups,
    int groupLimit,
    String used,
    int byteLimit,
  ) {
    return 'Local storage: $groups of $groupLimit groups, $used of $byteLimit MiB';
  }

  @override
  String get telemetryNotConnected => 'Not connected';

  @override
  String get telemetryOfflineSampledReplay => 'Offline sampled replay';

  @override
  String get telemetryOpenHistory => 'Open local recordings';

  @override
  String get telemetryPause => 'Pause';

  @override
  String get telemetryPendingOwnerRecovery =>
      'This process still holds the operation. If it stays here, quit Telltale completely and reopen it';

  @override
  String telemetryPhraseJoin(String first, String second) {
    return '$first. $second';
  }

  @override
  String get telemetryPlay => 'Play';

  @override
  String telemetryRecorderDisclosure(int laneLimit, int activeCount) {
    return 'Records only the OBD signals you have enabled — no location, VIN, or account data. Trends show at most $laneLimit signals; a recording keeps all $activeCount enabled signals and adds estimated horsepower and estimated fuel rate, which rest on the vehicle assumptions.';
  }

  @override
  String get telemetryRecorderPhaseAwaitingValues =>
      'Recording — no values yet';

  @override
  String get telemetryRecorderPhaseCompleted => 'Recording saved';

  @override
  String get telemetryRecorderPhaseFailed => 'Saving the recording failed';

  @override
  String get telemetryRecorderPhaseFinalizing => 'Saving the recording';

  @override
  String get telemetryRecorderPhaseIdle => 'Foreground local recording';

  @override
  String get telemetryRecorderPhasePreparing => 'Preparing to record';

  @override
  String get telemetryRecorderPhaseRecording => 'Recording';

  @override
  String telemetryRecorderStripRecording(String duration) {
    return 'Recording $duration';
  }

  @override
  String telemetryRecoveryCleaned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unfinished files with no valid values were cleaned up',
      one: '1 unfinished file with no valid values was cleaned up',
    );
    return '$_temp0';
  }

  @override
  String telemetryRecoveryDamaged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count damaged or conflicting files were left unchanged',
      one: '1 damaged or conflicting file was left unchanged',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryDamagedNote =>
      'Damaged content is never used for replay or export, and can only be deleted by hand while it is safe to do so.';

  @override
  String telemetryRecoveryInstalled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interrupted recordings were safely sealed',
      one: '1 interrupted recording was safely sealed',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryTitle =>
      'Startup check of the recordings finished';

  @override
  String get telemetryReload => 'Reload';

  @override
  String telemetryReplayBreakCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count breaks',
      one: '1 break',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayLoadFailed => 'Could not load the recording';

  @override
  String telemetryReplayPositionSemantics(int percent) {
    return 'Replay position $percent%';
  }

  @override
  String telemetryReplaySampleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sampled points',
      one: '1 sampled point',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayTitle => 'Recording replay';

  @override
  String get telemetryReplayUnreadable =>
      'The recording is damaged or cannot be read';

  @override
  String get telemetryRestartToRepairSave =>
      'Saving did not finish — restart Telltale to repair the recordings';

  @override
  String get telemetryRestartToRepairStartup =>
      'Startup cleanup did not finish — restart Telltale to repair the recordings';

  @override
  String get telemetryReturnToTrends => 'Back to trends';

  @override
  String get telemetryRigData => 'Test rig data';

  @override
  String telemetrySentenceJoin(String first, String second) {
    return '$first. $second';
  }

  @override
  String get telemetrySessionsDamaged => 'Damaged recording files';

  @override
  String get telemetrySessionsEmpty =>
      'No local recordings yet\nConnect, then start recording';

  @override
  String get telemetrySessionsLoadFailed => 'Could not load — retry';

  @override
  String get telemetrySessionsReplayable => 'Recordings you can replay';

  @override
  String get telemetrySessionsTitle => 'Local recordings';

  @override
  String telemetrySignalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count signals',
      one: '1 signal',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStartBusy =>
      'Another recording or file operation has not finished';

  @override
  String get telemetryStartCannotCreateFile =>
      'Could not create the recording file';

  @override
  String get telemetryStartInvalidConfiguration =>
      'This PID selection cannot be recorded safely — check the definitions';

  @override
  String get telemetryStartInvalidatedBackground =>
      'Telltale went to the background — no recording started';

  @override
  String get telemetryStartInvalidatedDisconnect =>
      'The connection dropped — no recording started';

  @override
  String get telemetryStartInvalidatedSessionReplacement =>
      'The connection session was replaced — no recording started';

  @override
  String get telemetryStartLibraryByteLimit =>
      'Not enough local storage for a recording — export or delete some first';

  @override
  String telemetryStartLibraryGroupLimit(int limit) {
    return 'Local recordings reached the limit of $limit — export or delete some first';
  }

  @override
  String get telemetryStartMoving => 'Park the vehicle first';

  @override
  String get telemetryStartNeedsActivePid => 'Enable at least one PID first';

  @override
  String get telemetryStartNeedsConnection =>
      'Connect before starting a recording';

  @override
  String get telemetryStartNeedsForeground =>
      'Bring Telltale to the foreground before starting a recording';

  @override
  String get telemetryStartRecording => 'Recording started';

  @override
  String get telemetryStartRecordingButton => 'Start recording';

  @override
  String get telemetryStartSpeedUnknown =>
      'Cannot confirm the vehicle is stopped — disconnect first';

  @override
  String get telemetryStartTooManyPids =>
      'Recording keeps the estimated-power and estimated-fuel columns — turn some PIDs off first';

  @override
  String get telemetryStarting => 'Starting';

  @override
  String get telemetryStatusBusError => 'Bus error';

  @override
  String telemetryStatusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count statuses',
      one: '1 status',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStatusFormulaError => 'Formula error';

  @override
  String get telemetryStatusHeaderMismatch => 'Header does not match this bus';

  @override
  String get telemetryStatusNoAnswer => 'No answer — will retry';

  @override
  String get telemetryStatusStale => 'Data is stale';

  @override
  String get telemetryStatusUnsafeServiceRefusal =>
      'Not a read-only query — nothing was sent';

  @override
  String get telemetryStatusUnsupported =>
      'The controller answered that it does not support this';

  @override
  String get telemetryStopAndSave => 'Stop and save';

  @override
  String telemetryValueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count valid values',
      one: '1 valid value',
    );
    return '$_temp0';
  }

  @override
  String get transcriptDelete => 'Delete';

  @override
  String get transcriptDeleteBusy => 'Another file operation has not finished.';

  @override
  String get transcriptDeleteFailed =>
      'Could not delete the previous connection\'s transcript.';

  @override
  String get transcriptDeleteRefusedBySafety =>
      'The current speed or connection state does not allow deleting the transcript.';

  @override
  String get transcriptExport => 'Export';

  @override
  String get transcriptExportButton => 'Export transcript';

  @override
  String get transcriptExportExplanation =>
      'This connection keeps the opening handshake and the most recent raw traffic; if a long connection drops the middle, the file says so. When something will not read on the car, exporting the transcript and bringing it back is worth far more than one message on screen.';

  @override
  String transcriptExportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get transcriptExportWithHex => 'With hex';

  @override
  String get transcriptNothingToExport => 'There is no transcript to export.';

  @override
  String transcriptRecoveredBody(String timestamp, String size) {
    return 'Left at $timestamp, $size. It survived the system killing Telltale or the phone losing power.';
  }

  @override
  String get transcriptRecoveredChanged =>
      'The previous connection\'s transcript has changed — check it again.';

  @override
  String get transcriptRecoveredTitle =>
      'Transcript from the previous connection';

  @override
  String transcriptSizeBytes(int bytes) {
    String _temp0 = intl.Intl.pluralLogic(
      bytes,
      locale: localeName,
      other: '$bytes bytes',
      one: '1 byte',
    );
    return '$_temp0';
  }

  @override
  String get trendAxisNow => 'Now';

  @override
  String get trendChooseSignals => 'Choose signals';

  @override
  String get trendLiveData => 'Live data';

  @override
  String get trendNoSignalsBody =>
      'Enable the signals you want to watch on the PID page first.';

  @override
  String get trendNoSignalsTitle => 'No trend signals available';

  @override
  String get trendNoUnits => 'No units';

  @override
  String trendPickSignalsBody(int limit) {
    return 'Compare up to $limit signals. This does not change which PIDs are polled.';
  }

  @override
  String get trendPickSignalsTitle => 'Choose trend signals';

  @override
  String trendRemoveSignal(String name) {
    return 'Remove $name';
  }

  @override
  String get trendSelectionSaveFailed =>
      'Could not save the trend display selection';

  @override
  String trendSheetBody(int limit) {
    return 'Choose at most $limit. This only changes the chart, not PID polling or a recording in progress.';
  }

  @override
  String trendSheetDone(int selected, int limit) {
    return 'Done · $selected/$limit';
  }

  @override
  String get trendSignalNoLongerActive =>
      'One of those signals is no longer in the PID watch list';

  @override
  String get trendSignalsHeading => 'Trend signals';

  @override
  String trendTooManySelected(int limit) {
    return 'Choose at most $limit';
  }

  @override
  String trendWindowSemantics(int seconds) {
    return 'Showing the last $seconds seconds';
  }

  @override
  String get wearBack => 'Back';

  @override
  String get wearBatteryVoltageLabel => 'Battery';

  @override
  String get wearBleAdapters => 'BLE adapters';

  @override
  String get wearCancel => 'Cancel';

  @override
  String get wearConfirmVehicle => 'Confirm vehicle';

  @override
  String get wearConfirmVehicleAccept => 'Yes, this car';

  @override
  String get wearConfirmVehicleBody =>
      'Once confirmed, the read-only battery queries for this model are polled for the rest of this connection. The wrong model can return a plausible but wrong number — cancel if you are not sure.';

  @override
  String wearConnectFailed(String adapter) {
    return 'Could not connect: $adapter';
  }

  @override
  String get wearConnecting => 'Connecting…';

  @override
  String get wearDemoSimulator => 'Demo simulator';

  @override
  String get wearDisconnect => 'Disconnect';

  @override
  String get wearDisconnectQuestion => 'Disconnect?';

  @override
  String get wearNoDevicesFound => 'No devices found';

  @override
  String get wearPermissionBluetooth => 'Bluetooth';

  @override
  String get wearPermissionLocation => 'Location';

  @override
  String get wearScanAgain => 'Rescan';

  @override
  String get wearScanFailed => 'Scan failed — try again';

  @override
  String wearScanPermissionNeeded(String permission) {
    return 'Scanning needs $permission permission';
  }

  @override
  String wearScanPermissionPermanentlyDenied(String permission) {
    return '$permission permission is permanently denied — turn it on in system settings, then try again';
  }

  @override
  String get wearScanning => 'Scanning…';

  @override
  String get telemetryRecorderNotRecording => 'Not recording';

  @override
  String get dtcKindStored => 'Stored';

  @override
  String get dtcKindPending => 'Pending';

  @override
  String get dtcKindPermanent => 'Permanent';

  @override
  String get dtcKindStoredExplanation =>
      'A confirmed fault; the dashboard fault lamp is usually lit.';

  @override
  String get dtcKindPendingExplanation =>
      'Detected once, and has not yet reached the confirmation threshold.';

  @override
  String get dtcKindPermanentExplanation =>
      'Cannot be cleared with a scan tool. The ECU clears it itself, and only once it has confirmed the repair.';

  @override
  String get dtcSystemPowertrain => 'Powertrain';

  @override
  String get dtcSystemChassis => 'Chassis';

  @override
  String get dtcSystemBody => 'Body';

  @override
  String get dtcSystemNetwork => 'Network';

  @override
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions =>
      'Fuel and air metering, and auxiliary emission controls';

  @override
  String get dtcSubsystemFuelAirMetering => 'Fuel and air metering';

  @override
  String get dtcSubsystemFuelAirMeteringInjectorCircuit =>
      'Fuel and air metering (injector circuit)';

  @override
  String get dtcSubsystemIgnitionOrMisfire => 'Ignition system or misfire';

  @override
  String get dtcSubsystemAuxiliaryEmissionControls =>
      'Auxiliary emission controls';

  @override
  String get dtcSubsystemSpeedAndIdleControl =>
      'Vehicle speed control and idle control system';

  @override
  String get dtcSubsystemComputerOutputCircuit => 'Computer output circuit';

  @override
  String get dtcSubsystemTransmission => 'Transmission';

  @override
  String get dtcSubsystemControlModuleSignals =>
      'Control modules, input and output signals';

  @override
  String get dtcDescriptionB0001 => 'Driver airbag deployment control fault';

  @override
  String get dtcDescriptionP0011 =>
      'Camshaft position A — timing over-advanced or system performance (Bank 1)';

  @override
  String get dtcDescriptionP0014 =>
      'Camshaft position B — timing over-advanced or system performance (Bank 1)';

  @override
  String get dtcDescriptionP0016 =>
      'Crankshaft position – camshaft position correlation (Bank 1 Sensor A)';

  @override
  String get dtcDescriptionP0087 => 'Fuel rail/system pressure too low';

  @override
  String get dtcDescriptionP0088 => 'Fuel rail/system pressure too high';

  @override
  String get dtcDescriptionP0100 =>
      'Mass air flow (MAF) sensor circuit malfunction';

  @override
  String get dtcDescriptionP0101 =>
      'Mass air flow sensor range/performance problem';

  @override
  String get dtcDescriptionP0102 => 'Mass air flow sensor circuit low input';

  @override
  String get dtcDescriptionP0103 => 'Mass air flow sensor circuit high input';

  @override
  String get dtcDescriptionP0105 =>
      'Manifold absolute pressure/barometric pressure sensor circuit malfunction';

  @override
  String get dtcDescriptionP0106 =>
      'Manifold absolute pressure sensor range/performance problem';

  @override
  String get dtcDescriptionP0107 =>
      'Manifold absolute pressure sensor circuit low input';

  @override
  String get dtcDescriptionP0108 =>
      'Manifold absolute pressure sensor circuit high input';

  @override
  String get dtcDescriptionP0110 =>
      'Intake air temperature sensor circuit malfunction';

  @override
  String get dtcDescriptionP0111 =>
      'Intake air temperature sensor range/performance problem';

  @override
  String get dtcDescriptionP0112 =>
      'Intake air temperature sensor circuit low input';

  @override
  String get dtcDescriptionP0113 =>
      'Intake air temperature sensor circuit high input';

  @override
  String get dtcDescriptionP0115 =>
      'Engine coolant temperature sensor circuit malfunction';

  @override
  String get dtcDescriptionP0116 =>
      'Engine coolant temperature sensor range/performance problem';

  @override
  String get dtcDescriptionP0117 =>
      'Engine coolant temperature sensor circuit low input';

  @override
  String get dtcDescriptionP0118 =>
      'Engine coolant temperature sensor circuit high input';

  @override
  String get dtcDescriptionP0120 =>
      'Throttle position sensor circuit malfunction';

  @override
  String get dtcDescriptionP0121 =>
      'Throttle position sensor range/performance problem';

  @override
  String get dtcDescriptionP0122 =>
      'Throttle position sensor circuit low input';

  @override
  String get dtcDescriptionP0123 =>
      'Throttle position sensor circuit high input';

  @override
  String get dtcDescriptionP0125 =>
      'Insufficient coolant temperature for closed-loop fuel control';

  @override
  String get dtcDescriptionP0128 =>
      'Coolant temperature below thermostat regulating temperature';

  @override
  String get dtcDescriptionP0130 =>
      'Oxygen sensor circuit malfunction (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0131 =>
      'Oxygen sensor circuit low voltage (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0132 =>
      'Oxygen sensor circuit high voltage (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0133 =>
      'Oxygen sensor circuit slow response (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0134 =>
      'Oxygen sensor circuit no activity detected (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0135 =>
      'Oxygen sensor heater circuit malfunction (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0136 =>
      'Oxygen sensor circuit malfunction (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0137 =>
      'Oxygen sensor circuit low voltage (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0138 =>
      'Oxygen sensor circuit high voltage (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0140 =>
      'Oxygen sensor circuit no activity detected (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0141 =>
      'Oxygen sensor heater circuit malfunction (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0150 =>
      'Oxygen sensor circuit malfunction (Bank 2 Sensor 1)';

  @override
  String get dtcDescriptionP0155 =>
      'Oxygen sensor heater circuit malfunction (Bank 2 Sensor 1)';

  @override
  String get dtcDescriptionP0156 =>
      'Oxygen sensor circuit malfunction (Bank 2 Sensor 2)';

  @override
  String get dtcDescriptionP0161 =>
      'Oxygen sensor heater circuit malfunction (Bank 2 Sensor 2)';

  @override
  String get dtcDescriptionP0170 => 'Fuel trim malfunction (Bank 1)';

  @override
  String get dtcDescriptionP0171 => 'System too lean (Bank 1)';

  @override
  String get dtcDescriptionP0172 => 'System too rich (Bank 1)';

  @override
  String get dtcDescriptionP0173 => 'Fuel trim malfunction (Bank 2)';

  @override
  String get dtcDescriptionP0174 => 'System too lean (Bank 2)';

  @override
  String get dtcDescriptionP0175 => 'System too rich (Bank 2)';

  @override
  String get dtcDescriptionP0190 =>
      'Fuel rail pressure sensor circuit malfunction';

  @override
  String get dtcDescriptionP0201 =>
      'Injector circuit malfunction or open — cylinder 1';

  @override
  String get dtcDescriptionP0202 =>
      'Injector circuit malfunction or open — cylinder 2';

  @override
  String get dtcDescriptionP0203 =>
      'Injector circuit malfunction or open — cylinder 3';

  @override
  String get dtcDescriptionP0204 =>
      'Injector circuit malfunction or open — cylinder 4';

  @override
  String get dtcDescriptionP0217 => 'Engine over-temperature condition';

  @override
  String get dtcDescriptionP0221 =>
      'Throttle/pedal position sensor B range/performance problem';

  @override
  String get dtcDescriptionP0222 =>
      'Throttle/pedal position sensor B circuit low input';

  @override
  String get dtcDescriptionP0223 =>
      'Throttle/pedal position sensor B circuit high input';

  @override
  String get dtcDescriptionP0234 =>
      'Turbocharger/supercharger overboost condition';

  @override
  String get dtcDescriptionP0299 =>
      'Turbocharger/supercharger A underboost condition';

  @override
  String get dtcDescriptionP0300 =>
      'Random or multiple cylinder misfire detected';

  @override
  String get dtcDescriptionP0301 => 'Cylinder 1 misfire detected';

  @override
  String get dtcDescriptionP0302 => 'Cylinder 2 misfire detected';

  @override
  String get dtcDescriptionP0303 => 'Cylinder 3 misfire detected';

  @override
  String get dtcDescriptionP0304 => 'Cylinder 4 misfire detected';

  @override
  String get dtcDescriptionP0305 => 'Cylinder 5 misfire detected';

  @override
  String get dtcDescriptionP0306 => 'Cylinder 6 misfire detected';

  @override
  String get dtcDescriptionP0307 => 'Cylinder 7 misfire detected';

  @override
  String get dtcDescriptionP0308 => 'Cylinder 8 misfire detected';

  @override
  String get dtcDescriptionP0316 =>
      'Misfire detected immediately after startup';

  @override
  String get dtcDescriptionP0325 => 'Knock sensor circuit malfunction (Bank 1)';

  @override
  String get dtcDescriptionP0326 =>
      'Knock sensor range/performance problem (Bank 1)';

  @override
  String get dtcDescriptionP0327 => 'Knock sensor circuit low input (Bank 1)';

  @override
  String get dtcDescriptionP0328 => 'Knock sensor circuit high input (Bank 1)';

  @override
  String get dtcDescriptionP0330 => 'Knock sensor circuit malfunction (Bank 2)';

  @override
  String get dtcDescriptionP0335 =>
      'Crankshaft position sensor circuit malfunction';

  @override
  String get dtcDescriptionP0336 =>
      'Crankshaft position sensor range/performance problem';

  @override
  String get dtcDescriptionP0340 =>
      'Camshaft position sensor circuit malfunction';

  @override
  String get dtcDescriptionP0341 =>
      'Camshaft position sensor range/performance problem';

  @override
  String get dtcDescriptionP0351 =>
      'Ignition coil A primary/secondary circuit malfunction';

  @override
  String get dtcDescriptionP0352 =>
      'Ignition coil B primary/secondary circuit malfunction';

  @override
  String get dtcDescriptionP0353 =>
      'Ignition coil C primary/secondary circuit malfunction';

  @override
  String get dtcDescriptionP0354 =>
      'Ignition coil D primary/secondary circuit malfunction';

  @override
  String get dtcDescriptionP0355 =>
      'Ignition coil E primary/secondary circuit malfunction';

  @override
  String get dtcDescriptionP0356 =>
      'Ignition coil F primary/secondary circuit malfunction';

  @override
  String get dtcDescriptionP0400 =>
      'Exhaust gas recirculation (EGR) flow malfunction';

  @override
  String get dtcDescriptionP0401 =>
      'Exhaust gas recirculation (EGR) flow insufficient';

  @override
  String get dtcDescriptionP0402 =>
      'Exhaust gas recirculation (EGR) flow excessive';

  @override
  String get dtcDescriptionP0403 =>
      'Exhaust gas recirculation (EGR) control circuit malfunction';

  @override
  String get dtcDescriptionP0404 =>
      'Exhaust gas recirculation (EGR) control circuit range/performance problem';

  @override
  String get dtcDescriptionP0410 =>
      'Secondary air injection system malfunction';

  @override
  String get dtcDescriptionP0411 =>
      'Secondary air injection system incorrect flow detected';

  @override
  String get dtcDescriptionP0412 =>
      'Secondary air injection system switching valve A circuit malfunction';

  @override
  String get dtcDescriptionP0420 =>
      'Catalyst system efficiency below threshold (Bank 1)';

  @override
  String get dtcDescriptionP0430 =>
      'Catalyst system efficiency below threshold (Bank 2)';

  @override
  String get dtcDescriptionP0440 =>
      'Evaporative emission control system malfunction';

  @override
  String get dtcDescriptionP0441 =>
      'Evaporative emission system incorrect purge flow';

  @override
  String get dtcDescriptionP0442 =>
      'Evaporative emission system leak detected (small leak)';

  @override
  String get dtcDescriptionP0443 =>
      'Evaporative emission system purge control valve circuit malfunction';

  @override
  String get dtcDescriptionP0446 =>
      'Evaporative emission system vent control circuit malfunction';

  @override
  String get dtcDescriptionP0447 =>
      'Evaporative emission system vent control circuit open';

  @override
  String get dtcDescriptionP0449 =>
      'Evaporative emission system vent valve/solenoid circuit malfunction';

  @override
  String get dtcDescriptionP0451 =>
      'Evaporative emission system pressure sensor range/performance problem';

  @override
  String get dtcDescriptionP0452 =>
      'Evaporative emission system pressure sensor circuit low input';

  @override
  String get dtcDescriptionP0453 =>
      'Evaporative emission system pressure sensor circuit high input';

  @override
  String get dtcDescriptionP0455 =>
      'Evaporative emission system leak detected (large leak)';

  @override
  String get dtcDescriptionP0456 =>
      'Evaporative emission system leak detected (very small leak)';

  @override
  String get dtcDescriptionP0480 => 'Cooling fan 1 control circuit malfunction';

  @override
  String get dtcDescriptionP0500 => 'Vehicle speed sensor malfunction';

  @override
  String get dtcDescriptionP0505 => 'Idle control system malfunction';

  @override
  String get dtcDescriptionP0506 =>
      'Idle control system RPM lower than expected';

  @override
  String get dtcDescriptionP0507 =>
      'Idle control system RPM higher than expected';

  @override
  String get dtcDescriptionP0508 => 'Idle control system circuit low';

  @override
  String get dtcDescriptionP0509 => 'Idle control system circuit high';

  @override
  String get dtcDescriptionP0560 => 'System voltage malfunction';

  @override
  String get dtcDescriptionP0562 => 'System voltage low';

  @override
  String get dtcDescriptionP0563 => 'System voltage high';

  @override
  String get dtcDescriptionP0603 =>
      'Internal control module keep-alive memory (KAM) error';

  @override
  String get dtcDescriptionP0605 =>
      'Internal control module read-only memory (ROM) error';

  @override
  String get dtcDescriptionP0606 => 'ECM/PCM processor fault';

  @override
  String get dtcDescriptionP0700 =>
      'The transmission control module asked for the fault lamp — the fault code itself is in the transmission module and has to be read separately';

  @override
  String get dtcDescriptionP0701 =>
      'Transmission control system range/performance problem';

  @override
  String get dtcDescriptionP0702 =>
      'Transmission control system electrical fault';

  @override
  String get dtcDescriptionP0705 =>
      'Transmission range sensor circuit malfunction';

  @override
  String get dtcDescriptionP0715 =>
      'Input/turbine speed sensor circuit malfunction';

  @override
  String get dtcDescriptionP0720 => 'Output speed sensor circuit malfunction';

  @override
  String get dtcDescriptionP0730 => 'Incorrect gear ratio';

  @override
  String get dtcDescriptionP0740 =>
      'Torque converter clutch circuit malfunction';

  @override
  String get dtcDescriptionP0741 => 'Torque converter clutch stuck off';

  @override
  String get dtcDescriptionP0750 => 'Shift solenoid A malfunction';

  @override
  String get dtcDescriptionP0755 => 'Shift solenoid B malfunction';

  @override
  String get dtcDescriptionP2135 =>
      'Throttle position sensor A/B voltage correlation';

  @override
  String get dtcDescriptionU0100 => 'Lost communication with ECM/PCM';

  @override
  String get dtcDescriptionU0101 =>
      'Lost communication with the transmission control module';

  @override
  String get dtcDescriptionU0121 =>
      'Lost communication with the ABS control module';

  @override
  String get dtcDescriptionU0140 =>
      'Lost communication with the body control module';

  @override
  String get dtcDescriptionU0155 =>
      'Lost communication with the instrument panel control module';

  @override
  String get gaugeSkinCluster => 'Cluster';

  @override
  String get gaugeSkinClusterDescription =>
      'Looks like a factory instrument cluster. Needle, 270-degree dial, recessed face.';

  @override
  String get gaugeSkinMinimal => 'Minimal';

  @override
  String get gaugeSkinMinimalDescription =>
      'Half an arc, no needle, no ticks. The number is what you read, not the movement.';

  @override
  String get gaugeSkinTrack => 'Track';

  @override
  String get gaugeSkinTrackDescription =>
      'Segmented bar, no smoothing. The value lands where it lands, with nothing in between.';

  @override
  String get gaugeSkinClassic => 'Classic';

  @override
  String get gaugeSkinClassicDescription =>
      'Printed dial, numbers all the way round, a needle that settles slowly like a mechanical watch.';

  @override
  String get gaugeSkinNight => 'Night';

  @override
  String get gaugeSkinNightDescription =>
      'For driving after dark. Low brightness, a shallow arc, no animation — as little of your attention as possible.';

  @override
  String get derivedAirflowSourceMaf => 'MAF sensor';

  @override
  String get derivedAirflowSourceSpeedDensity => 'Speed-density estimate';

  @override
  String get derivedAirflowSourceUnavailable => 'Air mass unavailable';

  @override
  String get derivedFuelSourceStoichiometric => 'Stoichiometric estimate';

  @override
  String get derivedFuelSourceUnavailable => 'Fuel rate unavailable';

  @override
  String get telemetrySourceDemo => 'Built-in simulator';

  @override
  String get telemetrySourceRig => 'Test rig';

  @override
  String get telemetrySourceFieldApp => 'Field app connection';

  @override
  String get fuelTypeGasoline => 'Petrol';

  @override
  String get fuelTypeDiesel => 'Diesel';

  @override
  String get fuelTypeLpg => 'LPG';

  @override
  String get fuelTypeEthanolE85 => 'E85 ethanol';

  @override
  String get drivetrainFwd => 'Front-wheel drive';

  @override
  String get drivetrainRwd => 'Rear-wheel drive';

  @override
  String get drivetrainAwd => 'All-wheel drive';

  @override
  String get assumptionFieldMass => 'Mass';

  @override
  String get assumptionFieldDragCoefficient => 'Cd';

  @override
  String get assumptionFieldFrontalArea => 'Frontal area';

  @override
  String get assumptionFieldRollingResistance => 'Rolling resistance';

  @override
  String get assumptionFieldDrivetrainEfficiency => 'Drivetrain efficiency';

  @override
  String get assumptionFieldFuelType => 'Fuel';

  @override
  String get assumptionFieldStoichAfr => 'AFR';

  @override
  String get assumptionFieldFuelDensity => 'Density';

  @override
  String get assumptionFieldDisplacement => 'Displacement';

  @override
  String get assumptionFieldVolumetricEfficiency => 'VE';

  @override
  String get vehicleFieldOriginGenericDefault => 'generic default';

  @override
  String get vehicleFieldOriginUserEntered => 'entered by you';

  @override
  String get vehicleFieldOriginOfficialRegistry => 'official registry';

  @override
  String get vehicleFieldOriginManufacturerPublication => 'manufacturer data';

  @override
  String get vehicleFieldOriginScientificModel => 'model coefficient';

  @override
  String assumptionWithOrigin(String field, String value, String origin) {
    return '$field $value ($origin)';
  }

  @override
  String assumptionWithoutOrigin(String field, String value) {
    return '$field $value';
  }

  @override
  String get assumptionSeparator => '; ';

  @override
  String get datumFormulaHorsepower =>
      'wheelWatts = (m·a + ½ρ·Cd·A·v² + Crr·m·g)·v; engineHp = wheelHp / drivetrainEfficiency';

  @override
  String get datumFormulaFuelRate =>
      'L/h = (MAF g/s) / (AFR × fuel density g/L) × 3600; MAF is either PID 0110 or speed-density (RPM × MAP × displacement × VE / T_K); L/100km = (L/h) / speed_kmh × 100';

  @override
  String get datumAssumptionsFromRecording =>
      'The estimate uses the vehicle settings as they were when this was recorded.';

  @override
  String adapterConcernFirmwareNeverReleasedSummary(String version) {
    return 'Reports firmware v$version, which was never released';
  }

  @override
  String get adapterConcernFirmwareNeverReleasedDetail =>
      'Elm Electronics never published this version, so the firmware on this adapter is not the one it claims. Many of these still work — but its description of itself cannot be trusted, and it is worth suspecting first when something will not read.';

  @override
  String adapterConcernPpsRefusedSummary(String version) {
    return 'Claims v$version, yet does not know ATPPS, which v1.1 had';
  }

  @override
  String get adapterConcernPpsRefusedDetail =>
      'The programmable-parameter summary (ATPPS) has existed since ELM327 v1.1, and even high-end adapters such as OBDLink support it. The version it claims and the commands it actually implements do not line up.';

  @override
  String get adapterConcernNoIdentitySummary =>
      'Does not answer AT@1, the device-identity command from the first release';

  @override
  String get adapterConcernNoIdentityDetail =>
      'This command has existed since ELM327 v1.0. Not answering it means this chip implements a smaller command set than any official firmware.';

  @override
  String get telemetryReplaySampled =>
      'The preview is sampled; the export keeps every recorded event.';

  @override
  String get telemetryExportDisclosure =>
      'The export contains signal names, values, observation and source times, transport kind, protocol, frozen PID labels, units and formulas, and the estimate assumptions (mass, drag, displacement, fuel and similar parameters). JSON may also contain your own custom labels, units, formulas and complete frozen definitions. The export does not contain the VIN, GPS, an account, the adapter address, the full vehicle profile, or raw diagnostic traffic.';

  @override
  String get connectTransportCancelled =>
      'The connection attempt was stopped before it finished.';

  @override
  String get connectTransportWifiRouteNoNetwork =>
      'The phone is not on any Wi-Fi network, so there is no route to the adapter. Connect to the adapter\'s Wi-Fi hotspot, then try again.';

  @override
  String get connectTransportWifiRouteAmbiguous =>
      'The phone is on more than one Wi-Fi network and none of them is clearly the adapter\'s, so none was chosen. Disconnect the ones that are not the adapter\'s, then try again.';

  @override
  String get connectTransportWifiRouteRefused =>
      'The system refused to send this connection over Wi-Fi. The phone is on Wi-Fi; it was not allowed to be used for this.';

  @override
  String get connectTransportWifiRouteTimeout =>
      'The system did not answer the request to send this connection over Wi-Fi. Wait a few seconds and try again.';

  @override
  String get connectTransportWifiRouteUnclassified =>
      'The connection could not be sent over Wi-Fi, for a reason the system did not name. The full error is kept in the log below.';

  @override
  String get connectTransportWifiHostUnreachable =>
      'Nothing answered at that address. Check the phone is on the adapter\'s Wi-Fi hotspot — if the system asked whether to stay connected without internet, choose to stay. Turning mobile data off can also help.';

  @override
  String get connectTransportWifiConnectTimeout =>
      'Nothing answered at that address in time.';

  @override
  String get connectTransportWifiRouteRestoreFailed =>
      'The connection worked, but the phone\'s network routing could not be put back, so the connection was dropped rather than left changed. Restart the app and try again.';

  @override
  String get connectTransportBleLinkFailed =>
      'Could not connect to the adapter. Check that it has power and is within range.';

  @override
  String get connectTransportBleNoSerialCharacteristic =>
      'The device connected, but no serial port was found on it, so it may not be an ELM327 adapter.';

  @override
  String get connectTransportClassicAllTiersRefused =>
      'Could not connect to the adapter. Pair it in the system Bluetooth settings first, and check that it is plugged into the OBD socket with the ignition on.';

  @override
  String get connectTransportClassicConnectTimeout =>
      'Connecting to the adapter timed out. It may still be answering — wait a few seconds rather than retrying straight away.';

  @override
  String get connectTransportSerialPortOpenFailed =>
      'Could not open the serial port. Check that the system has created one for this adapter (COMx on Windows, /dev/rfcomm* on Linux) and that the ignition is on.';

  @override
  String get connectTransportSerialDroppedOnOpen =>
      'The serial port opened and closed again immediately.';

  @override
  String get settingsManualCommandNotConnected =>
      'Nothing is connected, so the command was not sent.';

  @override
  String get settingsManualCommandLinkDropped =>
      'The connection to the adapter dropped while this command was in flight, so nothing answered it. Whether the adapter received the command is not known.';

  @override
  String get settingsManualCommandDisconnectedByApp =>
      'The app closed the connection while this command was in flight, so nothing answered it. Nothing is wrong with the adapter or the vehicle.';

  @override
  String get settingsManualCommandAdapterSilentOnResync =>
      'The adapter\'s replies had fallen out of step with the commands sent to it, and it did not answer the check that would have put them back in step, so the connection was dropped. Connect again before retrying.';

  @override
  String get settingsManualCommandLinkStoppedResponding =>
      'Nothing arrived from the adapter for long enough that the connection was dropped. It may still have power; what is known is the silence.';

  @override
  String get settingsManualCommandWriteFailed =>
      'The command could not be handed to the adapter\'s connection. How much of it reached the adapter is not known.';

  @override
  String get settingsManualCommandTimedOut =>
      'No reply arrived before the time limit. Confirm the adapter is connected and the ignition is on.';

  @override
  String get settingsManualCommandOperationRetired =>
      'This session has ended or gone to the background, so the command was not sent.';

  @override
  String get settingsManualCommandRequestUnaddressable =>
      'This request cannot be addressed on the bus this vehicle is using, so it was not sent. Trying again will not change that.';

  @override
  String get commandFailureBusJ1939 =>
      'This bus is SAE J1939 (heavy commercial vehicles and machinery), not the OBD2 diagnostic protocol this app reads, so this query cannot be read.';

  @override
  String commandFailureUserCanFramingUnknown(
    String protocol,
    String parameter,
  ) {
    return 'This adapter is set to user-defined CAN protocol $protocol, whose framing is decided by $parameter. The adapter did not report that setting, so the bus format cannot be confirmed and this query cannot be decoded safely.';
  }

  @override
  String get commandFailureBusUndetermined =>
      'The vehicle bus protocol is not yet determined, so this query cannot be decoded safely. Reconnect.';

  @override
  String get settingsManualCommandCustomFlowControlRejected =>
      'The adapter refused a custom flow-control command, so the requested mode was not applied and no measurement was produced.';

  @override
  String get settingsManualCommandFlowControlRestoreFailed =>
      'The adapter refused to restore default flow control (ATFCSM0), so polling is stopped until you reconnect.';

  @override
  String get settingsManualCommandExtendedAddressingUnavailable =>
      'Extended addressing is not available on this ELM327 path.';

  @override
  String get settingsManualCommandRawIsoTpModeUnavailable =>
      'Host-visible ISO-TP reassembly is not available on this ELM327 path.';

  @override
  String get settingsManualCommandCanPriorityUnavailable =>
      'CAN priority programming is not available on this ELM327 path.';

  @override
  String get settingsManualCommandCanReceiveFilterUnavailable =>
      'CAN receive filtering is not available on this ELM327 path.';

  @override
  String get settingsManualCommandHeaderRestoreFailed =>
      'The adapter refused to restore the header (ATSH), so polling is stopped until you reconnect.';

  @override
  String get manualCommandRefusedEmpty =>
      'Nothing was typed, so nothing was sent.';

  @override
  String get manualCommandRefusedMoreThanOneCommand =>
      'This text carries a line break or another control character, which sends more than one command at once. The adapter separates commands by line break, so the second one would skip every check made here — including the one that refuses to clear fault codes. Send one command at a time.';

  @override
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  ) {
    return 'This box accepts questions, not commands that change what the adapter is. “$command” would change the adapter\'s state while the app\'s model of it stayed as it was — the readings after it could come from a different controller, with nothing on screen to say so.\nQueries you can send: $allowed.';
  }

  @override
  String get manualCommandRefusedClearHasItsOwnButton =>
      'To clear fault codes, use the Clear button on the fault-code screen. Sent from here it would skip the confirmation, the coverage check and the response validation, and it would reach only the one controller currently selected.';

  @override
  String manualCommandRefusedCharactersNoObdCommandHas(Object command) {
    return 'The command “$command” contains characters an OBD command never has. This box takes hexadecimal service codes and parameters — 0100, 03, 2211A6 — or an adapter query beginning with AT.';
  }

  @override
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed) {
    return '“$command” is not a command this box knows. It takes read-only queries (Mode $allowed) and adapter queries.';
  }

  @override
  String commandFailureQueryHeaderRefused(Object header) {
    return 'The adapter refused to aim this request at controller $header, so it was not sent. Left on whatever address the adapter is really holding, the reply would have come back from a controller nobody asked.';
  }

  @override
  String commandFailureWholeVehicleHeaderRefused(Object address) {
    return 'The adapter refused to switch to address $address, which is what a question asked of the whole vehicle has to go out on. Without it, replies cannot be matched to the controllers that sent them, so the request was not made.';
  }

  @override
  String commandFailureLegacyScanWouldBePartial(Object installed) {
    return 'This vehicle uses an older bus with no standard address that reaches every controller, and the adapter is currently set to controller $installed. A scan would have covered that one controller alone while being presented as the whole vehicle, so it was not sent. Reconnect, then scan again.';
  }

  @override
  String get pidFormulaEmpty => 'The formula is empty.';

  @override
  String get pidFormulaEmptySubExpression =>
      'Part of the formula is empty — an operator with nothing after it, or brackets with nothing in them.';

  @override
  String get pidFormulaUnbalancedParentheses =>
      'The brackets do not match: every ( needs a closing ).';

  @override
  String pidFormulaUnparsableTerm(String term) {
    return '“$term” is not a number, an operator, or a name this editor understands.';
  }

  @override
  String get pidFormulaFunctionNestingTooDeep =>
      'ABS(), LOG10(), LOG() and SQRT() are nested too deeply to evaluate. Simplify the formula.';

  @override
  String get pidFormulaParenthesisNestingTooDeep =>
      'The brackets are nested too deeply to evaluate. Simplify the formula.';

  @override
  String get pidFormulaDivisionByZero => 'The formula divides by zero.';

  @override
  String get pidFormulaModuloByZero =>
      'The formula takes a remainder modulo zero.';

  @override
  String pidFormulaLog10NonPositiveArgument(double argument) {
    return 'LOG10 needs an argument greater than 0, and this one came out as $argument.';
  }

  @override
  String pidFormulaLogNonPositiveArgument(double argument) {
    return 'LOG needs an argument greater than 0, and this one came out as $argument.';
  }

  @override
  String pidFormulaSqrtNegativeArgument(double argument) {
    return 'SQRT needs an argument of 0 or greater, and this one came out as $argument.';
  }

  @override
  String get pidFormulaResultNotFinite =>
      'The arithmetic produced no usable number, so there is no reading to show.';

  @override
  String pidFormulaByteBeyondResponse(String letter, int count) {
    return 'The formula refers to byte $letter, but the reply carried only $count bytes.';
  }

  @override
  String get pidFormulaBaroControllerUnknown =>
      'BARO cannot be used here, because which controller’s ambient pressure is meant is not known.';

  @override
  String get pidFormulaBaroTwoDefinitions =>
      'Two definitions both supply ambient pressure, so the value could be either one and neither can be used. Remove one of the gauges that measures ambient pressure.';

  @override
  String get pidFormulaBaroNotYetMeasured =>
      'Ambient pressure has not been read yet, so this cannot be calculated.';

  @override
  String get pidFormulaBaroMeasurementStale =>
      'The ambient pressure reading is out of date, so this cannot be calculated.';

  @override
  String get pidFormulaBaroParenFormUnsupported =>
      'BARO() is the Android barometer / ECU baro in psi, which this dialect does not implement. Use BARO without parentheses for cached ambient pressure.';

  @override
  String get pidFormulaInt16Unclaimed =>
      'INT16 is unclaimed: the wiki says it can replace (A*255)+B, which is not (A*256)+B. Write one of those identities explicitly.';

  @override
  String pidFormulaTimeWindowUnsupported(String term) {
    return '$term is a delay, average, or totalizer Torque function this dialect does not implement, so it cannot be evaluated here. It is not 0 and not MIN or MAX.';
  }

  @override
  String pidFormulaDependencyControllerUnknown(String reference) {
    return '$reference cannot be resolved here, because which controller that PID belongs to is not known.';
  }

  @override
  String pidFormulaDependencyTwoDefinitions(String key) {
    return 'Two definitions both decode $key, so the value could be either one and neither can be used. Change one of them to a different mode+PID. Note: the PIDs the estimates need (010B, 010C, 010D) are always read, so taking a gauge off the dashboard does not stop them.';
  }

  @override
  String pidFormulaDependencyNotYetMeasured(String key) {
    return 'No usable value has been read for $key yet.';
  }

  @override
  String get pidFormulaUnidentified =>
      'This formula cannot be evaluated, and the editor has no more specific reason for it.';

  @override
  String get pidRejectionMalformedModeAndPid =>
      'Not a valid mode+PID: hexadecimal characters only, in whole byte pairs.';

  @override
  String pidRejectionServiceNotReadOnly(String service, String services) {
    return 'Service $service is not a read-only query and must not be sent to the vehicle over and over. Only $services are allowed — current data, freeze frame, vehicle information and ReadDataByIdentifier.';
  }

  @override
  String get pidRejectionFreezeFrameNeedsFrame =>
      'A freeze-frame query needs two bytes, the PID and the frame number — for example 020500 (PID 05, frame 0).';

  @override
  String get pidRejectionIdentifierNeedsTwoBytes =>
      'ReadDataByIdentifier needs a two-byte identifier — for example 221101.';

  @override
  String pidRejectionIdentifierWrongLength(String service, int bytes) {
    return 'A service $service query needs a $bytes-byte identifier.';
  }

  @override
  String get pidRejectionNameRequired => 'Enter a name.';

  @override
  String pidRejectionInvalidHeader(String text) {
    return '“$text” is not a valid header: 3 digits for 11-bit CAN, 6 for the legacy protocols, 8 for 29-bit CAN.';
  }

  @override
  String get pidRejectionBoundsRequired =>
      'Fill in both ends of the gauge range.';

  @override
  String pidRejectionMinNotANumber(String text) {
    return 'The lower bound “$text” is not a valid number.';
  }

  @override
  String pidRejectionMaxNotANumber(String text) {
    return 'The upper bound “$text” is not a valid number.';
  }

  @override
  String get pidRejectionMinNotFinite =>
      'The lower bound has to be a finite number.';

  @override
  String get pidRejectionMaxNotFinite =>
      'The upper bound has to be a finite number.';

  @override
  String pidRejectionRedlineNotANumber(String text) {
    return 'The redline start “$text” is not a valid number.';
  }

  @override
  String get pidRejectionRedlineNotFinite =>
      'The redline start has to be a finite number.';

  @override
  String get pidRejectionMaxNotAboveMin =>
      'The upper bound has to be greater than the lower bound.';

  @override
  String pidImportMalformedCsv(String detail) {
    return 'This file could not be read as CSV: $detail';
  }

  @override
  String get pidImportNoRows => 'The file has no rows in it.';

  @override
  String pidImportDuplicateHeaderColumns(String columns) {
    return 'The header row names the same column twice: $columns. There is no way to tell which one to use, so fix the file first.';
  }

  @override
  String pidImportMissingRequiredColumns(String columns, String required) {
    return 'The header row is missing required columns: $columns. $required are all needed.';
  }

  @override
  String pidImportRowTooFewColumns(int line) {
    return 'Row $line: not enough cells — name, short name, PID and formula are the minimum.';
  }

  @override
  String pidImportRowInvalidModeAndPid(int line, String text) {
    return 'Row $line: “$text” is not a valid mode+PID (hexadecimal characters only, in whole byte pairs).';
  }

  @override
  String pidImportRowEmptyEquation(int line) {
    return 'Row $line: the formula cell is empty.';
  }

  @override
  String pidImportRowRejected(int line, String reason) {
    return 'Row $line: $reason';
  }

  @override
  String pidImportRowRangeDefaulted(int line, double min, double max) {
    return 'Row $line: the gauge range was blank, so $min–$max was applied. Check that this scale suits this sensor.';
  }

  @override
  String get pidImportNothingImportable =>
      'The file has rows in it, but none of them is a PID definition.';

  @override
  String get dtcCategoryNoAnswer => 'This category did not answer. Scan again.';

  @override
  String get dtcCategoryError =>
      'This category could not be read. The full error is kept in the transcript.';

  @override
  String get dtcCategoryDisconnected =>
      'The connection dropped while this category was being read.';

  @override
  String get dtcCategoryPending =>
      'A controller received the request and is still working on it. Wait, then scan again — this is not a refusal.';

  @override
  String get dtcCategoryUnattributed =>
      'Codes came back, but response headers were off so it is not known which controllers answered. Treat this as partial, not a clean result.';

  @override
  String dtcCategorySilentControllers(int count, String controllers) {
    return '$count controller(s) did not answer this query ($controllers). Answers that did come back are valid, but this cannot stand as a whole-vehicle result.';
  }

  @override
  String dtcCategoryUnresolvedSources(int count, String addresses) {
    return '$count response(s) could not be attributed to a controller ($addresses). Codes that were read are still valid, but this cannot stand as a whole-vehicle result. Scan again.';
  }

  @override
  String dtcCategoryPendingControllers(int count, int answered) {
    return '$count controller(s) are still working on this request ($answered already answered). The result is incomplete. Wait, then scan again.';
  }

  @override
  String dtcCategoryRefusedControllers(int refused, int answered) {
    return '$refused controller(s) refused ($answered answered). This scan cannot cover the whole vehicle.';
  }

  @override
  String dtcCategoryUnrecognisedResponses(int count, int answered) {
    return '$count response(s) could not be read ($answered answered). The rest is still valid, but this scan is incomplete.';
  }

  @override
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  ) {
    return '$controller reported $claimed confirmed fault codes, but this scan only read $observed. Trust the dashboard lamp, and see a workshop.';
  }

  @override
  String dtcCategoryMilLitNoCodes(String controller) {
    return '$controller reported that the malfunction indicator is lit, but none of its fault codes were read. Trust the dashboard lamp, and see a workshop.';
  }

  @override
  String dtcCategoryMilDisagreement(String controllers) {
    return 'The vehicle\'s own status does not match the fault codes that were read ($controllers). Trust the dashboard lamp, and see a workshop.';
  }

  @override
  String get connectPairedListFailed =>
      'The paired Bluetooth list could not be read. Check that Bluetooth is on, then try again.';

  @override
  String get connectBleScanUnavailable =>
      'Bluetooth is not usable right now. Wait a moment, then search again.';

  @override
  String get connectBleScanBluez =>
      'No usable BlueZ/D-Bus Bluetooth service was found. Install and start the bluetooth service, then try again.';

  @override
  String get connectBleScanUnclassified => 'BLE search failed.';

  @override
  String dtcClearNrcConditions(String controller) {
    return '$controller refused the clear because the vehicle state does not allow it. Most controllers will not clear with the engine running. Turn the ignition ON with the engine stopped, then try again.';
  }

  @override
  String dtcClearNrcUnsupported(String controller) {
    return '$controller does not support Mode 04 clear. Manufacturer or dealer equipment may be required.';
  }

  @override
  String dtcClearNrcBusy(String controller) {
    return '$controller is busy. Wait, then try again.';
  }

  @override
  String dtcClearNrcSecurity(String controller) {
    return '$controller requires security access before it will clear. Manufacturer or dealer equipment is required.';
  }

  @override
  String dtcClearNrcOther(String controller, String code) {
    return '$controller refused the clear (reason code $code). Wait, then try again.';
  }

  @override
  String dtcClearSilentControllers(int count, String controllers) {
    return '$count controller(s) did not answer the clear ($controllers). Controllers that answered have cleared; others may still hold codes. Rescan. Do not send another clear.';
  }

  @override
  String dtcClearUnresolvedSources(int count, String addresses) {
    return '$count response(s) from this scan could not be attributed ($addresses), so it is not known which controllers a clear would reach. Rescan; if that address does not appear again, reconnect before trying.';
  }

  @override
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses) {
    return '$count response(s) in the clear reply could not be attributed ($addresses). Do not send another clear. Rescan to see which codes remain.';
  }

  @override
  String dtcClearNrcConditionsDoNotRepeat(String controller) {
    return '$controller refused the clear because the vehicle state does not allow it. Most controllers will not clear with the engine running. Turn the ignition ON with the engine stopped, then rescan to see which codes remain. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared.';
  }

  @override
  String dtcClearNrcUnsupportedDoNotRepeat(String controller) {
    return '$controller does not support Mode 04 clear. Manufacturer or dealer equipment may be required. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared. Rescan to see which codes remain.';
  }

  @override
  String dtcClearNrcBusyDoNotRepeat(String controller) {
    return '$controller is busy. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared. Rescan to see which codes remain.';
  }

  @override
  String dtcClearNrcSecurityDoNotRepeat(String controller) {
    return '$controller requires security access before it will clear. Manufacturer or dealer equipment is required. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared.';
  }

  @override
  String dtcClearNrcOtherDoNotRepeat(String controller, String code) {
    return '$controller refused the clear (reason code $code). Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared. Rescan to see which codes remain.';
  }

  @override
  String get sharePolicyDenied =>
      'The current connection or driving state does not allow export.';

  @override
  String get shareSafetyChanged =>
      'The state changed while preparing the export, so sharing was not opened.';

  @override
  String get shareSizeLimit => 'The export exceeds the 32 MiB limit.';

  @override
  String get shareStagingBusy =>
      'A previous share file is still in its retention period. Try again later.';

  @override
  String get shareCleanupRequired =>
      'The share staging area needs to be checked after a restart.';

  @override
  String get shareSpaceUnknown =>
      'Could not confirm the free space the share file needs.';

  @override
  String get shareNoSpace =>
      'There is not enough storage to prepare the share file.';

  @override
  String get shareHandoffFailed =>
      'The file is ready, but the system share sheet could not be opened.';

  @override
  String get shareStorageFailure =>
      'A storage error occurred while preparing or recording the share.';

  @override
  String shareTelemetrySubject(String sessionId) {
    return 'Local OBD record $sessionId';
  }

  @override
  String shareRawTranscriptSubject(String stamp) {
    return 'Telltale transport log $stamp';
  }

  @override
  String get shareRecoveredTranscriptSubject =>
      'Telltale transport log (last connection)';

  @override
  String get sharePidCsvSubject => 'Telltale custom PID definitions';

  @override
  String get shareTorqueSubsetCsvSubject => 'Torque-compatible PID definitions';

  @override
  String get shareHumanReportCsvSubject => 'Telltale human PID report';

  @override
  String get transcriptExportUnidentified => 'Export failed.';

  @override
  String get handshakeNoteUnexpected =>
      'This step failed with an unexpected error. The full error is kept in the transcript.';

  @override
  String pidFormulaUnsupportedConstruct(String term) {
    return '$term is a Torque function this dialect does not implement, so the formula cannot be evaluated here.';
  }

  @override
  String pidImportRowFormulaRejected(int line, String reason) {
    return 'Row $line: $reason';
  }

  @override
  String get telemetryHistoryNeedsForeground =>
      'Return to Telltale before continuing.';

  @override
  String get telemetrySessionPolicyChanged =>
      'Driving or connection state changed during this operation.';

  @override
  String get telemetrySessionInvalidId => 'This recording id is not valid.';

  @override
  String get telemetrySessionNotFound => 'This local recording was not found.';

  @override
  String get telemetrySessionStorageFailed =>
      'A local storage operation failed.';

  @override
  String get telemetrySessionShareFailed =>
      'Could not prepare or open sharing.';

  @override
  String get pidMutationPersistFailed =>
      'The custom PID list could not be saved. Nothing was changed.';

  @override
  String get powertrainAuthorizeYearOutOfRange =>
      'That model year is outside this profile\'s documented year range.';

  @override
  String get connectionLayerTransport => 'Transport';

  @override
  String get connectionLayerProtocol => 'Protocol';

  @override
  String get connectionLayerEcu => 'ECU replies';

  @override
  String get connectionLayerEvidence => 'Evidence';

  @override
  String get connectionLayerUnknown => 'Unknown';

  @override
  String get connectionLayerNotObserved => 'Not observed';

  @override
  String get connectionLayerObserved => 'Observed';

  @override
  String get connectionLayerAnswered => 'Answered';

  @override
  String get connectionLayerSoftware => 'Software';

  @override
  String get connectionLayerDemo => 'Demo';

  @override
  String get connectionLayerBle => 'Bluetooth LE';

  @override
  String get connectionLayerClassic => 'Bluetooth Classic';

  @override
  String get connectionLayerWifi => 'Wi-Fi';

  @override
  String connectionLayerRequestedObserved(String requested, String observed) {
    return 'asked $requested, settled $observed';
  }

  @override
  String get connectionLayerKwpSubtypeUnknown =>
      'KWP, 5-baud vs fast not distinguished';

  @override
  String get connectionFailureOpenSettings => 'Open system settings.';

  @override
  String get connectionFailureTurnRadioOn => 'Turn Bluetooth on.';

  @override
  String get connectionFailureCheckDistanceOrPower =>
      'The adapter may be out of range or unpowered. That is a possible cause, not a finding.';

  @override
  String get connectionFailureCheckIgnitionProtocolAdapter =>
      'Check the ignition, the protocol, or the adapter\'s capability. Silence is not proof the vehicle has no OBD.';

  @override
  String get connectionFailureRetryOrAuto =>
      'Retry, or set the protocol to Auto.';

  @override
  String get connectionFailureKeepInvalidAndExport =>
      'The reply is invalid. Keep it invalid and export the limited diagnostic; it is not a reading.';

  @override
  String get settingsCatalogMarketCa => 'Canada (NRCan)';

  @override
  String get settingsCaPickerTitle => 'Official Canada vehicle catalog';

  @override
  String settingsCaPickerScope(int firstYear, int lastYear) {
    return 'Canada-market Fuel Consumption Ratings rows for $firstYear–$lastYear only. ICE, battery-electric, and plug-in hybrid stay separate classes. A matching make/model string is not an EPA or Taiwan configuration.';
  }

  @override
  String get settingsCaMotorNotPower =>
      'Motor power in kilowatts is not wheel horsepower and is not applied.';

  @override
  String get settingsCaClassIce => 'ICE';

  @override
  String get settingsCaClassBev => 'BEV';

  @override
  String get settingsCaClassPhev => 'PHEV';

  @override
  String settingsCaWillApplyOnly(String fields) {
    return 'Only $fields will be applied. Motor kW, fuel consumption, range, CO2, VE, Cd, frontal area, Crr and transmission efficiency stay unresolved.';
  }

  @override
  String get serviceRecipesTitle => 'Service Recipes & Active Diagnostics';

  @override
  String get serviceRecipesSubtitle =>
      'Standard-referenced service recipes and non-actuating capability discovery';

  @override
  String get serviceRecipesSafetyBannerTitle => 'Zero Live Candidates';

  @override
  String get serviceRecipesSafetyBannerBody =>
      'Live physical vehicle actuation is strictly prohibited (0 qualified vehicles). Available recipes are simulation fixtures only.';

  @override
  String get serviceRecipesDiscoverySection =>
      'Mode 08 Non-Actuating Discovery';

  @override
  String get serviceRecipesDiscoveryDescription =>
      'Queries standard base Test IDs (\$00, \$20, ...) over CAN without actuating any component.';

  @override
  String get serviceRecipesDiscoveryButton => 'Discover Mode 08 Supported TIDs';

  @override
  String get serviceRecipesDiscovering => 'Querying supported TIDs...';

  @override
  String serviceRecipesDiscoverySuccess(String tids) {
    return 'Mode 08 is supported by ECU. Supported TIDs: $tids';
  }

  @override
  String get serviceRecipesDiscoveryUnsupported =>
      'Mode 08 is not supported by this ECU';

  @override
  String serviceRecipesDiscoveryUnknown(String reason) {
    return 'Mode 08 support is unknown: $reason';
  }

  @override
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks) {
    return 'Discovery partially completed ($reason). Uncompleted blocks: $blocks. Note: Not found does not mean unsupported.';
  }

  @override
  String get serviceRecipesCatalogSection => 'Available Service Recipes';

  @override
  String get serviceRecipesSimulationBadge => 'Simulation Ready';

  @override
  String get serviceRecipesLiveBlockedBadge =>
      'Live Blocked (0 Live Candidates)';

  @override
  String serviceRecipesStandard(String standard) {
    return 'Standard: $standard';
  }

  @override
  String serviceRecipesEcuHeader(String header) {
    return 'ECU Header: $header';
  }

  @override
  String serviceRecipesHash(String hash) {
    return 'Canonical Hash: $hash';
  }

  @override
  String get serviceRecipesDetailTitle => 'Service Recipe Details';

  @override
  String get serviceRecipesPreconditions => 'Safety Preconditions';

  @override
  String get serviceRecipesRecovery => 'Recovery Command';

  @override
  String get serviceRecipesClose => 'Close';

  @override
  String get serviceRecipesDiscoveryRequiresCan =>
      'Requires an active OBD-II CAN bus connection.';

  @override
  String serviceRecipesLoadError(String error) {
    return 'Error loading service recipes: $error';
  }

  @override
  String get serviceRecipesNoPreconditions => 'None';

  @override
  String get settingsServiceRecipesEntry => 'Service Recipes & Active Tests';

  @override
  String get settingsServiceRecipesDesc =>
      'Inspect workshop service recipes and discover supported Mode 08 tests';

  @override
  String get mode08ReasonUnheaderedLimitation =>
      'Source attribution and coverage unconfirmed: unheadered responses cannot establish cross-block ECU identity';

  @override
  String mode08ReasonNoResponseWithEcu(
    String block,
    String ecu,
    String marker,
  ) {
    return 'No response on block $block from $ecu: $marker';
  }

  @override
  String mode08ReasonNoResponse(String block, String marker) {
    return 'No response on block $block: $marker';
  }

  @override
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc) {
    return 'Negative response on block $block from $ecu (NRC $nrc)';
  }

  @override
  String mode08ReasonNegative(String block, String nrc) {
    return 'Negative response on block $block (NRC $nrc)';
  }

  @override
  String mode08ReasonMalformedWithEcu(
    String block,
    String ecu,
    String details,
  ) {
    return 'Malformed response on block $block from $ecu: $details';
  }

  @override
  String mode08ReasonMalformed(String block, String details) {
    return 'Malformed response on block $block: $details';
  }

  @override
  String mode08ReasonTimeout(String block) {
    return 'Query timed out for block $block';
  }

  @override
  String get mode08ReasonBudgetExceeded =>
      'Discovery budget reached before all blocks queried';

  @override
  String get mode08ReasonSessionDisconnected =>
      'Session disconnected or superseded during discovery';

  @override
  String mode08ReasonUnqueriedAnnounced(String blocks) {
    return 'Unqueried blocks announced by ECUs: $blocks';
  }

  @override
  String get mode08ReasonRequiresCanBus =>
      'Mode 08 capability discovery requires a resolved OBD-II CAN bus';

  @override
  String get mode08ReasonUnexpectedExecution =>
      'Unexpected execution response for supported TID query';

  @override
  String get pidDetailEmptyTitle => 'Select a PID';

  @override
  String get pidDetailEmptyBody =>
      'Choose a PID from the list to inspect its definition and live status.';

  @override
  String get pidDetailRangeLabel => 'Range';

  @override
  String get pidDetailPriorityLabel => 'Priority';

  @override
  String pidDetailHeaderDefault(String header) {
    return 'Default ($header)';
  }

  @override
  String get dtcSystemOverview => 'System overview';

  @override
  String get dtcPartialObservationBadge => 'Partial scan';

  @override
  String get dtcPartialObservationBody =>
      'This fault code was read, but the scan for this category did not complete across all controllers.';

  @override
  String get dtcLinkedFreezeFrameTitle => 'Associated freeze frame';

  @override
  String get dtcNoLinkedFreezeFrame =>
      'This scan has no freeze frame that can be safely associated with this fault code and controller.';

  @override
  String get performanceGuideTitle => 'Acceleration run guide';

  @override
  String get performanceGuideStep1 =>
      '1. Choose a target speed, then arm the timer';

  @override
  String get performanceGuideStep2 =>
      '2. Bring vehicle to a full stop and wait until the run is ready';

  @override
  String get performanceGuideStep3 =>
      '3. Start accelerating; timing begins automatically when movement is detected';

  @override
  String get performanceGuideStep4 =>
      '4. Reach the target speed to complete the run';

  @override
  String get performanceRecordingTrace =>
      'Accelerating... recording speed trace';

  @override
  String get performanceNoAnalysisTitle => 'No analysis data';

  @override
  String get performanceNoAnalysisBody =>
      'This run stopped before enough speed samples were recorded to build a trace or split result.';

  @override
  String get connectActivityReconnectingAutomatically =>
      'The adapter stopped answering. Reconnecting automatically…';

  @override
  String get connectActivityWaitingForAdapter =>
      'The Bluetooth link dropped. Waiting for the adapter to come back…';

  @override
  String backgroundMonitoringTitle(String duration) {
    return 'Background monitoring, $duration';
  }

  @override
  String backgroundMonitoringReadings(int readings, String seconds) {
    return 'Readings: $readings · longest gap: $seconds s';
  }

  @override
  String backgroundMonitoringLinks(int drops, int returns) {
    return 'Bluetooth drops: $drops · reconnected: $returns';
  }

  @override
  String backgroundMonitoringNoVehicleData(int minutes) {
    return 'The car sent no data for $minutes minutes, so reading stopped.';
  }

  @override
  String get backgroundMonitoringNotRestored =>
      'The connection ended and was not restored.';

  @override
  String get ecuStudioRomExportFilesHeading => 'Exported files in this app';

  @override
  String get ecuStudioRomExportFilesNotice =>
      'Exported files stay in this app\'s private storage until you delete them. Save a copy hands one file to the place you choose in the system dialog. An edited ROM image is your private data: a copy saved to a cloud folder leaves this phone.';

  @override
  String get ecuStudioLoggerExportFilesHeading => 'Exported logs in this app';

  @override
  String get ecuStudioLoggerExportFilesNotice =>
      'Exported logs stay in this app\'s private storage until you delete them. Save a copy hands one CSV file to the place you choose in the system dialog: its logged values, and the ECU ID if you included it. A copy saved to a cloud folder leaves this phone.';

  @override
  String get ecuStudioExportFilesLoading =>
      'Reading the list of exported files.';

  @override
  String get ecuStudioExportFilesListFailed =>
      'The list of exported files could not be read.';

  @override
  String get ecuStudioExportFilesEmpty =>
      'No exported files are stored in this app.';

  @override
  String ecuStudioExportFilesMore(int shown, int total) {
    return 'Showing the newest $shown of $total files.';
  }

  @override
  String ecuStudioExportFileSize(int count) {
    return 'Size in bytes: $count';
  }

  @override
  String get ecuStudioExportFileSaveCopy => 'Save a copy';

  @override
  String ecuStudioExportFileSaveCopyOf(String name) {
    return 'Save a copy of $name';
  }

  @override
  String get ecuStudioExportFileDelete => 'Delete';

  @override
  String ecuStudioExportFileDeleteOf(String name) {
    return 'Delete $name from this app';
  }

  @override
  String get ecuStudioExportDeleteTitle => 'Delete from this app?';

  @override
  String ecuStudioExportDeleteBody(String name) {
    return '$name will be removed from this app\'s storage. Copies you saved elsewhere are not affected. This cannot be undone.';
  }

  @override
  String get ecuStudioExportDeleteCancel => 'Cancel';

  @override
  String get ecuStudioExportDeleteConfirm => 'Delete';

  @override
  String ecuStudioExportCopySaved(String name) {
    return 'A copy of $name was saved where you chose.';
  }

  @override
  String ecuStudioExportCopyCancelled(String name) {
    return 'No copy of $name was saved: the dialog was closed without choosing a place.';
  }

  @override
  String ecuStudioExportCopyFailed(String name) {
    return 'A copy of $name could not be saved. If the dialog created a file, it may be empty or incomplete.';
  }

  @override
  String ecuStudioExportUnreadable(String name) {
    return '$name could not be read, so nothing was handed over.';
  }

  @override
  String ecuStudioExportDeleted(String name) {
    return '$name was deleted from this app.';
  }

  @override
  String ecuStudioExportDeleteFailed(String name) {
    return '$name could not be deleted. It is still in this app\'s storage.';
  }

  @override
  String get ecuStudioExportBusy =>
      'Nothing was done: another recording, export or share is in progress. Try again when it has finished.';

  @override
  String ecuStudioExportMissing(String name) {
    return '$name is no longer in this app\'s storage.';
  }

  @override
  String get ecuStudioRigAdapter => 'Simulated adapter (rig build)';

  @override
  String get ecuStudioRigCandidate => 'Simulated OpenPort (network)';

  @override
  String get ecuStudioOfflineToolsNotice =>
      'The adapter link requires an Android phone with USB host support. You can use the ROM workspace and the simulator offline.';

  @override
  String get ecuStudioReadCurrentIdentity =>
      'Read the ECU identity for this connection in the hub.';

  @override
  String get ecuStudioSimApplyRecipe => 'Apply simulated recipe';

  @override
  String get ecuStudioSimRecipeApplied =>
      'The simulated recipe restored the model’s original contents and normal mode.';

  @override
  String get ecuStudioSimModelUnavailable =>
      'The interrupted model’s saved state is unavailable. Its outcome is still unknown.';

  @override
  String get ecuStudioSimRecipeFailed =>
      'The simulated recipe could not finish. Recovery is still required.';

  @override
  String get ecuStudioLoggerRigFiles =>
      'Files named ssm-log-simulated-rig-network-… contain data from the network simulator in the rig build.';

  @override
  String get ecuStudioSimOperationBackup => 'Simulated backup';

  @override
  String get ecuStudioSimOperationProgram => 'Simulated programming';

  @override
  String get ecuStudioSimRequirementsTrusted =>
      'The requirements match a reviewed digest';

  @override
  String get ecuStudioSimStableContext =>
      'The connection and app stayed active during preflight';

  @override
  String get ecuStudioSimRecoverJournal => 'Recover lost simulation journal';

  @override
  String get ecuStudioSimRecoveryResolved => 'Simulated recovery recorded';

  @override
  String get ecuStudioHubTemporarilyRefused =>
      'The identity read was temporarily refused because an answer to an earlier request may still arrive. Try again in a moment.';

  @override
  String get ecuStudioLoggerStopEcuChangedDuringRun =>
      'While logging, the ECU answered a check with a different ECU ID or different supported parameters. Logging stopped and nothing more was read. Connect to the ECU again.';

  @override
  String get ecuStudioHubSupportUnknown =>
      'The vehicle did not report which identity fields it supports, so this identity is incomplete.';

  @override
  String get ecuStudioHubFieldNotRequested => 'Not requested';

  @override
  String get ecuStudioHubFieldNotRead =>
      'Not read: the read stopped before this field';

  @override
  String get ecuStudioHubUncertainReply =>
      'Some replies during the identity read could not be matched to the request that drew them, so this identity is incomplete and no VIN is confirmed. Wait a few seconds before reading again.';

  @override
  String get ecuStudioSimStopReasonPreflightBlocked =>
      'A simulated preflight check blocked the run.';

  @override
  String get ecuStudioSimStopReasonConsentDenied =>
      'Consent was declined for this simulated run.';

  @override
  String get ecuStudioSimStopReasonCancelledByOperator =>
      'The simulated run was cancelled.';

  @override
  String get ecuStudioSimStopReasonAuthorizationInvalid =>
      'Consent for this simulated run is no longer valid.';

  @override
  String get ecuStudioSimStopReasonConnectionGenerationChanged =>
      'The simulated connection changed after preflight.';

  @override
  String get ecuStudioSimStopReasonLifecycleEpochChanged =>
      'The app changed state after simulated preflight.';

  @override
  String get ecuStudioSimStopReasonLinkOwnershipLost =>
      'The simulator lost exclusive use of the link.';

  @override
  String get ecuStudioSimStopReasonSupplyStale =>
      'The simulated voltage reading is no longer current.';

  @override
  String get ecuStudioSimStopReasonSupplyOutOfRange =>
      'The simulated voltage reading was outside the allowed range.';

  @override
  String get ecuStudioSimStopReasonSupplyNotMeasured =>
      'The simulator has no usable voltage measurement.';

  @override
  String get ecuStudioSimStopReasonStationaryObservationStale =>
      'The simulator cannot confirm the model is currently stationary.';

  @override
  String get ecuStudioSimStopReasonIdentityChanged =>
      'The simulated ECU identity no longer matches preflight.';

  @override
  String get ecuStudioSimStopReasonIdentityNotObserved =>
      'The simulator could not read the model’s identity.';

  @override
  String get ecuStudioSimStopReasonReadFailed =>
      'The simulator could not read the requested memory block.';

  @override
  String get ecuStudioSimStopReasonBackupMismatch =>
      'The simulated memory read did not match the backup.';

  @override
  String get ecuStudioSimStopReasonBackupNotRepeatable =>
      'The simulator could not confirm that both backup reads matched.';

  @override
  String get ecuStudioSimStopReasonBackupIncomplete =>
      'The simulator could not obtain a complete read for the backup check.';

  @override
  String get ecuStudioSimStopReasonDispatchNotSent =>
      'The simulator did not send the last request.';

  @override
  String get ecuStudioSimStopReasonDispatchUncertain =>
      'The simulator cannot tell whether the last request took effect.';

  @override
  String get ecuStudioSimStopReasonDispatchRefusedByEcu =>
      'The simulated ECU refused the last request.';

  @override
  String get ecuStudioSimStopReasonVerifyMismatch =>
      'Verification reported a mismatch with the simulated image.';

  @override
  String get ecuStudioSimStopReasonVerifyNotObserved =>
      'The simulator received no usable verification result.';

  @override
  String get ecuStudioSimStopReasonPostObservationFailed =>
      'The simulator could not confirm the model’s final state.';

  @override
  String get ecuStudioSimStopReasonPostIdentityMismatch =>
      'The final check could not confirm the expected simulated ECU, mode and calibration.';

  @override
  String get ecuStudioSimStopReasonJournalFailure =>
      'The simulator could not save the session record.';

  @override
  String get ecuStudioSimStopReasonRestoredFromJournal =>
      'After restart, the simulated session is open for observation only.';

  @override
  String get ecuStudioSimStopReasonObservedAfterInterruption =>
      'The simulator attempted to observe the model after the interruption.';

  @override
  String ecuStudioSimStopNextPreflight(String reason) {
    return '$reason Run preflight again.';
  }

  @override
  String ecuStudioSimStopNextObserve(String reason) {
    return '$reason Observe the simulated ECU to check its current state.';
  }

  @override
  String ecuStudioSimStopNextReview(String reason) {
    return '$reason Review the simulated result and journal for recovery details.';
  }

  @override
  String get ecuStudioSimVehicleStationarityUnconfirmed =>
      'The simulator cannot confirm the simulated vehicle is currently stationary.';

  @override
  String get ecuStudioSimArchiveHistory =>
      'Archive simulated history and start over';

  @override
  String get ecuStudioSimArchiveConfirmation =>
      'Leave this simulated session unresolved? The simulator will keep its history and any saved checkpoint in a dated archive on this device, then start a new journal.';

  @override
  String get ecuStudioSimArchiveFailed =>
      'Could not confirm the archive. Restart the simulator from its journal to check the saved history.';

  @override
  String get ecuStudioRomHashCopyFailed => 'The hash could not be copied.';

  @override
  String ecuStudioExportCopyRefused(String name) {
    return 'No copy of $name was saved: the place you chose did not accept the file.';
  }

  @override
  String ecuStudioExportCopyExists(String name) {
    return 'No copy of $name was saved: the document you chose already holds data, and this app never writes over a document. Save again and choose a new name.';
  }

  @override
  String get ecuStudioExportSaveCopyUnavailable =>
      'Saving a copy outside the app is not available in this build on this computer. The files stay in the app\'s storage until you delete them.';

  @override
  String get ecuStudioRomPickIncomplete =>
      'The system could not hand over every chosen file, so none of them was used.';

  @override
  String get ecuStudioRomLengthMismatch =>
      'The bytes read do not match the size the system reported for the file. The file was not used.';

  @override
  String get ecuStudioRomSaveFailedStale =>
      'Nothing was written: the edits changed after the summary was shown. Review the changes and export again.';

  @override
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes) {
    return 'Changed cells: at least $cells (the list stops there), in $tables tables. Bytes that differ from the opened file: $bytes.';
  }

  @override
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes) {
    return 'What changed: at least $cells table cells (the list stops there); $bytes bytes differ from the opened file.';
  }

  @override
  String ecuStudioRomGridWindow(
    int rowFirst,
    int rowLast,
    int rows,
    int columnFirst,
    int columnLast,
    int columns,
  ) {
    return 'Rows $rowFirst to $rowLast of $rows, columns $columnFirst to $columnLast of $columns.';
  }

  @override
  String get ecuStudioRomGridPreviousRows => 'Previous rows';

  @override
  String get ecuStudioRomGridNextRows => 'Next rows';

  @override
  String get ecuStudioRomGridPreviousColumns => 'Previous columns';

  @override
  String get ecuStudioRomGridNextColumns => 'Next columns';

  @override
  String ecuStudioExportCopyHandedOver(String name) {
    return '$name was handed to the place you chose. This app cannot read it back there, and a cloud folder may still be uploading it.';
  }

  @override
  String ecuStudioExportCopyReadBack(String name) {
    return '$name was written to the place you chose and read back unchanged. A cloud folder may still be uploading it.';
  }

  @override
  String ecuStudioExportCopyLeftBehind(String name) {
    return 'No copy of $name was saved. The document you chose may remain at that place, empty or holding an incomplete copy.';
  }

  @override
  String ecuStudioExportDamaged(String name) {
    return '$name no longer matches what its export recorded, so nothing was handed over.';
  }

  @override
  String ecuStudioExportPairDeleted(String name) {
    return '$name and the other file of its export were deleted from this app.';
  }

  @override
  String ecuStudioExportDeletePairBody(String name, String partner) {
    return '$name and $partner, the two files of this export, will be removed from this app\'s storage. Copies you saved elsewhere are not affected. This cannot be undone.';
  }

  @override
  String get ecuStudioExportFilesWithheld =>
      'Some items in this folder are not listed: they are not part of a complete export this app could check. They are left as they are.';

  @override
  String get ecuStudioExportSaveCopyInDocuments =>
      'Save a copy is not offered on this computer: your exports are already in your Documents folder, under ecu_studio. Copy them from there.';

  @override
  String get ecuStudioRomSaveFailedWithdrawn =>
      'Nothing was kept: ECU Studio was switched off while the export was being written.';

  @override
  String get ecuStudioSimJournalFolderMissing =>
      'The simulation journal folder is missing. Restore the folder, then restart from the journal.';

  @override
  String get ecuStudioSimJournalFileMissing =>
      'The simulation journal file is missing. Journal recovery is required.';

  @override
  String get ecuStudioSimJournalReadFailed =>
      'The simulation journal could not be read. Check storage, then restart from the journal.';

  @override
  String get ecuStudioSimCounterScope =>
      'Model counters since simulator launch or reset';

  @override
  String ecuStudioSimBackendAttempts(int count) {
    return 'Simulated backend attempts: $count';
  }

  @override
  String ecuStudioSimBackendMutatingAttempts(int count) {
    return 'State-changing attempts by the simulated backend: $count';
  }

  @override
  String ecuStudioSimSessionMutatingCalls(int count) {
    return 'State-changing calls made by the simulated session: $count';
  }

  @override
  String get ecuStudioAccessTitle => 'ECU Studio (experimental)';

  @override
  String get ecuStudioAccessConsent =>
      'ECU Studio is experimental. It has not been verified with a physical adapter or ECU. Vehicle access is read-only. ECU programming is unavailable in this app.';

  @override
  String get ecuStudioAccessEnable => 'Enable read-only access';

  @override
  String get ecuStudioAccessSaveFailed =>
      'The setting could not be saved. Check it again after restarting the app.';

  @override
  String get ecuStudioAccessOpen => 'Open ECU Studio';

  @override
  String get ecuStudioAccessDisabled =>
      'ECU Studio is off. You can enable it under Experimental in Settings.';

  @override
  String get ecuStudioHubNotice =>
      'Use only while parked. This experimental feature only reads vehicle data. ECU programming is unavailable. ECU Studio has no speed reading or automatic speed lockout.';

  @override
  String get ecuStudioHubAdapter => 'USB adapter';

  @override
  String get ecuStudioHubConfig =>
      'ISO 15765 with 11-bit CAN at 500 kbit/s only.';

  @override
  String get ecuStudioHubBackground =>
      'Android may end a background session. Closing ECU Studio releases the adapter.';

  @override
  String get ecuStudioHubIdle => 'No adapter session';

  @override
  String get ecuStudioHubListing => 'Looking for USB adapters';

  @override
  String get ecuStudioHubCandidates => 'Choose an attached device';

  @override
  String get ecuStudioHubEmpty =>
      'No OpenPort devices found. Check the USB cable.';

  @override
  String get ecuStudioHubRequesting => 'Waiting for USB permission';

  @override
  String get ecuStudioHubOpening => 'Opening and identifying the adapter';

  @override
  String get ecuStudioHubIdentified => 'Adapter identified';

  @override
  String get ecuStudioHubOpeningChannel => 'Opening the CAN channel';

  @override
  String get ecuStudioHubChannelOpen => 'CAN channel open';

  @override
  String get ecuStudioHubClosed => 'Adapter session closed';

  @override
  String get ecuStudioHubList => 'Find USB devices';

  @override
  String ecuStudioHubSelect(String device) {
    return 'Request access to $device';
  }

  @override
  String get ecuStudioHubOpenChannel => 'Open CAN channel';

  @override
  String get ecuStudioHubClose => 'Close session';

  @override
  String ecuStudioHubFirmware(String version) {
    return 'Adapter firmware $version';
  }

  @override
  String get ecuStudioHubMeasure => 'Read adapter pin 16';

  @override
  String get ecuStudioHubPinUnknown => 'Adapter pin 16 has no reading yet.';

  @override
  String get ecuStudioHubNoHost =>
      'USB host unavailable. Use an Android phone or tablet with USB host support.';

  @override
  String get ecuStudioHubDetached =>
      'The adapter disconnected. Reattach it and find devices again.';

  @override
  String get ecuStudioHubChanged =>
      'The USB device changed. Find devices and select it again.';

  @override
  String get ecuStudioHubWrongDevice =>
      'This device is unsupported. Choose an OpenPort 2.0.';

  @override
  String get ecuStudioHubBootloader =>
      'Bootloader mode. Reconnect the adapter in normal mode.';

  @override
  String get ecuStudioHubStorage =>
      'Storage mode. Remove the microSD card and reconnect the adapter.';

  @override
  String get ecuStudioHubInterface =>
      'USB data interface missing. Choose a normal-mode OpenPort.';

  @override
  String get ecuStudioHubEndpoints =>
      'Unexpected USB endpoints. Choose a compatible OpenPort.';

  @override
  String get ecuStudioHubDenied =>
      'USB permission denied. Select the device again to request access.';

  @override
  String get ecuStudioHubRevoked =>
      'USB permission was withdrawn. Request access again.';

  @override
  String get ecuStudioHubGrant =>
      'USB access was not granted. Select the device to request permission.';

  @override
  String get ecuStudioHubBusy =>
      'The adapter is busy. Wait for the current USB operation to finish.';

  @override
  String get ecuStudioHubTimeout =>
      'The USB request timed out. Check the adapter connection.';

  @override
  String get ecuStudioHubIo =>
      'USB communication failed. Check the cable before starting a new session.';

  @override
  String get ecuStudioHubAdapterFault =>
      'The adapter could not complete the command. Check its connection and mode.';

  @override
  String get ecuStudioHubUnknownWrite =>
      'A command may have been sent. Check the adapter before starting a new session.';

  @override
  String get ecuStudioHubElm =>
      'An ELM session is connected. Disconnect it before using OpenPort.';

  @override
  String get ecuStudioHubOwner => 'The session was closed locally.';

  @override
  String get ecuStudioHubIdentity => 'ECU identity';

  @override
  String get ecuStudioHubReadIdentity => 'Read ECU identity';

  @override
  String get ecuStudioHubNotRead => 'Identity has not been read.';

  @override
  String get ecuStudioHubReadingIdentity => 'Reading ECU identity';

  @override
  String get ecuStudioHubInterrupted =>
      'The identity read was interrupted. Check the adapter connection.';

  @override
  String get ecuStudioHubProfilesFailed =>
      'Bundled profiles could not be loaded. Reopen ECU Studio to check again.';

  @override
  String ecuStudioHubResponder(String address) {
    return 'Responding ECU $address';
  }

  @override
  String get ecuStudioHubVin => 'Vehicle identification number (VIN)';

  @override
  String get ecuStudioHubCal => 'Calibration IDs';

  @override
  String get ecuStudioHubCvns => 'Calibration verification numbers (CVNs)';

  @override
  String get ecuStudioHubName => 'ECU name';

  @override
  String get ecuStudioHubShowVin => 'Reveal VIN';

  @override
  String get ecuStudioHubHideVin => 'Hide VIN';

  @override
  String ecuStudioHubRaw(String field) {
    return 'Show raw bytes for $field';
  }

  @override
  String get ecuStudioHubOk => 'Value received';

  @override
  String get ecuStudioHubAbsent => 'No value reported';

  @override
  String get ecuStudioHubUnsupported => 'Unsupported by this ECU';

  @override
  String get ecuStudioHubMalformed => 'Malformed reply';

  @override
  String get ecuStudioHubNegative => 'Negative ECU response';

  @override
  String get ecuStudioHubSingle => 'One distinct VIN reported';

  @override
  String get ecuStudioHubConflict => 'Responders reported conflicting VINs';

  @override
  String get ecuStudioHubProfile => 'ECU profile';

  @override
  String get ecuStudioHubProfileUnknown => 'Profile unknown';

  @override
  String get ecuStudioHubCandidate => 'Candidate profile. Still unconfirmed:';

  @override
  String get ecuStudioHubAmbiguous => 'Multiple profiles match';

  @override
  String get ecuStudioHubExact => 'Exact profile match';

  @override
  String get ecuStudioHubHardware => 'Hardware part number';

  @override
  String get ecuStudioHubMarket => 'Vehicle market';

  @override
  String get ecuStudioHubYear => 'Vehicle model year';

  @override
  String get ecuStudioHubTransmission => 'Transmission type';

  @override
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified) {
    return 'Evidence claims: $confirmed confirmed, $inferred inferred, $unverified unverified.';
  }

  @override
  String get ecuStudioHubSynthetic => 'Simulated ECU profile';

  @override
  String get ecuStudioHubOperations => 'Operation eligibility';

  @override
  String get ecuStudioHubAllowed => 'Allowed by profile rules';

  @override
  String get ecuStudioHubBlocked => 'Blocked by profile rules';

  @override
  String get ecuStudioHubGenericRead => 'Generic OBD reads';

  @override
  String get ecuStudioHubEnhanced => 'Enhanced logging';

  @override
  String get ecuStudioHubBackup => 'ECU flash backup';

  @override
  String get ecuStudioHubEdit => 'Offline ROM editing';

  @override
  String get ecuStudioHubBench => 'Bench ECU programming';

  @override
  String get ecuStudioHubLive => 'In-vehicle ECU programming';

  @override
  String get ecuStudioHubNeedIdentity => 'A live vehicle identity is required.';

  @override
  String get ecuStudioHubNotLive =>
      'The identity did not come from a live vehicle.';

  @override
  String get ecuStudioHubNeedProfile => 'No ECU profile has been identified.';

  @override
  String get ecuStudioHubNeedExact => 'The profile is only a candidate.';

  @override
  String get ecuStudioHubRevokedProfile => 'The profile has been withdrawn.';

  @override
  String get ecuStudioHubNotGranted =>
      'The profile does not grant this operation.';

  @override
  String get ecuStudioHubLowTier =>
      'The evidence falls below the required qualification level.';

  @override
  String get ecuStudioHubFixtureOnly =>
      'Simulated profiles cannot qualify vehicle operations.';

  @override
  String get ecuStudioHubTools => 'Studio tools';

  @override
  String get ecuStudioHubRomTool => 'Offline ROM workspace';

  @override
  String get ecuStudioHubLoggerTool => 'Diagnostic logger';

  @override
  String get ecuStudioHubSimTool => 'Simulated ECU, no adapter traffic';

  @override
  String get ecuStudioHubIdentifyFailed =>
      'The adapter did not identify itself. Reconnect it in normal mode.';

  @override
  String get ecuStudioHubDemo => 'Demo identity (simulated)';

  @override
  String get ecuStudioHubReplay => 'Identity from replay';

  @override
  String get ecuStudioHubImported => 'Imported identity';

  @override
  String get ecuStudioHubOtherIdentity =>
      'This profile match belongs to another identity.';

  @override
  String get ecuStudioHubOldProfile =>
      'This profile revision is no longer current.';

  @override
  String get ecuStudioHubMissingCal =>
      'The expected ECU did not report a matching calibration ID.';

  @override
  String get ecuStudioHubNone => 'No identified responder reported a valid VIN';

  @override
  String ecuStudioHubReading(int mv, String date, String time) {
    return 'Adapter pin 16 measured $mv mV on $date at $time.';
  }

  @override
  String ecuStudioHubObservedAge(int seconds) {
    return 'Measured $seconds s ago';
  }

  @override
  String get ecuStudioHubNoRaw => 'No raw bytes retained.';

  @override
  String get ecuStudioHubPermissionPrompt =>
      'A USB permission request is pending. Answer the Android permission prompt.';

  @override
  String get ecuStudioHubPermissionFailed =>
      'Android could not request USB access. Select the device again.';

  @override
  String get ecuStudioHubAlreadyOpen =>
      'The adapter is already open. Close its current session.';

  @override
  String get ecuStudioHubReleasing =>
      'The previous session is releasing the USB interface. Wait for it to finish.';

  @override
  String get ecuStudioHubEvents =>
      'USB events are unavailable. Reopen ECU Studio.';

  @override
  String get ecuStudioHubOpenFailed =>
      'The USB device could not be opened. Reconnect it.';

  @override
  String get ecuStudioHubClaimFailed =>
      'The USB interface could not be reserved. Close any app using the adapter.';

  @override
  String get ecuStudioHubCancelled =>
      'USB opening was cancelled. Select the device again.';

  @override
  String get ecuStudioHubPlatform =>
      'The Android USB service failed. Restart the app.';

  @override
  String get ecuStudioHubUsbReply =>
      'The USB service returned an unreadable reply. Restart the app.';

  @override
  String get ecuStudioHubNotSent =>
      'The USB command was not sent. Check the adapter connection.';

  @override
  String get ecuStudioHubRejected =>
      'The adapter rejected the command. Check its operating mode.';

  @override
  String get ecuStudioHubAdapterReply =>
      'The adapter returned an unexpected reply. Check its operating mode.';

  @override
  String get ecuStudioHubSyncLost =>
      'The adapter data stream lost synchronization. Reconnect the adapter.';

  @override
  String get ecuStudioHubStageChanged =>
      'The command does not apply to this session stage. Start a new session.';

  @override
  String get ecuStudioHubProfileNotTrusted =>
      'This profile revision has not been approved for use with a vehicle.';

  @override
  String get ecuStudioRomTitle => 'ROM workspace';

  @override
  String get ecuStudioRomIntro =>
      'Everything on this screen works on files on this device. Nothing is sent to a vehicle, an adapter or the network.';

  @override
  String get ecuStudioRomFileSection => 'ROM file';

  @override
  String get ecuStudioRomFileEmptyTitle => 'No ROM file open';

  @override
  String get ecuStudioRomFileEmptyBody =>
      'Open a ROM file you own to view its tables. The file is read into memory and is not uploaded. On Android, choosing a file makes a temporary copy of it in this app\'s cache; the app deletes that copy as soon as it is done with the file.';

  @override
  String get ecuStudioRomOpenFile => 'Open ROM file';

  @override
  String get ecuStudioRomOpenAnotherFile => 'Open another ROM file';

  @override
  String get ecuStudioRomFileNameLabel => 'File name';

  @override
  String get ecuStudioRomFileLengthLabel => 'Length in bytes';

  @override
  String get ecuStudioRomHashLabel => 'Content hash (SHA-256)';

  @override
  String get ecuStudioRomCopyHash => 'Copy the full hash';

  @override
  String get ecuStudioRomHashCopied => 'Hash copied.';

  @override
  String get ecuStudioRomProvenanceImported =>
      'Imported file. Which of its bytes were really read from an ECU is not known.';

  @override
  String ecuStudioRomProvenanceManifest(int read, int total) {
    return 'The manifest states that $read of $total bytes were read from an ECU. This app cannot check that statement.';
  }

  @override
  String get ecuStudioRomOriginDesktopImport =>
      'Origin recorded in the manifest: imported from a desktop tool.';

  @override
  String get ecuStudioRomOriginEcuReadback =>
      'Origin recorded in the manifest: read back from an ECU.';

  @override
  String get ecuStudioRomOriginSynthetic =>
      'Origin recorded in the manifest: synthetic test data, not from a vehicle.';

  @override
  String get ecuStudioRomOriginEditedExport =>
      'Origin recorded in the manifest: an edited export of another image.';

  @override
  String get ecuStudioRomOpenManifest => 'Open backup manifest';

  @override
  String get ecuStudioRomRemoveManifest => 'Remove manifest';

  @override
  String get ecuStudioRomManifestFileLabel => 'Manifest file';

  @override
  String get ecuStudioRomManifestNone => 'No manifest is open for this file.';

  @override
  String get ecuStudioRomManifestValidated =>
      'The manifest matches this file: same length, same hash, and the fill bytes it declares are present.';

  @override
  String get ecuStudioRomManifestLengthMismatch =>
      'The manifest describes a file of a different length than this one.';

  @override
  String get ecuStudioRomManifestShaMismatch =>
      'The manifest describes different content: its hash differs from this file\'s.';

  @override
  String get ecuStudioRomManifestFillMismatch =>
      'The manifest declares a filled region that this file does not contain.';

  @override
  String get ecuStudioRomImageEmpty => 'The file is empty.';

  @override
  String get ecuStudioRomImageOversize =>
      'The file is larger than the 8 MiB this workspace accepts.';

  @override
  String get ecuStudioRomImageNonByte =>
      'The file content is not a sequence of bytes.';

  @override
  String get ecuStudioRomPickerFailed => 'The file dialog could not be opened.';

  @override
  String get ecuStudioRomReadFailed => 'The file could not be read.';

  @override
  String get ecuStudioRomDuplicateFileName =>
      'Two of the files have the same name. Rename one and import again.';

  @override
  String get ecuStudioRomManifestTooLarge =>
      'The manifest is larger than this app accepts.';

  @override
  String get ecuStudioRomManifestNotJson =>
      'This is not a manifest written by this app: the file is not a JSON object.';

  @override
  String get ecuStudioRomManifestUnknownKey =>
      'The manifest contains a field this app does not know.';

  @override
  String get ecuStudioRomManifestMissingKey =>
      'The manifest lacks a required field.';

  @override
  String get ecuStudioRomManifestWrongType =>
      'A manifest field has the wrong type.';

  @override
  String get ecuStudioRomManifestSchemaVersion =>
      'The manifest uses a schema version this app does not support.';

  @override
  String get ecuStudioRomManifestUnknownValue =>
      'A manifest field holds a value this app does not know.';

  @override
  String get ecuStudioRomManifestInvalidValue =>
      'A manifest field holds an invalid value.';

  @override
  String get ecuStudioRomManifestCoverage =>
      'The manifest\'s coverage list does not describe every byte of the file exactly once.';

  @override
  String get ecuStudioRomManifestContradiction =>
      'Fields of the manifest contradict each other.';

  @override
  String ecuStudioRomDetailCode(String code) {
    return 'Reason code: $code';
  }

  @override
  String ecuStudioRomDetailField(String field) {
    return 'Field at fault: $field';
  }

  @override
  String ecuStudioRomDetailFile(String file) {
    return 'File at fault: $file';
  }

  @override
  String ecuStudioRomDetailSubject(String subject) {
    return 'Named by the rejection: $subject';
  }

  @override
  String get ecuStudioRomProfileSection => 'ECU profile';

  @override
  String get ecuStudioRomProfileIntro =>
      'Choose the ECU this file is meant for. The choice is your statement; the app does not detect it from the file or its name.';

  @override
  String get ecuStudioRomChooseProfile => 'Choose ECU profile';

  @override
  String get ecuStudioRomProfilePickerTitle => 'Which ECU is this file for?';

  @override
  String get ecuStudioRomProfileNoneOption => 'No profile';

  @override
  String ecuStudioRomProfileStatement(String id, int revision) {
    return 'Your statement: this file is for profile $id, revision $revision.';
  }

  @override
  String ecuStudioRomProfileRowDetail(String mcu, int size) {
    return 'Microcontroller $mcu, ROM size $size bytes';
  }

  @override
  String get ecuStudioRomProfilesLoading => 'Loading the bundled ECU profiles';

  @override
  String get ecuStudioRomProfilesEmpty =>
      'No ECU profile is bundled with this build, so tables stay view only.';

  @override
  String get ecuStudioRomProfilesError =>
      'The bundled ECU profiles could not be loaded, so none can be chosen.';

  @override
  String get ecuStudioRomProfileSynthetic =>
      'Synthetic profile for testing. It describes no real ECU.';

  @override
  String ecuStudioRomProfileSizes(int expected, int actual) {
    return 'ROM size in the profile: $expected bytes. Length of this file: $actual bytes.';
  }

  @override
  String get ecuStudioRomProfileCompatNone =>
      'No profile is chosen, so tables stay view only.';

  @override
  String get ecuStudioRomProfileCompatMatch =>
      'The file length equals the profile\'s ROM size. Nothing else about the file was checked against the profile.';

  @override
  String get ecuStudioRomProfileCompatMismatch =>
      'The file length differs from the profile\'s ROM size, so tables stay view only.';

  @override
  String get ecuStudioRomTierSynthetic =>
      'Evidence behind this profile: a synthetic fixture, with no real ECU behind it.';

  @override
  String get ecuStudioRomTierNeedsSource =>
      'Evidence behind this profile: no reviewed source yet.';

  @override
  String get ecuStudioRomTierNeedsBench =>
      'Evidence behind this profile: a source was reviewed; nothing was checked on a bench.';

  @override
  String get ecuStudioRomTierBench =>
      'Evidence behind this profile: checked on a bench, not on a vehicle.';

  @override
  String get ecuStudioRomTierVehicle =>
      'Evidence behind this profile: checked on a vehicle.';

  @override
  String get ecuStudioRomEditBlockRevoked =>
      'This profile has been revoked, so editing is off.';

  @override
  String get ecuStudioRomEditBlockNotCurrent =>
      'This profile is not a current revision in the bundled set, so editing is off.';

  @override
  String get ecuStudioRomEditBlockNotGranted =>
      'This profile does not grant offline editing, so editing is off.';

  @override
  String get ecuStudioRomEditBlockOther =>
      'A rule of this profile blocks editing for a reason this screen does not list, so editing is off.';

  @override
  String get ecuStudioRomDefinitionSection => 'Definition files';

  @override
  String get ecuStudioRomDefinitionIntro =>
      'Import the XML definition files for this ROM (RomRaider or EcuFlash style). One definition may need several files.';

  @override
  String get ecuStudioRomImportDefinitions => 'Import definition files';

  @override
  String get ecuStudioRomClearDefinitions => 'Remove all definition files';

  @override
  String get ecuStudioRomDefinitionNone => 'No definition file imported.';

  @override
  String ecuStudioRomDefinitionIdsFound(int count) {
    return 'Definitions found in the files: $count';
  }

  @override
  String get ecuStudioRomDefinitionChoose =>
      'Several definitions were found. Choose the one for this file; the app does not choose for you.';

  @override
  String get ecuStudioRomChooseDefinition => 'Choose definition';

  @override
  String get ecuStudioRomSearchDefinitions => 'Search definitions by ID';

  @override
  String get ecuStudioRomNoDefinitionMatches =>
      'No definition ID matches the search.';

  @override
  String ecuStudioRomDefinitionChosen(String id) {
    return 'Chosen definition: $id';
  }

  @override
  String ecuStudioRomDefinitionChain(String chain) {
    return 'Inherits in this order, base first: $chain';
  }

  @override
  String get ecuStudioRomWorking => 'Working on the files';

  @override
  String get ecuStudioRomDefCompatNone =>
      'No definition is chosen, so no table can be listed.';

  @override
  String get ecuStudioRomDefCompatMatch =>
      'The definition matches this file: the size and the internal ID agree.';

  @override
  String get ecuStudioRomDefCompatSize =>
      'Size mismatch: the definition is for a file of a different size. Tables are view only.';

  @override
  String get ecuStudioRomDefCompatId =>
      'ID mismatch: the internal ID in this file differs from the definition\'s. Tables are view only.';

  @override
  String get ecuStudioRomDefCompatNotCheckable =>
      'Not checkable: the definition gives no way to check that it belongs to this file. Tables are view only.';

  @override
  String get ecuStudioRomDefFailEmptySet => 'No definition file was given.';

  @override
  String ecuStudioRomDefFailTooManyFiles(int limit) {
    return 'Too many files: one set holds at most $limit.';
  }

  @override
  String ecuStudioRomDefFailSetTooLarge(int limit) {
    return 'The files together are larger than the $limit MiB limit.';
  }

  @override
  String ecuStudioRomDefFailFileTooLarge(int limit) {
    return 'Too large: a file is over the $limit MiB limit.';
  }

  @override
  String get ecuStudioRomDefFailFileEmpty => 'A definition file is empty.';

  @override
  String get ecuStudioRomDefFailFileName =>
      'A file name is not acceptable as a definition name.';

  @override
  String get ecuStudioRomDefFailEncoding =>
      'The text encoding of a file cannot be read.';

  @override
  String get ecuStudioRomDefFailDoctype =>
      'A file contains a DOCTYPE declaration this app does not accept: it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.';

  @override
  String get ecuStudioRomDefFailEntity =>
      'A file declares or uses XML entities other than the standard ones. Such files are refused.';

  @override
  String get ecuStudioRomDefFailMalformedXml =>
      'A file is not well-formed XML.';

  @override
  String get ecuStudioRomDefFailXmlLimit =>
      'A file exceeds a limit of the XML reader.';

  @override
  String get ecuStudioRomDefFailUnexpectedRoot =>
      'A file is neither a RomRaider nor an EcuFlash definition.';

  @override
  String get ecuStudioRomDefFailMixedFormat =>
      'One inheritance chain mixes RomRaider and EcuFlash definitions.';

  @override
  String get ecuStudioRomDefFailMissingId => 'A definition has no ID.';

  @override
  String get ecuStudioRomDefFailDuplicateId =>
      'Two definitions share the same ID.';

  @override
  String get ecuStudioRomDefFailBadValue =>
      'A definition holds a number or a byte order that cannot be read.';

  @override
  String get ecuStudioRomDefFailDuplicateName =>
      'A definition names the same scaling or the same base twice.';

  @override
  String get ecuStudioRomDefFailPathReference =>
      'A definition refers to another file by a path. Only plain names are accepted.';

  @override
  String get ecuStudioRomDefFailMissingBase =>
      'Missing base: a definition inherits from one that is not in the imported files. Import the file that contains it.';

  @override
  String get ecuStudioRomDefFailCycle =>
      'Inheritance cycle: the definitions inherit from each other in a circle.';

  @override
  String get ecuStudioRomDefFailTooDeep =>
      'The inheritance chain is deeper than 8 levels.';

  @override
  String get ecuStudioRomDefFailUnknownDefinition =>
      'The chosen definition is not in the imported files.';

  @override
  String get ecuStudioRomTablesSection => 'Calibration tables';

  @override
  String get ecuStudioRomTablesNeedDefinition =>
      'Choose a definition to list the tables of this file.';

  @override
  String ecuStudioRomCountEditable(int count) {
    return 'Can be edited: $count';
  }

  @override
  String ecuStudioRomCountViewOnly(int count) {
    return 'View only: $count';
  }

  @override
  String ecuStudioRomCountUnavailable(int count) {
    return 'Cannot be shown: $count';
  }

  @override
  String get ecuStudioRomSearchTables => 'Search tables by name';

  @override
  String get ecuStudioRomNoTableMatches => 'No table matches the search.';

  @override
  String get ecuStudioRomUncategorized => 'No category';

  @override
  String get ecuStudioRomOpenTable => 'Opens the table';

  @override
  String get ecuStudioRomTierEditable => 'Can be edited';

  @override
  String get ecuStudioRomTierViewOnly => 'View only';

  @override
  String get ecuStudioRomTierUnavailable => 'Cannot be shown';

  @override
  String get ecuStudioRomWhyUnresolved =>
      'The definition leaves out something needed to read this table (address, storage type, size or byte order).';

  @override
  String get ecuStudioRomWhyUnsupported =>
      'The definition uses a feature for this table that this app does not decode.';

  @override
  String get ecuStudioRomWhyInvalid =>
      'The definition of this table contradicts itself or cannot be read.';

  @override
  String get ecuStudioRomWhyOutsideImage =>
      'The table or one of its axes lies outside this file.';

  @override
  String get ecuStudioRomWhyDefSize =>
      'The definition is for a file of a different size.';

  @override
  String get ecuStudioRomWhyDefId =>
      'The internal ID in this file differs from the definition\'s.';

  @override
  String get ecuStudioRomWhyDefNotCheckable =>
      'It cannot be checked that the definition belongs to this file.';

  @override
  String get ecuStudioRomWhyNoInverse =>
      'The definition gives no formula for turning a value back into stored data.';

  @override
  String get ecuStudioRomWhyInverseInvalid =>
      'The definition\'s reverse formula cannot be read.';

  @override
  String get ecuStudioRomWhyInverseInconsistent =>
      'The definition\'s reverse formula does not undo its forward formula.';

  @override
  String get ecuStudioRomWhyNothingToEdit =>
      'This entry holds fixed labels, not values stored in the file.';

  @override
  String get ecuStudioRomWhyNoProfile => 'No ECU profile is chosen.';

  @override
  String get ecuStudioRomWhyProfileGeometry =>
      'The file length differs from the chosen profile\'s ROM size.';

  @override
  String get ecuStudioRomWhyProtected =>
      'The table touches a region the profile marks as protected.';

  @override
  String get ecuStudioRomWhyUnreadable =>
      'The table touches a region the profile says cannot be read over OBD.';

  @override
  String get ecuStudioRomWhyChecksumRegion =>
      'The table touches the region the profile reserves for the checksum table.';

  @override
  String get ecuStudioRomWhyChecksumTable =>
      'The table overlaps the checksum table itself.';

  @override
  String get ecuStudioRomWhyInternalId =>
      'The table covers the bytes the definition identifies this file by.';

  @override
  String get ecuStudioRomWhyManifestMismatch =>
      'The open manifest does not describe this file. Open the right manifest or remove this one.';

  @override
  String get ecuStudioRomWhyCoverageFill =>
      'The manifest says these bytes are fill, not content read from an ECU.';

  @override
  String get ecuStudioRomWhyCoverageNotRead =>
      'The manifest says these bytes were not read from the ECU.';

  @override
  String ecuStudioRomTableSize(int columns, int rows) {
    return '$columns columns by $rows rows';
  }

  @override
  String ecuStudioRomTableUnits(String units) {
    return 'Values are in $units';
  }

  @override
  String get ecuStudioRomUnitNotStated => 'unit not stated';

  @override
  String ecuStudioRomAxisColumns(String name, String units) {
    return 'Column axis: $name ($units)';
  }

  @override
  String ecuStudioRomAxisRows(String name, String units) {
    return 'Row axis: $name ($units)';
  }

  @override
  String ecuStudioRomCellLabel(int row, int column) {
    return 'Row $row, column $column';
  }

  @override
  String ecuStudioRomCellLabelChanged(int row, int column) {
    return 'Row $row, column $column, changed';
  }

  @override
  String get ecuStudioRomChangedMark => 'edited';

  @override
  String get ecuStudioRomNoScaledValue => 'no value';

  @override
  String get ecuStudioRomSelectCellHint => 'Select a cell to see its values.';

  @override
  String ecuStudioRomSelectedCell(int row, int column) {
    return 'Selected cell: row $row, column $column';
  }

  @override
  String ecuStudioRomScaledValue(String value) {
    return 'Scaled value: $value';
  }

  @override
  String get ecuStudioRomScaledValueUnavailable =>
      'Scaled value: cannot be computed from the definition';

  @override
  String ecuStudioRomRawValue(String value) {
    return 'Stored raw value: $value';
  }

  @override
  String get ecuStudioRomAdvancedToggle => 'Show addresses and raw bytes';

  @override
  String ecuStudioRomCellAddress(String address) {
    return 'Offset in the file: $address';
  }

  @override
  String ecuStudioRomCellOriginalBytes(String bytes) {
    return 'Bytes in the opened file, before any edit: $bytes';
  }

  @override
  String get ecuStudioRomViewStatusOk =>
      'Values shown are those of the working copy, including your edits.';

  @override
  String get ecuStudioRomViewStatusUnknown =>
      'This table is not in the chosen definition.';

  @override
  String get ecuStudioRomViewStatusUnavailable =>
      'This table cannot be shown, for the reasons below.';

  @override
  String ecuStudioRomEditFieldLabel(String units) {
    return 'New value ($units)';
  }

  @override
  String get ecuStudioRomEditApply => 'Write to working copy';

  @override
  String get ecuStudioRomEditNotANumber => 'Enter a number.';

  @override
  String ecuStudioRomEditStored(String stored, String requested) {
    return 'Stored after rounding: $stored. You entered $requested.';
  }

  @override
  String get ecuStudioRomEditRejectNotEditable =>
      'Nothing was written: this table is view only.';

  @override
  String get ecuStudioRomEditRejectCellRange =>
      'Nothing was written: that cell is outside the table.';

  @override
  String get ecuStudioRomEditRejectNonFinite =>
      'Nothing was written: the value is not a finite number.';

  @override
  String get ecuStudioRomEditRejectDeclaredRange =>
      'Nothing was written: the value is outside the range the definition declares for this table.';

  @override
  String get ecuStudioRomEditRejectStorageRange =>
      'Nothing was written: the value does not fit this table\'s storage type.';

  @override
  String get ecuStudioRomEditRejectInverse =>
      'Nothing was written: the definition\'s reverse formula could not convert this value.';

  @override
  String get ecuStudioRomEditRejectNoChange =>
      'Nothing changed: the cell already stores that value.';

  @override
  String get ecuStudioRomEditRejectInconsistent =>
      'The edit was discarded: it would have changed bytes outside this table.';

  @override
  String get ecuStudioRomHistoryApplied => 'The edit history moved one step.';

  @override
  String get ecuStudioRomHistoryNothing =>
      'There is no step to take in the edit history.';

  @override
  String get ecuStudioRomHistoryInconsistent =>
      'The step was discarded: it would have changed bytes outside its table.';

  @override
  String get ecuStudioRomUndo => 'Undo the last edit';

  @override
  String get ecuStudioRomRedo => 'Redo the undone edit';

  @override
  String get ecuStudioRomChangesSection => 'Your edits';

  @override
  String get ecuStudioRomChangesTitle => 'Review changes';

  @override
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes) {
    return 'Changed cells: $cells, in $tables tables. Bytes that differ from the opened file: $bytes.';
  }

  @override
  String get ecuStudioRomNoChanges =>
      'No changes. The working copy equals the opened file.';

  @override
  String get ecuStudioRomReviewChanges => 'Review changes and export';

  @override
  String get ecuStudioRomChangedCellsHeading =>
      'Changed cells, before and after';

  @override
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  ) {
    return 'Row $row, column $column: $before became $after';
  }

  @override
  String get ecuStudioRomChangedRangesHeading =>
      'Byte ranges that differ from the opened file';

  @override
  String ecuStudioRomByteRange(String start, String end, int count) {
    return 'From $start up to, not including, $end: $count bytes';
  }

  @override
  String ecuStudioRomListFirstOf(int shown, int total) {
    return 'Showing the first $shown of $total.';
  }

  @override
  String get ecuStudioRomListCut =>
      'The list was cut short; more entries exist than are shown.';

  @override
  String get ecuStudioRomChecksumHeading => 'Checksum status';

  @override
  String get ecuStudioRomChecksumUnknownLayout =>
      'This app does not know where this ROM\'s checksum table is. Checksums are not checked and are not updated.';

  @override
  String get ecuStudioRomChecksumOutOfBounds =>
      'The stated location of the checksum table lies outside this file.';

  @override
  String get ecuStudioRomChecksumReported =>
      'The checksum table of the working copy was read.';

  @override
  String get ecuStudioRomChecksumVerdictOk =>
      'Every active checksum entry agrees with the bytes it covers. This says nothing about what an ECU accepts.';

  @override
  String get ecuStudioRomChecksumVerdictDisabled =>
      'Every checksum entry is marked as disabled.';

  @override
  String get ecuStudioRomChecksumVerdictMismatch =>
      'At least one checksum entry does not agree with the bytes it covers.';

  @override
  String get ecuStudioRomChecksumVerdictUncomputable =>
      'At least one checksum entry cannot be computed.';

  @override
  String get ecuStudioRomExport => 'Export to a new file';

  @override
  String get ecuStudioRomExportTitle => 'Before you export';

  @override
  String ecuStudioRomExportChanged(int cells, int bytes) {
    return 'What changed: $cells table cells; $bytes bytes differ from the opened file.';
  }

  @override
  String get ecuStudioRomExportChecksumsNotUpdated =>
      'Checksums were not updated: this app does not know where this ROM\'s checksum table is.';

  @override
  String ecuStudioRomExportChecksumsUpdated(int count) {
    return 'Checksum entries rewritten in the export: $count.';
  }

  @override
  String ecuStudioRomExportHashOriginal(String hash) {
    return 'Hash of the opened file: $hash';
  }

  @override
  String ecuStudioRomExportHashNew(String hash) {
    return 'Hash of the export: $hash';
  }

  @override
  String get ecuStudioRomReviewNotEligible =>
      'This export is not eligible for programming review.';

  @override
  String get ecuStudioRomReviewEligible =>
      'This app found nothing that rules the export out of a programming review. The app itself cannot program an ECU.';

  @override
  String get ecuStudioRomReviewReasonsHeading => 'Why it is not eligible';

  @override
  String get ecuStudioRomBlockerNoProfile => 'No ECU profile was chosen.';

  @override
  String get ecuStudioRomBlockerProfileGeometry =>
      'The file length differs from the profile\'s ROM size.';

  @override
  String get ecuStudioRomBlockerNoDefinition => 'No definition was chosen.';

  @override
  String get ecuStudioRomBlockerNoManifest =>
      'The file came without a backup manifest, so nothing states where its bytes come from.';

  @override
  String get ecuStudioRomBlockerManifestNotValidated =>
      'The manifest does not describe this file.';

  @override
  String get ecuStudioRomBlockerNoChecksumLayout =>
      'This app does not know where the checksum table is, so checksums were not updated.';

  @override
  String get ecuStudioRomBlockerChecksumEntries =>
      'Not every checksum entry is consistent after recomputing.';

  @override
  String get ecuStudioRomBlockerUnattributed =>
      'Some changed bytes belong to no table.';

  @override
  String get ecuStudioRomBlockerChangedNotEditable =>
      'An edit also changed a table that shares its bytes and is not editable.';

  @override
  String get ecuStudioRomExportNewFileNote =>
      'The export is written as a new file with its own manifest. The opened file is not changed.';

  @override
  String get ecuStudioRomExportConfirm => 'Write the new files';

  @override
  String get ecuStudioRomCancel => 'Cancel';

  @override
  String get ecuStudioRomClose => 'Close';

  @override
  String get ecuStudioRomRefusedUnattributed =>
      'Nothing was exported: the working copy differs from the opened file outside any table.';

  @override
  String get ecuStudioRomRefusedChecksumBounds =>
      'Nothing was exported: the checksum table location lies outside the file.';

  @override
  String get ecuStudioRomRefusedChecksumEntry =>
      'Nothing was exported: a checksum entry cannot be recomputed.';

  @override
  String get ecuStudioRomRefusedManifest =>
      'Nothing was exported: the manifest for the export could not be built.';

  @override
  String get ecuStudioRomRefusedCoverage =>
      'Nothing was exported: a recomputed checksum would be written into bytes the manifest declares as fill.';

  @override
  String get ecuStudioRomSaving => 'Writing the export files';

  @override
  String ecuStudioRomSaved(String image, String manifest) {
    return 'Written to the app\'s documents folder: $image and $manifest.';
  }

  @override
  String get ecuStudioRomSaveFailedTargetIsSource =>
      'Nothing was written: the target would be the opened file itself.';

  @override
  String get ecuStudioRomSaveFailedBusy =>
      'Nothing was written: another recording, export or share is in progress. Try again when it has finished.';

  @override
  String get ecuStudioRomSaveFailedStorage =>
      'The export files could not be written. Nothing was kept.';

  @override
  String get ecuStudioRomDiscardTitle => 'Discard your edits?';

  @override
  String get ecuStudioRomDiscardBody =>
      'This step reopens the workspace. Edits that were not exported are lost; files already exported stay where they are.';

  @override
  String get ecuStudioRomDiscardConfirm => 'Discard edits';

  @override
  String get ecuStudioRomCompare => 'Compare with another file';

  @override
  String get ecuStudioRomCompareTitle => 'Compare ROM files';

  @override
  String get ecuStudioRomCompareNote =>
      'The comparison uses the file as it was opened, not your edits.';

  @override
  String get ecuStudioRomComparePick => 'Choose the second file';

  @override
  String get ecuStudioRomCompareSecondFile => 'Second file';

  @override
  String get ecuStudioRomCompareIdentical =>
      'Identical: the two files have the same bytes.';

  @override
  String get ecuStudioRomCompareDifferent =>
      'Different: the two files do not have the same bytes.';

  @override
  String get ecuStudioRomCompareNotComparable =>
      'Not comparable: the two files cannot be compared byte by byte.';

  @override
  String get ecuStudioRomCompareReasonLength =>
      'The two files have different lengths.';

  @override
  String get ecuStudioRomCompareReasonNothing => 'There is no byte to compare.';

  @override
  String ecuStudioRomCompareCounts(int differing, int compared) {
    return 'Bytes that differ: $differing of the $compared compared.';
  }

  @override
  String get ecuStudioRomCompareRangesHeading => 'First ranges that differ';

  @override
  String ecuStudioRomCompareTables(String tables) {
    return 'Tables that touch this range: $tables';
  }

  @override
  String get ecuStudioRomCompareNoTable =>
      'No table of the chosen definition covers this range.';

  @override
  String get ecuStudioRomCompareNoDefinition =>
      'No definition is chosen, so ranges are not matched to tables.';

  @override
  String get ecuStudioLoggerTitle => 'SSM logger (read-only)';

  @override
  String get ecuStudioLoggerNoticeStationary =>
      'Use only while the vehicle is stationary. Do not operate this screen while driving.';

  @override
  String get ecuStudioLoggerNoticeScreenOnly =>
      'Logging runs only while this screen is open. It stops when you leave the screen or the app goes to the background.';

  @override
  String get ecuStudioLoggerNoLinkTitle => 'No adapter session is open';

  @override
  String get ecuStudioLoggerNoLinkBody =>
      'Open an adapter session from the ECU Studio hub first. This screen has no demo data.';

  @override
  String get ecuStudioLoggerBackToHub => 'Back to the ECU Studio hub';

  @override
  String get ecuStudioLoggerOriginNotVehicle =>
      'The open session is not a live vehicle. Values come from demo or replayed data.';

  @override
  String get ecuStudioLoggerDefinitionHeading => 'Logger definition';

  @override
  String get ecuStudioLoggerDefinitionEmpty =>
      'No logger definition is imported. The app ships none: import a RomRaider-style logger.xml file that you supply.';

  @override
  String get ecuStudioLoggerDefinitionImport => 'Import a logger definition';

  @override
  String get ecuStudioLoggerDefinitionPickerTitle =>
      'Choose a logger definition file';

  @override
  String get ecuStudioLoggerDefinitionLoading => 'Reading the file…';

  @override
  String ecuStudioLoggerDefinitionFile(String name) {
    return 'Imported file: $name';
  }

  @override
  String ecuStudioLoggerDefinitionSha(String hash) {
    return 'SHA-256 (first 12 digits): $hash';
  }

  @override
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  ) {
    return 'Parsed entries. Parameters: $parameters. Switches: $switches. ECU-specific parameters: $extended.';
  }

  @override
  String ecuStudioLoggerDefinitionNotImported(String name, String reason) {
    return '$name was not imported. $reason';
  }

  @override
  String get ecuStudioLoggerDefinitionPickerFailed =>
      'The file could not be opened or read. Nothing was imported.';

  @override
  String get ecuStudioLoggerRejectTooLarge =>
      'The file is larger than the size limit for definition files.';

  @override
  String get ecuStudioLoggerRejectEmpty => 'The file is empty.';

  @override
  String get ecuStudioLoggerRejectMalformedEncoding =>
      'The file is not valid text in its declared encoding.';

  @override
  String get ecuStudioLoggerRejectUnsupportedEncoding =>
      'The file uses a text encoding that is not supported.';

  @override
  String get ecuStudioLoggerRejectDoctype =>
      'The file contains a DOCTYPE declaration that is refused: it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.';

  @override
  String get ecuStudioLoggerRejectEntity =>
      'The file declares XML entities, which is refused.';

  @override
  String get ecuStudioLoggerRejectXmlSyntax =>
      'The file is not well-formed XML.';

  @override
  String get ecuStudioLoggerRejectStructureLimit =>
      'The file exceeds a limit of the XML reader (number of elements, nesting depth, attributes per element, attribute length or text length).';

  @override
  String get ecuStudioLoggerRejectDuplicateAttribute =>
      'An element in the file repeats the same attribute.';

  @override
  String get ecuStudioLoggerRejectWrongRoot =>
      'The root element is not <logger>, so this is not a RomRaider-style logger definition.';

  @override
  String get ecuStudioLoggerRejectNoSsm =>
      'The file has no protocol with the id SSM.';

  @override
  String get ecuStudioLoggerRejectDuplicateSsm =>
      'The file has more than one protocol with the id SSM.';

  @override
  String get ecuStudioLoggerRejectTooManyEntries =>
      'The file lists more entries than the limit allows.';

  @override
  String get ecuStudioLoggerRejectInvalidEntryId =>
      'An entry in the file has a missing or overlong id.';

  @override
  String get ecuStudioLoggerRejectDuplicateEntryId =>
      'Two entries in the file share the same id.';

  @override
  String get ecuStudioLoggerEcuHeading => 'ECU connection for logging';

  @override
  String ecuStudioLoggerEcuAddress(String request, String response) {
    return 'Engine ECU address assumed by this profile: request $request, response $response. It cannot be changed here.';
  }

  @override
  String get ecuStudioLoggerEcuConnect => 'Connect to the ECU for logging';

  @override
  String get ecuStudioLoggerEcuConnectHint =>
      'Sends one SSM init request through the open adapter session. The logger only reads; it writes nothing to the ECU.';

  @override
  String get ecuStudioLoggerEcuConnecting => 'Waiting for the ECU answer…';

  @override
  String get ecuStudioLoggerEcuNeedsDefinition =>
      'Import a logger definition first.';

  @override
  String ecuStudioLoggerEcuNotConnected(String reason) {
    return 'The ECU connection was not established. $reason';
  }

  @override
  String ecuStudioLoggerEcuId(String id) {
    return 'ECU ID returned (hex): $id';
  }

  @override
  String get ecuStudioLoggerEcuIdUnknown =>
      'ECU ID: unknown. The ECU answered, but it supports no entry of this definition, and the ID is not reported in that case.';

  @override
  String ecuStudioLoggerEcuSupported(int supported, int total) {
    return 'This ECU supports $supported of the $total entries in the definition.';
  }

  @override
  String get ecuStudioLoggerEcuUnavailableHeading =>
      'Unavailable entries, by reason';

  @override
  String ecuStudioLoggerEcuUnavailableCount(int count) {
    return 'Entries with this reason: $count. Tap to list them.';
  }

  @override
  String get ecuStudioLoggerUnavailableSelectionError =>
      'The entry was requested in a way the definition does not allow (unknown id, repeated id or missing conversion number).';

  @override
  String get ecuStudioLoggerUnavailableDerived =>
      'Derived parameter: it is calculated from other parameters, which this logger does not support.';

  @override
  String get ecuStudioLoggerUnavailableDefinitionDefect =>
      'The entry is defective in the definition file (address, length, bit, capability gate or label).';

  @override
  String get ecuStudioLoggerUnavailableNoGate =>
      'The definition names no capability bit for this entry, so nothing shows that the ECU supports it.';

  @override
  String get ecuStudioLoggerUnavailableGateUnknown =>
      'The capability byte named by the definition lies outside the ECU answer, so support is unknown.';

  @override
  String get ecuStudioLoggerUnavailableBitClear =>
      'The capability bit for this entry is not set in the ECU answer.';

  @override
  String get ecuStudioLoggerUnavailableEcuIdNotListed =>
      'The definition does not list this ECU ID for the entry.';

  @override
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous =>
      'The definition lists this ECU ID more than once for the entry, or with an address that is refused.';

  @override
  String get ecuStudioLoggerUnavailableNoConversion =>
      'The entry has no conversion, so its bytes cannot be turned into a value.';

  @override
  String get ecuStudioLoggerUnavailableConversionUnsupported =>
      'The conversion of this entry is not supported (expression, number format, storage type or byte order).';

  @override
  String get ecuStudioLoggerUnavailableWidthMismatch =>
      'The storage type of the conversion does not match the number of bytes of the entry.';

  @override
  String get ecuStudioLoggerStartAlreadyActive =>
      'Another logger operation is already running.';

  @override
  String get ecuStudioLoggerStartCapabilityMissing =>
      'The open adapter session cannot address a single ECU, which this logger needs.';

  @override
  String get ecuStudioLoggerStartNoSelection => 'No parameter is selected.';

  @override
  String get ecuStudioLoggerStartLinkBusy =>
      'An earlier request has not been released by the adapter yet. Wait a moment and try again.';

  @override
  String get ecuStudioLoggerStartRetired =>
      'The adapter connection changed before the ECU answered.';

  @override
  String get ecuStudioLoggerStartStopped =>
      'It was stopped before the ECU answered.';

  @override
  String get ecuStudioLoggerStartInitNoAnswer =>
      'The ECU did not answer the init request.';

  @override
  String get ecuStudioLoggerStartInitMalformed =>
      'The ECU answer to the init request could not be read.';

  @override
  String get ecuStudioLoggerStartInitNegative =>
      'The ECU refused the init request.';

  @override
  String get ecuStudioLoggerStartLinkFailure =>
      'The adapter reported a failure while sending the request.';

  @override
  String get ecuStudioLoggerStartNothingAvailable =>
      'This ECU supports none of the selected parameters.';

  @override
  String get ecuStudioLoggerStartExceedsCap =>
      'A selected parameter spans more addresses than one request may carry.';

  @override
  String get ecuStudioLoggerSelectionHeading => 'Parameters to log';

  @override
  String ecuStudioLoggerSelectionCount(int count, int cap) {
    return 'Selected: $count of at most $cap';
  }

  @override
  String ecuStudioLoggerSelectionRequests(int count) {
    return 'Read requests per cycle for this selection: $count';
  }

  @override
  String get ecuStudioLoggerSelectionChoose => 'Choose parameters';

  @override
  String get ecuStudioLoggerSelectionNeedsEcu =>
      'Connect to the ECU first. Only parameters it supports can be chosen.';

  @override
  String get ecuStudioLoggerSelectionSearch => 'Search by name or id';

  @override
  String get ecuStudioLoggerSelectionNoMatch =>
      'No supported parameter matches the search.';

  @override
  String ecuStudioLoggerSelectionCapReached(int cap) {
    return 'The limit of $cap parameters is reached. Remove one to add another.';
  }

  @override
  String get ecuStudioLoggerSelectionLocked =>
      'The selection cannot change while logging. Stop logging to change it.';

  @override
  String get ecuStudioLoggerListClose => 'Close the list';

  @override
  String get ecuStudioLoggerRunHeading => 'Live logging';

  @override
  String get ecuStudioLoggerRunStart => 'Start logging';

  @override
  String get ecuStudioLoggerRunStop => 'Stop logging';

  @override
  String get ecuStudioLoggerRunStarting =>
      'Starting: waiting for the ECU answer…';

  @override
  String ecuStudioLoggerRunNotStarted(String reason) {
    return 'Logging did not start. $reason';
  }

  @override
  String ecuStudioLoggerRunStopped(String reason) {
    return 'Logging stopped. $reason';
  }

  @override
  String get ecuStudioLoggerRunWaitingFirst => 'Waiting for the first sample…';

  @override
  String get ecuStudioLoggerRunNoValue => 'No value';

  @override
  String ecuStudioLoggerRunAge(String seconds) {
    return 'Last good reading: $seconds s ago';
  }

  @override
  String get ecuStudioLoggerRunAgeNever => 'No good reading yet in this run';

  @override
  String get ecuStudioLoggerStopRequested => 'You stopped it.';

  @override
  String get ecuStudioLoggerStopAdapterClosed =>
      'The adapter session was closed or the adapter was disconnected.';

  @override
  String get ecuStudioLoggerStopGenerationChanged =>
      'The adapter connection changed, so the ECU behind it may not be the same one.';

  @override
  String get ecuStudioLoggerStopTooManyFailures =>
      'Too many read requests failed in a row.';

  @override
  String get ecuStudioLoggerStopConsumerFailed =>
      'The app could not process a sample.';

  @override
  String get ecuStudioLoggerStopScreenLeft => 'This screen was left.';

  @override
  String get ecuStudioLoggerStopBackgrounded =>
      'The app went to the background.';

  @override
  String get ecuStudioLoggerStopEcuChanged =>
      'A different ECU answered than the one the parameters were chosen for. Nothing was read. Connect to the ECU again.';

  @override
  String get ecuStudioLoggerStopGateRefused =>
      'The adapter session did not open this run\'s addresses for reading. Nothing was read.';

  @override
  String get ecuStudioLoggerValueOk => 'Read successfully';

  @override
  String get ecuStudioLoggerValueStale => 'Stale: not read in this cycle';

  @override
  String get ecuStudioLoggerValueMalformed => 'Answer could not be used';

  @override
  String get ecuStudioLoggerValueNoAnswer => 'No answer from the ECU';

  @override
  String get ecuStudioLoggerValueNegative => 'Refused by the ECU';

  @override
  String get ecuStudioLoggerStatsHeading => 'Measured in this session';

  @override
  String ecuStudioLoggerStatsRate(String value) {
    return 'Samples per second (measured): $value';
  }

  @override
  String ecuStudioLoggerStatsLatency(String p50, String p95) {
    return 'Request latency (measured): p50 $p50 ms, p95 $p95 ms';
  }

  @override
  String ecuStudioLoggerStatsErrors(int count) {
    return 'Failed reads: $count';
  }

  @override
  String ecuStudioLoggerStatsSkipped(int count) {
    return 'Skipped cycles: $count';
  }

  @override
  String ecuStudioLoggerStatsElapsed(String time) {
    return 'Elapsed time: $time';
  }

  @override
  String get ecuStudioLoggerUnknown => 'unknown';

  @override
  String get ecuStudioLoggerExportHeading => 'Export this session';

  @override
  String get ecuStudioLoggerExportNotPersisted =>
      'Samples are kept in memory only. Nothing is saved unless you export.';

  @override
  String ecuStudioLoggerExportBuffered(int count) {
    return 'Samples held in memory: $count';
  }

  @override
  String ecuStudioLoggerExportDropped(int count, int cap) {
    return 'Older samples dropped: $count. Memory holds at most $cap samples, so the export will not contain them.';
  }

  @override
  String get ecuStudioLoggerExportIncludeEcuId =>
      'Include the ECU ID in the file';

  @override
  String get ecuStudioLoggerExportButton => 'Export a CSV file';

  @override
  String get ecuStudioLoggerExportWriting => 'Writing the file…';

  @override
  String ecuStudioLoggerExportDone(int count, String path) {
    return 'Exported $count samples to: $path';
  }

  @override
  String get ecuStudioLoggerExportFailedNoSamples =>
      'There are no samples to export.';

  @override
  String get ecuStudioLoggerExportFailedBusy =>
      'Another file operation is in progress. Try again when it has finished.';

  @override
  String get ecuStudioLoggerExportFailedStorage =>
      'The file could not be written. Nothing was exported.';

  @override
  String get ecuStudioSimTitle => 'Programming workflow simulator';

  @override
  String get ecuStudioSimBanner =>
      'Simulation. No adapter or vehicle is involved. Nothing here programs a real ECU.';

  @override
  String get ecuStudioSimNotAvailable =>
      'Programming a real ECU is not available in this app. It stays disabled until it has passed bench qualification and human approval.';

  @override
  String get ecuStudioSimLoading => 'Loading the simulated ECU';

  @override
  String get ecuStudioSimLoadFailed =>
      'The synthetic reference profile could not be loaded, so the simulation cannot start.';

  @override
  String get ecuStudioSimSetupHeading => 'Simulated setup';

  @override
  String get ecuStudioSimInputsHeading =>
      'Simulated preflight inputs (switch on to make one fail)';

  @override
  String get ecuStudioSimFaultHeading =>
      'Simulated fault for the next programming run';

  @override
  String get ecuStudioSimRunHeading => 'Simulated run';

  @override
  String get ecuStudioSimChecksHeading => 'Simulated preflight checks';

  @override
  String get ecuStudioSimStepsHeading => 'Simulated steps';

  @override
  String get ecuStudioSimResultHeading => 'Simulated result';

  @override
  String get ecuStudioSimJournalHeading => 'Simulated journal (read-only)';

  @override
  String get ecuStudioSimOracleHeading =>
      'Simulated ECU: what physically happened in the model';

  @override
  String get ecuStudioSimProfile =>
      'Profile: synthetic reference ECU (simulated, not a real vehicle)';

  @override
  String ecuStudioSimImage(String hash) {
    return 'Simulated image to write, SHA-256: $hash';
  }

  @override
  String get ecuStudioSimBackupNone =>
      'No simulated backup yet. Run the simulated backup read first.';

  @override
  String ecuStudioSimBackupVerified(String hash) {
    return 'Simulated backup: read twice by the simulation, both passes identical. SHA-256: $hash';
  }

  @override
  String get ecuStudioSimBackupUnverified =>
      'Simulated backup read completely once only; the second pass did not confirm it.';

  @override
  String get ecuStudioSimBackupPartial =>
      'Simulated backup incomplete: some bytes were never read.';

  @override
  String get ecuStudioSimInputSupplyStale => 'Supply reading too old';

  @override
  String get ecuStudioSimInputSupplyOutOfRange =>
      'Supply outside the simulated range';

  @override
  String get ecuStudioSimInputStorageLow => 'Phone storage too low';

  @override
  String get ecuStudioSimInputVehicleMoving => 'Vehicle reported as moving';

  @override
  String get ecuStudioSimInputLinkNotOwned => 'Link not held exclusively';

  @override
  String get ecuStudioSimInputAdapterNotAllowed =>
      'Adapter not on the allowed list';

  @override
  String get ecuStudioSimInputBackupMissing => 'No backup supplied';

  @override
  String get ecuStudioSimInputChecksumMismatch => 'Image checksum wrong';

  @override
  String get ecuStudioSimInputImageNotReviewed =>
      'Image differs from the one reviewed';

  @override
  String get ecuStudioSimFaultKindLabel => 'Fault to inject (simulated)';

  @override
  String get ecuStudioSimFaultStepLabel => 'At step (simulated)';

  @override
  String get ecuStudioSimFaultNone => 'No fault';

  @override
  String get ecuStudioSimFaultLinkLossBeforeBytes =>
      'Link lost before any byte left';

  @override
  String get ecuStudioSimFaultLinkLossAfterPartialBytes =>
      'Link lost after part of the request';

  @override
  String get ecuStudioSimFaultLinkLossAfterAcceptance =>
      'Link lost after the ECU accepted, before its reply';

  @override
  String get ecuStudioSimFaultNegativeResponse => 'Negative response';

  @override
  String get ecuStudioSimFaultMissingResponse =>
      'No response (the request was lost)';

  @override
  String get ecuStudioSimFaultTimeout =>
      'Timeout (the ECU acted, its reply came too late)';

  @override
  String get ecuStudioSimFaultWatchdogExpiry =>
      'Watchdog expiry (the ECU leaves programming mode)';

  @override
  String get ecuStudioSimFaultBusError => 'Bus error';

  @override
  String get ecuStudioSimFaultIdentityChanged => 'Another ECU answers';

  @override
  String get ecuStudioSimFaultCompetingRequest =>
      'A competing request keeps ours off the bus';

  @override
  String get ecuStudioSimFaultSupplyDrop => 'Supply drop';

  @override
  String get ecuStudioSimFaultCorruptedImageBlock =>
      'Written block damaged in transit';

  @override
  String get ecuStudioSimFaultVerificationMismatch => 'Verification mismatch';

  @override
  String get ecuStudioSimFaultCorruptedReadBlock =>
      'Read block damaged in transit';

  @override
  String get ecuStudioSimFaultAcknowledgedWithoutEffect =>
      'Acknowledged without effect';

  @override
  String get ecuStudioSimFaultJournalStorageFailure =>
      'Journal storage failure';

  @override
  String get ecuStudioSimFaultProcessDeath => 'App process stopped';

  @override
  String get ecuStudioSimFaultDuplicateTaps =>
      'Duplicate consent and start taps';

  @override
  String get ecuStudioSimStepIdentify => 'Identify the ECU (simulated)';

  @override
  String get ecuStudioSimStepMeasureSupply => 'Measure the supply (simulated)';

  @override
  String get ecuStudioSimStepEnterProgramming =>
      'Enter programming mode (simulated)';

  @override
  String get ecuStudioSimStepRead => 'Read memory (simulated)';

  @override
  String get ecuStudioSimStepErase => 'Erase (simulated)';

  @override
  String get ecuStudioSimStepWrite => 'Write (simulated)';

  @override
  String get ecuStudioSimStepVerify => 'Verify (simulated)';

  @override
  String get ecuStudioSimStepLeaveProgramming =>
      'Leave programming mode (simulated)';

  @override
  String get ecuStudioSimStepObserve => 'Observe the ECU (simulated)';

  @override
  String ecuStudioSimStepRequests(int count) {
    return 'Requests received by the simulated ECU: $count';
  }

  @override
  String get ecuStudioSimStateUnsupported => 'Not supported (simulated)';

  @override
  String get ecuStudioSimStatePreflight => 'Preflight (simulated)';

  @override
  String get ecuStudioSimStateAwaitingAuthorization =>
      'Waiting for consent (simulated)';

  @override
  String get ecuStudioSimStatePrepared => 'Ready to start (simulated)';

  @override
  String get ecuStudioSimStateBackingUp => 'Reading the ECU (simulated)';

  @override
  String get ecuStudioSimStateBackupVerified => 'Backup checked (simulated)';

  @override
  String get ecuStudioSimStateErasing => 'Erasing (simulated)';

  @override
  String get ecuStudioSimStateWriting => 'Writing (simulated)';

  @override
  String get ecuStudioSimStateVerifying => 'Verifying (simulated)';

  @override
  String get ecuStudioSimStateRefused =>
      'Stopped, nothing destructive done (simulated)';

  @override
  String get ecuStudioSimStateInterrupted =>
      'Interrupted, observation needed (simulated)';

  @override
  String get ecuStudioSimStateOutcomeUnknown => 'Outcome unknown (simulated)';

  @override
  String get ecuStudioSimStateRecoveryRequired =>
      'Recovery required (simulated)';

  @override
  String get ecuStudioSimStateVerified =>
      'Verified on a device (never reached in a simulation)';

  @override
  String get ecuStudioSimStateCompletedSimulated => 'Simulation completed';

  @override
  String get ecuStudioSimNoSession => 'No simulated session yet';

  @override
  String get ecuStudioSimCertaintyNotSent => 'Not sent (simulated)';

  @override
  String get ecuStudioSimCertaintyAcknowledged =>
      'Sent and acknowledged (simulated)';

  @override
  String get ecuStudioSimCertaintyNoAnswer => 'Sent, no answer (simulated)';

  @override
  String get ecuStudioSimCertaintyPartial =>
      'Partially sent or unknown (simulated)';

  @override
  String get ecuStudioSimCertaintyRefused => 'Refused by the ECU (simulated)';

  @override
  String get ecuStudioSimCertaintyNone =>
      'No request of this kind yet (simulated)';

  @override
  String get ecuStudioSimCheckPassed => 'Passed (simulated)';

  @override
  String get ecuStudioSimCheckBlocked => 'Blocked (simulated)';

  @override
  String get ecuStudioSimCheckNotConfirmed => 'Not confirmed (simulated)';

  @override
  String get ecuStudioSimChecksNote =>
      'A check is shown as passed only when the whole simulated preflight is clear. Some checks are not evaluated once another one blocks.';

  @override
  String get ecuStudioSimBlockerEligibility =>
      'The profile allows this operation';

  @override
  String get ecuStudioSimBlockerIdentityConnection =>
      'The identity was read on this connection';

  @override
  String get ecuStudioSimBlockerOperation => 'The operation fits the job';

  @override
  String get ecuStudioSimBlockerRequirementsAbsent =>
      'Programming requirements are declared';

  @override
  String get ecuStudioSimBlockerRequirementsBinding =>
      'The requirements belong to this exact profile revision';

  @override
  String get ecuStudioSimBlockerReadableRegions =>
      'Readable regions are declared inside the memory';

  @override
  String get ecuStudioSimBlockerProgrammableRegions =>
      'Programmable regions are permitted and do not overlap';

  @override
  String get ecuStudioSimBlockerRecovery =>
      'A recovery was demonstrated for this profile';

  @override
  String get ecuStudioSimBlockerImageHash =>
      'The image is the one that was reviewed';

  @override
  String get ecuStudioSimBlockerImageLength =>
      'The image length fits the profile';

  @override
  String get ecuStudioSimBlockerChecksumLayout =>
      'The checksum table is declared';

  @override
  String get ecuStudioSimBlockerChecksum => 'The image checksum is correct';

  @override
  String get ecuStudioSimBlockerEditOutside =>
      'Changes stay inside the permitted regions';

  @override
  String get ecuStudioSimBlockerBackupAbsent => 'A backup is present';

  @override
  String get ecuStudioSimBlockerBackupInvalid =>
      'The backup is complete and belongs to this profile';

  @override
  String get ecuStudioSimBlockerBackupNotVerified =>
      'The backup was read twice with identical results';

  @override
  String get ecuStudioSimBlockerSupplyRange => 'A supply range is declared';

  @override
  String get ecuStudioSimBlockerSupplyMeasured => 'The supply was measured';

  @override
  String get ecuStudioSimBlockerSupplyFresh => 'The supply reading is recent';

  @override
  String get ecuStudioSimBlockerSupplyInRange =>
      'The supply is inside the declared range';

  @override
  String get ecuStudioSimBlockerStorage => 'Enough free storage';

  @override
  String get ecuStudioSimBlockerStationary =>
      'The vehicle was measured as stationary';

  @override
  String get ecuStudioSimBlockerLinkOwnership => 'The link is held exclusively';

  @override
  String get ecuStudioSimBlockerCompetingSession =>
      'No other session is active';

  @override
  String get ecuStudioSimBlockerCompetingActivity =>
      'No other diagnostic activity on the link';

  @override
  String get ecuStudioSimBlockerAdapter => 'The adapter is on the allowed list';

  @override
  String get ecuStudioSimBlockerBackendIdentityObserved =>
      'The ECU identified itself';

  @override
  String get ecuStudioSimBlockerBackendIdentityMatch =>
      'The ECU is the one the backup came from';

  @override
  String get ecuStudioSimBlockerPriorSession =>
      'No earlier session is left unobserved';

  @override
  String get ecuStudioSimBlockerJournal => 'The journal can be written';

  @override
  String get ecuStudioSimInterruptionNotSent =>
      'Interruption: request proven not sent (simulated)';

  @override
  String get ecuStudioSimInterruptionAccepted =>
      'Interruption: request possibly accepted (simulated)';

  @override
  String get ecuStudioSimInterruptionInProgress =>
      'Interruption: programming in progress (simulated)';

  @override
  String get ecuStudioSimInterruptionUnknown =>
      'Interruption: outcome unknown (simulated)';

  @override
  String get ecuStudioSimInterruptionNotVerified =>
      'Interruption: completed but not verified (simulated)';

  @override
  String get ecuStudioSimInterruptionNonresponsive =>
      'Interruption: verified but not answering (simulated)';

  @override
  String ecuStudioSimGuidanceRecipe(String recipes) {
    return 'Recovery (simulated): the profile declares a recipe demonstrated for this kind of interruption: $recipes';
  }

  @override
  String get ecuStudioSimGuidanceExternal =>
      'Recovery (simulated): no recovery was demonstrated for this kind of interruption. Refer to a qualified technician or the manufacturer.';

  @override
  String get ecuStudioSimCancelStopped =>
      'Cancelled: the simulated session stopped cleanly.';

  @override
  String get ecuStudioSimCancelRequested =>
      'Cancel requested: the simulated run stops at its next safe point.';

  @override
  String get ecuStudioSimCancelRefusedDestructive =>
      'Cancel is not available in the destructive phase (simulated). Nothing was changed.';

  @override
  String get ecuStudioSimCancelNothing => 'Nothing to cancel (simulated).';

  @override
  String get ecuStudioSimReentryNothing =>
      'Restart from the journal (simulated): nothing to recover.';

  @override
  String get ecuStudioSimReentryRebuilt =>
      'Restart from the journal (simulated): the earlier session was rebuilt for observation only. It cannot continue.';

  @override
  String get ecuStudioSimReentryBusy =>
      'Restart from the journal (simulated): another session holds the slot.';

  @override
  String get ecuStudioSimReentryOtherBackend =>
      'Restart from the journal (simulated): the journal was written by another kind of backend.';

  @override
  String get ecuStudioSimPreflightBackup => 'Preflight: simulated backup read';

  @override
  String get ecuStudioSimPreflightProgram => 'Preflight: simulated programming';

  @override
  String get ecuStudioSimConsent => 'Give consent (simulated)';

  @override
  String get ecuStudioSimDecline => 'Do not consent';

  @override
  String get ecuStudioSimStart => 'Start simulated run';

  @override
  String get ecuStudioSimCancel => 'Cancel simulated run';

  @override
  String get ecuStudioSimObserve => 'Observe simulated ECU';

  @override
  String get ecuStudioSimRestart => 'Simulate process death and restart';

  @override
  String get ecuStudioSimReset => 'Reset simulation';

  @override
  String get ecuStudioSimConsentTitle => 'Consent for this simulated session';

  @override
  String get ecuStudioSimConsentBackup =>
      'The simulation will put the simulated ECU into programming mode and read all of its memory twice. Nothing is erased or written. No adapter or vehicle is involved.';

  @override
  String ecuStudioSimConsentProgram(String regions, String hash) {
    return 'The simulation will read the simulated ECU to check it against the simulated backup, then erase and write these simulated regions: $regions, with the simulated image (SHA-256 $hash), and verify them. No adapter or vehicle is involved.';
  }

  @override
  String get ecuStudioSimRunning => 'Simulated run in progress';

  @override
  String get ecuStudioSimProcessStopped =>
      'The simulated app process was stopped. The session object is gone. Only a restart from the journal can go on, and it will only observe.';

  @override
  String get ecuStudioSimSecondTapRejected =>
      'A second consent and a second start arrived while the first were in progress and were rejected (simulated).';

  @override
  String get ecuStudioSimJournalEmpty => 'No simulated journal lines yet.';

  @override
  String get ecuStudioSimJournalDamaged => 'Damaged line (cannot be read)';

  @override
  String ecuStudioSimJournalLine(String state, String time, String session) {
    return '$state at $time, session $session';
  }

  @override
  String get ecuStudioSimJournalSimulatedFlag => 'Labelled simulated';

  @override
  String ecuStudioSimOracleErases(int count) {
    return 'Erases carried out by the model: $count';
  }

  @override
  String ecuStudioSimOracleWrites(int count) {
    return 'Writes carried out by the model: $count';
  }

  @override
  String ecuStudioSimOracleBytesWritten(int count) {
    return 'Bytes the model wrote: $count';
  }

  @override
  String ecuStudioSimOracleRefusals(int count) {
    return 'Requests the model refused: $count';
  }

  @override
  String ecuStudioSimOracleWatchdog(int count) {
    return 'Watchdog resets in the model: $count';
  }

  @override
  String ecuStudioSimOracleBelief(int count) {
    return 'What the session believes it sent: $count changing requests';
  }

  @override
  String ecuStudioSimOracleReceived(int count) {
    return 'What the simulated ECU received: $count changing requests';
  }

  @override
  String get ecuStudioSimOracleInProgramming =>
      'The model is in programming mode';

  @override
  String get ecuStudioSimOracleNotInProgramming =>
      'The model is not in programming mode';

  @override
  String get ecuStudioSimOracleMemoryImage =>
      'The model memory now holds the simulated image';

  @override
  String get ecuStudioSimOracleMemoryOriginal =>
      'The model memory still holds its original content';

  @override
  String get ecuStudioSimOracleMemoryNeither =>
      'The model memory holds neither the original nor the simulated image';

  @override
  String ecuStudioSimOracleMemoryHash(String hash) {
    return 'SHA-256 of the model memory now: $hash';
  }

  @override
  String get ecuStudioRomProfileCompatReferenceMatch =>
      'The file length equals the profile\'s ROM size, and the manifest names this same profile (ID, revision and hash). That is what the documents state. It does not show which ECU the file came from.';

  @override
  String get ecuStudioRomProfileCompatReferenceMismatch =>
      'The manifest names a different profile (ID, revision or hash) than the one chosen, so tables stay view only.';

  @override
  String get ecuStudioRomWhyProfileReference =>
      'The manifest names a different ECU profile (ID, revision or hash) than the one chosen.';

  @override
  String get ecuStudioRomWhyOfflineEditDenied =>
      'The chosen profile\'s rules do not allow offline editing.';

  @override
  String get ecuStudioRomEditRejectSharedBytes =>
      'Nothing was written: these bytes also belong to a table or axis that may not be edited.';

  @override
  String get ecuStudioRomChecksumLayoutUnconfirmed =>
      'The checksum table could not be confirmed for this file, definition and profile. Checksums are not updated, and nothing can be exported.';

  @override
  String get ecuStudioRomChecksumDestinationConflict =>
      'A checksum value would be written into bytes that must not change, such as protected, unread or fill bytes, the internal ID or another table. Nothing can be exported.';

  @override
  String get ecuStudioRomBlockerReferenceMissing =>
      'The manifest does not name the ECU profile the file is for.';

  @override
  String get ecuStudioRomBlockerSyntheticProfile =>
      'The chosen profile is a synthetic test profile and describes no real ECU.';

  @override
  String get ecuStudioRomBlockerAncestry =>
      'This file is an edited export that this app cannot trace back to an original with a matching manifest. Only an export continued in this session can be traced, and only if its original was opened with its manifest.';

  @override
  String get ecuStudioRomBlockerNotReadHere =>
      'This app does not read ROM files from an ECU, so it has not verified any file as an ECU readback. What a manifest states does not count for this.';

  @override
  String get ecuStudioRomRefusedLayoutUnconfirmed =>
      'Nothing was exported: the definition and profile do not confirm where the checksum table is, how many entries it has or how it is computed.';

  @override
  String get ecuStudioRomRefusedDestination =>
      'Nothing was exported: a checksum value would be written into bytes that must not change.';

  @override
  String get ecuStudioRomRefusedIdentification =>
      'Nothing was exported: the edited file would no longer match its definition\'s internal ID.';

  @override
  String get ecuStudioRomContinueExport => 'Continue editing the saved export';

  @override
  String get ecuStudioRomContinuedExport =>
      'Continued from an export saved in this session. The record of that edit is kept only while this screen stays open.';

  @override
  String get ecuStudioRomOriginRecordedReadback =>
      'The manifest records this file as read back from an ECU. This app cannot confirm that, so it treats the file as an import.';
}
