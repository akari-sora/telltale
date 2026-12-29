import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('nl'),
    Locale('pt'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @adapterErrorActivityAlert.
  ///
  /// In en, this message translates to:
  /// **'Bus activity alert.'**
  String get adapterErrorActivityAlert;

  /// No description provided for @adapterErrorBufferFull.
  ///
  /// In en, this message translates to:
  /// **'The adapter\'s buffer overflowed.'**
  String get adapterErrorBufferFull;

  /// No description provided for @adapterErrorBus.
  ///
  /// In en, this message translates to:
  /// **'Bus error; the wiring may be the cause.'**
  String get adapterErrorBus;

  /// No description provided for @adapterErrorBusBusy.
  ///
  /// In en, this message translates to:
  /// **'The bus is busy.'**
  String get adapterErrorBusBusy;

  /// No description provided for @adapterErrorBusInit.
  ///
  /// In en, this message translates to:
  /// **'Bus initialisation failed.'**
  String get adapterErrorBusInit;

  /// The adapter answered CAN ERROR. The literal stays untranslated wherever the reply itself is quoted; this is the sentence written for a driver.
  ///
  /// In en, this message translates to:
  /// **'CAN bus error.'**
  String get adapterErrorCan;

  /// No description provided for @adapterErrorData.
  ///
  /// In en, this message translates to:
  /// **'The data that arrived is not correct.'**
  String get adapterErrorData;

  /// No description provided for @adapterErrorFeedback.
  ///
  /// In en, this message translates to:
  /// **'Signal feedback error.'**
  String get adapterErrorFeedback;

  /// No description provided for @adapterErrorInternal.
  ///
  /// In en, this message translates to:
  /// **'Adapter internal error.'**
  String get adapterErrorInternal;

  /// No description provided for @adapterErrorLowPowerAlert.
  ///
  /// In en, this message translates to:
  /// **'The adapter is about to enter low-power mode.'**
  String get adapterErrorLowPowerAlert;

  /// No description provided for @adapterErrorLowVoltageReset.
  ///
  /// In en, this message translates to:
  /// **'Low voltage reset the adapter.'**
  String get adapterErrorLowVoltageReset;

  /// Elm327ErrorCode.noData. Deliberately NOT 'the vehicle does not support this': NO DATA is the adapter reporting that nothing arrived before its own timeout, and a busy ECU, a receive filter or one aggressive timing window produces it exactly as an absent sensor does. Both possibilities must survive translation.
  ///
  /// In en, this message translates to:
  /// **'No reply arrived — it may be temporary silence, or the vehicle may not support this.'**
  String get adapterErrorNoData;

  /// No description provided for @adapterErrorStopped.
  ///
  /// In en, this message translates to:
  /// **'The transfer was interrupted.'**
  String get adapterErrorStopped;

  /// Elm327ErrorCode.unableToConnect. The remedy is half the message: most OBD sockets are unpowered until the ignition is on.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the ECU. Check that the ignition is on.'**
  String get adapterErrorUnableToConnect;

  /// Elm327ErrorCode.unknownCommand. A statement about the ADAPTER, never about the vehicle.
  ///
  /// In en, this message translates to:
  /// **'The adapter does not support this command.'**
  String get adapterErrorUnknownCommand;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Live vehicle telemetry'**
  String get appTagline;

  /// App name shown in window titles and the connect header.
  ///
  /// In en, this message translates to:
  /// **'Telltale'**
  String get appTitle;

  /// No description provided for @appearanceSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSectionTitle;

  /// ObdConnectionActivity.abortingPreviousConnection. Says the tap registered and what is being waited for; the wizard showed nothing at all here before.
  ///
  /// In en, this message translates to:
  /// **'Stopping the previous connection, one moment…'**
  String get connectActivityAbortingPreviousConnection;

  /// Routing answer for BLE where this host also has Classic. Both halves are load-bearing: do not pair it, and what to do when a box marked 4.0 was only the chip spec.
  ///
  /// In en, this message translates to:
  /// **'Choose Bluetooth LE. It does not need pairing first — scan for it inside the app. Even if it appears in the system Bluetooth pairing list, do not pair it; that route does not work. If the scan finds nothing, the 4.0 on the box was only the chip spec — use Bluetooth Classic instead.'**
  String get connectAnswerBleWithClassic;

  /// Same answer on a host with no Classic path. Must not point at the greyed-out Classic card.
  ///
  /// In en, this message translates to:
  /// **'Choose Bluetooth LE. It does not need pairing first — scan for it inside the app. Even if it appears in the system Bluetooth pairing list, do not pair it; that route does not work. If the scan finds nothing, check that the adapter has power, or try Wi‑Fi instead; this host does not offer Bluetooth Classic.'**
  String get connectAnswerBleWithoutClassic;

  /// Classic SPP does need system pairing first. This must never tell a user to skip it.
  ///
  /// In en, this message translates to:
  /// **'Choose Bluetooth Classic. Pair it in system settings first; the app cannot pair it for you. The code is usually 1234 or 0000.'**
  String get connectAnswerClassic;

  /// No description provided for @connectAnswerWifiDesktop.
  ///
  /// In en, this message translates to:
  /// **'Choose Wi-Fi. Connect this device to that network first, then come back and enter the address.'**
  String get connectAnswerWifiDesktop;

  /// No description provided for @connectAnswerWifiPhone.
  ///
  /// In en, this message translates to:
  /// **'Choose Wi-Fi. Join that network on the phone first, then come back and enter the address.'**
  String get connectAnswerWifiPhone;

  /// A GATT device is not paired the way a Classic one is. This must never tell a user to pair a BLE adapter.
  ///
  /// In en, this message translates to:
  /// **'A BLE adapter does not need to be paired first. Search, then pick your device — common names are OBDII, V-LINK, Vgate or IOS-Vlink.'**
  String get connectBleBody;

  /// {next} is one whole sentence, either connectBleEmptyScanNextClassic or connectBleEmptyScanNextWifi, chosen by whether this host has Bluetooth Classic.
  ///
  /// In en, this message translates to:
  /// **'The scan finished without finding a BLE adapter. Check in order: is the light on the adapter lit — most OBD sockets are unpowered until the ignition is at ON; then range, so sit in the car before scanning. {next} A BLE adapter does not need, and should not have, pairing in system settings; that route does not work.'**
  String connectBleEmptyScan(String next);

  /// A Classic adapter can never appear in a BLE scan, so an empty result has to offer that branch.
  ///
  /// In en, this message translates to:
  /// **'Last, check the spec on the box: if it says 2.0 or 3.0 that is Bluetooth Classic, which never appears in this list, so use Bluetooth Classic above instead.'**
  String get connectBleEmptyScanNextClassic;

  /// No description provided for @connectBleEmptyScanNextWifi.
  ///
  /// In en, this message translates to:
  /// **'Last, check the spec on the box: if it says 2.0/3.0, or Wi‑Fi only, try Wi‑Fi instead (this host does not offer Bluetooth Classic).'**
  String get connectBleEmptyScanNextWifi;

  /// No description provided for @connectBlePermissionDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is permanently denied. The system will not ask again, so turn it on in app settings.'**
  String get connectBlePermissionDeniedForever;

  /// No description provided for @connectBlePermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is needed to search.'**
  String get connectBlePermissionNeeded;

  /// No description provided for @connectBleScan.
  ///
  /// In en, this message translates to:
  /// **'Search for BLE devices'**
  String get connectBleScan;

  /// No description provided for @connectBleScanning.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get connectBleScanning;

  /// No description provided for @connectBleUnavailableHost.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth LE is not available on this host yet'**
  String get connectBleUnavailableHost;

  /// No description provided for @connectBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off. Turn Bluetooth on in system settings first.'**
  String get connectBluetoothOff;

  /// Bonded-adapter list. Names Bluetooth: listing a bonded adapter never asks for location, so location can not be the permission that was refused here.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is permanently denied. Turn it on in system settings, then try again.'**
  String get connectBluetoothPermissionDeniedForever;

  /// No description provided for @connectBluetoothPermissionNeededForPairedList.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is needed to list paired adapters.'**
  String get connectBluetoothPermissionNeededForPairedList;

  /// No description provided for @connectBody.
  ///
  /// In en, this message translates to:
  /// **'Plug in an ELM327 adapter and switch the ignition on, or use the built-in simulator.'**
  String get connectBody;

  /// No description provided for @connectCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get connectCancel;

  /// No description provided for @connectClassicEmptyLinuxPort.
  ///
  /// In en, this message translates to:
  /// **'No Bluetooth serial port (/dev/rfcomm*) found. Pair the ELM327 with BlueZ first, then create an RFCOMM TTY with rfcomm bind (or the equivalent) and try again.'**
  String get connectClassicEmptyLinuxPort;

  /// No description provided for @connectClassicEmptyPaired.
  ///
  /// In en, this message translates to:
  /// **'No paired adapter found. Pair it in the system Bluetooth settings first (the code for most ELM327s is 1234 or 0000).'**
  String get connectClassicEmptyPaired;

  /// No description provided for @connectClassicEmptyWindowsPort.
  ///
  /// In en, this message translates to:
  /// **'No Bluetooth serial port (COMx) found. Pair the ELM327 in the Windows Bluetooth settings first, and check that Device Manager shows “Standard Serial over Bluetooth link”.'**
  String get connectClassicEmptyWindowsPort;

  /// An empty port list is a system state, not an app fault. Serial hosts never list headphones.
  ///
  /// In en, this message translates to:
  /// **'This lists the Bluetooth serial ports BlueZ has bound (/dev/rfcomm* or the equivalent). An empty list means the system has not created an RFCOMM node yet, not that the app is broken.'**
  String get connectClassicListLinuxPort;

  /// No description provided for @connectClassicListPaired.
  ///
  /// In en, this message translates to:
  /// **'This lists every device paired with the system — headphones and speakers included, with the ones that look like adapters first. If you pick the wrong one, press Cancel rather than waiting for it to fail; you can pick another straight away.'**
  String get connectClassicListPaired;

  /// No description provided for @connectClassicListWindowsPort.
  ///
  /// In en, this message translates to:
  /// **'This lists the COM ports associated with Bluetooth (“Standard Serial over Bluetooth link”). An empty list means the system has not created a virtual serial port yet, not that the app is broken.'**
  String get connectClassicListWindowsPort;

  /// Why the Classic card is greyed out on a host with no SPP path. Keep currently: the host list changes.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Classic (SPP) is currently available on Android, macOS (IOBluetooth RFCOMM), Windows (COM) and Linux (/dev/rfcomm*)'**
  String get connectClassicUnavailableHost;

  /// iOS only. A permanent OS limit, not a missing feature.
  ///
  /// In en, this message translates to:
  /// **'iOS does not open Bluetooth SPP to third-party apps'**
  String get connectClassicUnavailableIos;

  /// No description provided for @connectConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectConnect;

  /// No description provided for @connectDemoBody.
  ///
  /// In en, this message translates to:
  /// **'Simulates a 2.0 L turbocharged four-cylinder engine through idle, acceleration, cruise and deceleration cycles, with signals that stay physically related to each other (engine speed drops on a gearshift while road speed keeps rising). Fault codes, VIN reads and fastMode batch queries all work in full.'**
  String get connectDemoBody;

  /// No description provided for @connectDemoStart.
  ///
  /// In en, this message translates to:
  /// **'Start the simulator'**
  String get connectDemoStart;

  /// No description provided for @connectHandshakeTitle.
  ///
  /// In en, this message translates to:
  /// **'ELM327 initialisation'**
  String get connectHandshakeTitle;

  /// Past tense, so a panel full of green rows cannot be read as the current connection.
  ///
  /// In en, this message translates to:
  /// **'ELM327 initialisation (last attempt)'**
  String get connectHandshakeTitleLastAttempt;

  /// No description provided for @connectHeadline.
  ///
  /// In en, this message translates to:
  /// **'Choose a connection'**
  String get connectHeadline;

  /// ObdConnectionIssue.adapterAcceptedThenSilent. Both causes are load-bearing: an unpowered socket and a second app holding the adapter look identical from here, and naming only one sends half the readers looking in the wrong place.
  ///
  /// In en, this message translates to:
  /// **'The adapter accepted the connection but answered nothing in time. Usually it is not powered yet — most OBD sockets only supply power with the ignition on — or another app is already connected to it, in which case close that one and try again.'**
  String get connectIssueAdapterAcceptedThenSilent;

  /// ObdConnectionIssue.adapterSilentOnReset. Failing on the very first command is a different diagnosis from failing later, and the command is named rather than described. {command} is an AT command and is never translated.
  ///
  /// In en, this message translates to:
  /// **'The adapter did not answer the reset command ({command}). This device may not be an ELM327 adapter, or the connection may have gone to the wrong device.'**
  String connectIssueAdapterSilentOnReset(String command);

  /// ObdConnectionIssue.adapterStoppedResponding. States what already happened, not a warning about what might.
  ///
  /// In en, this message translates to:
  /// **'The adapter stopped responding and the connection has been dropped.'**
  String get connectIssueAdapterStoppedResponding;

  /// ObdConnectionIssue.connectionSetupFailed. The raw exception text is deliberately not shown here; it is written to the transcript, which is where somebody can act on it.
  ///
  /// In en, this message translates to:
  /// **'The connection failed while it was being established. Check that the adapter has power and is nearby, then try again. The full error is kept in the log below.'**
  String get connectIssueConnectionSetupFailed;

  /// ObdConnectionIssue.handshakeIncomplete. No step reported a failure, so this is the least specific thing that is still true. It must stay a possibility, never a verdict on the adapter.
  ///
  /// In en, this message translates to:
  /// **'Initialisation did not pass. The adapter may not be compatible.'**
  String get connectIssueHandshakeIncomplete;

  /// ObdConnectionIssue.handshakeStepFailed. Which command died is the whole value of this message: it separates 'this is not an ELM327' from 'the adapter is fine but the ignition is off'. {command} is an AT command or a mode/PID and is never translated; {reason} is the step's own outcome.
  ///
  /// In en, this message translates to:
  /// **'Initialisation failed at {command} ({reason}). Check that the adapter is seated properly and the vehicle\'s ignition is on.'**
  String connectIssueHandshakeStepFailed(String command, String reason);

  /// ObdConnectionIssue.previousConnectionStillAborting. A refusal that says what happened and what to do about it; a silent false here was the defect this replaced.
  ///
  /// In en, this message translates to:
  /// **'The previous connection is still being stopped and the adapter has not been released yet. Wait a few seconds and try again.'**
  String get connectIssuePreviousConnectionStillAborting;

  /// No description provided for @connectLastAdapterConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect now'**
  String get connectLastAdapterConnect;

  /// No description provided for @connectLastAdapterForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get connectLastAdapterForget;

  /// No description provided for @connectLastAdapterTitle.
  ///
  /// In en, this message translates to:
  /// **'Last adapter used'**
  String get connectLastAdapterTitle;

  /// No description provided for @connectOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get connectOpenAppSettings;

  /// No description provided for @connectOpenSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get connectOpenSystemSettings;

  /// No description provided for @connectOpeningConnection.
  ///
  /// In en, this message translates to:
  /// **'Opening the connection…'**
  String get connectOpeningConnection;

  /// No description provided for @connectPairedPill.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get connectPairedPill;

  /// No description provided for @connectQuestionBle.
  ///
  /// In en, this message translates to:
  /// **'Does the box, the shop listing or the device name say BLE, 4.0 or 5.0?'**
  String get connectQuestionBle;

  /// No description provided for @connectQuestionClassic.
  ///
  /// In en, this message translates to:
  /// **'Neither — an older one, with 2.0 or 3.0 printed on the box?'**
  String get connectQuestionClassic;

  /// No description provided for @connectQuestionWifiDesktop.
  ///
  /// In en, this message translates to:
  /// **'Is there a new network in the Wi-Fi list on the system (something like V-LINK or WiFi_OBDII)?'**
  String get connectQuestionWifiDesktop;

  /// No description provided for @connectQuestionWifiPhone.
  ///
  /// In en, this message translates to:
  /// **'Is there a new network in the Wi-Fi list on the phone (something like V-LINK or WiFi_OBDII)?'**
  String get connectQuestionWifiPhone;

  /// No description provided for @connectSearchAgain.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get connectSearchAgain;

  /// Semantics label for the signal meter. {total} comes from the number of bars drawn, not from prose.
  ///
  /// In en, this message translates to:
  /// **'Signal strength {bars}/{total}'**
  String connectSignalStrength(int bars, int total);

  /// Says the transcript was kept, not that the connection succeeded.
  ///
  /// In en, this message translates to:
  /// **'The full transcript of this attempt was kept. Bringing that back helps more than a one-line message.'**
  String get connectTranscriptKept;

  /// Subtitle of the Bluetooth LE tile on the connect screen. GATT and UART are on docs/i18n/do-not-translate.md. Must NOT tell the driver to pair the adapter: a BLE adapter is discovered by scanning inside the app, and pairing it in system settings is the route that does not work (connectAnswerBleWithClassic says so at length).
  ///
  /// In en, this message translates to:
  /// **'GATT UART — a newer low-energy adapter'**
  String get connectTransportBleDescription;

  /// Title of the Bluetooth LE tile on the connect screen, and the transport name on the “last adapter used” line. A product name — byte-identical in both languages, per docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth LE'**
  String get connectTransportBleTitle;

  /// Subtitle of the Bluetooth Classic tile on the connect screen. RFCOMM, SPP and ELM327 are on docs/i18n/do-not-translate.md. Must NOT say pairing can be skipped: Classic is the one transport the app cannot pair for the driver (connectAnswerClassic and connectClassicEmptyPaired carry that instruction).
  ///
  /// In en, this message translates to:
  /// **'RFCOMM / SPP — the most common budget ELM327'**
  String get connectTransportClassicDescription;

  /// Title of the Bluetooth Classic tile on the connect screen, and the transport name on the “last adapter used” line. A product name — byte-identical in both languages, per docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Classic'**
  String get connectTransportClassicTitle;

  /// Subtitle of the Demo tile on the connect screen. ECU is on docs/i18n/do-not-translate.md. Scoped to the app deliberately: Demo crosses no radio, no socket and no vehicle, so it must not be described as evidence that a car will work (docs/field-guide.zh-TW.md:27-32).
  ///
  /// In en, this message translates to:
  /// **'A built-in simulated ECU — the whole app with no hardware'**
  String get connectTransportDemoDescription;

  /// Title of the Demo tile on the connect screen. Same English as wearDemoSimulator, which names the same feature on the watch face.
  ///
  /// In en, this message translates to:
  /// **'Demo simulator'**
  String get connectTransportDemoTitle;

  /// Subtitle of the Wi-Fi tile on the connect screen. The address is a literal on docs/i18n/do-not-translate.md and must stay byte-identical in both languages.
  ///
  /// In en, this message translates to:
  /// **'A TCP port, usually 192.168.0.10:35000'**
  String get connectTransportWifiDescription;

  /// Title of the Wi-Fi tile on the connect screen, and the transport name on the “last adapter used” line. A product name — byte-identical in both languages, per docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get connectTransportWifiTitle;

  /// No description provided for @connectWhichIntro.
  ///
  /// In en, this message translates to:
  /// **'Never mind the words SPP and GATT. Go by what your adapter does once it is plugged in:'**
  String get connectWhichIntro;

  /// Permission to fail. The fear of picking wrong is what makes somebody close the app instead of tapping something.
  ///
  /// In en, this message translates to:
  /// **'Guessing wrong costs nothing — if it will not connect, come back and try another. If you are really stuck, use the Demo simulator at the bottom to confirm the app itself is working.'**
  String get connectWhichNoteGuessing;

  /// No description provided for @connectWhichNoteIos.
  ///
  /// In en, this message translates to:
  /// **'An iPhone can only use Wi-Fi or BLE — an ordinary Bluetooth ELM327 does not work at all on iOS. That is an OS limit, and no other app gets around it.'**
  String get connectWhichNoteIos;

  /// Accepts the uncertainty rather than demanding a confident choice. Not Choose your connection type.
  ///
  /// In en, this message translates to:
  /// **'Not sure which to pick?'**
  String get connectWhichTitle;

  /// No description provided for @connectWifiHostLabel.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get connectWifiHostLabel;

  /// No description provided for @connectWifiHostRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the IP address of the adapter.'**
  String get connectWifiHostRequired;

  /// No description provided for @connectWifiInstructionsDesktop.
  ///
  /// In en, this message translates to:
  /// **'Connect this computer to the Wi-Fi hotspot the adapter broadcasts first, then enter its address. If the system warns that the network cannot reach the internet, choose to stay on it. Desktop systems usually treat the hotspot as the default route; the Android Wi-Fi route binding is not needed.'**
  String get connectWifiInstructionsDesktop;

  /// No description provided for @connectWifiInstructionsPhone.
  ///
  /// In en, this message translates to:
  /// **'Join the Wi-Fi hotspot the adapter broadcasts on the phone first, then enter its address. If the system asks whether to stay on a Wi-Fi network that cannot reach the internet, choose to stay on it. On Android, Telltale tries to pin its traffic to the Wi-Fi route while connected, so mobile data does not take it away.'**
  String get connectWifiInstructionsPhone;

  /// {value} is what the user typed, echoed back. {min}/{max} come from the range the connect check enforces.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is not a valid port. The range is {min}–{max}.'**
  String connectWifiPortInvalid(String value, int min, int max);

  /// No description provided for @connectWifiPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get connectWifiPortLabel;

  /// {port} is WifiTransport.defaultPort. Never spell the number into the sentence.
  ///
  /// In en, this message translates to:
  /// **'Enter the port (most adapters use {port}).'**
  String connectWifiPortRequired(int port);

  /// Pill label only when a Mode 01 command this connection packed two or more PIDs. Permission without that record stays dashboardBatchingEnabled. Must not be used for profile-response grouping.
  ///
  /// In en, this message translates to:
  /// **'Batched polling'**
  String get dashboardBatchedPolling;

  /// Pill label while PriorityScheduler.fastModeEnabled AND canBatch are both true and no grouped Mode 01 command has been observed this connection. Neither flag is a record that any exchange grouped anything. Says enabled, never active, batched or verified.
  ///
  /// In en, this message translates to:
  /// **'Batching enabled'**
  String get dashboardBatchingEnabled;

  /// No description provided for @dashboardChoosePids.
  ///
  /// In en, this message translates to:
  /// **'Choose PIDs'**
  String get dashboardChoosePids;

  /// No description provided for @dashboardEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the signals you want to watch on the PID page and they will appear here.'**
  String get dashboardEmptyBody;

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The dashboard is empty'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardGenericObd.
  ///
  /// In en, this message translates to:
  /// **'Generic OBD'**
  String get dashboardGenericObd;

  /// No description provided for @dashboardLocalRecordings.
  ///
  /// In en, this message translates to:
  /// **'Local recordings'**
  String get dashboardLocalRecordings;

  /// Stands in for an adapter name before anything is connected. A real device name is passed through untranslated.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get dashboardNotConnected;

  /// Accessible name of the button the polling-mode pill sits inside. It opens an explanation and sends nothing to the adapter.
  ///
  /// In en, this message translates to:
  /// **'About polling mode'**
  String get dashboardPollingModeHelpAction;

  /// Explains the enabled side of the pill, which is shown only when PriorityScheduler.fastModeEnabled and canBatch are both set. Must not claim that grouping was observed.
  ///
  /// In en, this message translates to:
  /// **'Batching enabled means Telltale may group PID requests into one exchange, to cut the number of round trips: grouped attempts are permitted and nothing has turned grouping off. It is still permission rather than a measurement, because whether a given exchange grouped anything also depends on which PIDs the vehicle has confirmed and on how many are waiting.'**
  String get dashboardPollingModeHelpBatching;

  /// Explains the observed-batch side of the pill. Shown in the same dialog as the permission and fallback paragraphs. Must name Mode 01 so a powertrain profile response is not counted.
  ///
  /// In en, this message translates to:
  /// **'Batched polling means a Mode 01 command this connection actually carried more than one PID. It is a record of that exchange, not a promise that the next one will group, and not a claim about throughput.'**
  String get dashboardPollingModeHelpObserved;

  /// Keeps the throughput pill separate from the polling mode. PIDs/s is on docs/i18n/do-not-translate.md and stays byte-identical in both languages.
  ///
  /// In en, this message translates to:
  /// **'PIDs/s is a rate observed over the last second, not a promise about latency, freshness or accuracy. It moves with the adapter, the bus, the ECU, the PIDs you selected, how large each reply is, and any errors.'**
  String get dashboardPollingModeHelpRate;

  /// Explains the fallback side of the pill, which covers three different states and cannot tell them apart: a bus that never groups (not CAN); a CAN bus where PollingEngine has not yet had a support block answered, so canBatch is still false and grouping is held back on purpose; and grouping withdrawn after a bad reply. The third names what the three paths into PriorityScheduler.handleCorruptionEvent share rather than only the truncated-frame one — an unanswered batch is silence, not a garbled reply, and this codebase does not let those be confused. Says Mode 01 because a powertrain profile response is drained as one batch either way.
  ///
  /// In en, this message translates to:
  /// **'Single request mode means each Mode 01 PID is read on its own. Telltale uses it when the bus does not take grouped requests at all, which is every non-CAN vehicle; while no support block has answered yet, because grouping PIDs the vehicle has not confirmed is what makes a reply come back short; and after a grouped request fails to come back in a form it can split apart again, whether truncated, refused because the adapter reported its buffer full, or unanswered. Readings carry on updating, and on its own this is not a connection failure.'**
  String get dashboardPollingModeHelpSingle;

  /// Title of the dialog behind the polling-mode pill.
  ///
  /// In en, this message translates to:
  /// **'Polling mode'**
  String get dashboardPollingModeHelpTitle;

  /// Pill label whenever PriorityScheduler.fastModeEnabled or canBatch is false. Either way popBatch stops grouping Mode 01 PIDs, so single-request is what the state proves rather than what it permits. The other side of the pill is dashboardBatchingEnabled, which needs both; the raw fastMode identifier stays in logs and code and is no longer rendered.
  ///
  /// In en, this message translates to:
  /// **'Single request mode'**
  String get dashboardSingleRequestMode;

  /// No description provided for @dashboardVinRead.
  ///
  /// In en, this message translates to:
  /// **'VIN read'**
  String get dashboardVinRead;

  /// No description provided for @dashboardWorkspaceGauges.
  ///
  /// In en, this message translates to:
  /// **'Gauges'**
  String get dashboardWorkspaceGauges;

  /// No description provided for @dashboardWorkspaceTrends.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get dashboardWorkspaceTrends;

  /// EvidenceKind.community. A claim about the SOURCE of the decode, never about this car; it is always shown together with datumBadgeUnverifiedOnThisVehicle.
  ///
  /// In en, this message translates to:
  /// **'Community decode'**
  String get datumBadgeCommunityDecode;

  /// DatumOrigin.demo. The number came from Telltale's own simulator, not from a vehicle. This has to be unmistakable: a simulated reading that passes for a live one is the worst thing this app can do.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get datumBadgeDemo;

  /// DatumOrigin.calculated. Computed from a vehicle profile, never read off the bus. Estimated is not measured, and the two must stay two different words.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get datumBadgeEstimated;

  /// EvidenceKind.experimental. Always shown with datumBadgeUnverifiedOnThisVehicle.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get datumBadgeExperimental;

  /// EvidenceKind.fieldVerified. Verified on a real vehicle, which is why the English says field rather than just verified — a catalog entry passing validation is not this.
  ///
  /// In en, this message translates to:
  /// **'Field-verified'**
  String get datumBadgeFieldVerified;

  /// DatumQuality.invalid. The datum failed a structural check and may not be read as a value at all. Distinct from datumBadgeUnverified, which says nothing about the value.
  ///
  /// In en, this message translates to:
  /// **'Invalid'**
  String get datumBadgeInvalid;

  /// The value arrived on the most recent poll. The opposite pole of datumBadgeStale; never render either as the other.
  ///
  /// In en, this message translates to:
  /// **'Just updated'**
  String get datumBadgeJustUpdated;

  /// DatumQuality.outOfReferenceRange. A check was run against the definition's own minimum and maximum and the value fell outside it. Not merely 'unusual' — a check failed, and the reading is kept rather than hidden.
  ///
  /// In en, this message translates to:
  /// **'Out of range'**
  String get datumBadgeOutOfReferenceRange;

  /// DatumQuality.partial. Something was not read. Partial is not all clear and must never read as a completed or fault-free result.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get datumBadgePartial;

  /// DatumQuality.stale. The reading stopped updating. Stale is not live; a reading that stopped updating must never render as a current one.
  ///
  /// In en, this message translates to:
  /// **'Stale'**
  String get datumBadgeStale;

  /// DatumQuality.tentativeDecode. The bytes were decoded with a formula that is not confirmed for this vehicle.
  ///
  /// In en, this message translates to:
  /// **'Tentative decode'**
  String get datumBadgeTentativeDecode;

  /// EvidenceKind.notTested and EvidenceKind.unknown. Nobody has checked this against a real vehicle. Unverified is not invalid and it is not verified; it is a statement about evidence, not about the number.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get datumBadgeUnverified;

  /// The second half of the community and experimental pairs. The source may be corroborated elsewhere; nobody has driven it on THIS car. Never shorten to 'unverified' — the scope is the whole point.
  ///
  /// In en, this message translates to:
  /// **'Unverified on this vehicle'**
  String get datumBadgeUnverifiedOnThisVehicle;

  /// DatumOrigin.userEntered and EvidenceKind.userSupplied. The definition came from the person holding the phone, so the app makes no claim about it.
  ///
  /// In en, this message translates to:
  /// **'User-supplied'**
  String get datumBadgeUserSupplied;

  /// DatumGap.modelYearUnknown. One of the optional identification gaps listed on the dashboard session chip. None of them blocks generic OBD.
  ///
  /// In en, this message translates to:
  /// **'Model year unknown'**
  String get datumGapModelYearUnknown;

  /// DatumGap.noCatalogMatch. The catalog holds no entry for this vehicle. Not a fault, and not a reason to stop reading generic OBD.
  ///
  /// In en, this message translates to:
  /// **'No catalog match'**
  String get datumGapNoCatalogMatch;

  /// DatumGap.vinNotRead. A read outcome, never a claim that the vehicle has no VIN. VIN is on docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'VIN not read'**
  String get datumGapVinNotRead;

  /// DatumNextStep.estimateOnlyOtherReadingsUnaffected. Scopes a failed estimate so nobody reads it as the session going wrong.
  ///
  /// In en, this message translates to:
  /// **'This affects only the estimate; the other readings still apply.'**
  String get datumNextStepEstimateOnly;

  /// DatumNextStep.genericObdContinues. Missing identification never blocks generic OBD, and this sentence is what says so.
  ///
  /// In en, this message translates to:
  /// **'You can carry on with generic OBD, or choose the vehicle by hand and fill in the parameters.'**
  String get datumNextStepGenericObd;

  /// DatumNextStep.otherReadingsUnaffected. One PID failing is not the session failing.
  ///
  /// In en, this message translates to:
  /// **'The failure affects only this item; the other readings still apply.'**
  String get datumNextStepOtherReadings;

  /// DatumNextStep.rawOnlyNeverANumber. The raw bytes stay available for diagnosis, and the sentence exists to stop somebody reading them as a measurement.
  ///
  /// In en, this message translates to:
  /// **'The raw reply and the error can be inspected; neither may be read as a normal value.'**
  String get datumNextStepRawOnly;

  /// DatumReason.assumptionsUnconfirmed. docs/i18n/hedge-register.md entry 18: both halves are required. 'Unconfirmed' alone reads as an error and 'an estimate is shown' alone reads as a validated number.
  ///
  /// In en, this message translates to:
  /// **'The assumptions are unconfirmed; an estimate is still shown.'**
  String get datumReasonAssumptionsUnconfirmed;

  /// PidFault.busError. A fault on the link, not a statement about the vehicle's capabilities.
  ///
  /// In en, this message translates to:
  /// **'Bus error.'**
  String get datumReasonBusError;

  /// PidFault.formulaError. The definition's own equation failed, so the fault is in the app or the imported PID, not in the car.
  ///
  /// In en, this message translates to:
  /// **'Formula error.'**
  String get datumReasonFormulaError;

  /// DatumReason.fuelEstimateMissingInputs. Says the estimate could not be made, never that the vehicle uses no fuel.
  ///
  /// In en, this message translates to:
  /// **'The fuel-use estimate is missing a required input.'**
  String get datumReasonFuelEstimateMissingInputs;

  /// PidFault.headerNotOnThisBus. A statement about the PID DEFINITION, deliberately kept apart from datumReasonPidUnsupported, which is a statement about the car. Merging them sends somebody looking at their vehicle for a problem that is in a field they can edit.
  ///
  /// In en, this message translates to:
  /// **'The header does not match the bus this vehicle uses.'**
  String get datumReasonHeaderNotOnThisBus;

  /// DatumReason.horsepowerEstimateMissingInputs. Says the estimate could not be made, never that the engine produced no power.
  ///
  /// In en, this message translates to:
  /// **'The horsepower estimate is missing a required input.'**
  String get datumReasonHorsepowerEstimateMissingInputs;

  /// The response did not parse. Nothing here may be shown as a number.
  ///
  /// In en, this message translates to:
  /// **'Malformed packet; only the raw reply can be inspected.'**
  String get datumReasonMalformedPacket;

  /// Shown in a datum's details dialog when a PID went unanswered. The app does retry, on the 60-second backoff in PollingEngine.noAnswerBackoff, so this must not tell the reader to act. It previously read 'try again shortly', which contradicted telemetryStatusNoAnswer — the same Chinese sentence, rendered one tap away on the tile itself, saying the app would retry.
  ///
  /// In en, this message translates to:
  /// **'No answer — the app retries in about a minute.'**
  String get datumReasonNoAnswer;

  /// docs/i18n/hedge-register.md entry 25. Explicitly not zero and not unsupported — the app's baseline refusal to print a number it does not have.
  ///
  /// In en, this message translates to:
  /// **'No reading yet.'**
  String get datumReasonNoReadingYet;

  /// The formula produced NaN or an infinity, so there is no value to show.
  ///
  /// In en, this message translates to:
  /// **'Not a finite number.'**
  String get datumReasonNonFiniteValue;

  /// DatumQuality.outOfReferenceRange. Both halves matter: a check failed, AND the reading was not silently discarded or clamped.
  ///
  /// In en, this message translates to:
  /// **'Outside the usual reference range; kept as it was read.'**
  String get datumReasonOutOfReferenceRangeKept;

  /// PidFault.unsupported, the only state that justifies an assertion about the CAR. docs/i18n/hedge-register.md entry 16: it must stay distinguishable from datumReasonNoAnswer, which is temporary.
  ///
  /// In en, this message translates to:
  /// **'This vehicle does not support this PID.'**
  String get datumReasonPidUnsupported;

  /// PidFault.refusedUnsafeService as a reason on a datum.
  ///
  /// In en, this message translates to:
  /// **'This service is not a read-only query.'**
  String get datumReasonUnsafeService;

  /// The same fact plus the action taken. The app refused to transmit; nothing was written to the vehicle.
  ///
  /// In en, this message translates to:
  /// **'This service is not a read-only query, so it was not sent.'**
  String get datumReasonUnsafeServiceStopped;

  /// No description provided for @datumStatusAssumptions.
  ///
  /// In en, this message translates to:
  /// **'Assumptions'**
  String get datumStatusAssumptions;

  /// No description provided for @datumStatusClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get datumStatusClose;

  /// Shown in the per-value details dialog when the datum carries no badge. It must never read as 'valid', 'OK' or 'normal' — it says only that nothing was flagged.
  ///
  /// In en, this message translates to:
  /// **'Status follows the data'**
  String get datumStatusFollowsData;

  /// No description provided for @datumStatusDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap for data status details'**
  String get datumStatusDetailsHint;

  /// Explains the unverified evidence badge in status details without asserting accuracy or replacing freshness and fault labels.
  ///
  /// In en, this message translates to:
  /// **'Unverified means no real-vehicle comparison for this decoder on your vehicle is documented here. It does not mean the reading is wrong, and it does not certify its accuracy. Freshness and faults are shown separately.'**
  String get datumStatusUnverifiedExplanation;

  /// No description provided for @datumStatusFormula.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get datumStatusFormula;

  /// No description provided for @derivedAirflow.
  ///
  /// In en, this message translates to:
  /// **'Airflow'**
  String get derivedAirflow;

  /// Used when the vehicle reported its own fuel rate. Must never read as estimated.
  ///
  /// In en, this message translates to:
  /// **'ECU fuel data'**
  String get derivedEcuFuelTitle;

  /// No description provided for @derivedEcuReported.
  ///
  /// In en, this message translates to:
  /// **'ECU reported'**
  String get derivedEcuReported;

  /// Engine (crank) power, not wheel power - PhysicsEngine reports both and this cell shows engineHorsepower. Kept short so the cell does not ellipsise at large text scales.
  ///
  /// In en, this message translates to:
  /// **'Engine power'**
  String get derivedEngineHorsepower;

  /// Used when no ECU fuel rate was reported and the figure came from the vehicle profile. Must never read as measured.
  ///
  /// In en, this message translates to:
  /// **'Estimated fuel use'**
  String get derivedEstimatedFuelTitle;

  /// No description provided for @derivedEstimatesDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimate formulas and assumptions'**
  String get derivedEstimatesDetailsTitle;

  /// Heading of the derived panel. These figures are computed from a vehicle profile, never read off the bus, and 'estimated' is the whole reason the panel is separate.
  ///
  /// In en, this message translates to:
  /// **'Estimated values'**
  String get derivedEstimatesTitle;

  /// Neutral cell label: the same cell renders an ECU-reported rate and an estimated one, so it must not itself claim either.
  ///
  /// In en, this message translates to:
  /// **'Fuel use'**
  String get derivedFuelUse;

  /// No description provided for @derivedTorque.
  ///
  /// In en, this message translates to:
  /// **'Torque'**
  String get derivedTorque;

  /// A distinct state, not a row of zeroes: 'we cannot work this out yet' and 'your engine is producing no power' must not look alike.
  ///
  /// In en, this message translates to:
  /// **'Horsepower can only be estimated once vehicle speed and acceleration data arrive'**
  String get derivedUnavailableMessage;

  /// No description provided for @dtcBothSilentDetail.
  ///
  /// In en, this message translates to:
  /// **'The vehicle did not answer the Mode {mode} query, and Mode 03 did not answer either — so there is no telling whether the vehicle lacks support or this connection simply did not read it.'**
  String dtcBothSilentDetail(Object mode);

  /// No description provided for @dtcCategoryFault.
  ///
  /// In en, this message translates to:
  /// **'A fault related to {category}'**
  String dtcCategoryFault(Object category);

  /// No description provided for @dtcClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get dtcClear;

  /// No description provided for @dtcClearCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dtcClearCancel;

  /// No description provided for @dtcClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear them'**
  String get dtcClearConfirm;

  /// The point of no return. Mode 0A permanent codes must never read as something this clear can remove.
  ///
  /// In en, this message translates to:
  /// **'This erases stored and pending fault codes and turns the fault lamp off, and it also resets emissions readiness — the vehicle has to complete a full round of self-diagnosis again before it can pass an inspection. Permanent fault codes (Mode 0A) cannot be cleared.'**
  String get dtcClearDialogBody;

  /// A read failure, not an absent frame. Collapsing the two causes irreversible evidence loss.
  ///
  /// In en, this message translates to:
  /// **'This scan did not read a freeze frame — that does not mean the vehicle has none. Rescan first, then decide whether to clear.'**
  String get dtcClearDialogFrameUnread;

  /// Fault codes come back if the fault recurs; the snapshot of the moment it first happened does not.
  ///
  /// In en, this message translates to:
  /// **'The freeze frame for {codes} goes with it — the whole record of engine speed, coolant temperature and load at the moment the fault happened — and it cannot be read back until the fault happens again.'**
  String dtcClearDialogFrames(Object codes);

  /// No description provided for @dtcClearDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear fault codes?'**
  String get dtcClearDialogTitle;

  /// What the scan could not establish, said at the point of no return.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One category in this scan did not answer completely} other{{count} categories in this scan did not answer completely}} ({categories}), so there may be fault codes you have not seen. After a clear they can never be read again.'**
  String dtcClearDialogUnanswered(int count, Object categories);

  /// DtcClearNoticeKind.cancelledBeforeSend. The lease retired before the first write; a repeat cannot harm readiness.
  ///
  /// In en, this message translates to:
  /// **'The clear was cancelled before any command left the app. Rescan, then try again if you still want to clear.'**
  String get dtcClearCancelledBeforeSend;

  /// DtcClearNoticeKind.confirmed / ClearOutcome.confirmed. The only success sentence. Does not claim every controller erased its memory.
  ///
  /// In en, this message translates to:
  /// **'The clear command was sent.'**
  String get dtcClearConfirmed;

  /// DtcReadException on the clear path with repeatWouldHarm, when there is no TransportIssue. Names the harm, not the engine's Traditional Chinese sentence.
  ///
  /// In en, this message translates to:
  /// **'A clear may already have reached the vehicle. Do not send another — a second global clear can reset emissions readiness on a controller that may already have cleared. Rescan to see what is left.'**
  String get dtcClearFailureDoNotRepeat;

  /// DtcReadException on the clear path without repeatWouldHarm and without a TransportIssue. Does not invite a blind retry and does not interpolate the engine sentence.
  ///
  /// In en, this message translates to:
  /// **'The clear did not finish. Rescan to see the current codes before deciding whether to try again.'**
  String get dtcClearFailureGeneric;

  /// DtcClearNoticeKind.notAccepted / ClearOutcome.notAccepted. Retry is free because nothing was transmitted.
  ///
  /// In en, this message translates to:
  /// **'The clear failed; no controller accepted the command. You can try again.'**
  String get dtcClearNotAccepted;

  /// DtcClearNoticeKind.partiallyConfirmed / ClearOutcome.partiallyConfirmed. The load-bearing advice is not to send a second global 04.
  ///
  /// In en, this message translates to:
  /// **'At least one controller reported the clear finished, and the rest could not be confirmed. Do not send another clear — repeating it resets emissions readiness on controllers that already finished. Rescan to see the result.'**
  String get dtcClearPartiallyConfirmed;

  /// DtcClearNoticeKind.previousConnectionUnconfirmed. Survives reconnect so a live Clear is not offered over a controller that may already have erased its memory.
  ///
  /// In en, this message translates to:
  /// **'A previous connection sent a clear whose result was not confirmed. Rescan first, see which codes remain, then decide whether to clear.'**
  String get dtcClearPreviousConnectionUnconfirmed;

  /// DtcClearNoticeKind.rescanSettled. Replaces the pre-rescan 'do not press Clear' sentence once the button is live again.
  ///
  /// In en, this message translates to:
  /// **'The previous clear could not be fully confirmed. What follows is the actual state after this rescan.'**
  String get dtcClearRescanSettled;

  /// DtcClearNoticeKind.sentUnconfirmed / ClearOutcome.sentUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The clear command was sent, but the reply was damaged in transit, so it is not known whether the vehicle cleared. Rescan to check; do not send another clear — if it already succeeded, repeating it resets emissions readiness.'**
  String get dtcClearSentUnconfirmed;

  /// DtcClearNoticeKind.timeout. Conservative: an unknown clear must not invite a blind retry.
  ///
  /// In en, this message translates to:
  /// **'Nothing answered after the clear was sent, so it is not known whether the vehicle cleared. Rescan to check. Do not send another clear blindly.'**
  String get dtcClearTimeout;

  /// DtcClearNoticeKind.unexpected. Must not interpolate a Dart exception into the sentence a driver reads at a car.
  ///
  /// In en, this message translates to:
  /// **'The clear failed, so it is not known whether the vehicle cleared. Rescan to check. Do not send another clear blindly.'**
  String get dtcClearUnexpected;

  /// No description provided for @dtcClearing.
  ///
  /// In en, this message translates to:
  /// **'Clearing…'**
  String get dtcClearing;

  /// DtcScanBanner.disconnectedMidScan. A failed refresh must not leave a previous all-clear standing.
  ///
  /// In en, this message translates to:
  /// **'The connection dropped during the scan, so this scan did not finish.'**
  String get dtcScanDisconnectedMidScan;

  /// DtcScanBanner.interrupted. An unnamed absence and a timeout look identical otherwise.
  ///
  /// In en, this message translates to:
  /// **'The scan was interrupted (the app may have been backgrounded, or the connection changed) and did not get a complete result. Scan again.'**
  String get dtcScanInterrupted;

  /// A controller whose reply is lost outright leaves nothing to count as missing, and the app has no inventory of who should have answered.
  ///
  /// In en, this message translates to:
  /// **'That means every controller that replied reported no fault code. It does not mean every module on the vehicle was asked.'**
  String get dtcCompleteCleanBody;

  /// 'that answered' is the whole hedge. Never render this as 'no fault codes' or 'your car is fine'.
  ///
  /// In en, this message translates to:
  /// **'None of the controllers that answered reported a fault code.'**
  String get dtcCompleteCleanTitle;

  /// Attribution for a reply that carried a header. Two modules reporting one code is two of them seeing the fault.
  ///
  /// In en, this message translates to:
  /// **'Controller {controller}'**
  String dtcControllerLabel(Object controller);

  /// Tooltip that closes the clear-outcome panel. Closing a message is not learning what happened; only a rescan is.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dtcDismiss;

  /// Names the code in the card itself: a car with three stored codes has a frame belonging to exactly one of them.
  ///
  /// In en, this message translates to:
  /// **'The values this controller recorded at the instant {code} was confirmed. Clearing fault codes destroys this record with them.'**
  String dtcFreezeFrameBody(Object code);

  /// 'It would not tell us' — worth another scan. Distinct from dtcFreezeFrameNothingDecodable, which is a limit of this app.
  ///
  /// In en, this message translates to:
  /// **'This controller has a freeze frame, but it did not answer the query asking which items are in it, so the contents could not be read. A rescan may work.'**
  String get dtcFreezeFrameContentsUnknown;

  /// No description provided for @dtcFreezeFrameNothingDecodable.
  ///
  /// In en, this message translates to:
  /// **'This controller has a freeze frame, but none of the items in it are ones this app can decode.'**
  String get dtcFreezeFrameNothingDecodable;

  /// The only view of the car while the fault was actually happening, and the one thing a clear destroys for good.
  ///
  /// In en, this message translates to:
  /// **'The vehicle at the moment of the fault'**
  String get dtcFreezeFrameTitle;

  /// An app limitation that rescanning will not change. Must stay distinct from dtcFreezeFrameUnreadItems, which rescanning usually fixes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A further item in this freeze frame has no conversion formula in this app, so it is not listed.} other{{count} further items in this freeze frame have no conversion formula in this app, so they are not listed.}}'**
  String dtcFreezeFrameUndecodable(int count);

  /// A read failure, not an app limitation. Rescanning usually fixes it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One item did not come back this time (there may not have been enough time, or the controller did not answer). A rescan may read it.} other{{count} items did not come back this time (there may not have been enough time, or the controller did not answer). A rescan may read them.}}'**
  String dtcFreezeFrameUnreadItems(int count);

  /// A controller with no stored frame shows nothing, which is exactly what a failed read shows. Saying so is the only thing standing between a Mode 02 timeout and a clear.
  ///
  /// In en, this message translates to:
  /// **'This scan did not read a freeze frame — that does not mean the vehicle has none. Rescan first, then decide whether to clear the fault codes, because clearing destroys the record of the moment of the fault permanently. If every scan looks the same, this vehicle may not provide one.'**
  String get dtcFreezeFrameUnreadPanel;

  /// Heading for one class of codes. {label} still comes from lib/obd/dtc/dtc.dart and is Chinese in both locales until the engine wave lands.
  ///
  /// In en, this message translates to:
  /// **'{label} (Mode {mode}) · {count}'**
  String dtcGroupHeader(Object label, Object mode, int count);

  /// Fault-code screen title.
  ///
  /// In en, this message translates to:
  /// **'Fault codes'**
  String get dtcHeadline;

  /// Joins fault codes, categories or controller ids in a sentence. Chinese uses the enumeration comma; English uses a comma and a space.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get dtcListSeparator;

  /// Shown instead of a description this app does not have. Never invent one.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer-specific code — check the service manual for this vehicle'**
  String get dtcManufacturerSpecific;

  /// No description provided for @dtcMilOff.
  ///
  /// In en, this message translates to:
  /// **'The fault lamp is not lit'**
  String get dtcMilOff;

  /// No description provided for @dtcMilOn.
  ///
  /// In en, this message translates to:
  /// **'The fault lamp is lit'**
  String get dtcMilOn;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Compression ignition (diesel) only.
  ///
  /// In en, this message translates to:
  /// **'Boost pressure'**
  String get dtcMonitorBoostPressure;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Spark ignition (petrol).
  ///
  /// In en, this message translates to:
  /// **'Catalyst'**
  String get dtcMonitorCatalyst;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. A continuous monitor; J1979 calls it the comprehensive component monitor.
  ///
  /// In en, this message translates to:
  /// **'Comprehensive components'**
  String get dtcMonitorComponents;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. EGR and VVT are on docs/i18n/do-not-translate.md; keep both acronyms and the slash.
  ///
  /// In en, this message translates to:
  /// **'EGR / VVT system'**
  String get dtcMonitorEgr;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Spark ignition (petrol). The evaporative emission system, not the exhaust.
  ///
  /// In en, this message translates to:
  /// **'Evaporative system'**
  String get dtcMonitorEvaporative;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Compression ignition (diesel) only.
  ///
  /// In en, this message translates to:
  /// **'Exhaust sensor'**
  String get dtcMonitorExhaustSensor;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. A continuous monitor.
  ///
  /// In en, this message translates to:
  /// **'Fuel system'**
  String get dtcMonitorFuelSystem;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. LOAD-BEARING: many OBD reference tables name bit 4 of byte C an air-conditioning refrigerant monitor. That is wrong — the bit sat Reserved in J1979 for years and was recently defined as the gasoline particulate filter, and no car that sets it has an A/C refrigerant monitor at all. Keep GPF spelled out; never render this as refrigerant or air conditioning (docs/field-guide.zh-TW.md:247-250).
  ///
  /// In en, this message translates to:
  /// **'Gasoline particulate filter (GPF)'**
  String get dtcMonitorGasolineParticulateFilter;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Spark ignition (petrol).
  ///
  /// In en, this message translates to:
  /// **'Heated catalyst'**
  String get dtcMonitorHeatedCatalyst;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. A continuous monitor.
  ///
  /// In en, this message translates to:
  /// **'Misfire'**
  String get dtcMonitorMisfire;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Compression ignition (diesel) only. NMHC is on docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'NMHC catalyst'**
  String get dtcMonitorNmhcCatalyst;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Compression ignition (diesel) only. NOx and SCR are on docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'NOx / SCR aftertreatment'**
  String get dtcMonitorNoxAftertreatment;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Spark ignition (petrol).
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor'**
  String get dtcMonitorOxygenSensor;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Spark ignition (petrol). The heater circuit, which is monitored separately from the sensor itself.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor heater'**
  String get dtcMonitorOxygenSensorHeater;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Compression ignition (diesel) only — the diesel particulate filter. Distinct from dtcMonitorGasolineParticulateFilter, which is the petrol bit.
  ///
  /// In en, this message translates to:
  /// **'Particulate filter'**
  String get dtcMonitorParticulateFilter;

  /// One of the SAE J1979 emissions readiness monitors, drawn as a chip under dtcReadinessTitle. Spark ignition (petrol).
  ///
  /// In en, this message translates to:
  /// **'Secondary air system'**
  String get dtcMonitorSecondaryAir;

  /// The subsystem the code's own third digit names. Says the app is missing the description rather than pretending to one.
  ///
  /// In en, this message translates to:
  /// **'{subsystem} — this app has no detailed description for this code'**
  String dtcNoDescriptionForSubsystem(Object subsystem);

  /// No description provided for @dtcNotConnectedBody.
  ///
  /// In en, this message translates to:
  /// **'Reading fault codes needs a connected ELM327 adapter, or the simulator running.'**
  String get dtcNotConnectedBody;

  /// No description provided for @dtcNotConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get dtcNotConnectedTitle;

  /// No description provided for @dtcNotScanned.
  ///
  /// In en, this message translates to:
  /// **'Not scanned yet'**
  String get dtcNotScanned;

  /// Modes 07 and 0A are optional in SAE J1979. A vehicle that implements neither is compliant and fine; that is a different situation from a class nobody answered.
  ///
  /// In en, this message translates to:
  /// **'All three categories were queried to completion. {count, plural, =1{One controller} other{{count} controllers}} ({controllers}) implement neither pending nor permanent fault codes — normal on many vehicles, and also why this cannot be declared a fault-free vehicle.'**
  String dtcPartialCleanOptionalGaps(int count, Object controllers);

  /// No description provided for @dtcPartialCleanTitle.
  ///
  /// In en, this message translates to:
  /// **'The categories that answered reported no fault codes.'**
  String get dtcPartialCleanTitle;

  /// No description provided for @dtcPartialCleanUnanswered.
  ///
  /// In en, this message translates to:
  /// **'{categories} did not answer, so their state cannot be confirmed — that is not the same as the vehicle having no problem.'**
  String dtcPartialCleanUnanswered(Object categories);

  /// Incomplete coverage is a reason to qualify a finding, never to hide it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One fault code was read} other{{count} fault codes were read}} before this category stopped, but the coverage is incomplete:'**
  String dtcPartialCodesRead(int count);

  /// {message} is the engine's own failure text and is still Chinese in both locales.
  ///
  /// In en, this message translates to:
  /// **'Only some controllers in this category answered and the rest did not reply, so this cannot stand as a result for the whole vehicle. {message}'**
  String dtcPartiallyAnsweredDetail(Object message);

  /// Two call sites, one sentence: the empty-state title after a failed scan, and the headline of a category whose read errored rather than went silent.
  ///
  /// In en, this message translates to:
  /// **'Read failed'**
  String get dtcReadFailed;

  /// No description provided for @dtcReadFailureDetail.
  ///
  /// In en, this message translates to:
  /// **'{label} (Mode {mode}): {message}'**
  String dtcReadFailureDetail(Object label, Object mode, Object message);

  /// No description provided for @dtcReadinessAllComplete.
  ///
  /// In en, this message translates to:
  /// **'Every readiness monitor this controller is responsible for is complete.'**
  String get dtcReadinessAllComplete;

  /// Counts monitors this app cannot name as well, so one left unfinished still blocks 'ready'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 monitor is still unfinished} other{{count} monitors are still unfinished}} — an inspection now may not pass.'**
  String dtcReadinessIncomplete(int count);

  /// A module outside emissions monitoring answers with all zeroes. Reading that as a clean bill of health turns silence into an answer.
  ///
  /// In en, this message translates to:
  /// **'This controller reported no readiness monitors at all — it may not be responsible for emissions monitoring, and that does not mean it is ready.'**
  String get dtcReadinessSaysNothing;

  /// No description provided for @dtcReadinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Emissions readiness'**
  String get dtcReadinessTitle;

  /// Label of the disabled clear button. The button IS the verdict of the last clear: something may already have been erased, so a second global Mode 04 would reset a completed controller's readiness. Keep it an imperative.
  ///
  /// In en, this message translates to:
  /// **'Rescan first'**
  String get dtcRescanFirst;

  /// Retries the fault-code scan. Deliberately not shared with startupRetry: the two screens are free to reword independently.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get dtcRetry;

  /// The three classes are three different things and must stay distinguishable.
  ///
  /// In en, this message translates to:
  /// **'Reads Mode 03 stored, Mode 07 pending and Mode 0A permanent fault codes.'**
  String get dtcScanBody;

  /// No description provided for @dtcScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan the vehicle for fault codes'**
  String get dtcScanTitle;

  /// No description provided for @dtcScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get dtcScanning;

  /// The controller's own claim, which can contradict what Mode 03 returned. Keep it attributed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This controller self-reports 1 confirmed fault code.} other{This controller self-reports {count} confirmed fault codes.}}'**
  String dtcSelfReportedCodes(int count);

  /// No description provided for @dtcSelfReportedNoCodes.
  ///
  /// In en, this message translates to:
  /// **'This controller self-reports no confirmed fault codes.'**
  String get dtcSelfReportedNoCodes;

  /// Not 'this vehicle does not provide the category'. NO DATA cannot tell an unimplemented service from a lost, filtered or late reply.
  ///
  /// In en, this message translates to:
  /// **'This category did not answer'**
  String get dtcSilentCategoryHeadline;

  /// Distinct from dtcSilentPermanentDetail on purpose. Telling a driver their 2004 car is too old for pending codes is simply wrong.
  ///
  /// In en, this message translates to:
  /// **'Pending fault codes (Mode 07) did not answer. This ECU may not implement the service, or it may simply not have been read this time — no answer cannot tell the two apart, and must not be taken to mean there are no pending faults. The stored fault-code result is unaffected.'**
  String get dtcSilentPendingDetail;

  /// Mode 07 and Mode 0A are not the same feature and must not share a sentence: pending codes date from 1996, permanent codes from around 2010.
  ///
  /// In en, this message translates to:
  /// **'Permanent fault codes (Mode 0A) did not answer. This category arrived with the OBD-II generation around 2010, so older vehicles do not always support it — but no answer can equally mean it simply was not read this time, and the two cannot be told apart. The stored fault-code result is unaffected.'**
  String get dtcSilentPermanentDetail;

  /// No description provided for @dtcStartScan.
  ///
  /// In en, this message translates to:
  /// **'Start scan'**
  String get dtcStartScan;

  /// Mode 03 is mandatory, so silence here is never ordinary.
  ///
  /// In en, this message translates to:
  /// **'The vehicle did not answer the Mode {mode} query, so whether it has stored fault codes cannot be confirmed. That is not the same thing as having no fault codes.'**
  String dtcStoredSilentDetail(Object mode);

  /// Count of observed codes, including partial reads.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 code} other{{count} codes}}'**
  String dtcTotalCodes(int count);

  /// Two call sites, one sentence: the header subtitle for any other verdict, and the headline of a category that failed to answer. Must never be read as 'no problem'.
  ///
  /// In en, this message translates to:
  /// **'Cannot confirm'**
  String get dtcUnconfirmed;

  /// No description provided for @dtcUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get dtcUnknownError;

  /// A readiness monitor the vehicle reported and this app has no name for. It is still counted as unfinished — not being able to name it is not permission to discount it. Never 'N/A' or 'other'.
  ///
  /// In en, this message translates to:
  /// **'Unknown monitor'**
  String get dtcUnknownMonitor;

  /// Header subtitle for ScanVerdict.completeClean. The qualifier 'that answered' is the whole hedge: this is the line a glance lands on, and it must never read as 'this vehicle has no faults'.
  ///
  /// In en, this message translates to:
  /// **'No fault codes from the controllers that answered'**
  String get dtcVerdictCompleteClean;

  /// ScanVerdict.partialClean. Some categories could not be read, so the verdict is incomplete. Keep it short and distinct from dtcUnconfirmed; never merge the two into one 'unknown'.
  ///
  /// In en, this message translates to:
  /// **'Partially unconfirmed'**
  String get dtcVerdictPartialClean;

  /// Safety copy. 'attempted' is load-bearing: the save can fail, and fieldEventMemoryOnly is what the user sees when it does.
  ///
  /// In en, this message translates to:
  /// **'Press only when the vehicle is fully stopped, by a passenger or by an operator who is parked. Events share one timeline with the raw OBD data, and an immediate save is attempted.'**
  String get fieldEventBody;

  /// No description provided for @fieldEventEngineStarted.
  ///
  /// In en, this message translates to:
  /// **'Engine started'**
  String get fieldEventEngineStarted;

  /// No description provided for @fieldEventHeading.
  ///
  /// In en, this message translates to:
  /// **'Field event markers'**
  String get fieldEventHeading;

  /// No description provided for @fieldEventIgnitionOn.
  ///
  /// In en, this message translates to:
  /// **'Ignition on'**
  String get fieldEventIgnitionOn;

  /// Must not read as saved. The event exists only in memory, so the remedy is immediate and explicit.
  ///
  /// In en, this message translates to:
  /// **'Recorded in this session, but the automatic save failed — export the transcript now.'**
  String get fieldEventMemoryOnly;

  /// Both halves are claims: the event is in the session AND it reached storage.
  ///
  /// In en, this message translates to:
  /// **'Recorded and saved: {marker}'**
  String fieldEventRecorded(String marker);

  /// No description provided for @fieldEventRoadTestStarted.
  ///
  /// In en, this message translates to:
  /// **'Road test started'**
  String get fieldEventRoadTestStarted;

  /// No description provided for @fieldEventThrottleBlip.
  ///
  /// In en, this message translates to:
  /// **'Throttle blip'**
  String get fieldEventThrottleBlip;

  /// No description provided for @fieldEventUnavailable.
  ///
  /// In en, this message translates to:
  /// **'There is no live vehicle connection to record against.'**
  String get fieldEventUnavailable;

  /// Spoken and shown when a dial has no value at all. Not zero, and not unsupported.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get gaugeNoData;

  /// A dial with no value leads with the reason, because that is the whole of what there is to say. {reason} is the footnote already on screen (formula error, bus error, no answer) and each stays distinct.
  ///
  /// In en, this message translates to:
  /// **'No data — {reason}'**
  String gaugeNoDataBecause(String reason);

  /// Screen-reader value for a dial whose number is real and whose age is the qualification. The number stays; the parenthetical says it stopped arriving.
  ///
  /// In en, this message translates to:
  /// **'{reading} (data is stale)'**
  String gaugeReadingStale(String reading);

  /// PidFault.unsupported only: the controller answered, and the answer said unsupported. Never use it for silence - that is telemetryStatusNoAnswer. It names the vehicle on purpose: the app's own refusal to transmit reads completely differently (telemetryStatusUnsafeServiceRefusal), and this tile must not be read as Telltale declining. It shares a square tile about 122dp wide with the availability badge, so anything longer needs re-measuring against test/l10n/dashboard_l10n_test.dart.
  ///
  /// In en, this message translates to:
  /// **'Not supported by this vehicle'**
  String get gaugeUnsupportedByVehicle;

  /// InitNote.aborted. The remaining steps were not attempted, which is not the same as their having failed.
  ///
  /// In en, this message translates to:
  /// **'Stopped after an earlier step failed.'**
  String get handshakeNoteAborted;

  /// InitNote.ecuRefusedSupportQuery. A refusal is an answer: something is on the bus. Distinct from handshakeNoteEcuSilent.
  ///
  /// In en, this message translates to:
  /// **'The ECU refused the support query (negative response).'**
  String get handshakeNoteEcuRefusedSupportQuery;

  /// InitNote.ecuSilent. 0100 is the only step that proves a vehicle is on the bus; every AT command answers happily with the ignition off.
  ///
  /// In en, this message translates to:
  /// **'The ECU did not answer.'**
  String get handshakeNoteEcuSilent;

  /// InitNote.notAcknowledged. The reply printed no error but never said OK either, and 'printed no error' is a much weaker claim than 'answered correctly'.
  ///
  /// In en, this message translates to:
  /// **'The adapter did not acknowledge this command.'**
  String get handshakeNoteNotAcknowledged;

  /// InitNote.notModeOnePositiveReply. Mode 01 is on docs/i18n/do-not-translate.md.
  ///
  /// In en, this message translates to:
  /// **'The reply is not a Mode 01 positive response.'**
  String get handshakeNoteNotModeOnePositiveReply;

  /// InitNote.pidEchoMismatch. Accepting it would build the supported-PID set out of bytes that answer a different question.
  ///
  /// In en, this message translates to:
  /// **'The reply echoes a different PID from the one that was asked for.'**
  String get handshakeNotePidEchoMismatch;

  /// InitNote.supportMaskTooShort. The hex bytes are wire values and are never translated.
  ///
  /// In en, this message translates to:
  /// **'The support reply is too short; 41 00 and four more bytes are required.'**
  String get handshakeNoteSupportMaskTooShort;

  /// InitNote.timedOut. Silence within the window, not a refusal and not a capability claim.
  ///
  /// In en, this message translates to:
  /// **'Timed out.'**
  String get handshakeNoteTimedOut;

  /// No description provided for @handshakeStepAdapterVersion.
  ///
  /// In en, this message translates to:
  /// **'Read the adapter version'**
  String get handshakeStepAdapterVersion;

  /// ATAT1. The app sends AT1 rather than the more aggressive AT2, which shortens the window an ECU has to answer; see docs/protocol-deviations.zh-TW.md.
  ///
  /// In en, this message translates to:
  /// **'Enable adaptive timing, the setting the datasheet recommends'**
  String get handshakeStepAdaptiveTiming;

  /// No description provided for @handshakeStepBatteryVoltage.
  ///
  /// In en, this message translates to:
  /// **'Read the battery voltage'**
  String get handshakeStepBatteryVoltage;

  /// No description provided for @handshakeStepDeviceIdentity.
  ///
  /// In en, this message translates to:
  /// **'Read the device identifier string'**
  String get handshakeStepDeviceIdentity;

  /// ATE0. An echoed command is valid hex that prepends bytes to a reading, which is why this step is critical.
  ///
  /// In en, this message translates to:
  /// **'Turn off command echo'**
  String get handshakeStepEchoOff;

  /// No description provided for @handshakeStepLinefeedsOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off linefeeds'**
  String get handshakeStepLinefeedsOff;

  /// No description provided for @handshakeStepMemoryOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off memory writes'**
  String get handshakeStepMemoryOff;

  /// Stands in when a failed step reported nothing at all about why. Not a claim that the vehicle lacks something — only that this step said nothing.
  ///
  /// In en, this message translates to:
  /// **'no response'**
  String get handshakeStepNoReason;

  /// ATSP0. Nothing downstream works without a protocol, which is why this step is critical.
  ///
  /// In en, this message translates to:
  /// **'Detect the bus protocol automatically'**
  String get handshakeStepProtocolAuto;

  /// No description provided for @handshakeStepProtocolDescription.
  ///
  /// In en, this message translates to:
  /// **'Read the protocol description'**
  String get handshakeStepProtocolDescription;

  /// No description provided for @handshakeStepProtocolNumber.
  ///
  /// In en, this message translates to:
  /// **'Read the protocol number'**
  String get handshakeStepProtocolNumber;

  /// No description provided for @handshakeStepReset.
  ///
  /// In en, this message translates to:
  /// **'Software-reset the adapter'**
  String get handshakeStepReset;

  /// ATST66. The figure is what the command means (0x66 timer units of 4 ms), not a constant the code enforces elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Set the response timeout to about 408 ms'**
  String get handshakeStepResponseTimeout;

  /// No description provided for @handshakeStepSpacesOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off spaces, cutting a third of the traffic'**
  String get handshakeStepSpacesOff;

  /// 0100. The only step that proves a VEHICLE is there: every AT command answers with the ignition off and this one does not. Both halves of the sentence are load-bearing.
  ///
  /// In en, this message translates to:
  /// **'Ask which PIDs the ECU supports, proving a vehicle answered'**
  String get handshakeStepSupportProbe;

  /// No description provided for @languageSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the language. Try again.'**
  String get languageSaveFailed;

  /// Bilingual label for the language picker. Options use self-names.
  ///
  /// In en, this message translates to:
  /// **'Language / 語言'**
  String get languageSectionTitle;

  /// Bottom-navigation and rail destination. On screen on every screen, in a five-tab bar; a label that does not fit is ellipsised by the framework, so keep it short enough to render whole at 360dp.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// Navigation destination for the fault-code screen. 'Fault codes' is the spelled-out term the README and glossary use; DTC stays available as the acronym elsewhere. It measures inside the 72dp a fifth of a 360dp bar allows, so the long form ships.
  ///
  /// In en, this message translates to:
  /// **'Fault codes'**
  String get navDtc;

  /// Navigation destination for the acceleration-timing screen, which times 0 to a target speed. NOT 'Performance': measured in the shipped SpaceGrotesk at 12sp it wants 78.8dp against the 72dp a fifth of a 360dp bar allows, so it would render as 'Performanc…' — and a truncated label is worse than a shorter true one. 'Timing' is what the screen does.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get navPerformance;

  /// Navigation destination for the PID manager. PID is an SAE J1979 term and is not translated in either language.
  ///
  /// In en, this message translates to:
  /// **'PID'**
  String get navPid;

  /// Navigation destination for Settings. Separate from settingsHeadline: a tab label has a width budget a headline does not.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @performanceArm.
  ///
  /// In en, this message translates to:
  /// **'Arm the timer'**
  String get performanceArm;

  /// Load-bearing hedge. Both halves must survive translation: indicative only, AND not equivalent to professional test equipment. The ranges describe vehicles and adapters, not a constant this app enforces, so they stay in the prose.
  ///
  /// In en, this message translates to:
  /// **'Times come from the OBD road-speed signal. Most vehicles read 1–3 km/h high on their own speedometer, and the signal updates only about 10–20 times a second, so a result here is indicative only — not equivalent to professional test equipment.'**
  String get performanceDisclaimer;

  /// Performance screen title. The screen times a run; it never states a vehicle's rated performance.
  ///
  /// In en, this message translates to:
  /// **'Acceleration test'**
  String get performanceHeadline;

  /// PID 010D is an adapter-facing token and stays byte-identical in every language.
  ///
  /// In en, this message translates to:
  /// **'There is no valid road-speed signal right now (PID 010D). The acceleration test cannot time a run without it.'**
  String get performanceNoSpeedSignal;

  /// No description provided for @performanceNotConnectedBody.
  ///
  /// In en, this message translates to:
  /// **'The acceleration test needs live road speed. Connect an adapter, or start the built-in simulator.'**
  String get performanceNotConnectedBody;

  /// No description provided for @performanceNotConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get performanceNotConnectedTitle;

  /// No description provided for @performancePeakSpeed.
  ///
  /// In en, this message translates to:
  /// **'Peak speed'**
  String get performancePeakSpeed;

  /// No description provided for @performanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get performanceReset;

  /// No description provided for @performanceSecondsUnit.
  ///
  /// In en, this message translates to:
  /// **'seconds'**
  String get performanceSecondsUnit;

  /// No description provided for @performanceSpeedGaugeLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get performanceSpeedGaugeLabel;

  /// No description provided for @performanceSpeedTraceHeading.
  ///
  /// In en, this message translates to:
  /// **'Speed trace'**
  String get performanceSpeedTraceHeading;

  /// No description provided for @performanceSplitsHeading.
  ///
  /// In en, this message translates to:
  /// **'Splits'**
  String get performanceSplitsHeading;

  /// An incomplete run whose partial evidence is kept. Must never read as a finished time.
  ///
  /// In en, this message translates to:
  /// **'This run was not completed; below is what was recorded before it stopped'**
  String get performanceStateAborted;

  /// No speed reading at all. Distinct from a reading that says the car is moving — the app cannot tell yet.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a speed signal'**
  String get performanceStateAwaitingSpeedSignal;

  /// {speed} is the live road speed, already formatted by the caller. Units never change with language.
  ///
  /// In en, this message translates to:
  /// **'Come to a complete stop first — now {speed} km/h'**
  String performanceStateAwaitingStandstill(String speed);

  /// {target} is the selected target speed from the screen's own list, never spelled into the sentence.
  ///
  /// In en, this message translates to:
  /// **'Finished 0 → {target} km/h'**
  String performanceStateFinished(int target);

  /// No description provided for @performanceStateIdle.
  ///
  /// In en, this message translates to:
  /// **'Pick a target speed, then start'**
  String get performanceStateIdle;

  /// No description provided for @performanceStateRunning.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get performanceStateRunning;

  /// No description provided for @performanceStateStaged.
  ///
  /// In en, this message translates to:
  /// **'Ready — the clock starts when you move off'**
  String get performanceStateStaged;

  /// Says what the number is: one timed run beginning at rest. Not a manufacturer figure, not a rating.
  ///
  /// In en, this message translates to:
  /// **'A timed run from a standing start to a target speed'**
  String get performanceSubhead;

  /// No description provided for @performanceTargetSpeedHeading.
  ///
  /// In en, this message translates to:
  /// **'Target speed'**
  String get performanceTargetSpeedHeading;

  /// No description provided for @pidActionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get pidActionCancel;

  /// No description provided for @pidActionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pidActionDelete;

  /// No description provided for @pidArrangeBody.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder. The dashboard fills left to right and top to bottom, so whatever is first is seen first.'**
  String get pidArrangeBody;

  /// No description provided for @pidArrangeEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Enable a few in the list first, then come back to order them.'**
  String get pidArrangeEmptyMessage;

  /// No description provided for @pidArrangeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No PID is enabled yet'**
  String get pidArrangeEmptyTitle;

  /// No description provided for @pidBulkActionAddConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Add the {count} confirmed'**
  String pidBulkActionAddConfirmed(int count);

  /// No description provided for @pidBulkActionAllActive.
  ///
  /// In en, this message translates to:
  /// **'All already enabled'**
  String get pidBulkActionAllActive;

  /// No description provided for @pidBulkActionIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Scan data is incomplete'**
  String get pidBulkActionIncomplete;

  /// No description provided for @pidBulkActionLocked.
  ///
  /// In en, this message translates to:
  /// **'Cannot change while recording'**
  String get pidBulkActionLocked;

  /// No description provided for @pidBulkActionPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for scan results'**
  String get pidBulkActionPending;

  /// Nothing was confirmed. Not a claim that the vehicle supports nothing.
  ///
  /// In en, this message translates to:
  /// **'No confirmed supported PIDs'**
  String get pidBulkActionZero;

  /// No description provided for @pidBulkAddCount.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String pidBulkAddCount(int count);

  /// No description provided for @pidBulkAddDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {count} confirmed supported PIDs?'**
  String pidBulkAddDialogTitle(int count);

  /// No description provided for @pidBulkAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {count} confirmed supported PIDs.'**
  String pidBulkAdded(int count);

  /// Both halves are load-bearing: still unconfirmed, AND only positively evidenced items are added.
  ///
  /// In en, this message translates to:
  /// **'{count} support blocks are still unconfirmed — this adds only the items with positive evidence.'**
  String pidBulkUnconfirmedBlocks(int count);

  /// 'may refresh less often' is a hedge; the scheduler makes no promise about a rate.
  ///
  /// In en, this message translates to:
  /// **'Will add {count}. The more PIDs are enabled, the less often each one may refresh.'**
  String pidBulkWillAdd(int count);

  /// No description provided for @pidCapabilityConfirmedCount.
  ///
  /// In en, this message translates to:
  /// **'{confirmed} confirmed'**
  String pidCapabilityConfirmedCount(int confirmed);

  /// No description provided for @pidCapabilityCoverageNone.
  ///
  /// In en, this message translates to:
  /// **'No contiguous coverage established yet'**
  String get pidCapabilityCoverageNone;

  /// {through} is a hex PID number and is never localized.
  ///
  /// In en, this message translates to:
  /// **'Contiguous coverage 01–{through} (reached the end)'**
  String pidCapabilityCoverageThroughEnd(String through);

  /// Unknown beyond that point, not absent beyond it.
  ///
  /// In en, this message translates to:
  /// **'Contiguous coverage 01–{through} (unknown beyond)'**
  String pidCapabilityCoverageThroughUnknown(String through);

  /// Scoped to this attempt. Never 'scan complete', which would read as full coverage.
  ///
  /// In en, this message translates to:
  /// **'This support scan finished'**
  String get pidCapabilityPhaseAttemptFinished;

  /// No description provided for @pidCapabilityPhaseInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The support scan was interrupted'**
  String get pidCapabilityPhaseInterrupted;

  /// No description provided for @pidCapabilityPhaseNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Scan not started'**
  String get pidCapabilityPhaseNotStarted;

  /// No description provided for @pidCapabilityPhaseRunning.
  ///
  /// In en, this message translates to:
  /// **'Confirming what this vehicle supports'**
  String get pidCapabilityPhaseRunning;

  /// Screen-reader summary of the capability panel. {phase} is one of the pidCapabilityPhase* strings.
  ///
  /// In en, this message translates to:
  /// **'Vehicle-supported PIDs. {phase}. {confirmed} confirmed. {unknown} unknown blocks.'**
  String pidCapabilitySemantics(String phase, int confirmed, int unknown);

  /// No description provided for @pidCapabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle-supported PIDs'**
  String get pidCapabilityTitle;

  /// Unknown, never unsupported: these blocks were not read at all.
  ///
  /// In en, this message translates to:
  /// **'{unknown} unknown blocks'**
  String pidCapabilityUnknownBlocks(int unknown);

  /// A refusal that names the reason and the remedy. A generic 'invalid' would be a regression.
  ///
  /// In en, this message translates to:
  /// **'A custom PID already uses this combination ({name}). Use a different mode + PID, header, or name suffix.'**
  String pidEditorCollision(String name);

  /// {name} is the user's own PID name and passes through untranslated.
  ///
  /// In en, this message translates to:
  /// **'The definition for “{name}” is removed, its gauge disappears from the dashboard, and this cannot be undone.'**
  String pidEditorDeleteBody(String name);

  /// No description provided for @pidEditorDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this PID?'**
  String get pidEditorDeleteTitle;

  /// No description provided for @pidEditorDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get pidEditorDiscard;

  /// No description provided for @pidEditorDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'The changes to this PID have not been saved, and leaving loses them.'**
  String get pidEditorDiscardBody;

  /// No description provided for @pidEditorDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get pidEditorDiscardTitle;

  /// {valSyntax} carries the literal VAL{PID} token, which cannot be written inline because ARB reads braces as a placeholder.
  ///
  /// In en, this message translates to:
  /// **'A..N map to the response bytes; SIGNED(), ABS(), LOG10(), {valSyntax} and BARO are available'**
  String pidEditorEquationHelper(String valSyntax);

  /// No description provided for @pidEditorFieldEquation.
  ///
  /// In en, this message translates to:
  /// **'Expression'**
  String get pidEditorFieldEquation;

  /// No description provided for @pidEditorFieldHeader.
  ///
  /// In en, this message translates to:
  /// **'CAN header'**
  String get pidEditorFieldHeader;

  /// No description provided for @pidEditorFieldMax.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get pidEditorFieldMax;

  /// No description provided for @pidEditorFieldMin.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get pidEditorFieldMin;

  /// No description provided for @pidEditorFieldModeAndPid.
  ///
  /// In en, this message translates to:
  /// **'Mode + PID'**
  String get pidEditorFieldModeAndPid;

  /// No description provided for @pidEditorFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get pidEditorFieldName;

  /// No description provided for @pidEditorFieldSample.
  ///
  /// In en, this message translates to:
  /// **'Test response bytes'**
  String get pidEditorFieldSample;

  /// No description provided for @pidEditorFieldShortName.
  ///
  /// In en, this message translates to:
  /// **'Short name (shown on the gauge)'**
  String get pidEditorFieldShortName;

  /// No description provided for @pidEditorFieldUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get pidEditorFieldUnits;

  /// 7E0 is a CAN id and stays byte-identical.
  ///
  /// In en, this message translates to:
  /// **'7E0 = engine'**
  String get pidEditorHeaderHelper;

  /// No description provided for @pidEditorKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get pidEditorKeepEditing;

  /// Mode and PID numbers are never localized.
  ///
  /// In en, this message translates to:
  /// **'For example 010C or 221101'**
  String get pidEditorModeAndPidHelper;

  /// No description provided for @pidEditorSampleHelper.
  ///
  /// In en, this message translates to:
  /// **'Enter hex to preview the result as you type'**
  String get pidEditorSampleHelper;

  /// No description provided for @pidEditorSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get pidEditorSave;

  /// No description provided for @pidEditorSectionFormula.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get pidEditorSectionFormula;

  /// No description provided for @pidEditorSectionIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get pidEditorSectionIdentity;

  /// No description provided for @pidEditorSectionQuery.
  ///
  /// In en, this message translates to:
  /// **'Query'**
  String get pidEditorSectionQuery;

  /// No description provided for @pidEditorSectionRangeAndPriority.
  ///
  /// In en, this message translates to:
  /// **'Gauge range and priority'**
  String get pidEditorSectionRangeAndPriority;

  /// No description provided for @pidEditorTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit PID'**
  String get pidEditorTitleEdit;

  /// No description provided for @pidEditorTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New custom PID'**
  String get pidEditorTitleNew;

  /// No description provided for @pidExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String pidExportFailed(String error);

  /// No description provided for @pidExportNoCustomPids.
  ///
  /// In en, this message translates to:
  /// **'There are no custom PIDs to export.'**
  String get pidExportNoCustomPids;

  /// No description provided for @pidImportNothingToImport.
  ///
  /// In en, this message translates to:
  /// **'No definitions to import.'**
  String get pidImportNothingToImport;

  /// PidImportOutcome snack when every counted row landed and nothing was skipped, replaced, or defaulted. {count} is landed = inserted + replaced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 custom PID.} other{Imported {count} custom PIDs.}}'**
  String pidImportLandedClean(int count);

  /// PidImportOutcome snack when at least one note is present. {notes} is pidListSeparator-joined clauses; never spell the clauses into this sentence.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 item, {notes}.} other{Imported {count} items, {notes}.}}'**
  String pidImportLandedWithNotes(int count, String notes);

  /// No description provided for @pidImportNoteSkippedRows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row had problems and was skipped} other{{count} rows had problems and were skipped}}'**
  String pidImportNoteSkippedRows(int count);

  /// No description provided for @pidImportNoteDefaultedRanges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row used the default gauge range} other{{count} rows used the default gauge range}}'**
  String pidImportNoteDefaultedRanges(int count);

  /// No description provided for @pidImportNoteReplaced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item replaced an existing definition} other{{count} items replaced existing definitions}}'**
  String pidImportNoteReplaced(int count);

  /// No description provided for @pidImportNoteDuplicatesInFile.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row duplicated another row in the file and was skipped} other{{count} rows duplicated another row in the file and were skipped}}'**
  String pidImportNoteDuplicatesInFile(int count);

  /// No description provided for @pidImportPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file picker.'**
  String get pidImportPickerFailed;

  /// No description provided for @pidImportReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the file.'**
  String get pidImportReadFailed;

  /// Separator for an inline list of machine tokens. English uses a comma and a space; Chinese uses the enumeration comma.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get pidListSeparator;

  /// Filter chip label; must stay short enough for a chip.
  ///
  /// In en, this message translates to:
  /// **'Enabled only'**
  String get pidManagerActiveOnly;

  /// No description provided for @pidManagerAdd.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get pidManagerAdd;

  /// No description provided for @pidManagerArrangeDashboard.
  ///
  /// In en, this message translates to:
  /// **'Arrange dashboard'**
  String get pidManagerArrangeDashboard;

  /// Counts come from the active list and the registry; never spell a number into the sentence.
  ///
  /// In en, this message translates to:
  /// **'{active} enabled · {total} available'**
  String pidManagerCounts(int active, int total);

  /// No description provided for @pidManagerExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export custom PIDs'**
  String get pidManagerExportCsv;

  /// Overflow action that shares Torque Pro's eight-column subset, not the lossless Telltale file.
  ///
  /// In en, this message translates to:
  /// **'Export Torque-compatible CSV'**
  String get pidManagerExportTorqueCsv;

  /// Overflow action that shares the labeled human spreadsheet report. Not a PID definition file.
  ///
  /// In en, this message translates to:
  /// **'Export human PID report'**
  String get pidManagerExportHumanReport;

  /// Screen title of the PID manager.
  ///
  /// In en, this message translates to:
  /// **'PID manager'**
  String get pidManagerHeadline;

  /// The CSV column headers themselves are a machine format and are never localized.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get pidManagerImportCsv;

  /// Tooltip on the overflow menu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get pidManagerMoreActions;

  /// No description provided for @pidManagerNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another keyword, or create a custom PID.'**
  String get pidManagerNoMatchMessage;

  /// No description provided for @pidManagerNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching PID'**
  String get pidManagerNoMatchTitle;

  /// No description provided for @pidManagerPowertrainBatteryCatalog.
  ///
  /// In en, this message translates to:
  /// **'Powertrain-battery catalog'**
  String get pidManagerPowertrainBatteryCatalog;

  /// No description provided for @pidManagerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or PID code…'**
  String get pidManagerSearchHint;

  /// No description provided for @pidPickCsvDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a PID definition CSV'**
  String get pidPickCsvDialogTitle;

  /// No description provided for @pidPillCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get pidPillCustom;

  /// Only for a PID the vehicle positively disclaimed. Silence is never this.
  ///
  /// In en, this message translates to:
  /// **'Unsupported'**
  String get pidPillUnsupported;

  /// No description provided for @pidPreviewCannotEvaluate.
  ///
  /// In en, this message translates to:
  /// **'Cannot evaluate'**
  String get pidPreviewCannotEvaluate;

  /// No description provided for @pidPreviewResultLabel.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get pidPreviewResultLabel;

  /// {value} comes from the editor's own stand-in constant; never spell the number into the sentence. An estimate stands in for a measurement here, and the sentence must keep saying so.
  ///
  /// In en, this message translates to:
  /// **'The preview substitutes {value} for {dependencies}; the real value comes from that PID once connected.'**
  String pidPreviewSubstituted(double value, String dependencies);

  /// No description provided for @pidPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get pidPreviewTitle;

  /// No description provided for @pidPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get pidPriorityHigh;

  /// No description provided for @pidPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get pidPriorityLow;

  /// No description provided for @pidPriorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get pidPriorityMedium;

  /// No description provided for @pidPriorityVeryLow.
  ///
  /// In en, this message translates to:
  /// **'Very Low'**
  String get pidPriorityVeryLow;

  /// No description provided for @pidRowEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get pidRowEdit;

  /// Semantics label for the row switch. {name} is user-authored data and passes through untouched.
  ///
  /// In en, this message translates to:
  /// **'Show {name} on the dashboard'**
  String pidRowShowOnDashboard(String name);

  /// Stale, not live. {units} is the definition's own unit text and is never translated.
  ///
  /// In en, this message translates to:
  /// **'{units} · stale'**
  String pidRowStaleUnits(String units);

  /// The per-connection scope is part of the sentence, not a footnote.
  ///
  /// In en, this message translates to:
  /// **'Battery signals for {profile} are on for this connection'**
  String powertrainAuthorizationGranted(String profile);

  /// No description provided for @powertrainAuthorizationRefused.
  ///
  /// In en, this message translates to:
  /// **'Could not enable: {reason}'**
  String powertrainAuthorizationRefused(String reason);

  /// No description provided for @powertrainCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get powertrainCancel;

  /// Both counts are derived from the verified catalog; never spell a number into the copy. {probeable} is every profile the one-shot laboratory may read (community and experimental with commands), not experimental-only. English uses a label form because neither count has a fixed plurality.
  ///
  /// In en, this message translates to:
  /// **'Profiles: {profiles} · One-shot reads: {probeable}'**
  String powertrainCatalogCounts(int profiles, int probeable);

  /// Fail-closed: says what did NOT happen. Never soften to 'try again later'.
  ///
  /// In en, this message translates to:
  /// **'Integrity verification did not pass, so no vehicle data is shown or installed.'**
  String get powertrainCatalogLoadFailedBody;

  /// No description provided for @powertrainCatalogLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline catalog could not load'**
  String get powertrainCatalogLoadFailedTitle;

  /// No description provided for @powertrainCatalogNotVerified.
  ///
  /// In en, this message translates to:
  /// **'The catalog has not passed verification, so nothing can be installed.'**
  String get powertrainCatalogNotVerified;

  /// No description provided for @powertrainCatalogRevalidate.
  ///
  /// In en, this message translates to:
  /// **'Verify again'**
  String get powertrainCatalogRevalidate;

  /// Load-bearing: separates 'a candidate exists' from 'this works on your car'. Mode 22 and Mode 21 stay byte-identical. Never drop the unverified label on installable experimental, and never say Mode 21 can be polled.
  ///
  /// In en, this message translates to:
  /// **'The catalog is wide, but “we found data” is not “your car is supported”. Research-only entries never carry a command. Mode 22 experimental entries may be installed and polled, but every value is labelled unverified; Mode 21 experimental is read once per confirmation.'**
  String get powertrainCatalogScopeNote;

  /// No description provided for @powertrainCatalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search make, model, variant or market…'**
  String get powertrainCatalogSearchHint;

  /// App bar of the vehicle-specific traction-battery catalog.
  ///
  /// In en, this message translates to:
  /// **'Powertrain battery catalog'**
  String get powertrainCatalogTitle;

  /// Mirrors README.md: 'no identifier scan, batch, automatic retry'. The three negations are the promise.
  ///
  /// In en, this message translates to:
  /// **'One command per attempt: no scan, no batch, no automatic retry.'**
  String get powertrainChooseCommandNote;

  /// No description provided for @powertrainChooseCommandTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose one pinned read-only query'**
  String get powertrainChooseCommandTitle;

  /// No description provided for @powertrainClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get powertrainClose;

  /// No description provided for @powertrainConfirmAccept.
  ///
  /// In en, this message translates to:
  /// **'This is the car'**
  String get powertrainConfirmAccept;

  /// Installing makes definitions available; it does not say the car on the wire is that vehicle. The per-connection scope is the point — plugging into a different car must never inherit the grant.
  ///
  /// In en, this message translates to:
  /// **'Installed profile signals are read only after you confirm this car is that model, and the confirmation lasts for this connection alone.'**
  String get powertrainConfirmBody;

  /// No description provided for @powertrainConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm vehicle'**
  String get powertrainConfirmButton;

  /// Carries this project's organising principle into product copy: a plausible wrong number is worse than no number. Never soften 'look plausible and are wrong'.
  ///
  /// In en, this message translates to:
  /// **'Once confirmed, this profile\'s read-only battery queries are polled for the rest of this connection. The wrong profile can produce numbers that look plausible and are wrong — cancel if you are not sure.'**
  String get powertrainConfirmDialogBody;

  /// No description provided for @powertrainConfirmDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm the connected vehicle'**
  String get powertrainConfirmDialogTitle;

  /// No description provided for @powertrainConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle battery signals await confirmation'**
  String get powertrainConfirmTitle;

  /// No description provided for @powertrainConnectFirst.
  ///
  /// In en, this message translates to:
  /// **'Connect first; experimental authorization is never kept across connections.'**
  String get powertrainConnectFirst;

  /// The acceptance was a statement about the vehicle on the wire at prompt time; it cannot carry over.
  ///
  /// In en, this message translates to:
  /// **'The connection changed — confirm the vehicle again for the new connection.'**
  String get powertrainConnectionChanged;

  /// No description provided for @powertrainEnableLabInSettings.
  ///
  /// In en, this message translates to:
  /// **'Turn on the experimental battery laboratory in Settings first.'**
  String get powertrainEnableLabInSettings;

  /// PowertrainProfileEvidence.physicalVehicle: a retained run this project performed. Still bounded to the recorded market, variant, adapter and conditions.
  ///
  /// In en, this message translates to:
  /// **'Project vehicle'**
  String get powertrainEvidencePhysicalVehicle;

  /// PowertrainProfileEvidence.sourceBacked: an external source supports the mapping. NOT evidence produced by Telltale on a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Source data'**
  String get powertrainEvidenceSourceBacked;

  /// PowertrainProfileEvidence.syntheticRig: a deterministic simulator exercised the path. Establishes nothing about a real ECU.
  ///
  /// In en, this message translates to:
  /// **'Synthetic rig'**
  String get powertrainEvidenceSyntheticRig;

  /// Four load-bearing claims: candidate not guarantee; the transcript keeps it locally; nothing is auto-uploaded; nothing is installed or shown on a gauge. Cancelling is safe. Dropping any clause changes what the driver is consenting to.
  ///
  /// In en, this message translates to:
  /// **'This is a candidate read labelled by the source\'s authors, not a manufacturer or cross-model safety guarantee; ELM327 only forwards the command. The raw command and reply stay in the local diagnostic transcript and are not uploaded automatically by this feature; decoded values are never installed as a PID or added to a gauge. Cancelling does not affect ordinary OBD functions.'**
  String get powertrainExperimentalDataDisclosure;

  /// No description provided for @powertrainExperimentalDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'One-shot experimental read-only confirmation'**
  String get powertrainExperimentalDialogTitle;

  /// 'the source knows' is the hedge: the source's identity evidence, not a confirmed match.
  ///
  /// In en, this message translates to:
  /// **'I have checked the market, model and model year the source knows, and I accept the unconfirmed fields'**
  String get powertrainExperimentalIdentityAck;

  /// Safety-critical. Keep both halves: parked, and the value may not apply.
  ///
  /// In en, this message translates to:
  /// **'The vehicle is safely parked; I understand this reads once and the number may still not apply'**
  String get powertrainExperimentalParkedAck;

  /// RX, the CAN responder id and the unit 'bytes' are never translated.
  ///
  /// In en, this message translates to:
  /// **'Accepts RX {responder} only, payload length {bytes} bytes'**
  String powertrainExperimentalWireLine(String responder, int bytes);

  /// Joins the unconfirmed-field names. Chinese uses the enumeration comma U+3001, English a comma and a space; this is why it is a message and not a constant.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get powertrainFieldListSeparator;

  /// No description provided for @powertrainFieldMarket.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get powertrainFieldMarket;

  /// No description provided for @powertrainFieldModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get powertrainFieldModel;

  /// No description provided for @powertrainFieldModelYear.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get powertrainFieldModelYear;

  /// No description provided for @powertrainFieldVariant.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get powertrainFieldVariant;

  /// The 'no powertrain filter' chip. The other chips are the acronyms PHEV, HEV, BEV, MHEV, REEV, FCEV and are never translated.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get powertrainFilterAll;

  /// PowertrainIdentityEvidenceLevel.exact. Evidence about the SOURCE record, not a match with the car in front of the driver.
  ///
  /// In en, this message translates to:
  /// **'direct evidence'**
  String get powertrainIdentityEvidenceExact;

  /// Fills 'Unconfirmed fields:' when every field has evidence. It says the LIST is empty, not that a field is unknown.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get powertrainIdentityEvidenceNone;

  /// PowertrainIdentityEvidenceLevel.sourcePartial. Partial is not confirmed; it must stay distinct from both exact and unknown.
  ///
  /// In en, this message translates to:
  /// **'partial evidence'**
  String get powertrainIdentityEvidenceSourcePartial;

  /// {fields} is a middle-dot list of 'field level' pairs; {unconfirmed} lists the fields the source could not establish, joined by powertrainFieldListSeparator.
  ///
  /// In en, this message translates to:
  /// **'Source identity evidence: {fields}\nUnconfirmed fields: {unconfirmed}'**
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed);

  /// PowertrainIdentityEvidenceLevel.unknown. The source said nothing about this field. Never render as 'not applicable' or 'none'.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get powertrainIdentityEvidenceUnknown;

  /// No description provided for @powertrainInstallButton.
  ///
  /// In en, this message translates to:
  /// **'Install battery signals'**
  String get powertrainInstallButton;

  /// No description provided for @powertrainInstallConfirm.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get powertrainInstallConfirm;

  /// No description provided for @powertrainInstallDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Install this model\'s battery signals'**
  String get powertrainInstallDialogTitle;

  /// PowertrainProfileStatus.community. 'Independently corroborated' is a claim about sources agreeing, never about this vehicle.
  ///
  /// In en, this message translates to:
  /// **'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. The data comes from community sources and has been independently corroborated; it is still not a manufacturer guarantee.'**
  String get powertrainInstallDisclosureCommunity;

  /// PowertrainProfileStatus.experimental. Three separate hedges: experimental, no corroboration requirement, unverified on this vehicle. Dropping any one of them overstates the tier.
  ///
  /// In en, this message translates to:
  /// **'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. This is an experimental decode with no independent-corroboration requirement, unverified on this vehicle, and still not a manufacturer guarantee.'**
  String get powertrainInstallDisclosureExperimental;

  /// PowertrainProfileStatus.ready. Whole sentence, not a shared prefix plus a fragment: English word order will not survive concatenation. The closing 'still not a manufacturer guarantee' is load-bearing in all four variants.
  ///
  /// In en, this message translates to:
  /// **'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. The source data is fuller; it is still not a manufacturer guarantee.'**
  String get powertrainInstallDisclosureReady;

  /// PowertrainProfileStatus.researchOnly. Must never read as installable or supported.
  ///
  /// In en, this message translates to:
  /// **'Installing only adds read-only battery PIDs to PID management. Before any reading starts, every connection asks you to confirm on the dashboard that this car is that model. This entry is for research only and should not be installed.'**
  String get powertrainInstallDisclosureResearchOnly;

  /// PowertrainProfileInstallIssue.catalogShaMissing. Whole sentence, not a frame around the exception message.
  ///
  /// In en, this message translates to:
  /// **'Cannot install: this catalog snapshot has no verified SHA-256, so nothing in it can be trusted.'**
  String get powertrainInstallCatalogShaMissing;

  /// PowertrainProfileInstallIssue.persistFailed.
  ///
  /// In en, this message translates to:
  /// **'Cannot install: the list of installed profiles could not be saved. Try again; nothing was added to PID management.'**
  String get powertrainInstallPersistFailed;

  /// PowertrainProfileInstallIssue.profileNotInCatalog.
  ///
  /// In en, this message translates to:
  /// **'Cannot install: that profile is not in the verified catalog.'**
  String get powertrainInstallProfileNotInCatalog;

  /// PowertrainProfileInstallIssue.profileNotInstallable. Validation detail stays on the exception for diagnostics; the screen must not interpolate it.
  ///
  /// In en, this message translates to:
  /// **'Cannot install: this profile is not in a state that can become live PIDs.'**
  String get powertrainInstallProfileNotInstallable;

  /// PowertrainProfileInstallIssue.yearOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Cannot install: that model year is outside this profile\'s documented year range.'**
  String get powertrainInstallYearOutOfRange;

  /// No description provided for @powertrainInstallIdentityAck.
  ///
  /// In en, this message translates to:
  /// **'My vehicle matches the market, model and model year above'**
  String get powertrainInstallIdentityAck;

  /// No description provided for @powertrainInstalledRemoveButton.
  ///
  /// In en, this message translates to:
  /// **'Installed · remove signals'**
  String get powertrainInstalledRemoveButton;

  /// Installing is not authorizing: the per-connection vehicle confirmation is still required, and the sentence must keep saying so.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Installed 1 signal. Add it to the dashboard from the PID page; every connection needs a vehicle confirmation.} other{Installed {count} signals. Add them to the dashboard from the PID page; every connection needs a vehicle confirmation.}}'**
  String powertrainInstalledSignalsSnack(int count);

  /// No description provided for @powertrainNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try a make or model name, or switch to another powertrain type.'**
  String get powertrainNoMatchBody;

  /// No description provided for @powertrainNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching vehicle'**
  String get powertrainNoMatchTitle;

  /// No description provided for @powertrainNotInstallableInThisRelease.
  ///
  /// In en, this message translates to:
  /// **'Not installable in this release'**
  String get powertrainNotInstallableInThisRelease;

  /// Source names and licence identifiers are identifiers and are never translated.
  ///
  /// In en, this message translates to:
  /// **'Primary source: {name} ({license})'**
  String powertrainPrimarySource(String name, String license);

  /// Names exactly the checks that ran. It is not a statement that the value is correct for this vehicle.
  ///
  /// In en, this message translates to:
  /// **'Passed the responder, echo, exact length, formula and range checks.'**
  String get powertrainProbeChecksPassed;

  /// No description provided for @powertrainProbeConnectForOneShot.
  ///
  /// In en, this message translates to:
  /// **'Connect for a one-shot read-only query'**
  String get powertrainProbeConnectForOneShot;

  /// No description provided for @powertrainProbeConnectToTryOnce.
  ///
  /// In en, this message translates to:
  /// **'Connect to try one read first'**
  String get powertrainProbeConnectToTryOnce;

  /// Says what did NOT happen. An unfinished probe must never read as a failed vehicle.
  ///
  /// In en, this message translates to:
  /// **'The one-shot query did not finish; no value was published or kept.'**
  String get powertrainProbeDidNotFinish;

  /// No description provided for @powertrainProbeEnableLabFirst.
  ///
  /// In en, this message translates to:
  /// **'Turn on the laboratory in Settings first'**
  String get powertrainProbeEnableLabFirst;

  /// No description provided for @powertrainProbeInProgress.
  ///
  /// In en, this message translates to:
  /// **'Reading once…'**
  String get powertrainProbeInProgress;

  /// No description provided for @powertrainProbeNoValuePublished.
  ///
  /// In en, this message translates to:
  /// **'No value was published; a structural or decode error is quarantined until you reconnect.'**
  String get powertrainProbeNoValuePublished;

  /// No description provided for @powertrainProbeOnceButton.
  ///
  /// In en, this message translates to:
  /// **'Read once only'**
  String get powertrainProbeOnceButton;

  /// No description provided for @powertrainProbePassedTitle.
  ///
  /// In en, this message translates to:
  /// **'One-shot query passed'**
  String get powertrainProbePassedTitle;

  /// No description provided for @powertrainProbePickOneRead.
  ///
  /// In en, this message translates to:
  /// **'Pick one command, read once'**
  String get powertrainProbePickOneRead;

  /// Disabled probe button after a structural-mismatch quarantine.
  ///
  /// In en, this message translates to:
  /// **'Reconnect, then try again'**
  String get powertrainProbeReconnectFirst;

  /// No description provided for @powertrainProbeRefusedTitle.
  ///
  /// In en, this message translates to:
  /// **'One-shot query refused'**
  String get powertrainProbeRefusedTitle;

  /// No description provided for @powertrainProbeTryOnceFirst.
  ///
  /// In en, this message translates to:
  /// **'Try one read first'**
  String get powertrainProbeTryOnceFirst;

  /// No description provided for @powertrainProfileNotVerified.
  ///
  /// In en, this message translates to:
  /// **'The profile is not in the verified catalog'**
  String get powertrainProfileNotVerified;

  /// Scoped to this connection, not permanent, and reconnecting is what lifts it. Kept to the pill width at 360dp: 'Quarantined for this connection' overflowed the card header row.
  ///
  /// In en, this message translates to:
  /// **'Quarantined · reconnect'**
  String get powertrainQuarantinedPill;

  /// Refusal identifier PowertrainProbeRefusal.catalogHashInvalid. One whole sentence: this used to be a localized frame around an untranslated one.
  ///
  /// In en, this message translates to:
  /// **'Not authorized: the catalog\'s integrity hash is not valid, so nothing in it can be read.'**
  String get powertrainRefusedCatalogHashInvalid;

  /// Refusal identifier PowertrainProbeRefusal.commandNotInProfile.
  ///
  /// In en, this message translates to:
  /// **'Not authorized: that command is not one of this verified profile\'s own commands.'**
  String get powertrainRefusedCommandNotInProfile;

  /// Refusal identifier PowertrainProbeRefusal.labClosed. Reached only when the laboratory is turned off between the screen's check and the authorization, so it says what changed rather than repeating powertrainEnableLabInSettings.
  ///
  /// In en, this message translates to:
  /// **'The experimental battery laboratory was switched off before this read could be authorized.'**
  String get powertrainRefusedLabClosed;

  /// Refusal identifier PowertrainProbeRefusal.profileFailedValidation. It replaces the validator's own English developer diagnostic, which named a JSON path.
  ///
  /// In en, this message translates to:
  /// **'Not authorized: this profile did not pass catalog validation with the model year you chose.'**
  String get powertrainRefusedProfileFailedValidation;

  /// Refusal identifier PowertrainProbeRefusal.profileNotInCatalog.
  ///
  /// In en, this message translates to:
  /// **'Not authorized: this profile is not in the verified catalog.'**
  String get powertrainRefusedProfileNotInCatalog;

  /// Refusal identifier PowertrainProbeRefusal.profileNotProbeable. The profile is structurally sound; its review tier is what refuses.
  ///
  /// In en, this message translates to:
  /// **'Not authorized: this profile is not one that can be read once experimentally.'**
  String get powertrainRefusedProfileNotProbeable;

  /// Refusal identifier PowertrainProbeRefusal.quarantinedAfterRejectedRead. Which check failed was already shown in the probe result dialog when it happened.
  ///
  /// In en, this message translates to:
  /// **'Quarantined for this connection: an earlier one-shot read did not pass its structural checks. Reconnect before trying again.'**
  String get powertrainRefusedQuarantinedAfterRejectedRead;

  /// Refusal identifier PowertrainProbeRefusal.notConnectedOrNotInForeground. One sentence for both conditions because the engine tests them in one expression and refuses both the same way.
  ///
  /// In en, this message translates to:
  /// **'The one-shot read was not started: nothing is connected, or the app was not in the foreground.'**
  String get powertrainRefusedNotConnectedOrNotInForeground;

  /// Refusal identifier PowertrainProbeRefusal.noLiveAuthorization. Which of the four it was is not knowable at this point; the sentence says so rather than picking one.
  ///
  /// In en, this message translates to:
  /// **'The one-shot read was not started: no single-use authorization is being held. None was given, or it has expired, gone into cooldown, or been quarantined.'**
  String get powertrainRefusedNoLiveAuthorization;

  /// Refusal identifier PowertrainProbeRefusal.discardedAtLifecycleBoundary. It must not read as a failure: a result was deliberately not published, which is the opposite of the sentence this path used to show.
  ///
  /// In en, this message translates to:
  /// **'The connection or the foreground state changed while the one-shot read was running, so its answer was discarded instead of shown. Nothing failed, and nothing was kept.'**
  String get powertrainRefusedDiscardedAtLifecycleBoundary;

  /// Refusal identifier PowertrainProbeRefusal.quarantinedAtAttemptCap. {attemptCap} is PowertrainExperimentalProbeConsents.maxAttemptsPerCommand, never spelled into the copy.
  ///
  /// In en, this message translates to:
  /// **'Quarantined for this connection: the same command has already been tried {attemptCap} times. Reconnect before trying again.'**
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap);

  /// The permanently disabled button on a researchOnly row. It states a refusal, not a temporary unavailability.
  ///
  /// In en, this message translates to:
  /// **'Research only — never queries'**
  String get powertrainResearchOnlyNeverQueries;

  /// Retryable, and says so. Distinct from powertrainCatalogNotVerified, which is not retryable.
  ///
  /// In en, this message translates to:
  /// **'A storage error happened while restoring earlier installs. It has been rescheduled — try again.'**
  String get powertrainRestoreStorageErrorRetry;

  /// No description provided for @powertrainSecondarySource.
  ///
  /// In en, this message translates to:
  /// **'Independent corroboration: {name} ({license})'**
  String powertrainSecondarySource(String name, String license);

  /// Rendered inside a middle-dot separated provenance line. Label form in English so it is correct at any count.
  ///
  /// In en, this message translates to:
  /// **'Signals: {count}'**
  String powertrainSignalCount(int count);

  /// A truncated identifier the reader may paste into a search. Never translated, never reformatted.
  ///
  /// In en, this message translates to:
  /// **'Source file SHA-256: {hash}…'**
  String powertrainSourceSha256(String hash);

  /// PowertrainProfileStatus.community. Cross-corroborated by independent sources, still never driven by this project. Both halves are required. Shortened from 'Community data · unverified', which overflowed the card header at 360dp — a shorter true phrase, not an ellipsis that hides the tier.
  ///
  /// In en, this message translates to:
  /// **'Community · unverified'**
  String get powertrainStatusCommunity;

  /// PowertrainProfileStatus.experimental on a profile that can also be installed.
  ///
  /// In en, this message translates to:
  /// **'Experimental · unverified'**
  String get powertrainStatusExperimental;

  /// PowertrainProfileStatus.experimental on a profile that can only be read once, never installed. Kept short because the pill shares the card header row with the profile name at 360dp; 'Experimental · one-shot read-only' overflowed it. A shorter true phrase, never an ellipsis.
  ///
  /// In en, this message translates to:
  /// **'Experimental · read once'**
  String get powertrainStatusExperimentalProbeOnly;

  /// PowertrainProfileStatus.ready. A claim about the SOURCE, not about the vehicle: it must never read as 'verified on your car'.
  ///
  /// In en, this message translates to:
  /// **'Fuller source data'**
  String get powertrainStatusReady;

  /// PowertrainProfileStatus.researchOnly. Metadata index with no commands. Must never read as installable or supported.
  ///
  /// In en, this message translates to:
  /// **'Research only'**
  String get powertrainStatusResearchOnly;

  /// {name} is the profile display name from the catalog; it is data and is not translated.
  ///
  /// In en, this message translates to:
  /// **'Removed the installed signals for {name}.'**
  String powertrainUninstalledSignalsSnack(String name);

  /// Shown when the profile covers exactly one year, so there is nothing to choose.
  ///
  /// In en, this message translates to:
  /// **'Model year: {year}'**
  String powertrainVehicleYearFixed(int year);

  /// No description provided for @powertrainVehicleYearLabel.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get powertrainVehicleYearLabel;

  /// Commercial disclosure. Every qualifier is regulated copy: 'may pay' never 'will pay', 'not an adapter certification', 'not a purchase guarantee', and the instruction to check the model and NCC number before buying. Shortening any clause is a compliance change, not a style change.
  ///
  /// In en, this message translates to:
  /// **'This is a maintainer affiliate link; a qualifying purchase may pay the maintainer a commission. It is not an adapter certification or a purchase guarantee. Listing contents and hardware revisions can change, so check the full model number and NCC number before buying. You are also free to look for other sellers yourself.'**
  String get recommendedPurchaseDisclosure;

  /// No description provided for @recommendedPurchaseHeading.
  ///
  /// In en, this message translates to:
  /// **'Recommended adapter'**
  String get recommendedPurchaseHeading;

  /// {model} and {approval} are printed on the hardware and never translated.
  ///
  /// In en, this message translates to:
  /// **'Model {model} · NCC {approval}'**
  String recommendedPurchaseModelLine(String model, String approval);

  /// No description provided for @recommendedPurchaseNoAdapterYet.
  ///
  /// In en, this message translates to:
  /// **'No adapter yet? See the recommended one on {store}'**
  String recommendedPurchaseNoAdapterYet(String store);

  /// The panel never pretends a failed launch succeeded.
  ///
  /// In en, this message translates to:
  /// **'Could not open the {store} link'**
  String recommendedPurchaseOpenFailed(String store);

  /// No description provided for @recommendedPurchaseShortDisclosureAction.
  ///
  /// In en, this message translates to:
  /// **'Full disclosure in Settings'**
  String get recommendedPurchaseShortDisclosureAction;

  /// No description provided for @recommendedPurchaseShortDisclosureLead.
  ///
  /// In en, this message translates to:
  /// **'This is an affiliate link, not an adapter certification.'**
  String get recommendedPurchaseShortDisclosureLead;

  /// The storefront's own name. Shopee publishes as 蝦皮 in Taiwan and Shopee elsewhere, so each language gets the name its reader can read.
  ///
  /// In en, this message translates to:
  /// **'Shopee'**
  String get recommendedPurchaseStoreShopee;

  /// No description provided for @recommendedPurchaseViewOnStore.
  ///
  /// In en, this message translates to:
  /// **'View on {store}'**
  String recommendedPurchaseViewOnStore(String store);

  /// Joins the fields of a composed semantics label. Chinese uses the fullwidth comma; English must not, or a screen reader announces a fullwidth character.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get semanticsFieldSeparator;

  /// Distinguishes a self-description mismatch from a wrong reading.
  ///
  /// In en, this message translates to:
  /// **'These are places where the adapter\'s account of itself does not add up, not evidence that it misread the car. The only way to confirm a value is a second independent measurement (see the field guide).'**
  String get settingsAdapterConcernsFooter;

  /// Consistency is not a clean bill of health. Both negations are load-bearing.
  ///
  /// In en, this message translates to:
  /// **'No self-description contradictions found. That only means it is consistent about itself — it is not evidence that the chip is genuine, and not evidence that the numbers it reports are correct. On a clone, the version string is just text somebody chose.'**
  String get settingsAdapterNoContradictions;

  /// No description provided for @settingsAdapterNoVersion.
  ///
  /// In en, this message translates to:
  /// **'(no version reported)'**
  String get settingsAdapterNoVersion;

  /// No description provided for @settingsAdapterSelfReportTitle.
  ///
  /// In en, this message translates to:
  /// **'What the adapter says about itself'**
  String get settingsAdapterSelfReportTitle;

  /// A safety boundary. Three claims must survive translation: reverse-engineered candidates rather than manufacturer documentation; a read-only query can still wake a controller; a decoded number can look plausible and not apply.
  ///
  /// In en, this message translates to:
  /// **'These are reverse-engineered candidate sources, not manufacturer documentation, and not Telltale support for your vehicle. Even a read-only query can wake a controller; a decoded number may look plausible and still not apply.'**
  String get settingsBatteryLabDialogBody;

  /// No description provided for @settingsBatteryLabDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on the battery laboratory'**
  String get settingsBatteryLabDialogTitle;

  /// Off now, possibly back next launch, and per-query consent is unaffected. All three halves are load-bearing.
  ///
  /// In en, this message translates to:
  /// **'The battery laboratory is off for this run, but the setting could not be saved; the next launch may show the laboratory again, and every query still needs its own confirmation.'**
  String get settingsBatteryLabDisableNotSaved;

  /// No description provided for @settingsBatteryLabEnableNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Could not save the battery laboratory setting; it stays off.'**
  String get settingsBatteryLabEnableNotSaved;

  /// No description provided for @settingsBatteryLabEvidenceAck.
  ///
  /// In en, this message translates to:
  /// **'I understand that the source data and the synthetic tests do not prove this applies to my own vehicle'**
  String get settingsBatteryLabEvidenceAck;

  /// The switch reveals the laboratory; it never trusts a vehicle. 'Only reveals' is load-bearing.
  ///
  /// In en, this message translates to:
  /// **'Only reveals one-shot read-only queries whose sources are complete and hash-bound. It does not install PIDs, poll, add gauges, or treat research data as support.'**
  String get settingsBatteryLabSwitchSubtitle;

  /// No description provided for @settingsBatteryLabSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery laboratory (experimental)'**
  String get settingsBatteryLabSwitchTitle;

  /// No description provided for @settingsBatteryLabUnlockReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Unlock one-shot read-only queries only'**
  String get settingsBatteryLabUnlockReadOnly;

  /// States exactly what consent does and does not unlock. Mode 21/22 stay byte-identical. The five refusals are enumerated on purpose.
  ///
  /// In en, this message translates to:
  /// **'I understand this unlocks only one-shot queries at fixed Mode 21/22 addresses from the catalog — not scanning, not a diagnostic session, not security access, not writing, not control'**
  String get settingsBatteryLabWireAck;

  /// No description provided for @settingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// No description provided for @settingsCatalogChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose from the official catalog'**
  String get settingsCatalogChoose;

  /// Says what did NOT happen: no partial application.
  ///
  /// In en, this message translates to:
  /// **'The official offline catalog is damaged or could not be loaded; nothing was applied.'**
  String get settingsCatalogCorrupt;

  /// No description provided for @settingsCatalogNothingApplicable.
  ///
  /// In en, this message translates to:
  /// **'This official configuration has no field that can be applied safely to the current formulas; the existing profile is unchanged.'**
  String get settingsCatalogNothingApplicable;

  /// Scopes the catalog. Must not read as global coverage.
  ///
  /// In en, this message translates to:
  /// **'Official catalogs: U.S. EPA, Taiwan MOEA, Canada NRCan. Each snapshot is that market only, not every brand or year worldwide.'**
  String get settingsCatalogScope;

  /// No description provided for @settingsCatalogVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying the offline catalog…'**
  String get settingsCatalogVerifying;

  /// No description provided for @settingsCatalogChooseMarket.
  ///
  /// In en, this message translates to:
  /// **'Choose which official catalog to browse'**
  String get settingsCatalogChooseMarket;

  /// No description provided for @settingsCatalogMarketTw.
  ///
  /// In en, this message translates to:
  /// **'Taiwan (MOEA Energy Administration)'**
  String get settingsCatalogMarketTw;

  /// No description provided for @settingsCatalogMarketUs.
  ///
  /// In en, this message translates to:
  /// **'United States (EPA)'**
  String get settingsCatalogMarketUs;

  /// Not a U.S. model year. The year is ROC+1911 from the certification date.
  ///
  /// In en, this message translates to:
  /// **'Certification year'**
  String get settingsTwCertificationYear;

  /// No description provided for @settingsTwMake.
  ///
  /// In en, this message translates to:
  /// **'Taiwan make'**
  String get settingsTwMake;

  /// Stops TW/US namesake join and model-year confusion.
  ///
  /// In en, this message translates to:
  /// **'Taiwan-market certification rows for {firstYear}–{lastYear} only. The year is the Energy Administration certification calendar year, not a U.S. model year. A matching make/model string is not an EPA configuration.'**
  String settingsTwPickerScope(int firstYear, int lastYear);

  /// No description provided for @settingsTwPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Official Taiwan vehicle catalog'**
  String get settingsTwPickerTitle;

  /// No description provided for @settingsTwReferenceMassNotCurb.
  ///
  /// In en, this message translates to:
  /// **'Reference vehicle mass is not curb mass and is not applied.'**
  String get settingsTwReferenceMassNotCurb;

  /// No description provided for @settingsTwWillApplyOnly.
  ///
  /// In en, this message translates to:
  /// **'Only {fields} will be applied. Reference mass, VE, Cd, frontal area, Crr and transmission efficiency stay unresolved.'**
  String settingsTwWillApplyOnly(String fields);

  /// No description provided for @settingsClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get settingsClose;

  /// Settings section heading above the current-connection panel.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get settingsConnectionSection;

  /// No description provided for @settingsDiagnosticsSection.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic transcript'**
  String get settingsDiagnosticsSection;

  /// No description provided for @settingsDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get settingsDisconnect;

  /// {percent} comes from Drivetrain.efficiency; never spell it into the sentence.
  ///
  /// In en, this message translates to:
  /// **'Transmission efficiency {percent} %'**
  String settingsDrivetrainEfficiency(int percent);

  /// {count} is the number of fields that survived verification.
  ///
  /// In en, this message translates to:
  /// **'Apply {count} official fields'**
  String settingsEpaApplyFields(int count);

  /// No description provided for @settingsEpaChooseExact.
  ///
  /// In en, this message translates to:
  /// **'Choose an exact configuration'**
  String get settingsEpaChooseExact;

  /// No description provided for @settingsEpaCloseNoFields.
  ///
  /// In en, this message translates to:
  /// **'Close (no fields to apply)'**
  String get settingsEpaCloseNoFields;

  /// Fallback title when a configuration lists no displacement, cylinder count or transmission. The EPA ID is data.
  ///
  /// In en, this message translates to:
  /// **'EPA configuration {epaId}'**
  String settingsEpaConfiguration(int epaId);

  /// No description provided for @settingsEpaCylinders.
  ///
  /// In en, this message translates to:
  /// **'{count} cyl'**
  String settingsEpaCylinders(int count);

  /// No description provided for @settingsEpaDriveUnknown.
  ///
  /// In en, this message translates to:
  /// **'Drive unknown'**
  String get settingsEpaDriveUnknown;

  /// No description provided for @settingsEpaFuelUnknown.
  ///
  /// In en, this message translates to:
  /// **'Fuel unknown'**
  String get settingsEpaFuelUnknown;

  /// EPA 'make' is a manufacturer division, not a brand; both languages keep the EPA qualifier.
  ///
  /// In en, this message translates to:
  /// **'EPA make'**
  String get settingsEpaMake;

  /// No description provided for @settingsEpaModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get settingsEpaModel;

  /// No description provided for @settingsEpaNoConfigurations.
  ///
  /// In en, this message translates to:
  /// **'No configurations available for this model'**
  String get settingsEpaNoConfigurations;

  /// No description provided for @settingsEpaNoSafeFields.
  ///
  /// In en, this message translates to:
  /// **'This configuration has no field that can be applied safely to the current formulas; nothing is guessed.'**
  String get settingsEpaNoSafeFields;

  /// No description provided for @settingsEpaPickInOrder.
  ///
  /// In en, this message translates to:
  /// **'Choose model year, make and model in order'**
  String get settingsEpaPickInOrder;

  /// Both years come from the loaded catalog, never from the prose.
  ///
  /// In en, this message translates to:
  /// **'U.S.-market snapshot configurations for {firstYear}–{lastYear} only. Models that share a name still need the model year, transmission, fuel and EPA ID to tell them apart.'**
  String settingsEpaPickerScope(int firstYear, int lastYear);

  /// No description provided for @settingsEpaPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Official U.S. EPA vehicle catalog'**
  String get settingsEpaPickerTitle;

  /// Names what is NOT applied. VE, Cd and Crr stay as symbols.
  ///
  /// In en, this message translates to:
  /// **'Only {fields} will be applied. Mass, VE, Cd, frontal area, Crr and transmission efficiency stay unresolved.'**
  String settingsEpaWillApplyOnly(String fields);

  /// No description provided for @settingsEpaYear.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get settingsEpaYear;

  /// No description provided for @settingsExperimentalSection.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get settingsExperimentalSection;

  /// No description provided for @settingsFieldDisplacement.
  ///
  /// In en, this message translates to:
  /// **'Displacement'**
  String get settingsFieldDisplacement;

  /// Cd is a symbol, not a word; it stays Cd in both languages.
  ///
  /// In en, this message translates to:
  /// **'Drag coefficient Cd'**
  String get settingsFieldDragCoefficient;

  /// No description provided for @settingsFieldDrivetrain.
  ///
  /// In en, this message translates to:
  /// **'Drivetrain'**
  String get settingsFieldDrivetrain;

  /// No description provided for @settingsFieldFrontalArea.
  ///
  /// In en, this message translates to:
  /// **'Frontal area'**
  String get settingsFieldFrontalArea;

  /// No description provided for @settingsFieldFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get settingsFieldFuel;

  /// No description provided for @settingsFieldMass.
  ///
  /// In en, this message translates to:
  /// **'Mass'**
  String get settingsFieldMass;

  /// No description provided for @settingsFieldMassWithDriver.
  ///
  /// In en, this message translates to:
  /// **'Mass (with driver)'**
  String get settingsFieldMassWithDriver;

  /// Crr is a symbol, not a word; it stays Crr in both languages.
  ///
  /// In en, this message translates to:
  /// **'Rolling resistance Crr'**
  String get settingsFieldRollingResistance;

  /// VE is a symbol, not a word; it stays VE in both languages.
  ///
  /// In en, this message translates to:
  /// **'Volumetric efficiency VE'**
  String get settingsFieldVolumetricEfficiency;

  /// Both values come from the selected FuelType. Units never change with language.
  ///
  /// In en, this message translates to:
  /// **'Air-fuel ratio {afr} · density {density} g/L'**
  String settingsFuelAfrAndDensity(double afr, int density);

  /// No description provided for @settingsFuelAndDrivetrainSection.
  ///
  /// In en, this message translates to:
  /// **'Fuel and drivetrain'**
  String get settingsFuelAndDrivetrainSection;

  /// No description provided for @settingsFuelTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fuel type'**
  String get settingsFuelTypeLabel;

  /// No description provided for @settingsGaugeSkinBody.
  ///
  /// In en, this message translates to:
  /// **'Not just a colour change — each one has a different dial face, needle and motion. All of them work on dark and light backgrounds.'**
  String get settingsGaugeSkinBody;

  /// No description provided for @settingsGaugeSkinTitle.
  ///
  /// In en, this message translates to:
  /// **'Gauge style'**
  String get settingsGaugeSkinTitle;

  /// Button that leaves Settings for the Connect screen.
  ///
  /// In en, this message translates to:
  /// **'Go to Connect'**
  String get settingsGoToConnect;

  /// No description provided for @settingsHeadline.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsHeadline;

  /// applicationLegalese on the bundled licence page.
  ///
  /// In en, this message translates to:
  /// **'Powertrain battery sources, transformations, and reuse terms are bundled with this app.'**
  String get settingsLicenseLegalese;

  /// Joins the label lists this screen builds at runtime. Chinese uses the enumeration comma; English uses a comma and a space.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get settingsListSeparator;

  /// ATI, ATDPN and 0100 are wire commands and must stay byte-identical.
  ///
  /// In en, this message translates to:
  /// **'Send one command straight to the adapter — for example ATI, ATDPN, 0100. It joins the same queue as normal polling and does not jump ahead.'**
  String get settingsManualCommandBody;

  /// No description provided for @settingsManualCommandFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get settingsManualCommandFieldLabel;

  /// The adapter answered, and the answer was empty. Not an error, and not a reading.
  ///
  /// In en, this message translates to:
  /// **'(no response content)'**
  String get settingsManualCommandNoContent;

  /// No description provided for @settingsManualCommandSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get settingsManualCommandSend;

  /// No description provided for @settingsManualCommandTitle.
  ///
  /// In en, this message translates to:
  /// **'Manual command'**
  String get settingsManualCommandTitle;

  /// No description provided for @settingsNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsNotConnected;

  /// No description provided for @settingsOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source and data licences'**
  String get settingsOpenSourceLicenses;

  /// No description provided for @settingsProfileConfirmAfterConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect to confirm this vehicle'**
  String get settingsProfileConfirmAfterConnect;

  /// No description provided for @settingsProfileConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm this vehicle for this connection'**
  String get settingsProfileConfirmButton;

  /// No description provided for @settingsProfileConfirmedButton.
  ///
  /// In en, this message translates to:
  /// **'Confirmed for this connection'**
  String get settingsProfileConfirmedButton;

  /// No description provided for @settingsProfileConfirmedDetail.
  ///
  /// In en, this message translates to:
  /// **'The profile is confirmed for this connection. Changing any value, or reconnecting, means confirming again.'**
  String get settingsProfileConfirmedDetail;

  /// 'estimated' is load-bearing: these numbers are never measured.
  ///
  /// In en, this message translates to:
  /// **'Horsepower, torque and fuel use are estimated from these parameters; the closer they are to the actual vehicle, the more the estimates mean.'**
  String get settingsProfileEstimatesIntro;

  /// VE stays VE in both languages.
  ///
  /// In en, this message translates to:
  /// **'A brand name or a VIN alone does not establish mass, drag, VE or transmission efficiency.'**
  String get settingsProfileNameProvesNothing;

  /// Measured and estimated are two different things and must stay two different words.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed on this connection. Measured OBD readings are still shown, but values estimated from mass, VE and drag are not.'**
  String get settingsProfileUnconfirmedConnectedDetail;

  /// No description provided for @settingsProfileUnconfirmedDisconnectedDetail.
  ///
  /// In en, this message translates to:
  /// **'Connect to this vehicle before confirming. Confirmation expires on every reconnect, so one car\'s profile is never applied to the next.'**
  String get settingsProfileUnconfirmedDisconnectedDetail;

  /// No description provided for @settingsProvenanceNoneExact.
  ///
  /// In en, this message translates to:
  /// **'No field has been resolved exactly to this vehicle; generic, hand-entered and older source values all still need confirming.'**
  String get settingsProvenanceNoneExact;

  /// The enumeration is the claim: only these fields are exact.
  ///
  /// In en, this message translates to:
  /// **'Fields with an exact official source: {fields}. Every other field still needs confirming one by one.'**
  String settingsProvenanceOnlyExact(String fields);

  /// Counts by VehicleFieldOrigin. A generic default is not a measurement.
  ///
  /// In en, this message translates to:
  /// **'Provenance: official or manufacturer {official} / {total} fields · user entered {user} / {total} · generic default {generic} / {total} · scientific model {scientific} / {total}'**
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  );

  /// Publisher names are data and pass through untranslated.
  ///
  /// In en, this message translates to:
  /// **'Sources: {publishers}'**
  String settingsProvenancePublishers(String publishers);

  /// Every count is derived from the profile's own field map. The five states are distinct and must not be merged.
  ///
  /// In en, this message translates to:
  /// **'Resolution: official exact {exact} / {total} fields · confirmed this session {sessionConfirmed} / {total} · unresolved {unresolved} / {total} · ambiguous {ambiguous} / {total} · conflicting {conflict} / {total}'**
  String settingsProvenanceResolution(
    int exact,
    int sessionConfirmed,
    int unresolved,
    int ambiguous,
    int conflict,
    int total,
  );

  /// SAE J1979, ELM327, the file name and the Torque product names stay byte-identical.
  ///
  /// In en, this message translates to:
  /// **'This app\'s OBD2 implementation follows public standards including SAE J1979 and the ELM327 datasheet; every formula and AT command that affects hardware behaviour is cross-verified, and the results are recorded in docs/protocol-deviations.zh-TW.md. This app is not affiliated with Torque or Torque Pro.'**
  String get settingsStandardsFooter;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get settingsThemeSystem;

  /// No description provided for @settingsVehicleProfileSection.
  ///
  /// In en, this message translates to:
  /// **'Vehicle profile'**
  String get settingsVehicleProfileSection;

  /// No description provided for @settingsVinConflict.
  ///
  /// In en, this message translates to:
  /// **'VIN conflict'**
  String get settingsVinConflict;

  /// Discarded, not 'one was picked'.
  ///
  /// In en, this message translates to:
  /// **'Controllers reported different VINs, so the vehicle identity cannot be confirmed; every candidate was discarded.'**
  String get settingsVinConflictDetail;

  /// Not read is not unavailable. Must stay distinct from settingsVinUnavailable.
  ///
  /// In en, this message translates to:
  /// **'VIN not read yet'**
  String get settingsVinNotRead;

  /// The privacy half — the transcript may still hold the VIN — must survive.
  ///
  /// In en, this message translates to:
  /// **'Mode 09 VIN can be read from the vehicle now; the identity is kept only for this connection. The raw diagnostic transcript may still contain the VIN.'**
  String get settingsVinNotReadConnectedDetail;

  /// No description provided for @settingsVinNotReadDisconnectedDetail.
  ///
  /// In en, this message translates to:
  /// **'Once connected, the VIN the vehicle reports about itself can be read; the identity does not carry into the next connection. The raw diagnostic transcript may still contain the VIN.'**
  String get settingsVinNotReadDisconnectedDetail;

  /// No description provided for @settingsVinRead.
  ///
  /// In en, this message translates to:
  /// **'Read VIN'**
  String get settingsVinRead;

  /// No description provided for @settingsVinReading.
  ///
  /// In en, this message translates to:
  /// **'Reading…'**
  String get settingsVinReading;

  /// Self-reported is not verified. Never let this read as a confirmed profile.
  ///
  /// In en, this message translates to:
  /// **'A VIN is what the vehicle reports about itself; it does not verify the model\'s specifications. The identity does not cross connections; the diagnostic transcript may still contain the VIN.'**
  String get settingsVinReportedDetail;

  /// Must not read as a vehicle-reported VIN.
  ///
  /// In en, this message translates to:
  /// **'Simulator-reported VIN'**
  String get settingsVinSimulatorReported;

  /// No description provided for @settingsVinUnavailable.
  ///
  /// In en, this message translates to:
  /// **'VIN unavailable'**
  String get settingsVinUnavailable;

  /// Three innocent explanations plus the refusal to guess. Do not compress.
  ///
  /// In en, this message translates to:
  /// **'The vehicle may not offer one, the reply may have been incomplete, or it was not read on this connection; nothing is guessed and no characters are filled in.'**
  String get settingsVinUnavailableDetail;

  /// No description provided for @settingsVinVehicleReported.
  ///
  /// In en, this message translates to:
  /// **'Vehicle-reported VIN'**
  String get settingsVinVehicleReported;

  /// Retryable startup failure title. Distinct from startupChecking (in-progress) and startupRestartRequired (must quit).
  ///
  /// In en, this message translates to:
  /// **'Cannot finish startup checks'**
  String get startupCannotComplete;

  /// No description provided for @startupChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking local share cache and telemetry records'**
  String get startupChecking;

  /// No description provided for @startupRestartHint.
  ///
  /// In en, this message translates to:
  /// **'Local share cache or telemetry records could not be confirmed. Fully quit and reopen Telltale so the wrong file is not overwritten, deleted, or shared.'**
  String get startupRestartHint;

  /// No description provided for @startupRestartRequired.
  ///
  /// In en, this message translates to:
  /// **'Restart required to continue safely'**
  String get startupRestartRequired;

  /// No description provided for @startupRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get startupRetry;

  /// No description provided for @startupRetryHint.
  ///
  /// In en, this message translates to:
  /// **'Keep Telltale in the foreground, then retry after other file work finishes. Recording, replay, export and delete stay closed until startup completes.'**
  String get startupRetryHint;

  /// No description provided for @telemetryArtifactRestartRequired.
  ///
  /// In en, this message translates to:
  /// **'The state of local file work cannot be confirmed. Quit Telltale completely and reopen it before continuing'**
  String get telemetryArtifactRestartRequired;

  /// No description provided for @telemetryBlockedByRecorder.
  ///
  /// In en, this message translates to:
  /// **'Stop and save the recording first'**
  String get telemetryBlockedByRecorder;

  /// No description provided for @telemetryCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get telemetryCancel;

  /// The app refuses to guess which file is the real one. 'neither was chosen' must survive translation: picking one silently is the failure this reports.
  ///
  /// In en, this message translates to:
  /// **'A finished and an unfinished file share this id — neither was chosen'**
  String get telemetryDamagedCollision;

  /// Damaged, not empty. It is never replayed or exported.
  ///
  /// In en, this message translates to:
  /// **'The recording is damaged and cannot be read safely'**
  String get telemetryDamagedCorrupt;

  /// Filesystem modification time, not a recording timestamp — the file is unreadable, so it has none.
  ///
  /// In en, this message translates to:
  /// **'File time {time}'**
  String telemetryDamagedFileTime(String time);

  /// No description provided for @telemetryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get telemetryDelete;

  /// No description provided for @telemetryDeleteDamagedBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes {id} (file time {time}). It cannot be undone.'**
  String telemetryDeleteDamagedBody(String id, String time);

  /// No description provided for @telemetryDeleteDamagedTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this damaged recording?'**
  String get telemetryDeleteDamagedTitle;

  /// No description provided for @telemetryDeleteDamagedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete damaged recording'**
  String get telemetryDeleteDamagedTooltip;

  /// Says the delete did not complete, never that it failed harmlessly.
  ///
  /// In en, this message translates to:
  /// **'Delete did not finish: {reason}'**
  String telemetryDeleteFailed(String reason);

  /// No description provided for @telemetryDeleteNeedsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Confirm this delete first'**
  String get telemetryDeleteNeedsConfirmation;

  /// No description provided for @telemetryDeleteSessionBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the recording from {time}. It cannot be undone.'**
  String telemetryDeleteSessionBody(String time);

  /// No description provided for @telemetryDeleteSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this local recording?'**
  String get telemetryDeleteSessionTitle;

  /// The figures came from Telltale's own simulator, not from a vehicle. Must stay unmistakable.
  ///
  /// In en, this message translates to:
  /// **'Built-in simulator data'**
  String get telemetryDemoData;

  /// No description provided for @telemetryDismissNotice.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get telemetryDismissNotice;

  /// No description provided for @telemetryEndedByBackground.
  ///
  /// In en, this message translates to:
  /// **'Stopped when Telltale went to the background'**
  String get telemetryEndedByBackground;

  /// No description provided for @telemetryEndedByConfigurationChanged.
  ///
  /// In en, this message translates to:
  /// **'The PID selection changed'**
  String get telemetryEndedByConfigurationChanged;

  /// No description provided for @telemetryEndedByDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Stopped when the connection dropped'**
  String get telemetryEndedByDisconnect;

  /// {minutes} comes from telemetryRecorderDurationLimit; never spell the number in the copy.
  ///
  /// In en, this message translates to:
  /// **'Reached the {minutes}-minute limit'**
  String telemetryEndedByDurationLimit(int minutes);

  /// No description provided for @telemetryEndedByLibrarySizeLimit.
  ///
  /// In en, this message translates to:
  /// **'Local recording storage is full'**
  String get telemetryEndedByLibrarySizeLimit;

  /// No description provided for @telemetryEndedByRecoveredAfterInterruption.
  ///
  /// In en, this message translates to:
  /// **'Recovered after the last interruption'**
  String get telemetryEndedByRecoveredAfterInterruption;

  /// No description provided for @telemetryEndedBySessionReplacement.
  ///
  /// In en, this message translates to:
  /// **'The connection session was replaced'**
  String get telemetryEndedBySessionReplacement;

  /// No description provided for @telemetryEndedBySessionSizeLimit.
  ///
  /// In en, this message translates to:
  /// **'This recording reached its size limit'**
  String get telemetryEndedBySessionSizeLimit;

  /// No description provided for @telemetryEndedByStorageBackpressure.
  ///
  /// In en, this message translates to:
  /// **'Storage could not keep up'**
  String get telemetryEndedByStorageBackpressure;

  /// No description provided for @telemetryEndedByStorageFailure.
  ///
  /// In en, this message translates to:
  /// **'Saving failed'**
  String get telemetryEndedByStorageFailure;

  /// No description provided for @telemetryEndedByUser.
  ///
  /// In en, this message translates to:
  /// **'Stopped by you'**
  String get telemetryEndedByUser;

  /// No description provided for @telemetryExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get telemetryExport;

  /// No description provided for @telemetryExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get telemetryExportCsv;

  /// No description provided for @telemetryExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export did not finish: {reason}'**
  String telemetryExportFailed(String reason);

  /// No description provided for @telemetryExportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get telemetryExportJson;

  /// No description provided for @telemetryExportSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Export a local recording'**
  String get telemetryExportSheetTitle;

  /// Breaks in the recorded stream. A gap is missing data, never a zero reading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 gap} other{{count} gaps}}'**
  String telemetryGapCount(int count);

  /// No description provided for @telemetryHistoryEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved group — replay and export offline} other{{count} saved groups — replay and export offline}}'**
  String telemetryHistoryEntrySubtitle(int count);

  /// {limit} is TelemetryQuota.libraryByteLimit in MiB. MiB is a unit and is not translated.
  ///
  /// In en, this message translates to:
  /// **'{used}/{limit} MiB'**
  String telemetryLibraryBytes(String used, int limit);

  /// {limit} is TelemetryQuota.groupLimit.
  ///
  /// In en, this message translates to:
  /// **'{groups}/{limit} groups'**
  String telemetryLibraryGroupCount(int groups, int limit);

  /// Groups the index found but did not list. Not a claim that they are unreadable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more group not shown} other{{count} more groups not shown}}'**
  String telemetryLibraryOmitted(int count);

  /// Screen-reader form of the two quota chips. Both limits come from TelemetryQuota, never from the prose.
  ///
  /// In en, this message translates to:
  /// **'Local storage: {groups} of {groupLimit} groups, {used} of {byteLimit} MiB'**
  String telemetryLibraryQuotaSemantics(
    int groups,
    int groupLimit,
    String used,
    int byteLimit,
  );

  /// No live link right now. Distinct from a controller refusing a PID and from silence on the bus.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get telemetryNotConnected;

  /// Sampled, not the full recording. The exported file keeps every event; this preview does not.
  ///
  /// In en, this message translates to:
  /// **'Offline sampled replay'**
  String get telemetryOfflineSampledReplay;

  /// No description provided for @telemetryOpenHistory.
  ///
  /// In en, this message translates to:
  /// **'Open local recordings'**
  String get telemetryOpenHistory;

  /// No description provided for @telemetryPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get telemetryPause;

  /// No description provided for @telemetryPendingOwnerRecovery.
  ///
  /// In en, this message translates to:
  /// **'This process still holds the operation. If it stays here, quit Telltale completely and reopen it'**
  String get telemetryPendingOwnerRecovery;

  /// Joins two phrases inside one screen-reader label. The separator is punctuation and differs by language; folding the list through this keeps it out of the Dart.
  ///
  /// In en, this message translates to:
  /// **'{first}. {second}'**
  String telemetryPhraseJoin(String first, String second);

  /// No description provided for @telemetryPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get telemetryPlay;

  /// {laneLimit} is maximumTelemetryTrendLanes, {activeCount} the enabled PID count. 'estimated' must never read as 'measured': these two columns are computed from vehicle assumptions the app cannot verify.
  ///
  /// In en, this message translates to:
  /// **'Records only the OBD signals you have enabled — no location, VIN, or account data. Trends show at most {laneLimit} signals; a recording keeps all {activeCount} enabled signals and adds estimated horsepower and estimated fuel rate, which rest on the vehicle assumptions.'**
  String telemetryRecorderDisclosure(int laneLimit, int activeCount);

  /// The recorder is running and nothing has arrived. Distinct from preparing (not started) and from recording (values are landing).
  ///
  /// In en, this message translates to:
  /// **'Recording — no values yet'**
  String get telemetryRecorderPhaseAwaitingValues;

  /// No description provided for @telemetryRecorderPhaseCompleted.
  ///
  /// In en, this message translates to:
  /// **'Recording saved'**
  String get telemetryRecorderPhaseCompleted;

  /// No description provided for @telemetryRecorderPhaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving the recording failed'**
  String get telemetryRecorderPhaseFailed;

  /// Shared by the recorder panel and the shell strip.
  ///
  /// In en, this message translates to:
  /// **'Saving the recording'**
  String get telemetryRecorderPhaseFinalizing;

  /// Idle title. Foreground-only is a property of the recorder, not a suggestion.
  ///
  /// In en, this message translates to:
  /// **'Foreground local recording'**
  String get telemetryRecorderPhaseIdle;

  /// Shared by the recorder panel and the shell strip — one key, so the two surfaces cannot disagree about the phase.
  ///
  /// In en, this message translates to:
  /// **'Preparing to record'**
  String get telemetryRecorderPhasePreparing;

  /// No description provided for @telemetryRecorderPhaseRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get telemetryRecorderPhaseRecording;

  /// {duration} is the elapsed clock, already formatted.
  ///
  /// In en, this message translates to:
  /// **'Recording {duration}'**
  String telemetryRecorderStripRecording(String duration);

  /// Only files that held no valid value were removed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unfinished file with no valid values was cleaned up} other{{count} unfinished files with no valid values were cleaned up}}'**
  String telemetryRecoveryCleaned(int count);

  /// Left unchanged, not repaired and not deleted. The app never edits a file it cannot read.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 damaged or conflicting file was left unchanged} other{{count} damaged or conflicting files were left unchanged}}'**
  String telemetryRecoveryDamaged(int count);

  /// Both halves are load-bearing: never used, and deletable only under the safety gate.
  ///
  /// In en, this message translates to:
  /// **'Damaged content is never used for replay or export, and can only be deleted by hand while it is safe to do so.'**
  String get telemetryRecoveryDamagedNote;

  /// Sealed as they were found. Nothing was reconstructed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 interrupted recording was safely sealed} other{{count} interrupted recordings were safely sealed}}'**
  String telemetryRecoveryInstalled(int count);

  /// The check finished. It does not claim damaged data was repaired.
  ///
  /// In en, this message translates to:
  /// **'Startup check of the recordings finished'**
  String get telemetryRecoveryTitle;

  /// No description provided for @telemetryReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get telemetryReload;

  /// Discontinuities in this lane. The line is not drawn across them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 break} other{{count} breaks}}'**
  String telemetryReplayBreakCount(int count);

  /// No description provided for @telemetryReplayLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the recording'**
  String get telemetryReplayLoadFailed;

  /// No description provided for @telemetryReplayPositionSemantics.
  ///
  /// In en, this message translates to:
  /// **'Replay position {percent}%'**
  String telemetryReplayPositionSemantics(int percent);

  /// Points kept by the downsampler for this lane's preview, not values recorded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sampled point} other{{count} sampled points}}'**
  String telemetryReplaySampleCount(int count);

  /// No description provided for @telemetryReplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Recording replay'**
  String get telemetryReplayTitle;

  /// Two possibilities, both stated. Not 'empty'.
  ///
  /// In en, this message translates to:
  /// **'The recording is damaged or cannot be read'**
  String get telemetryReplayUnreadable;

  /// No description provided for @telemetryRestartToRepairSave.
  ///
  /// In en, this message translates to:
  /// **'Saving did not finish — restart Telltale to repair the recordings'**
  String get telemetryRestartToRepairSave;

  /// Also the startOutcome for restartRequired; one sentence, one key.
  ///
  /// In en, this message translates to:
  /// **'Startup cleanup did not finish — restart Telltale to repair the recordings'**
  String get telemetryRestartToRepairStartup;

  /// No description provided for @telemetryReturnToTrends.
  ///
  /// In en, this message translates to:
  /// **'Back to trends'**
  String get telemetryReturnToTrends;

  /// The figures came from a verification rig, not from a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Test rig data'**
  String get telemetryRigData;

  /// Joins two complete sentences. Chinese uses the ideographic full stop, so the separator cannot be hard-coded.
  ///
  /// In en, this message translates to:
  /// **'{first}. {second}'**
  String telemetrySentenceJoin(String first, String second);

  /// No description provided for @telemetrySessionsDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged recording files'**
  String get telemetrySessionsDamaged;

  /// No description provided for @telemetrySessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local recordings yet\nConnect, then start recording'**
  String get telemetrySessionsEmpty;

  /// No description provided for @telemetrySessionsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load — retry'**
  String get telemetrySessionsLoadFailed;

  /// No description provided for @telemetrySessionsReplayable.
  ///
  /// In en, this message translates to:
  /// **'Recordings you can replay'**
  String get telemetrySessionsReplayable;

  /// Title of the saved-recordings screen and of the entry that opens it.
  ///
  /// In en, this message translates to:
  /// **'Local recordings'**
  String get telemetrySessionsTitle;

  /// Number of recorded signals in one session.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 signal} other{{count} signals}}'**
  String telemetrySignalCount(int count);

  /// No description provided for @telemetryStartBusy.
  ///
  /// In en, this message translates to:
  /// **'Another recording or file operation has not finished'**
  String get telemetryStartBusy;

  /// No description provided for @telemetryStartCannotCreateFile.
  ///
  /// In en, this message translates to:
  /// **'Could not create the recording file'**
  String get telemetryStartCannotCreateFile;

  /// No description provided for @telemetryStartInvalidConfiguration.
  ///
  /// In en, this message translates to:
  /// **'This PID selection cannot be recorded safely — check the definitions'**
  String get telemetryStartInvalidConfiguration;

  /// No description provided for @telemetryStartInvalidatedBackground.
  ///
  /// In en, this message translates to:
  /// **'Telltale went to the background — no recording started'**
  String get telemetryStartInvalidatedBackground;

  /// No description provided for @telemetryStartInvalidatedDisconnect.
  ///
  /// In en, this message translates to:
  /// **'The connection dropped — no recording started'**
  String get telemetryStartInvalidatedDisconnect;

  /// No description provided for @telemetryStartInvalidatedSessionReplacement.
  ///
  /// In en, this message translates to:
  /// **'The connection session was replaced — no recording started'**
  String get telemetryStartInvalidatedSessionReplacement;

  /// No description provided for @telemetryStartLibraryByteLimit.
  ///
  /// In en, this message translates to:
  /// **'Not enough local storage for a recording — export or delete some first'**
  String get telemetryStartLibraryByteLimit;

  /// {limit} comes from TelemetryQuota.groupLimit.
  ///
  /// In en, this message translates to:
  /// **'Local recordings reached the limit of {limit} — export or delete some first'**
  String telemetryStartLibraryGroupLimit(int limit);

  /// No description provided for @telemetryStartMoving.
  ///
  /// In en, this message translates to:
  /// **'Park the vehicle first'**
  String get telemetryStartMoving;

  /// No description provided for @telemetryStartNeedsActivePid.
  ///
  /// In en, this message translates to:
  /// **'Enable at least one PID first'**
  String get telemetryStartNeedsActivePid;

  /// No description provided for @telemetryStartNeedsConnection.
  ///
  /// In en, this message translates to:
  /// **'Connect before starting a recording'**
  String get telemetryStartNeedsConnection;

  /// No description provided for @telemetryStartNeedsForeground.
  ///
  /// In en, this message translates to:
  /// **'Bring Telltale to the foreground before starting a recording'**
  String get telemetryStartNeedsForeground;

  /// No description provided for @telemetryStartRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording started'**
  String get telemetryStartRecording;

  /// No description provided for @telemetryStartRecordingButton.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get telemetryStartRecordingButton;

  /// Refuses on unknown speed. Absence of a speed reading is not evidence of a parked car.
  ///
  /// In en, this message translates to:
  /// **'Cannot confirm the vehicle is stopped — disconnect first'**
  String get telemetryStartSpeedUnknown;

  /// Refers to DerivedEstimates.maxLiveSignals. 'estimated' must never read as 'measured'.
  ///
  /// In en, this message translates to:
  /// **'Recording keeps the estimated-power and estimated-fuel columns — turn some PIDs off first'**
  String get telemetryStartTooManyPids;

  /// No description provided for @telemetryStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get telemetryStarting;

  /// No description provided for @telemetryStatusBusError.
  ///
  /// In en, this message translates to:
  /// **'Bus error'**
  String get telemetryStatusBusError;

  /// Status events (no answer, unsupported, bus error) stored beside the values.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 status} other{{count} statuses}}'**
  String telemetryStatusCount(int count);

  /// No description provided for @telemetryStatusFormulaError.
  ///
  /// In en, this message translates to:
  /// **'Formula error'**
  String get telemetryStatusFormulaError;

  /// No description provided for @telemetryStatusHeaderMismatch.
  ///
  /// In en, this message translates to:
  /// **'Header does not match this bus'**
  String get telemetryStatusHeaderMismatch;

  /// Silence, not a refusal. Must never read as unsupported.
  ///
  /// In en, this message translates to:
  /// **'No answer — will retry'**
  String get telemetryStatusNoAnswer;

  /// A live reading that has stopped updating. Not an error and not a fresh value.
  ///
  /// In en, this message translates to:
  /// **'Data is stale'**
  String get telemetryStatusStale;

  /// The app refused to transmit. Says what did NOT happen.
  ///
  /// In en, this message translates to:
  /// **'Not a read-only query — nothing was sent'**
  String get telemetryStatusUnsafeServiceRefusal;

  /// Distinct from no answer: the ECU replied, and the reply said unsupported.
  ///
  /// In en, this message translates to:
  /// **'The controller answered that it does not support this'**
  String get telemetryStatusUnsupported;

  /// The button. Distinct from telemetryBlockedByRecorder, which is the refusal that names this action.
  ///
  /// In en, this message translates to:
  /// **'Stop and save'**
  String get telemetryStopAndSave;

  /// Values the recorder actually wrote. Not the number of samples attempted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 valid value} other{{count} valid values}}'**
  String telemetryValueCount(int count);

  /// No description provided for @transcriptDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get transcriptDelete;

  /// No description provided for @transcriptDeleteBusy.
  ///
  /// In en, this message translates to:
  /// **'Another file operation has not finished.'**
  String get transcriptDeleteBusy;

  /// No description provided for @transcriptDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the previous connection\'s transcript.'**
  String get transcriptDeleteFailed;

  /// A refusal, not advice.
  ///
  /// In en, this message translates to:
  /// **'The current speed or connection state does not allow deleting the transcript.'**
  String get transcriptDeleteRefusedBySafety;

  /// No description provided for @transcriptExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get transcriptExport;

  /// No description provided for @transcriptExportButton.
  ///
  /// In en, this message translates to:
  /// **'Export transcript'**
  String get transcriptExportButton;

  /// The middle-omitted disclosure is load-bearing: a truncated transcript must announce its truncation.
  ///
  /// In en, this message translates to:
  /// **'This connection keeps the opening handshake and the most recent raw traffic; if a long connection drops the middle, the file says so. When something will not read on the car, exporting the transcript and bringing it back is worth far more than one message on screen.'**
  String get transcriptExportExplanation;

  /// No description provided for @transcriptExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String transcriptExportFailed(String error);

  /// No description provided for @transcriptExportWithHex.
  ///
  /// In en, this message translates to:
  /// **'With hex'**
  String get transcriptExportWithHex;

  /// No description provided for @transcriptNothingToExport.
  ///
  /// In en, this message translates to:
  /// **'There is no transcript to export.'**
  String get transcriptNothingToExport;

  /// No description provided for @transcriptRecoveredBody.
  ///
  /// In en, this message translates to:
  /// **'Left at {timestamp}, {size}. It survived the system killing Telltale or the phone losing power.'**
  String transcriptRecoveredBody(String timestamp, String size);

  /// Refuses to export or delete bytes that are no longer the ones on screen.
  ///
  /// In en, this message translates to:
  /// **'The previous connection\'s transcript has changed — check it again.'**
  String get transcriptRecoveredChanged;

  /// Previous connection, not this one. Somebody looking at a working car must not mistake it for the log they are about to make.
  ///
  /// In en, this message translates to:
  /// **'Transcript from the previous connection'**
  String get transcriptRecoveredTitle;

  /// Below a kilobyte the exact byte count is shown, because a failed handshake is a few hundred bytes and '0 KB' reads as empty.
  ///
  /// In en, this message translates to:
  /// **'{bytes, plural, =1{1 byte} other{{bytes} bytes}}'**
  String transcriptSizeBytes(int bytes);

  /// No description provided for @trendAxisNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get trendAxisNow;

  /// No description provided for @trendChooseSignals.
  ///
  /// In en, this message translates to:
  /// **'Choose signals'**
  String get trendChooseSignals;

  /// The lane is connected and no status is outstanding. Never shown for a stale or unanswered reading.
  ///
  /// In en, this message translates to:
  /// **'Live data'**
  String get trendLiveData;

  /// No description provided for @trendNoSignalsBody.
  ///
  /// In en, this message translates to:
  /// **'Enable the signals you want to watch on the PID page first.'**
  String get trendNoSignalsBody;

  /// No description provided for @trendNoSignalsTitle.
  ///
  /// In en, this message translates to:
  /// **'No trend signals available'**
  String get trendNoSignalsTitle;

  /// No description provided for @trendNoUnits.
  ///
  /// In en, this message translates to:
  /// **'No units'**
  String get trendNoUnits;

  /// {limit} comes from maximumTelemetryTrendLanes; never spell the number in the copy.
  ///
  /// In en, this message translates to:
  /// **'Compare up to {limit} signals. This does not change which PIDs are polled.'**
  String trendPickSignalsBody(int limit);

  /// No description provided for @trendPickSignalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose trend signals'**
  String get trendPickSignalsTitle;

  /// Delete-button tooltip on a signal chip. {name} is a PID name and is not translated here.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String trendRemoveSignal(String name);

  /// Says what did not happen. The chart still shows the selection for this session.
  ///
  /// In en, this message translates to:
  /// **'Could not save the trend display selection'**
  String get trendSelectionSaveFailed;

  /// {limit} comes from maximumTelemetryTrendLanes.
  ///
  /// In en, this message translates to:
  /// **'Choose at most {limit}. This only changes the chart, not PID polling or a recording in progress.'**
  String trendSheetBody(int limit);

  /// Confirm button. Both numbers come from the code: the current selection and maximumTelemetryTrendLanes.
  ///
  /// In en, this message translates to:
  /// **'Done · {selected}/{limit}'**
  String trendSheetDone(int selected, int limit);

  /// No description provided for @trendSignalNoLongerActive.
  ///
  /// In en, this message translates to:
  /// **'One of those signals is no longer in the PID watch list'**
  String get trendSignalNoLongerActive;

  /// No description provided for @trendSignalsHeading.
  ///
  /// In en, this message translates to:
  /// **'Trend signals'**
  String get trendSignalsHeading;

  /// {limit} comes from maximumTelemetryTrendLanes.
  ///
  /// In en, this message translates to:
  /// **'Choose at most {limit}'**
  String trendTooManySelected(int limit);

  /// Screen-reader only. {seconds} comes from telemetryTrendWindow.
  ///
  /// In en, this message translates to:
  /// **'Showing the last {seconds} seconds'**
  String trendWindowSemantics(int seconds);

  /// No description provided for @wearBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get wearBack;

  /// The 12V battery reading on the watch numbers grid. Not the powertrain battery, which has its own page.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get wearBatteryVoltageLabel;

  /// No description provided for @wearBleAdapters.
  ///
  /// In en, this message translates to:
  /// **'BLE adapters'**
  String get wearBleAdapters;

  /// No description provided for @wearCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wearCancel;

  /// No description provided for @wearConfirmVehicle.
  ///
  /// In en, this message translates to:
  /// **'Confirm vehicle'**
  String get wearConfirmVehicle;

  /// Affirms the identity shown above it. Must stay short enough for a watch dialog action.
  ///
  /// In en, this message translates to:
  /// **'Yes, this car'**
  String get wearConfirmVehicleAccept;

  /// Load-bearing: read-only, and the plausible-but-wrong-number warning. Neither may be dropped for length.
  ///
  /// In en, this message translates to:
  /// **'Once confirmed, the read-only battery queries for this model are polled for the rest of this connection. The wrong model can return a plausible but wrong number — cancel if you are not sure.'**
  String get wearConfirmVehicleBody;

  /// {adapter} is the device name the adapter advertised, or its id when the name is empty. Passed through, never translated.
  ///
  /// In en, this message translates to:
  /// **'Could not connect: {adapter}'**
  String wearConnectFailed(String adapter);

  /// No description provided for @wearConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get wearConnecting;

  /// Wear connect button for the built-in simulator. Kept short for a 454px round face.
  ///
  /// In en, this message translates to:
  /// **'Demo simulator'**
  String get wearDemoSimulator;

  /// No description provided for @wearDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get wearDisconnect;

  /// No description provided for @wearDisconnectQuestion.
  ///
  /// In en, this message translates to:
  /// **'Disconnect?'**
  String get wearDisconnectQuestion;

  /// Nothing answered the scan. Not a claim that no adapter exists.
  ///
  /// In en, this message translates to:
  /// **'No devices found'**
  String get wearNoDevicesFound;

  /// No description provided for @wearPermissionBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get wearPermissionBluetooth;

  /// No description provided for @wearPermissionLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get wearPermissionLocation;

  /// Shares a row with wearBack on a 227dp-wide watch face; keep it to one short word.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get wearScanAgain;

  /// No description provided for @wearScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Scan failed — try again'**
  String get wearScanFailed;

  /// {permission} is wearPermissionBluetooth or wearPermissionLocation.
  ///
  /// In en, this message translates to:
  /// **'Scanning needs {permission} permission'**
  String wearScanPermissionNeeded(String permission);

  /// A refusal the app cannot re-ask for. States the only remedy.
  ///
  /// In en, this message translates to:
  /// **'{permission} permission is permanently denied — turn it on in system settings, then try again'**
  String wearScanPermissionPermanentlyDenied(String permission);

  /// No description provided for @wearScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get wearScanning;

  /// Screen-reader state for the trend card: answers whether a recording is running, and therefore also covers completed and failed. Distinct from telemetryRecorderPhaseIdle, which is the recorder panel's section title and names what the recorder is rather than what it is doing.
  ///
  /// In en, this message translates to:
  /// **'Not recording'**
  String get telemetryRecorderNotRecording;

  /// Fault-code class read from Mode 03. One of three classes that must stay three distinguishable things; never merge with pending or permanent.
  ///
  /// In en, this message translates to:
  /// **'Stored'**
  String get dtcKindStored;

  /// Fault-code class read from Mode 07. A fault seen once that has not yet been confirmed — it is not a confirmed fault and must not read like one.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get dtcKindPending;

  /// Fault-code class read from Mode 0A. Must never read as something the Clear button can remove.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get dtcKindPermanent;

  /// Explanation under the Mode 03 group header. Keep "usually": a stored code does not guarantee the lamp is lit.
  ///
  /// In en, this message translates to:
  /// **'A confirmed fault; the dashboard fault lamp is usually lit.'**
  String get dtcKindStoredExplanation;

  /// Explanation under the Mode 07 group header. "Detected once" and "has not reached the threshold" are both load-bearing — this is not yet a confirmed fault.
  ///
  /// In en, this message translates to:
  /// **'Detected once, and has not yet reached the confirmation threshold.'**
  String get dtcKindPendingExplanation;

  /// Explanation under the Mode 0A group header. Both halves are load-bearing: a scan tool cannot clear it, and the ECU clears it itself only after it has confirmed the repair. A translation that lets this read as clearable sends somebody to an inspection they cannot pass.
  ///
  /// In en, this message translates to:
  /// **'Cannot be cleared with a scan tool. The ECU clears it itself, and only once it has confirmed the repair.'**
  String get dtcKindPermanentExplanation;

  /// The system a DTC belongs to, read off its letter. P. The letter itself is never translated.
  ///
  /// In en, this message translates to:
  /// **'Powertrain'**
  String get dtcSystemPowertrain;

  /// The system a DTC belongs to, read off its letter. C.
  ///
  /// In en, this message translates to:
  /// **'Chassis'**
  String get dtcSystemChassis;

  /// The system a DTC belongs to, read off its letter. B.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get dtcSystemBody;

  /// The system a DTC belongs to, read off its letter. U.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get dtcSystemNetwork;

  /// SAE J2012 subsystem for the P00xx block. That block covers both areas, so the label names both rather than picking one.
  ///
  /// In en, this message translates to:
  /// **'Fuel and air metering, and auxiliary emission controls'**
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions;

  /// No description provided for @dtcSubsystemFuelAirMetering.
  ///
  /// In en, this message translates to:
  /// **'Fuel and air metering'**
  String get dtcSubsystemFuelAirMetering;

  /// No description provided for @dtcSubsystemFuelAirMeteringInjectorCircuit.
  ///
  /// In en, this message translates to:
  /// **'Fuel and air metering (injector circuit)'**
  String get dtcSubsystemFuelAirMeteringInjectorCircuit;

  /// No description provided for @dtcSubsystemIgnitionOrMisfire.
  ///
  /// In en, this message translates to:
  /// **'Ignition system or misfire'**
  String get dtcSubsystemIgnitionOrMisfire;

  /// No description provided for @dtcSubsystemAuxiliaryEmissionControls.
  ///
  /// In en, this message translates to:
  /// **'Auxiliary emission controls'**
  String get dtcSubsystemAuxiliaryEmissionControls;

  /// No description provided for @dtcSubsystemSpeedAndIdleControl.
  ///
  /// In en, this message translates to:
  /// **'Vehicle speed control and idle control system'**
  String get dtcSubsystemSpeedAndIdleControl;

  /// No description provided for @dtcSubsystemComputerOutputCircuit.
  ///
  /// In en, this message translates to:
  /// **'Computer output circuit'**
  String get dtcSubsystemComputerOutputCircuit;

  /// No description provided for @dtcSubsystemTransmission.
  ///
  /// In en, this message translates to:
  /// **'Transmission'**
  String get dtcSubsystemTransmission;

  /// SAE J2012 subsystem for the P09xx block, published as "control modules, input and output signals". Do not add a transmission clause: an earlier wording invented one.
  ///
  /// In en, this message translates to:
  /// **'Control modules, input and output signals'**
  String get dtcSubsystemControlModuleSignals;

  /// No description provided for @dtcDescriptionB0001.
  ///
  /// In en, this message translates to:
  /// **'Driver airbag deployment control fault'**
  String get dtcDescriptionB0001;

  /// No description provided for @dtcDescriptionP0011.
  ///
  /// In en, this message translates to:
  /// **'Camshaft position A — timing over-advanced or system performance (Bank 1)'**
  String get dtcDescriptionP0011;

  /// No description provided for @dtcDescriptionP0014.
  ///
  /// In en, this message translates to:
  /// **'Camshaft position B — timing over-advanced or system performance (Bank 1)'**
  String get dtcDescriptionP0014;

  /// No description provided for @dtcDescriptionP0016.
  ///
  /// In en, this message translates to:
  /// **'Crankshaft position – camshaft position correlation (Bank 1 Sensor A)'**
  String get dtcDescriptionP0016;

  /// No description provided for @dtcDescriptionP0087.
  ///
  /// In en, this message translates to:
  /// **'Fuel rail/system pressure too low'**
  String get dtcDescriptionP0087;

  /// No description provided for @dtcDescriptionP0088.
  ///
  /// In en, this message translates to:
  /// **'Fuel rail/system pressure too high'**
  String get dtcDescriptionP0088;

  /// No description provided for @dtcDescriptionP0100.
  ///
  /// In en, this message translates to:
  /// **'Mass air flow (MAF) sensor circuit malfunction'**
  String get dtcDescriptionP0100;

  /// No description provided for @dtcDescriptionP0101.
  ///
  /// In en, this message translates to:
  /// **'Mass air flow sensor range/performance problem'**
  String get dtcDescriptionP0101;

  /// No description provided for @dtcDescriptionP0102.
  ///
  /// In en, this message translates to:
  /// **'Mass air flow sensor circuit low input'**
  String get dtcDescriptionP0102;

  /// No description provided for @dtcDescriptionP0103.
  ///
  /// In en, this message translates to:
  /// **'Mass air flow sensor circuit high input'**
  String get dtcDescriptionP0103;

  /// No description provided for @dtcDescriptionP0105.
  ///
  /// In en, this message translates to:
  /// **'Manifold absolute pressure/barometric pressure sensor circuit malfunction'**
  String get dtcDescriptionP0105;

  /// No description provided for @dtcDescriptionP0106.
  ///
  /// In en, this message translates to:
  /// **'Manifold absolute pressure sensor range/performance problem'**
  String get dtcDescriptionP0106;

  /// No description provided for @dtcDescriptionP0107.
  ///
  /// In en, this message translates to:
  /// **'Manifold absolute pressure sensor circuit low input'**
  String get dtcDescriptionP0107;

  /// No description provided for @dtcDescriptionP0108.
  ///
  /// In en, this message translates to:
  /// **'Manifold absolute pressure sensor circuit high input'**
  String get dtcDescriptionP0108;

  /// No description provided for @dtcDescriptionP0110.
  ///
  /// In en, this message translates to:
  /// **'Intake air temperature sensor circuit malfunction'**
  String get dtcDescriptionP0110;

  /// No description provided for @dtcDescriptionP0111.
  ///
  /// In en, this message translates to:
  /// **'Intake air temperature sensor range/performance problem'**
  String get dtcDescriptionP0111;

  /// No description provided for @dtcDescriptionP0112.
  ///
  /// In en, this message translates to:
  /// **'Intake air temperature sensor circuit low input'**
  String get dtcDescriptionP0112;

  /// No description provided for @dtcDescriptionP0113.
  ///
  /// In en, this message translates to:
  /// **'Intake air temperature sensor circuit high input'**
  String get dtcDescriptionP0113;

  /// No description provided for @dtcDescriptionP0115.
  ///
  /// In en, this message translates to:
  /// **'Engine coolant temperature sensor circuit malfunction'**
  String get dtcDescriptionP0115;

  /// No description provided for @dtcDescriptionP0116.
  ///
  /// In en, this message translates to:
  /// **'Engine coolant temperature sensor range/performance problem'**
  String get dtcDescriptionP0116;

  /// No description provided for @dtcDescriptionP0117.
  ///
  /// In en, this message translates to:
  /// **'Engine coolant temperature sensor circuit low input'**
  String get dtcDescriptionP0117;

  /// No description provided for @dtcDescriptionP0118.
  ///
  /// In en, this message translates to:
  /// **'Engine coolant temperature sensor circuit high input'**
  String get dtcDescriptionP0118;

  /// No description provided for @dtcDescriptionP0120.
  ///
  /// In en, this message translates to:
  /// **'Throttle position sensor circuit malfunction'**
  String get dtcDescriptionP0120;

  /// No description provided for @dtcDescriptionP0121.
  ///
  /// In en, this message translates to:
  /// **'Throttle position sensor range/performance problem'**
  String get dtcDescriptionP0121;

  /// No description provided for @dtcDescriptionP0122.
  ///
  /// In en, this message translates to:
  /// **'Throttle position sensor circuit low input'**
  String get dtcDescriptionP0122;

  /// No description provided for @dtcDescriptionP0123.
  ///
  /// In en, this message translates to:
  /// **'Throttle position sensor circuit high input'**
  String get dtcDescriptionP0123;

  /// No description provided for @dtcDescriptionP0125.
  ///
  /// In en, this message translates to:
  /// **'Insufficient coolant temperature for closed-loop fuel control'**
  String get dtcDescriptionP0125;

  /// No description provided for @dtcDescriptionP0128.
  ///
  /// In en, this message translates to:
  /// **'Coolant temperature below thermostat regulating temperature'**
  String get dtcDescriptionP0128;

  /// No description provided for @dtcDescriptionP0130.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit malfunction (Bank 1 Sensor 1)'**
  String get dtcDescriptionP0130;

  /// No description provided for @dtcDescriptionP0131.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit low voltage (Bank 1 Sensor 1)'**
  String get dtcDescriptionP0131;

  /// No description provided for @dtcDescriptionP0132.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit high voltage (Bank 1 Sensor 1)'**
  String get dtcDescriptionP0132;

  /// No description provided for @dtcDescriptionP0133.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit slow response (Bank 1 Sensor 1)'**
  String get dtcDescriptionP0133;

  /// No description provided for @dtcDescriptionP0134.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit no activity detected (Bank 1 Sensor 1)'**
  String get dtcDescriptionP0134;

  /// No description provided for @dtcDescriptionP0135.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor heater circuit malfunction (Bank 1 Sensor 1)'**
  String get dtcDescriptionP0135;

  /// No description provided for @dtcDescriptionP0136.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit malfunction (Bank 1 Sensor 2)'**
  String get dtcDescriptionP0136;

  /// No description provided for @dtcDescriptionP0137.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit low voltage (Bank 1 Sensor 2)'**
  String get dtcDescriptionP0137;

  /// No description provided for @dtcDescriptionP0138.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit high voltage (Bank 1 Sensor 2)'**
  String get dtcDescriptionP0138;

  /// No description provided for @dtcDescriptionP0140.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit no activity detected (Bank 1 Sensor 2)'**
  String get dtcDescriptionP0140;

  /// No description provided for @dtcDescriptionP0141.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor heater circuit malfunction (Bank 1 Sensor 2)'**
  String get dtcDescriptionP0141;

  /// No description provided for @dtcDescriptionP0150.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit malfunction (Bank 2 Sensor 1)'**
  String get dtcDescriptionP0150;

  /// No description provided for @dtcDescriptionP0155.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor heater circuit malfunction (Bank 2 Sensor 1)'**
  String get dtcDescriptionP0155;

  /// No description provided for @dtcDescriptionP0156.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor circuit malfunction (Bank 2 Sensor 2)'**
  String get dtcDescriptionP0156;

  /// No description provided for @dtcDescriptionP0161.
  ///
  /// In en, this message translates to:
  /// **'Oxygen sensor heater circuit malfunction (Bank 2 Sensor 2)'**
  String get dtcDescriptionP0161;

  /// No description provided for @dtcDescriptionP0170.
  ///
  /// In en, this message translates to:
  /// **'Fuel trim malfunction (Bank 1)'**
  String get dtcDescriptionP0170;

  /// No description provided for @dtcDescriptionP0171.
  ///
  /// In en, this message translates to:
  /// **'System too lean (Bank 1)'**
  String get dtcDescriptionP0171;

  /// No description provided for @dtcDescriptionP0172.
  ///
  /// In en, this message translates to:
  /// **'System too rich (Bank 1)'**
  String get dtcDescriptionP0172;

  /// No description provided for @dtcDescriptionP0173.
  ///
  /// In en, this message translates to:
  /// **'Fuel trim malfunction (Bank 2)'**
  String get dtcDescriptionP0173;

  /// No description provided for @dtcDescriptionP0174.
  ///
  /// In en, this message translates to:
  /// **'System too lean (Bank 2)'**
  String get dtcDescriptionP0174;

  /// No description provided for @dtcDescriptionP0175.
  ///
  /// In en, this message translates to:
  /// **'System too rich (Bank 2)'**
  String get dtcDescriptionP0175;

  /// No description provided for @dtcDescriptionP0190.
  ///
  /// In en, this message translates to:
  /// **'Fuel rail pressure sensor circuit malfunction'**
  String get dtcDescriptionP0190;

  /// No description provided for @dtcDescriptionP0201.
  ///
  /// In en, this message translates to:
  /// **'Injector circuit malfunction or open — cylinder 1'**
  String get dtcDescriptionP0201;

  /// No description provided for @dtcDescriptionP0202.
  ///
  /// In en, this message translates to:
  /// **'Injector circuit malfunction or open — cylinder 2'**
  String get dtcDescriptionP0202;

  /// No description provided for @dtcDescriptionP0203.
  ///
  /// In en, this message translates to:
  /// **'Injector circuit malfunction or open — cylinder 3'**
  String get dtcDescriptionP0203;

  /// No description provided for @dtcDescriptionP0204.
  ///
  /// In en, this message translates to:
  /// **'Injector circuit malfunction or open — cylinder 4'**
  String get dtcDescriptionP0204;

  /// No description provided for @dtcDescriptionP0217.
  ///
  /// In en, this message translates to:
  /// **'Engine over-temperature condition'**
  String get dtcDescriptionP0217;

  /// No description provided for @dtcDescriptionP0221.
  ///
  /// In en, this message translates to:
  /// **'Throttle/pedal position sensor B range/performance problem'**
  String get dtcDescriptionP0221;

  /// No description provided for @dtcDescriptionP0222.
  ///
  /// In en, this message translates to:
  /// **'Throttle/pedal position sensor B circuit low input'**
  String get dtcDescriptionP0222;

  /// No description provided for @dtcDescriptionP0223.
  ///
  /// In en, this message translates to:
  /// **'Throttle/pedal position sensor B circuit high input'**
  String get dtcDescriptionP0223;

  /// No description provided for @dtcDescriptionP0234.
  ///
  /// In en, this message translates to:
  /// **'Turbocharger/supercharger overboost condition'**
  String get dtcDescriptionP0234;

  /// No description provided for @dtcDescriptionP0299.
  ///
  /// In en, this message translates to:
  /// **'Turbocharger/supercharger A underboost condition'**
  String get dtcDescriptionP0299;

  /// No description provided for @dtcDescriptionP0300.
  ///
  /// In en, this message translates to:
  /// **'Random or multiple cylinder misfire detected'**
  String get dtcDescriptionP0300;

  /// No description provided for @dtcDescriptionP0301.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 1 misfire detected'**
  String get dtcDescriptionP0301;

  /// No description provided for @dtcDescriptionP0302.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 2 misfire detected'**
  String get dtcDescriptionP0302;

  /// No description provided for @dtcDescriptionP0303.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 3 misfire detected'**
  String get dtcDescriptionP0303;

  /// No description provided for @dtcDescriptionP0304.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 4 misfire detected'**
  String get dtcDescriptionP0304;

  /// No description provided for @dtcDescriptionP0305.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 5 misfire detected'**
  String get dtcDescriptionP0305;

  /// No description provided for @dtcDescriptionP0306.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 6 misfire detected'**
  String get dtcDescriptionP0306;

  /// No description provided for @dtcDescriptionP0307.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 7 misfire detected'**
  String get dtcDescriptionP0307;

  /// No description provided for @dtcDescriptionP0308.
  ///
  /// In en, this message translates to:
  /// **'Cylinder 8 misfire detected'**
  String get dtcDescriptionP0308;

  /// No description provided for @dtcDescriptionP0316.
  ///
  /// In en, this message translates to:
  /// **'Misfire detected immediately after startup'**
  String get dtcDescriptionP0316;

  /// No description provided for @dtcDescriptionP0325.
  ///
  /// In en, this message translates to:
  /// **'Knock sensor circuit malfunction (Bank 1)'**
  String get dtcDescriptionP0325;

  /// No description provided for @dtcDescriptionP0326.
  ///
  /// In en, this message translates to:
  /// **'Knock sensor range/performance problem (Bank 1)'**
  String get dtcDescriptionP0326;

  /// No description provided for @dtcDescriptionP0327.
  ///
  /// In en, this message translates to:
  /// **'Knock sensor circuit low input (Bank 1)'**
  String get dtcDescriptionP0327;

  /// No description provided for @dtcDescriptionP0328.
  ///
  /// In en, this message translates to:
  /// **'Knock sensor circuit high input (Bank 1)'**
  String get dtcDescriptionP0328;

  /// No description provided for @dtcDescriptionP0330.
  ///
  /// In en, this message translates to:
  /// **'Knock sensor circuit malfunction (Bank 2)'**
  String get dtcDescriptionP0330;

  /// No description provided for @dtcDescriptionP0335.
  ///
  /// In en, this message translates to:
  /// **'Crankshaft position sensor circuit malfunction'**
  String get dtcDescriptionP0335;

  /// No description provided for @dtcDescriptionP0336.
  ///
  /// In en, this message translates to:
  /// **'Crankshaft position sensor range/performance problem'**
  String get dtcDescriptionP0336;

  /// No description provided for @dtcDescriptionP0340.
  ///
  /// In en, this message translates to:
  /// **'Camshaft position sensor circuit malfunction'**
  String get dtcDescriptionP0340;

  /// No description provided for @dtcDescriptionP0341.
  ///
  /// In en, this message translates to:
  /// **'Camshaft position sensor range/performance problem'**
  String get dtcDescriptionP0341;

  /// No description provided for @dtcDescriptionP0351.
  ///
  /// In en, this message translates to:
  /// **'Ignition coil A primary/secondary circuit malfunction'**
  String get dtcDescriptionP0351;

  /// No description provided for @dtcDescriptionP0352.
  ///
  /// In en, this message translates to:
  /// **'Ignition coil B primary/secondary circuit malfunction'**
  String get dtcDescriptionP0352;

  /// No description provided for @dtcDescriptionP0353.
  ///
  /// In en, this message translates to:
  /// **'Ignition coil C primary/secondary circuit malfunction'**
  String get dtcDescriptionP0353;

  /// No description provided for @dtcDescriptionP0354.
  ///
  /// In en, this message translates to:
  /// **'Ignition coil D primary/secondary circuit malfunction'**
  String get dtcDescriptionP0354;

  /// No description provided for @dtcDescriptionP0355.
  ///
  /// In en, this message translates to:
  /// **'Ignition coil E primary/secondary circuit malfunction'**
  String get dtcDescriptionP0355;

  /// No description provided for @dtcDescriptionP0356.
  ///
  /// In en, this message translates to:
  /// **'Ignition coil F primary/secondary circuit malfunction'**
  String get dtcDescriptionP0356;

  /// No description provided for @dtcDescriptionP0400.
  ///
  /// In en, this message translates to:
  /// **'Exhaust gas recirculation (EGR) flow malfunction'**
  String get dtcDescriptionP0400;

  /// No description provided for @dtcDescriptionP0401.
  ///
  /// In en, this message translates to:
  /// **'Exhaust gas recirculation (EGR) flow insufficient'**
  String get dtcDescriptionP0401;

  /// No description provided for @dtcDescriptionP0402.
  ///
  /// In en, this message translates to:
  /// **'Exhaust gas recirculation (EGR) flow excessive'**
  String get dtcDescriptionP0402;

  /// No description provided for @dtcDescriptionP0403.
  ///
  /// In en, this message translates to:
  /// **'Exhaust gas recirculation (EGR) control circuit malfunction'**
  String get dtcDescriptionP0403;

  /// No description provided for @dtcDescriptionP0404.
  ///
  /// In en, this message translates to:
  /// **'Exhaust gas recirculation (EGR) control circuit range/performance problem'**
  String get dtcDescriptionP0404;

  /// No description provided for @dtcDescriptionP0410.
  ///
  /// In en, this message translates to:
  /// **'Secondary air injection system malfunction'**
  String get dtcDescriptionP0410;

  /// Secondary air injection, NOT evaporative emissions. The most-reposted fault-code table on the web has P0411 and P0441 the wrong way round; copying it sends somebody to check a fuel cap while an air pump fails.
  ///
  /// In en, this message translates to:
  /// **'Secondary air injection system incorrect flow detected'**
  String get dtcDescriptionP0411;

  /// No description provided for @dtcDescriptionP0412.
  ///
  /// In en, this message translates to:
  /// **'Secondary air injection system switching valve A circuit malfunction'**
  String get dtcDescriptionP0412;

  /// No description provided for @dtcDescriptionP0420.
  ///
  /// In en, this message translates to:
  /// **'Catalyst system efficiency below threshold (Bank 1)'**
  String get dtcDescriptionP0420;

  /// No description provided for @dtcDescriptionP0430.
  ///
  /// In en, this message translates to:
  /// **'Catalyst system efficiency below threshold (Bank 2)'**
  String get dtcDescriptionP0430;

  /// No description provided for @dtcDescriptionP0440.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission control system malfunction'**
  String get dtcDescriptionP0440;

  /// Evaporative emissions, NOT secondary air injection. See the note on dtcDescriptionP0411.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system incorrect purge flow'**
  String get dtcDescriptionP0441;

  /// No description provided for @dtcDescriptionP0442.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system leak detected (small leak)'**
  String get dtcDescriptionP0442;

  /// No description provided for @dtcDescriptionP0443.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system purge control valve circuit malfunction'**
  String get dtcDescriptionP0443;

  /// No description provided for @dtcDescriptionP0446.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system vent control circuit malfunction'**
  String get dtcDescriptionP0446;

  /// No description provided for @dtcDescriptionP0447.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system vent control circuit open'**
  String get dtcDescriptionP0447;

  /// No description provided for @dtcDescriptionP0449.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system vent valve/solenoid circuit malfunction'**
  String get dtcDescriptionP0449;

  /// No description provided for @dtcDescriptionP0451.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system pressure sensor range/performance problem'**
  String get dtcDescriptionP0451;

  /// No description provided for @dtcDescriptionP0452.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system pressure sensor circuit low input'**
  String get dtcDescriptionP0452;

  /// No description provided for @dtcDescriptionP0453.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system pressure sensor circuit high input'**
  String get dtcDescriptionP0453;

  /// No description provided for @dtcDescriptionP0455.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system leak detected (large leak)'**
  String get dtcDescriptionP0455;

  /// No description provided for @dtcDescriptionP0456.
  ///
  /// In en, this message translates to:
  /// **'Evaporative emission system leak detected (very small leak)'**
  String get dtcDescriptionP0456;

  /// No description provided for @dtcDescriptionP0480.
  ///
  /// In en, this message translates to:
  /// **'Cooling fan 1 control circuit malfunction'**
  String get dtcDescriptionP0480;

  /// No description provided for @dtcDescriptionP0500.
  ///
  /// In en, this message translates to:
  /// **'Vehicle speed sensor malfunction'**
  String get dtcDescriptionP0500;

  /// No description provided for @dtcDescriptionP0505.
  ///
  /// In en, this message translates to:
  /// **'Idle control system malfunction'**
  String get dtcDescriptionP0505;

  /// No description provided for @dtcDescriptionP0506.
  ///
  /// In en, this message translates to:
  /// **'Idle control system RPM lower than expected'**
  String get dtcDescriptionP0506;

  /// No description provided for @dtcDescriptionP0507.
  ///
  /// In en, this message translates to:
  /// **'Idle control system RPM higher than expected'**
  String get dtcDescriptionP0507;

  /// No description provided for @dtcDescriptionP0508.
  ///
  /// In en, this message translates to:
  /// **'Idle control system circuit low'**
  String get dtcDescriptionP0508;

  /// No description provided for @dtcDescriptionP0509.
  ///
  /// In en, this message translates to:
  /// **'Idle control system circuit high'**
  String get dtcDescriptionP0509;

  /// No description provided for @dtcDescriptionP0560.
  ///
  /// In en, this message translates to:
  /// **'System voltage malfunction'**
  String get dtcDescriptionP0560;

  /// No description provided for @dtcDescriptionP0562.
  ///
  /// In en, this message translates to:
  /// **'System voltage low'**
  String get dtcDescriptionP0562;

  /// No description provided for @dtcDescriptionP0563.
  ///
  /// In en, this message translates to:
  /// **'System voltage high'**
  String get dtcDescriptionP0563;

  /// No description provided for @dtcDescriptionP0603.
  ///
  /// In en, this message translates to:
  /// **'Internal control module keep-alive memory (KAM) error'**
  String get dtcDescriptionP0603;

  /// No description provided for @dtcDescriptionP0605.
  ///
  /// In en, this message translates to:
  /// **'Internal control module read-only memory (ROM) error'**
  String get dtcDescriptionP0605;

  /// No description provided for @dtcDescriptionP0606.
  ///
  /// In en, this message translates to:
  /// **'ECM/PCM processor fault'**
  String get dtcDescriptionP0606;

  /// The code is a pointer, not a fault in itself: the real fault code lives in the transmission module and needs a separate read. Keep that clause.
  ///
  /// In en, this message translates to:
  /// **'The transmission control module asked for the fault lamp — the fault code itself is in the transmission module and has to be read separately'**
  String get dtcDescriptionP0700;

  /// No description provided for @dtcDescriptionP0701.
  ///
  /// In en, this message translates to:
  /// **'Transmission control system range/performance problem'**
  String get dtcDescriptionP0701;

  /// No description provided for @dtcDescriptionP0702.
  ///
  /// In en, this message translates to:
  /// **'Transmission control system electrical fault'**
  String get dtcDescriptionP0702;

  /// No description provided for @dtcDescriptionP0705.
  ///
  /// In en, this message translates to:
  /// **'Transmission range sensor circuit malfunction'**
  String get dtcDescriptionP0705;

  /// No description provided for @dtcDescriptionP0715.
  ///
  /// In en, this message translates to:
  /// **'Input/turbine speed sensor circuit malfunction'**
  String get dtcDescriptionP0715;

  /// No description provided for @dtcDescriptionP0720.
  ///
  /// In en, this message translates to:
  /// **'Output speed sensor circuit malfunction'**
  String get dtcDescriptionP0720;

  /// No description provided for @dtcDescriptionP0730.
  ///
  /// In en, this message translates to:
  /// **'Incorrect gear ratio'**
  String get dtcDescriptionP0730;

  /// No description provided for @dtcDescriptionP0740.
  ///
  /// In en, this message translates to:
  /// **'Torque converter clutch circuit malfunction'**
  String get dtcDescriptionP0740;

  /// No description provided for @dtcDescriptionP0741.
  ///
  /// In en, this message translates to:
  /// **'Torque converter clutch stuck off'**
  String get dtcDescriptionP0741;

  /// No description provided for @dtcDescriptionP0750.
  ///
  /// In en, this message translates to:
  /// **'Shift solenoid A malfunction'**
  String get dtcDescriptionP0750;

  /// No description provided for @dtcDescriptionP0755.
  ///
  /// In en, this message translates to:
  /// **'Shift solenoid B malfunction'**
  String get dtcDescriptionP0755;

  /// No description provided for @dtcDescriptionP2135.
  ///
  /// In en, this message translates to:
  /// **'Throttle position sensor A/B voltage correlation'**
  String get dtcDescriptionP2135;

  /// No description provided for @dtcDescriptionU0100.
  ///
  /// In en, this message translates to:
  /// **'Lost communication with ECM/PCM'**
  String get dtcDescriptionU0100;

  /// No description provided for @dtcDescriptionU0101.
  ///
  /// In en, this message translates to:
  /// **'Lost communication with the transmission control module'**
  String get dtcDescriptionU0101;

  /// No description provided for @dtcDescriptionU0121.
  ///
  /// In en, this message translates to:
  /// **'Lost communication with the ABS control module'**
  String get dtcDescriptionU0121;

  /// No description provided for @dtcDescriptionU0140.
  ///
  /// In en, this message translates to:
  /// **'Lost communication with the body control module'**
  String get dtcDescriptionU0140;

  /// No description provided for @dtcDescriptionU0155.
  ///
  /// In en, this message translates to:
  /// **'Lost communication with the instrument panel control module'**
  String get dtcDescriptionU0155;

  /// No description provided for @gaugeSkinCluster.
  ///
  /// In en, this message translates to:
  /// **'Cluster'**
  String get gaugeSkinCluster;

  /// No description provided for @gaugeSkinClusterDescription.
  ///
  /// In en, this message translates to:
  /// **'Looks like a factory instrument cluster. Needle, 270-degree dial, recessed face.'**
  String get gaugeSkinClusterDescription;

  /// No description provided for @gaugeSkinMinimal.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get gaugeSkinMinimal;

  /// No description provided for @gaugeSkinMinimalDescription.
  ///
  /// In en, this message translates to:
  /// **'Half an arc, no needle, no ticks. The number is what you read, not the movement.'**
  String get gaugeSkinMinimalDescription;

  /// No description provided for @gaugeSkinTrack.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get gaugeSkinTrack;

  /// "No smoothing" is the point: a track readout must not interpolate a value the ECU never sent.
  ///
  /// In en, this message translates to:
  /// **'Segmented bar, no smoothing. The value lands where it lands, with nothing in between.'**
  String get gaugeSkinTrackDescription;

  /// No description provided for @gaugeSkinClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get gaugeSkinClassic;

  /// No description provided for @gaugeSkinClassicDescription.
  ///
  /// In en, this message translates to:
  /// **'Printed dial, numbers all the way round, a needle that settles slowly like a mechanical watch.'**
  String get gaugeSkinClassicDescription;

  /// No description provided for @gaugeSkinNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get gaugeSkinNight;

  /// No description provided for @gaugeSkinNightDescription.
  ///
  /// In en, this message translates to:
  /// **'For driving after dark. Low brightness, a shallow arc, no animation — as little of your attention as possible.'**
  String get gaugeSkinNightDescription;

  /// Provenance pill on the estimated-values panel: the air-mass figure came from the vehicle's own MAF sensor rather than being computed.
  ///
  /// In en, this message translates to:
  /// **'MAF sensor'**
  String get derivedAirflowSourceMaf;

  /// Provenance pill: air mass was computed from engine speed, manifold pressure and intake temperature. It is an estimate, and the word must say so.
  ///
  /// In en, this message translates to:
  /// **'Speed-density estimate'**
  String get derivedAirflowSourceSpeedDensity;

  /// Provenance pill: neither a MAF reading nor the full speed-density input set was available. Not the same as zero air flow, which would mean a stopped engine.
  ///
  /// In en, this message translates to:
  /// **'Air mass unavailable'**
  String get derivedAirflowSourceUnavailable;

  /// Provenance pill: fuel was derived from air mass assuming a stoichiometric mixture, so it is wrong by roughly the lambda the engine is running. Do not translate this as if it were a measurement.
  ///
  /// In en, this message translates to:
  /// **'Stoichiometric estimate'**
  String get derivedFuelSourceStoichiometric;

  /// Provenance pill: no fuel figure could be established, measured or estimated.
  ///
  /// In en, this message translates to:
  /// **'Fuel rate unavailable'**
  String get derivedFuelSourceUnavailable;

  /// Where a recorded telemetry session came from: the app's own simulated ECU. A reader must never mistake a simulated session for a drive.
  ///
  /// In en, this message translates to:
  /// **'Built-in simulator'**
  String get telemetrySourceDemo;

  /// Where a recorded telemetry session came from: a simulated hardware rig used in testing, not a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Test rig'**
  String get telemetrySourceRig;

  /// Where a recorded telemetry session came from: an ordinary connection made by the field build to a real adapter.
  ///
  /// In en, this message translates to:
  /// **'Field app connection'**
  String get telemetrySourceFieldApp;

  /// Fuel type in the vehicle profile. British 'petrol' rather than American 'gas', because 'gas' also means LPG to many readers and this list contains LPG.
  ///
  /// In en, this message translates to:
  /// **'Petrol'**
  String get fuelTypeGasoline;

  /// No description provided for @fuelTypeDiesel.
  ///
  /// In en, this message translates to:
  /// **'Diesel'**
  String get fuelTypeDiesel;

  /// Liquefied petroleum gas. The abbreviation is the common name in English; do not expand it.
  ///
  /// In en, this message translates to:
  /// **'LPG'**
  String get fuelTypeLpg;

  /// No description provided for @fuelTypeEthanolE85.
  ///
  /// In en, this message translates to:
  /// **'E85 ethanol'**
  String get fuelTypeEthanolE85;

  /// No description provided for @drivetrainFwd.
  ///
  /// In en, this message translates to:
  /// **'Front-wheel drive'**
  String get drivetrainFwd;

  /// No description provided for @drivetrainRwd.
  ///
  /// In en, this message translates to:
  /// **'Rear-wheel drive'**
  String get drivetrainRwd;

  /// No description provided for @drivetrainAwd.
  ///
  /// In en, this message translates to:
  /// **'All-wheel drive'**
  String get drivetrainAwd;

  /// A vehicle parameter an estimate rests on: the vehicle's mass including the driver.
  ///
  /// In en, this message translates to:
  /// **'Mass'**
  String get assumptionFieldMass;

  /// Drag coefficient. The symbol is the same in every language; do not translate or expand it.
  ///
  /// In en, this message translates to:
  /// **'Cd'**
  String get assumptionFieldDragCoefficient;

  /// No description provided for @assumptionFieldFrontalArea.
  ///
  /// In en, this message translates to:
  /// **'Frontal area'**
  String get assumptionFieldFrontalArea;

  /// No description provided for @assumptionFieldRollingResistance.
  ///
  /// In en, this message translates to:
  /// **'Rolling resistance'**
  String get assumptionFieldRollingResistance;

  /// No description provided for @assumptionFieldDrivetrainEfficiency.
  ///
  /// In en, this message translates to:
  /// **'Drivetrain efficiency'**
  String get assumptionFieldDrivetrainEfficiency;

  /// No description provided for @assumptionFieldFuelType.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get assumptionFieldFuelType;

  /// Stoichiometric air-fuel ratio. The abbreviation is standard; do not expand it.
  ///
  /// In en, this message translates to:
  /// **'AFR'**
  String get assumptionFieldStoichAfr;

  /// No description provided for @assumptionFieldFuelDensity.
  ///
  /// In en, this message translates to:
  /// **'Density'**
  String get assumptionFieldFuelDensity;

  /// No description provided for @assumptionFieldDisplacement.
  ///
  /// In en, this message translates to:
  /// **'Displacement'**
  String get assumptionFieldDisplacement;

  /// Volumetric efficiency. The abbreviation is standard; do not expand it.
  ///
  /// In en, this message translates to:
  /// **'VE'**
  String get assumptionFieldVolumetricEfficiency;

  /// Where an assumed parameter came from: nothing about this vehicle, just a value typical of cars. The weakest of the five, and the reader must be able to tell it apart from the others at a glance — it is the difference between an estimate about their car and an estimate about a car.
  ///
  /// In en, this message translates to:
  /// **'generic default'**
  String get vehicleFieldOriginGenericDefault;

  /// Where an assumed parameter came from: the reader typed it in. Not verified by the app, and must not be worded as if it were.
  ///
  /// In en, this message translates to:
  /// **'entered by you'**
  String get vehicleFieldOriginUserEntered;

  /// Where an assumed parameter came from: the bundled official vehicle registry data.
  ///
  /// In en, this message translates to:
  /// **'official registry'**
  String get vehicleFieldOriginOfficialRegistry;

  /// Where an assumed parameter came from: a figure the manufacturer published.
  ///
  /// In en, this message translates to:
  /// **'manufacturer data'**
  String get vehicleFieldOriginManufacturerPublication;

  /// Where an assumed parameter came from: a coefficient from a physical model rather than from this vehicle. An estimate, and the wording must not suggest a measurement.
  ///
  /// In en, this message translates to:
  /// **'model coefficient'**
  String get vehicleFieldOriginScientificModel;

  /// One line of the estimate-assumptions list. The brackets are ASCII here and fullwidth in Chinese; that punctuation is part of the translation, not decoration.
  ///
  /// In en, this message translates to:
  /// **'{field} {value} ({origin})'**
  String assumptionWithOrigin(String field, String value, String origin);

  /// One line of the estimate-assumptions list, for a parameter that follows from the fuel type and so has no separate origin.
  ///
  /// In en, this message translates to:
  /// **'{field} {value}'**
  String assumptionWithoutOrigin(String field, String value);

  /// Joins the assumption lines. English uses a semicolon and a space; Chinese uses the fullwidth semicolon and no space. Using the English one in Chinese, or the reverse, is a defect this project has shipped before.
  ///
  /// In en, this message translates to:
  /// **'; '**
  String get assumptionSeparator;

  /// The power estimate's formula, shown so a reader can check the working. Symbols and operators must not be translated; only the identifier words could be, and are better left as they are.
  ///
  /// In en, this message translates to:
  /// **'wheelWatts = (m·a + ½ρ·Cd·A·v² + Crr·m·g)·v; engineHp = wheelHp / drivetrainEfficiency'**
  String get datumFormulaHorsepower;

  /// The fuel estimate's formula. Only the connecting words are translatable; PID 0110, MAF, MAP, VE and the units are not.
  ///
  /// In en, this message translates to:
  /// **'L/h = (MAF g/s) / (AFR × fuel density g/L) × 3600; MAF is either PID 0110 or speed-density (RPM × MAP × displacement × VE / T_K); L/100km = (L/h) / speed_kmh × 100'**
  String get datumFormulaFuelRate;

  /// Shown in the estimate details for a replayed session whose file did not store the parameter list. It must not imply the settings were verified, only that they are the ones in force at record time.
  ///
  /// In en, this message translates to:
  /// **'The estimate uses the vehicle settings as they were when this was recorded.'**
  String get datumAssumptionsFromRecording;

  /// Clone-adapter detection. Elm Electronics never shipped this version number, so the firmware is not the one the adapter says it is. Must not be softened into a compatibility note: the point is that the device's account of itself is unreliable.
  ///
  /// In en, this message translates to:
  /// **'Reports firmware v{version}, which was never released'**
  String adapterConcernFirmwareNeverReleasedSummary(String version);

  /// No description provided for @adapterConcernFirmwareNeverReleasedDetail.
  ///
  /// In en, this message translates to:
  /// **'Elm Electronics never published this version, so the firmware on this adapter is not the one it claims. Many of these still work — but its description of itself cannot be trusted, and it is worth suspecting first when something will not read.'**
  String get adapterConcernFirmwareNeverReleasedDetail;

  /// Clone-adapter detection: the claimed version and the implemented command set contradict each other. ATPPS and the version numbers are protocol tokens and are not translated.
  ///
  /// In en, this message translates to:
  /// **'Claims v{version}, yet does not know ATPPS, which v1.1 had'**
  String adapterConcernPpsRefusedSummary(String version);

  /// No description provided for @adapterConcernPpsRefusedDetail.
  ///
  /// In en, this message translates to:
  /// **'The programmable-parameter summary (ATPPS) has existed since ELM327 v1.1, and even high-end adapters such as OBDLink support it. The version it claims and the commands it actually implements do not line up.'**
  String get adapterConcernPpsRefusedDetail;

  /// No description provided for @adapterConcernNoIdentitySummary.
  ///
  /// In en, this message translates to:
  /// **'Does not answer AT@1, the device-identity command from the first release'**
  String get adapterConcernNoIdentitySummary;

  /// No description provided for @adapterConcernNoIdentityDetail.
  ///
  /// In en, this message translates to:
  /// **'This command has existed since ELM327 v1.0. Not answering it means this chip implements a smaller command set than any official firmware.'**
  String get adapterConcernNoIdentityDetail;

  /// Shown under a replayed session's chart, always. The chart a reader is looking at is not the whole recording, and this sentence is the only thing that says so — dropping or softening it lets somebody read a sampled curve as a complete one.
  ///
  /// In en, this message translates to:
  /// **'The preview is sampled; the export keeps every recorded event.'**
  String get telemetryReplaySampled;

  /// Shown on the export sheet. It is where the app tells the reader what leaves the device, and it is what the store listing's 'no personal data collected' rests on. Both halves are load-bearing: the enumeration of what IS included, and the enumeration of what is NOT. Do not shorten either.
  ///
  /// In en, this message translates to:
  /// **'The export contains signal names, values, observation and source times, transport kind, protocol, frozen PID labels, units and formulas, and the estimate assumptions (mass, drag, displacement, fuel and similar parameters). JSON may also contain your own custom labels, units, formulas and complete frozen definitions. The export does not contain the VIN, GPS, an account, the adapter address, the full vehicle profile, or raw diagnostic traffic.'**
  String get telemetryExportDisclosure;

  /// TransportIssue.cancelled. Not a failure of the adapter or the link, and it must not read like one: the user backed out, or a newer attempt replaced this one.
  ///
  /// In en, this message translates to:
  /// **'The connection attempt was stopped before it finished.'**
  String get connectTransportCancelled;

  /// TransportIssue.wifiRouteNoNetwork. The only one of the route failures where "connect to the hotspot" is the right remedy — the transport used to say it for all of them.
  ///
  /// In en, this message translates to:
  /// **'The phone is not on any Wi-Fi network, so there is no route to the adapter. Connect to the adapter\'s Wi-Fi hotspot, then try again.'**
  String get connectTransportWifiRouteNoNetwork;

  /// TransportIssue.wifiRouteAmbiguous. Plural: the platform reports how many networks were equally plausible and it can exceed two. Says why nothing was picked rather than guessing — picking one at random is how a connection goes to the wrong network and blames the adapter.
  ///
  /// In en, this message translates to:
  /// **'The phone is on more than one Wi-Fi network and none of them is clearly the adapter\'s, so none was chosen. Disconnect the ones that are not the adapter\'s, then try again.'**
  String get connectTransportWifiRouteAmbiguous;

  /// TransportIssue.wifiRouteRefused. Distinct from having no network, and the distinction is the whole message: telling someone to join a hotspot they are already on wastes the one thing they can act on.
  ///
  /// In en, this message translates to:
  /// **'The system refused to send this connection over Wi-Fi. The phone is on Wi-Fi; it was not allowed to be used for this.'**
  String get connectTransportWifiRouteRefused;

  /// TransportIssue.wifiRouteTimeout. States what did not happen, not what is wrong; the platform call may still complete afterwards, which is why the app releases the route regardless.
  ///
  /// In en, this message translates to:
  /// **'The system did not answer the request to send this connection over Wi-Fi. Wait a few seconds and try again.'**
  String get connectTransportWifiRouteTimeout;

  /// TransportIssue.wifiRouteUnclassified. An unrecognised platform code must never borrow another failure's remedy, so this one deliberately offers none.
  ///
  /// In en, this message translates to:
  /// **'The connection could not be sent over Wi-Fi, for a reason the system did not name. The full error is kept in the log below.'**
  String get connectTransportWifiRouteUnclassified;

  /// TransportIssue.wifiHostUnreachable. The "stay connected without internet" prompt is the most common cause and is invisible afterwards, so it is named rather than described.
  ///
  /// In en, this message translates to:
  /// **'Nothing answered at that address. Check the phone is on the adapter\'s Wi-Fi hotspot — if the system asked whether to stay connected without internet, choose to stay. Turning mobile data off can also help.'**
  String get connectTransportWifiHostUnreachable;

  /// TransportIssue.wifiConnectTimeout. Says nothing answered, not that an adapter is there: a timeout establishes silence, and someone who typed the wrong address would otherwise read a verdict on hardware they never reached. The address is in the log below.
  ///
  /// In en, this message translates to:
  /// **'Nothing answered at that address in time.'**
  String get connectTransportWifiConnectTimeout;

  /// TransportIssue.wifiRouteRestoreFailed. The connection is dropped on purpose: leaving the phone's routing altered by an app that could not undo it is worse than losing the session.
  ///
  /// In en, this message translates to:
  /// **'The connection worked, but the phone\'s network routing could not be put back, so the connection was dropped rather than left changed. Restart the app and try again.'**
  String get connectTransportWifiRouteRestoreFailed;

  /// TransportIssue.bleLinkFailed. The link never came up, so nothing is known about what the device is.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the adapter. Check that it has power and is within range.'**
  String get connectTransportBleLinkFailed;

  /// TransportIssue.bleNoSerialCharacteristic. What was not found, stated as what was not found. Some adapters expose the pair only after a delay, so "may not be" is the strongest claim available.
  ///
  /// In en, this message translates to:
  /// **'The device connected, but no serial port was found on it, so it may not be an ELM327 adapter.'**
  String get connectTransportBleNoSerialCharacteristic;

  /// TransportIssue.classicAllTiersRefused. Every Bluetooth Classic tier was refused; unpaired is the most common cause by a wide margin, which is why the copy names it while the identifier does not.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the adapter. Pair it in the system Bluetooth settings first, and check that it is plugged into the OBD socket with the ignition on.'**
  String get connectTransportClassicAllTiersRefused;

  /// TransportIssue.classicConnectTimeout. Retrying immediately tends to make this worse, which is why the wait is stated rather than implied.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the adapter timed out. It may still be answering — wait a few seconds rather than retrying straight away.'**
  String get connectTransportClassicConnectTimeout;

  /// TransportIssue.serialPortOpenFailed. Desktop only. The port is created by the operating system, not by this app, so the remedy is outside it.
  ///
  /// In en, this message translates to:
  /// **'Could not open the serial port. Check that the system has created one for this adapter (COMx on Windows, /dev/rfcomm* on Linux) and that the ignition is on.'**
  String get connectTransportSerialPortOpenFailed;

  /// TransportIssue.serialDroppedOnOpen. Distinct from failing to open: something answered, then went away.
  ///
  /// In en, this message translates to:
  /// **'The serial port opened and closed again immediately.'**
  String get connectTransportSerialDroppedOnOpen;

  /// TransportIssue.notConnected. Refused before any byte left the app, which is the one case where "not sent" is a fact rather than an inference, so it is stated flatly.
  ///
  /// In en, this message translates to:
  /// **'Nothing is connected, so the command was not sent.'**
  String get settingsManualCommandNotConnected;

  /// TransportIssue.linkDroppedMidSession. The link went away without being asked to. It must not claim the command was not sent: the bytes may already have left, and a manual command can be one that changes something.
  ///
  /// In en, this message translates to:
  /// **'The connection to the adapter dropped while this command was in flight, so nothing answered it. Whether the adapter received the command is not known.'**
  String get settingsManualCommandLinkDropped;

  /// TransportIssue.disconnectedByApp. Carries the same Chinese sentence in the engine as linkDroppedMidSession and must not read like it: told that their connection dropped when they closed it themselves, somebody goes looking for a fault in a car that has none.
  ///
  /// In en, this message translates to:
  /// **'The app closed the connection while this command was in flight, so nothing answered it. Nothing is wrong with the adapter or the vehicle.'**
  String get settingsManualCommandDisconnectedByApp;

  /// TransportIssue.adapterSilentOnResync. Says what the app could no longer do - tell which reply belongs to which command - rather than diagnosing the adapter. Carrying on would have attributed answers to the wrong questions, which is the failure this app is arranged against.
  ///
  /// In en, this message translates to:
  /// **'The adapter\'s replies had fallen out of step with the commands sent to it, and it did not answer the check that would have put them back in step, so the connection was dropped. Connect again before retrying.'**
  String get settingsManualCommandAdapterSilentOnResync;

  /// TransportIssue.linkStoppedResponding. A watchdog timeout establishes silence and nothing else, so it must not read as a verdict on the adapter. Distinct from linkDroppedMidSession, where the transport itself reported the link gone.
  ///
  /// In en, this message translates to:
  /// **'Nothing arrived from the adapter for long enough that the connection was dropped. It may still have power; what is known is the silence.'**
  String get settingsManualCommandLinkStoppedResponding;

  /// TransportIssue.writeFailed. Not a connect failure - it happens on an open link and reaches this panel, not the connect screen. The hedge is load-bearing: a write that failed part way has already put bytes on the wire.
  ///
  /// In en, this message translates to:
  /// **'The command could not be handed to the adapter\'s connection. How much of it reached the adapter is not known.'**
  String get settingsManualCommandWriteFailed;

  /// TimeoutException from Elm327Client.send on the manual-command panel. The engine sentence is transcript-only; interpolating it would put English on a Traditional Chinese screen. Distinct from linkStoppedResponding: the command timer fired, not the watchdog.
  ///
  /// In en, this message translates to:
  /// **'No reply arrived before the time limit. Confirm the adapter is connected and the ignition is on.'**
  String get settingsManualCommandTimedOut;

  /// TransportIssue.operationRetired. The app stopped asking; nothing is wrong with the adapter or the vehicle. Distinct from notConnected: a link may still exist, but this command's owner expired before any byte left.
  ///
  /// In en, this message translates to:
  /// **'This session has ended or gone to the background, so the command was not sent.'**
  String get settingsManualCommandOperationRetired;

  /// TransportIssue.requestUnaddressable. Structural: no header on this bus reaches the named controller. Distinct from queryHeaderRefused, where the adapter declined ATSH, and from notConnected, where there is no link.
  ///
  /// In en, this message translates to:
  /// **'This request cannot be addressed on the bus this vehicle is using, so it was not sent. Trying again will not change that.'**
  String get settingsManualCommandRequestUnaddressable;

  /// TransportIssue.busNotObd2 with issueDetail J1939. Distinct from requestUnaddressable (one controller) and from busProtocolUndetermined (reconnect may help). J1939 is determined and permanent.
  ///
  /// In en, this message translates to:
  /// **'This bus is SAE J1939 (heavy commercial vehicles and machinery), not the OBD2 diagnostic protocol this app reads, so this query cannot be read.'**
  String get commandFailureBusJ1939;

  /// TransportIssue.busNotObd2 with issueDetail B or C. {protocol} is B or C. {parameter} is PP 2C or PP 2E.
  ///
  /// In en, this message translates to:
  /// **'This adapter is set to user-defined CAN protocol {protocol}, whose framing is decided by {parameter}. The adapter did not report that setting, so the bus format cannot be confirmed and this query cannot be decoded safely.'**
  String commandFailureUserCanFramingUnknown(String protocol, String parameter);

  /// TransportIssue.busNotObd2 with issueDetail undetermined. Temporary: reconnect may establish J1979. Distinct from J1939, which is permanent.
  ///
  /// In en, this message translates to:
  /// **'The vehicle bus protocol is not yet determined, so this query cannot be decoded safely. Reconnect.'**
  String get commandFailureBusUndetermined;

  /// TransportIssue.customFlowControlRejected. The adapter answered ATFCSH, ATFCSD or ATFCSM1|2 with '?'. Distinct from unknownCommand as a generic adapter status and from busError: nothing was asked of the vehicle, and no decoded value may be shown.
  ///
  /// In en, this message translates to:
  /// **'The adapter refused a custom flow-control command, so the requested mode was not applied and no measurement was produced.'**
  String get settingsManualCommandCustomFlowControlRejected;

  /// TransportIssue.flowControlRestoreFailed. ATFCSM0 did not answer OK. Distinct from customFlowControlRejected: the apply already failed or finished, and default FC could not be put back. ATFCSM0 is a machine token.
  ///
  /// In en, this message translates to:
  /// **'The adapter refused to restore default flow control (ATFCSM0), so polling is stopped until you reconnect.'**
  String get settingsManualCommandFlowControlRestoreFailed;

  /// TransportIssue.extendedAddressingUnavailable. ATCEA was refused or ATCEA clear could not restore defaults. Zero decoded value. ATCEA is a machine token.
  ///
  /// In en, this message translates to:
  /// **'Extended addressing is not available on this ELM327 path.'**
  String get settingsManualCommandExtendedAddressingUnavailable;

  /// TransportIssue.rawIsoTpModeUnavailable. ATCAF0 was refused or ATCAF1 could not restore auto-format. Zero decoded value. ISO-TP is a machine token.
  ///
  /// In en, this message translates to:
  /// **'Host-visible ISO-TP reassembly is not available on this ELM327 path.'**
  String get settingsManualCommandRawIsoTpModeUnavailable;

  /// TransportIssue.canPriorityUnavailable. ATCP was refused or ATCP18 could not restore the datasheet default. Zero decoded value. ATCP/ATCP18 are machine tokens.
  ///
  /// In en, this message translates to:
  /// **'CAN priority programming is not available on this ELM327 path.'**
  String get settingsManualCommandCanPriorityUnavailable;

  /// TransportIssue.canReceiveFilterUnavailable. ATCRA with an address was refused or bare ATCRA could not clear the filter. Zero decoded value. ATCRA is a machine token.
  ///
  /// In en, this message translates to:
  /// **'CAN receive filtering is not available on this ELM327 path.'**
  String get settingsManualCommandCanReceiveFilterUnavailable;

  /// TransportIssue.headerRestoreFailed. The adapter answered ATSH with '?' during header restoration. Commands are refused until reconnect.
  ///
  /// In en, this message translates to:
  /// **'The adapter refused to restore the header (ATSH), so polling is stopped until you reconnect.'**
  String get settingsManualCommandHeaderRestoreFailed;

  /// ManualCommandRefusalReason.emptyCommand. The box refuses before the adapter is involved at all, so it must not read as a failure of anything.
  ///
  /// In en, this message translates to:
  /// **'Nothing was typed, so nothing was sent.'**
  String get manualCommandRefusedEmpty;

  /// ManualCommandRefusalReason.moreThanOneCommand. The mechanism is the message: 03\r04 is two requests and the second one erases the vehicle's fault memory. Saying only 'refused' would leave somebody retrying the same paste.
  ///
  /// In en, this message translates to:
  /// **'This text carries a line break or another control character, which sends more than one command at once. The adapter separates commands by line break, so the second one would skip every check made here — including the one that refuses to clear fault codes. Send one command at a time.'**
  String get manualCommandRefusedMoreThanOneCommand;

  /// ManualCommandRefusalReason.adapterStateWouldChange. {command} is the text as typed and {allowed} is manualCommandAdvertisedAtQueries joined with settingsListSeparator, never a list spelled into the sentence: copy that named seven queries while the set accepted more was a false statement about what this box takes, read by the one person whose command was just refused. No count here: it is what drifted.
  ///
  /// In en, this message translates to:
  /// **'This box accepts questions, not commands that change what the adapter is. “{command}” would change the adapter\'s state while the app\'s model of it stayed as it was — the readings after it could come from a different controller, with nothing on screen to say so.\nQueries you can send: {allowed}.'**
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  );

  /// ManualCommandRefusalReason.clearHasItsOwnButton. Mode 04. It names where to go rather than only refusing, because the thing the person wanted is available and safeguarded a screen away.
  ///
  /// In en, this message translates to:
  /// **'To clear fault codes, use the Clear button on the fault-code screen. Sent from here it would skip the confirmation, the coverage check and the response validation, and it would reach only the one controller currently selected.'**
  String get manualCommandRefusedClearHasItsOwnButton;

  /// ManualCommandRefusalReason.charactersNoObdCommandHas. A whitelist rather than a list of separators to keep complete: the cost of an incomplete blacklist here is a fault-code clear nobody asked for.
  ///
  /// In en, this message translates to:
  /// **'The command “{command}” contains characters an OBD command never has. This box takes hexadecimal service codes and parameters — 0100, 03, 2211A6 — or an adapter query beginning with AT.'**
  String manualCommandRefusedCharactersNoObdCommandHas(Object command);

  /// ManualCommandRefusalReason.notAReadOnlyQuery. {allowed} is manualCommandAdvertisedServices joined with settingsListSeparator. The list was once written out beside the set and the two had already drifted: Mode 05 was admitted and the sentence still omitted it.
  ///
  /// In en, this message translates to:
  /// **'“{command}” is not a command this box knows. It takes read-only queries (Mode {allowed}) and adapter queries.'**
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed);

  /// TransportIssue.queryHeaderRefused. The adapter answered ATSH with '?'. It must not read as a failure of the vehicle: nothing was asked of the vehicle at all. The address is interpolated because a reader who cannot see which controller was meant has nothing to act on.
  ///
  /// In en, this message translates to:
  /// **'The adapter refused to aim this request at controller {header}, so it was not sent. Left on whatever address the adapter is really holding, the reply would have come back from a controller nobody asked.'**
  String commandFailureQueryHeaderRefused(Object header);

  /// TransportIssue.wholeVehicleHeaderRefused. Separate from queryHeaderRefused because what is lost differs: a scan, a clear or a VIN read is answered by the whole emissions system, and an unattributable answer to it cannot be shown as a whole-vehicle result. Says what could not be established, not that the adapter is broken.
  ///
  /// In en, this message translates to:
  /// **'The adapter refused to switch to address {address}, which is what a question asked of the whole vehicle has to go out on. Without it, replies cannot be matched to the controllers that sent them, so the request was not made.'**
  String commandFailureWholeVehicleHeaderRefused(Object address);

  /// TransportIssue.legacyScanWouldBePartial. Nothing failed - the app refused. The sentence has to say that the result would have looked clean and complete, because a partial scan presented as a whole-vehicle one is the failure this app is arranged against.
  ///
  /// In en, this message translates to:
  /// **'This vehicle uses an older bus with no standard address that reaches every controller, and the adapter is currently set to controller {installed}. A scan would have covered that one controller alone while being presented as the whole vehicle, so it was not sent. Reconnect, then scan again.'**
  String commandFailureLegacyScanWouldBePartial(Object installed);

  /// FormulaIssue.emptyFormula. Nothing was typed at all.
  ///
  /// In en, this message translates to:
  /// **'The formula is empty.'**
  String get pidFormulaEmpty;

  /// FormulaIssue.emptySubExpression. Not the same as an empty formula: something was typed, and the remedy is to finish it rather than to write one.
  ///
  /// In en, this message translates to:
  /// **'Part of the formula is empty — an operator with nothing after it, or brackets with nothing in them.'**
  String get pidFormulaEmptySubExpression;

  /// FormulaIssue.unbalancedParentheses. The bracket characters are formula syntax and are the same in both languages.
  ///
  /// In en, this message translates to:
  /// **'The brackets do not match: every ( needs a closing ).'**
  String get pidFormulaUnbalancedParentheses;

  /// FormulaIssue.unparsableTerm. {term} is the fragment the reducer stopped on, quoted back exactly as it stands in the formula so the author can find it.
  ///
  /// In en, this message translates to:
  /// **'“{term}” is not a number, an operator, or a name this editor understands.'**
  String pidFormulaUnparsableTerm(String term);

  /// FormulaIssue.functionNestingTooDeep. Names the construct to simplify; the bracket depth limit has its own message.
  ///
  /// In en, this message translates to:
  /// **'ABS(), LOG10(), LOG() and SQRT() are nested too deeply to evaluate. Simplify the formula.'**
  String get pidFormulaFunctionNestingTooDeep;

  /// FormulaIssue.parenthesisNestingTooDeep. A different construct from the function limit, so a different sentence: the author has to find a different thing.
  ///
  /// In en, this message translates to:
  /// **'The brackets are nested too deeply to evaluate. Simplify the formula.'**
  String get pidFormulaParenthesisNestingTooDeep;

  /// FormulaIssue.divisionByZero. Separate from the modulo case: the character to look for is a different one.
  ///
  /// In en, this message translates to:
  /// **'The formula divides by zero.'**
  String get pidFormulaDivisionByZero;

  /// FormulaIssue.moduloByZero.
  ///
  /// In en, this message translates to:
  /// **'The formula takes a remainder modulo zero.'**
  String get pidFormulaModuloByZero;

  /// FormulaIssue.log10NonPositiveArgument. {argument} is the value the argument reduced to, never spelled into the sentence. Answering 0 for an impossible input is what this refusal exists to avoid.
  ///
  /// In en, this message translates to:
  /// **'LOG10 needs an argument greater than 0, and this one came out as {argument}.'**
  String pidFormulaLog10NonPositiveArgument(double argument);

  /// FormulaIssue.logNonPositiveArgument. Natural log, not LOG10. {argument} is the value the argument reduced to. Answering 0 for an impossible input is what this refusal exists to avoid.
  ///
  /// In en, this message translates to:
  /// **'LOG needs an argument greater than 0, and this one came out as {argument}.'**
  String pidFormulaLogNonPositiveArgument(double argument);

  /// FormulaIssue.sqrtNegativeArgument. {argument} is the value the argument reduced to. Zero is allowed; a negative argument has no real square root and must not become 0.
  ///
  /// In en, this message translates to:
  /// **'SQRT needs an argument of 0 or greater, and this one came out as {argument}.'**
  String pidFormulaSqrtNegativeArgument(double argument);

  /// FormulaIssue.resultNotFinite. Covers a non-finite intermediate as well as a non-finite result: both mean there is no reading, and rendering either as 0 is the failure this app is arranged against.
  ///
  /// In en, this message translates to:
  /// **'The arithmetic produced no usable number, so there is no reading to show.'**
  String get pidFormulaResultNotFinite;

  /// FormulaIssue.byteBeyondResponse. {letter} is A..N and is formula syntax, not a word. Substituting 0 for a byte the ECU did not send produces a confident wrong number, which is why this is a refusal.
  ///
  /// In en, this message translates to:
  /// **'The formula refers to byte {letter}, but the reply carried only {count} bytes.'**
  String pidFormulaByteBeyondResponse(String letter, int count);

  /// FormulaIssue.baroControllerUnknown. BARO is formula syntax and stays as written.
  ///
  /// In en, this message translates to:
  /// **'BARO cannot be used here, because which controller’s ambient pressure is meant is not known.'**
  String get pidFormulaBaroControllerUnknown;

  /// FormulaIssue.baroTwoDefinitions. The controller is known and it is the definitions that are ambiguous, which is why this is not the “which controller” message.
  ///
  /// In en, this message translates to:
  /// **'Two definitions both supply ambient pressure, so the value could be either one and neither can be used. Remove one of the gauges that measures ambient pressure.'**
  String get pidFormulaBaroTwoDefinitions;

  /// FormulaIssue.baroNotYetMeasured. Absent ambient pressure is not sea level; refusing is what turns “wrong by the altitude” into “unavailable”.
  ///
  /// In en, this message translates to:
  /// **'Ambient pressure has not been read yet, so this cannot be calculated.'**
  String get pidFormulaBaroNotYetMeasured;

  /// FormulaIssue.baroMeasurementStale. A different fact from never having read one, with a different remedy: the source has stopped answering rather than not yet started.
  ///
  /// In en, this message translates to:
  /// **'The ambient pressure reading is out of date, so this cannot be calculated.'**
  String get pidFormulaBaroMeasurementStale;

  /// FormulaIssue.baroParenFormUnsupported. Wiki BARO() is psi from the phone or ECU baro. BARO without parentheses is the ECU cache. Not evaluated as 0 and not as kPa.
  ///
  /// In en, this message translates to:
  /// **'BARO() is the Android barometer / ECU baro in psi, which this dialect does not implement. Use BARO without parentheses for cached ambient pressure.'**
  String get pidFormulaBaroParenFormUnsupported;

  /// FormulaIssue.int16Unclaimed. Wiki INT16(A:B) cites (A*255)+B. Conventional big-endian is (A*256)+B. Neither is evaluated. The two identities stay as written.
  ///
  /// In en, this message translates to:
  /// **'INT16 is unclaimed: the wiki says it can replace (A*255)+B, which is not (A*256)+B. Write one of those identities explicitly.'**
  String get pidFormulaInt16Unclaimed;

  /// FormulaIssue.timeWindowUnsupported. {term} is EWMAF, TAVG, RAVG, AVG, TDLY, RDLY or TOT. TOT is a totalizer, not a delay or average. AVG is not MIN/MAX. TDLY is not 0. Not evaluated.
  ///
  /// In en, this message translates to:
  /// **'{term} is a delay, average, or totalizer Torque function this dialect does not implement, so it cannot be evaluated here. It is not 0 and not MIN or MAX.'**
  String pidFormulaTimeWindowUnsupported(String term);

  /// FormulaIssue.dependencyControllerUnknown. {reference} is the whole VAL{...} token, composed in pid_formula_copy.dart rather than written here, because braces are ARB placeholder syntax and the token must stay byte-identical in both languages.
  ///
  /// In en, this message translates to:
  /// **'{reference} cannot be resolved here, because which controller that PID belongs to is not known.'**
  String pidFormulaDependencyControllerUnknown(String reference);

  /// FormulaIssue.dependencyTwoDefinitions. The last sentence is load-bearing and must not be dropped: “remove one of the gauges” is advice that can be followed exactly and change nothing, because PollingEngine merges the physics inputs into the active set whatever is on the dashboard.
  ///
  /// In en, this message translates to:
  /// **'Two definitions both decode {key}, so the value could be either one and neither can be used. Change one of them to a different mode+PID. Note: the PIDs the estimates need (010B, 010C, 010D) are always read, so taking a gauge off the dashboard does not stop them.'**
  String pidFormulaDependencyTwoDefinitions(String key);

  /// FormulaIssue.dependencyNotYetMeasured. Covers never-read and gone-stale alike; either way substituting zero would turn a boost formula into raw manifold pressure.
  ///
  /// In en, this message translates to:
  /// **'No usable value has been read for {key} yet.'**
  String pidFormulaDependencyNotYetMeasured(String key);

  /// Editor fallback when FormulaException carries no FormulaIssue. Must never fall back to the engine's Traditional Chinese sentence.
  ///
  /// In en, this message translates to:
  /// **'This formula cannot be evaluated, and the editor has no more specific reason for it.'**
  String get pidFormulaUnidentified;

  /// PidRejection.malformedModeAndPid. Deleting every non-hex character would turn a typo into a different, perfectly valid request, so this is a refusal rather than a repair.
  ///
  /// In en, this message translates to:
  /// **'Not a valid mode+PID: hexadecimal characters only, in whole byte pairs.'**
  String get pidRejectionMalformedModeAndPid;

  /// PidRejection.serviceNotReadOnly. {services} is PollableServices.allowed joined with pidListSeparator, never a list spelled into the sentence: the allowlist is a vehicle-safety boundary somebody may add to, and copy naming four services while the set holds five is a false statement about what this app transmits.
  ///
  /// In en, this message translates to:
  /// **'Service {service} is not a read-only query and must not be sent to the vehicle over and over. Only {services} are allowed — current data, freeze frame, vehicle information and ReadDataByIdentifier.'**
  String pidRejectionServiceNotReadOnly(String service, String services);

  /// PidRejection.freezeFrameNeedsFrame. The missing byte is a frame index rather than another PID byte, which is why this is not the generic wrong-length message.
  ///
  /// In en, this message translates to:
  /// **'A freeze-frame query needs two bytes, the PID and the frame number — for example 020500 (PID 05, frame 0).'**
  String get pidRejectionFreezeFrameNeedsFrame;

  /// PidRejection.identifierNeedsTwoBytes. ReadDataByIdentifier is the service’s name in ISO 14229 and stays in English in both.
  ///
  /// In en, this message translates to:
  /// **'ReadDataByIdentifier needs a two-byte identifier — for example 221101.'**
  String get pidRejectionIdentifierNeedsTwoBytes;

  /// PidRejection.identifierWrongLength. The fallback arm for an allowed service with no example of its own; unreachable while the allowlist is 01/02/09/22, and kept because that set can grow.
  ///
  /// In en, this message translates to:
  /// **'A service {service} query needs a {bytes}-byte identifier.'**
  String pidRejectionIdentifierWrongLength(String service, int bytes);

  /// PidRejection.nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get pidRejectionNameRequired;

  /// PidRejection.invalidHeader. {text} is what the author typed, quoted back unchanged. The three widths are bus facts, not preferences.
  ///
  /// In en, this message translates to:
  /// **'“{text}” is not a valid header: 3 digits for 11-bit CAN, 6 for the legacy protocols, 8 for 29-bit CAN.'**
  String pidRejectionInvalidHeader(String text);

  /// PidRejection.boundsRequired. The editor requires both; the importer treats a blank column as a default, which is the one place the two callers legitimately differ.
  ///
  /// In en, this message translates to:
  /// **'Fill in both ends of the gauge range.'**
  String get pidRejectionBoundsRequired;

  /// PidRejection.minNotANumber.
  ///
  /// In en, this message translates to:
  /// **'The lower bound “{text}” is not a valid number.'**
  String pidRejectionMinNotANumber(String text);

  /// PidRejection.maxNotANumber.
  ///
  /// In en, this message translates to:
  /// **'The upper bound “{text}” is not a valid number.'**
  String pidRejectionMaxNotANumber(String text);

  /// PidRejection.minNotFinite. Distinct from “not a number”: double.tryParse accepts NaN and Infinity, and a NaN bound pins the needle at full scale and then wedges jsonEncode on save.
  ///
  /// In en, this message translates to:
  /// **'The lower bound has to be a finite number.'**
  String get pidRejectionMinNotFinite;

  /// PidRejection.maxNotFinite.
  ///
  /// In en, this message translates to:
  /// **'The upper bound has to be a finite number.'**
  String get pidRejectionMaxNotFinite;

  /// PidRejection.redlineNotANumber. The redline has no field in the editor and arrives from an imported definition, so the value is quoted back.
  ///
  /// In en, this message translates to:
  /// **'The redline start “{text}” is not a valid number.'**
  String pidRejectionRedlineNotANumber(String text);

  /// PidRejection.redlineNotFinite.
  ///
  /// In en, this message translates to:
  /// **'The redline start has to be a finite number.'**
  String get pidRejectionRedlineNotFinite;

  /// PidRejection.maxNotAboveMin.
  ///
  /// In en, this message translates to:
  /// **'The upper bound has to be greater than the lower bound.'**
  String get pidRejectionMaxNotAboveMin;

  /// PidCsvIssue.malformedCsv. {detail} is the CSV decoder’s own complaint and is not translated; it names an offset in the file, which is what somebody needs to find the damage.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read as CSV: {detail}'**
  String pidImportMalformedCsv(String detail);

  /// PidCsvIssue.noRows. The file parsed and is empty, which is not the same as parsing to rows that yield nothing.
  ///
  /// In en, this message translates to:
  /// **'The file has no rows in it.'**
  String get pidImportNoRows;

  /// PidCsvIssue.duplicateHeaderColumns. {columns} is joined with pidListSeparator and spelled as the file spells them — somebody has to find the column in a spreadsheet. Taking the first occurrence would be a silent choice between two columns that both claim to be the equation.
  ///
  /// In en, this message translates to:
  /// **'The header row names the same column twice: {columns}. There is no way to tell which one to use, so fix the file first.'**
  String pidImportDuplicateHeaderColumns(String columns);

  /// PidCsvIssue.missingRequiredColumns. Both lists are joined with pidListSeparator and carried as data: {required} comes from PidCsv, so it cannot go stale against the importer the way a list written into this sentence would.
  ///
  /// In en, this message translates to:
  /// **'The header row is missing required columns: {columns}. {required} are all needed.'**
  String pidImportMissingRequiredColumns(String columns, String required);

  /// PidCsvIssue.rowTooFewColumns. {line} is the 1-based line as a spreadsheet numbers it. A row number is data; never spell one into the sentence.
  ///
  /// In en, this message translates to:
  /// **'Row {line}: not enough cells — name, short name, PID and formula are the minimum.'**
  String pidImportRowTooFewColumns(int line);

  /// PidCsvIssue.rowInvalidModeAndPid. Quotes the offending cell back, which is what the bare PidRejection.malformedModeAndPid cannot do and why the importer keeps its own message here.
  ///
  /// In en, this message translates to:
  /// **'Row {line}: “{text}” is not a valid mode+PID (hexadecimal characters only, in whole byte pairs).'**
  String pidImportRowInvalidModeAndPid(int line, String text);

  /// PidCsvIssue.rowEmptyEquation.
  ///
  /// In en, this message translates to:
  /// **'Row {line}: the formula cell is empty.'**
  String pidImportRowEmptyEquation(int line);

  /// PidCsvIssue.rowDefinitionRejected. {reason} is a PidRejection already rendered by pid_rejection_copy.dart, so both halves are translated. The two call sites in pid_csv.dart differ only in which validator reached the row first.
  ///
  /// In en, this message translates to:
  /// **'Row {line}: {reason}'**
  String pidImportRowRejected(int line, String reason);

  /// PidCsvIssue.rowRangeDefaulted. A warning, not a rejection: the row is in, drawn against a scale nobody chose, and a needle reads as authoritative against whatever bounds it is drawn on.
  ///
  /// In en, this message translates to:
  /// **'Row {line}: the gauge range was blank, so {min}–{max} was applied. Check that this scale suits this sensor.'**
  String pidImportRowRangeDefaulted(int line, double min, double max);

  /// PidCsvIssue.nothingImportable. Distinct from an empty file: there was content, and it produced nothing.
  ///
  /// In en, this message translates to:
  /// **'The file has rows in it, but none of them is a PID definition.'**
  String get pidImportNothingImportable;

  /// DtcReadFailure.noAnswer on a category panel. Not a clean result.
  ///
  /// In en, this message translates to:
  /// **'This category did not answer. Scan again.'**
  String get dtcCategoryNoAnswer;

  /// DtcReadFailure.error, including unexpected Object catches. Screen must not interpolate failure.message.
  ///
  /// In en, this message translates to:
  /// **'This category could not be read. The full error is kept in the transcript.'**
  String get dtcCategoryError;

  /// No description provided for @dtcCategoryDisconnected.
  ///
  /// In en, this message translates to:
  /// **'The connection dropped while this category was being read.'**
  String get dtcCategoryDisconnected;

  /// DtcReadFailure.pending (NRC 0x78). Waiting is the right next step.
  ///
  /// In en, this message translates to:
  /// **'A controller received the request and is still working on it. Wait, then scan again — this is not a refusal.'**
  String get dtcCategoryPending;

  /// No description provided for @dtcCategoryUnattributed.
  ///
  /// In en, this message translates to:
  /// **'Codes came back, but response headers were off so it is not known which controllers answered. Treat this as partial, not a clean result.'**
  String get dtcCategoryUnattributed;

  /// DtcReadException.silentSources on a category panel. Message stays transcript-only.
  ///
  /// In en, this message translates to:
  /// **'{count} controller(s) did not answer this query ({controllers}). Answers that did come back are valid, but this cannot stand as a whole-vehicle result.'**
  String dtcCategorySilentControllers(int count, String controllers);

  /// DtcReadException.unresolvedSources on a category panel.
  ///
  /// In en, this message translates to:
  /// **'{count} response(s) could not be attributed to a controller ({addresses}). Codes that were read are still valid, but this cannot stand as a whole-vehicle result. Scan again.'**
  String dtcCategoryUnresolvedSources(int count, String addresses);

  /// DtcReadException.pendingSources with an answered count. Not a refusal.
  ///
  /// In en, this message translates to:
  /// **'{count} controller(s) are still working on this request ({answered} already answered). The result is incomplete. Wait, then scan again.'**
  String dtcCategoryPendingControllers(int count, int answered);

  /// DtcReadException.refusedCount on a category panel.
  ///
  /// In en, this message translates to:
  /// **'{refused} controller(s) refused ({answered} answered). This scan cannot cover the whole vehicle.'**
  String dtcCategoryRefusedControllers(int refused, int answered);

  /// DtcReadException.unrecognisedCount on a category panel. Does not interpolate the decoder sentence.
  ///
  /// In en, this message translates to:
  /// **'{count} response(s) could not be read ({answered} answered). The rest is still valid, but this scan is incomplete.'**
  String dtcCategoryUnrecognisedResponses(int count, int answered);

  /// Sole-controller PID 01 confirmed-count disagreed with Mode 03. Transcript stays English; screen maps these three values.
  ///
  /// In en, this message translates to:
  /// **'{controller} reported {claimed} confirmed fault codes, but this scan only read {observed}. Trust the dashboard lamp, and see a workshop.'**
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  );

  /// Sole-controller MIL on with zero Mode 03 codes for that module. Distinct from a confirmed-count mismatch.
  ///
  /// In en, this message translates to:
  /// **'{controller} reported that the malfunction indicator is lit, but none of its fault codes were read. Trust the dashboard lamp, and see a workshop.'**
  String dtcCategoryMilLitNoCodes(String controller);

  /// Two or more controllers disagreed with Mode 03; counts cannot share one pair.
  ///
  /// In en, this message translates to:
  /// **'The vehicle\'s own status does not match the fault codes that were read ({controllers}). Trust the dashboard lamp, and see a workshop.'**
  String dtcCategoryMilDisagreement(String controllers);

  /// No description provided for @connectPairedListFailed.
  ///
  /// In en, this message translates to:
  /// **'The paired Bluetooth list could not be read. Check that Bluetooth is on, then try again.'**
  String get connectPairedListFailed;

  /// No description provided for @connectBleScanUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is not usable right now. Wait a moment, then search again.'**
  String get connectBleScanUnavailable;

  /// No description provided for @connectBleScanBluez.
  ///
  /// In en, this message translates to:
  /// **'No usable BlueZ/D-Bus Bluetooth service was found. Install and start the bluetooth service, then try again.'**
  String get connectBleScanBluez;

  /// No description provided for @connectBleScanUnclassified.
  ///
  /// In en, this message translates to:
  /// **'BLE search failed.'**
  String get connectBleScanUnclassified;

  /// ISO 14229 NRC 0x22 on Mode 04 when repeatWouldHarm is false. Controller id is the raw sourceId.
  ///
  /// In en, this message translates to:
  /// **'{controller} refused the clear because the vehicle state does not allow it. Most controllers will not clear with the engine running. Turn the ignition ON with the engine stopped, then try again.'**
  String dtcClearNrcConditions(String controller);

  /// No description provided for @dtcClearNrcUnsupported.
  ///
  /// In en, this message translates to:
  /// **'{controller} does not support Mode 04 clear. Manufacturer or dealer equipment may be required.'**
  String dtcClearNrcUnsupported(String controller);

  /// No description provided for @dtcClearNrcBusy.
  ///
  /// In en, this message translates to:
  /// **'{controller} is busy. Wait, then try again.'**
  String dtcClearNrcBusy(String controller);

  /// No description provided for @dtcClearNrcSecurity.
  ///
  /// In en, this message translates to:
  /// **'{controller} requires security access before it will clear. Manufacturer or dealer equipment is required.'**
  String dtcClearNrcSecurity(String controller);

  /// No description provided for @dtcClearNrcOther.
  ///
  /// In en, this message translates to:
  /// **'{controller} refused the clear (reason code {code}). Wait, then try again.'**
  String dtcClearNrcOther(String controller, String code);

  /// No description provided for @dtcClearSilentControllers.
  ///
  /// In en, this message translates to:
  /// **'{count} controller(s) did not answer the clear ({controllers}). Controllers that answered have cleared; others may still hold codes. Rescan. Do not send another clear.'**
  String dtcClearSilentControllers(int count, String controllers);

  /// Clear refused before send because identities from the scan are still unresolved.
  ///
  /// In en, this message translates to:
  /// **'{count} response(s) from this scan could not be attributed ({addresses}), so it is not known which controllers a clear would reach. Rescan; if that address does not appear again, reconnect before trying.'**
  String dtcClearUnresolvedSources(int count, String addresses);

  /// Clear reply carried unresolved identities after something may already have erased.
  ///
  /// In en, this message translates to:
  /// **'{count} response(s) in the clear reply could not be attributed ({addresses}). Do not send another clear. Rescan to see which codes remain.'**
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses);

  /// ISO 14229 NRC 0x22 on Mode 04 when another controller may already have cleared.
  ///
  /// In en, this message translates to:
  /// **'{controller} refused the clear because the vehicle state does not allow it. Most controllers will not clear with the engine running. Turn the ignition ON with the engine stopped, then rescan to see which codes remain. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared.'**
  String dtcClearNrcConditionsDoNotRepeat(String controller);

  /// No description provided for @dtcClearNrcUnsupportedDoNotRepeat.
  ///
  /// In en, this message translates to:
  /// **'{controller} does not support Mode 04 clear. Manufacturer or dealer equipment may be required. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared. Rescan to see which codes remain.'**
  String dtcClearNrcUnsupportedDoNotRepeat(String controller);

  /// No description provided for @dtcClearNrcBusyDoNotRepeat.
  ///
  /// In en, this message translates to:
  /// **'{controller} is busy. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared. Rescan to see which codes remain.'**
  String dtcClearNrcBusyDoNotRepeat(String controller);

  /// No description provided for @dtcClearNrcSecurityDoNotRepeat.
  ///
  /// In en, this message translates to:
  /// **'{controller} requires security access before it will clear. Manufacturer or dealer equipment is required. Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared.'**
  String dtcClearNrcSecurityDoNotRepeat(String controller);

  /// No description provided for @dtcClearNrcOtherDoNotRepeat.
  ///
  /// In en, this message translates to:
  /// **'{controller} refused the clear (reason code {code}). Do not send another global clear — a second one can reset emissions readiness on a controller that may already have cleared. Rescan to see which codes remain.'**
  String dtcClearNrcOtherDoNotRepeat(String controller, String code);

  /// No description provided for @sharePolicyDenied.
  ///
  /// In en, this message translates to:
  /// **'The current connection or driving state does not allow export.'**
  String get sharePolicyDenied;

  /// No description provided for @shareSafetyChanged.
  ///
  /// In en, this message translates to:
  /// **'The state changed while preparing the export, so sharing was not opened.'**
  String get shareSafetyChanged;

  /// No description provided for @shareSizeLimit.
  ///
  /// In en, this message translates to:
  /// **'The export exceeds the 32 MiB limit.'**
  String get shareSizeLimit;

  /// No description provided for @shareStagingBusy.
  ///
  /// In en, this message translates to:
  /// **'A previous share file is still in its retention period. Try again later.'**
  String get shareStagingBusy;

  /// No description provided for @shareCleanupRequired.
  ///
  /// In en, this message translates to:
  /// **'The share staging area needs to be checked after a restart.'**
  String get shareCleanupRequired;

  /// No description provided for @shareSpaceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the free space the share file needs.'**
  String get shareSpaceUnknown;

  /// No description provided for @shareNoSpace.
  ///
  /// In en, this message translates to:
  /// **'There is not enough storage to prepare the share file.'**
  String get shareNoSpace;

  /// No description provided for @shareHandoffFailed.
  ///
  /// In en, this message translates to:
  /// **'The file is ready, but the system share sheet could not be opened.'**
  String get shareHandoffFailed;

  /// No description provided for @shareStorageFailure.
  ///
  /// In en, this message translates to:
  /// **'A storage error occurred while preparing or recording the share.'**
  String get shareStorageFailure;

  /// Share-sheet subject for a telemetry CSV/JSON export. {sessionId} is the opaque session id.
  ///
  /// In en, this message translates to:
  /// **'Local OBD record {sessionId}'**
  String shareTelemetrySubject(String sessionId);

  /// Share-sheet subject for a live adapter transcript. {stamp} is local YYYYMMDD-HHMMSS.
  ///
  /// In en, this message translates to:
  /// **'Telltale transport log {stamp}'**
  String shareRawTranscriptSubject(String stamp);

  /// No description provided for @shareRecoveredTranscriptSubject.
  ///
  /// In en, this message translates to:
  /// **'Telltale transport log (last connection)'**
  String get shareRecoveredTranscriptSubject;

  /// No description provided for @sharePidCsvSubject.
  ///
  /// In en, this message translates to:
  /// **'Telltale custom PID definitions'**
  String get sharePidCsvSubject;

  /// Share-sheet subject for the lossy Torque Pro eight-column CSV. Distinct from sharePidCsvSubject.
  ///
  /// In en, this message translates to:
  /// **'Torque-compatible PID definitions'**
  String get shareTorqueSubsetCsvSubject;

  /// Share-sheet subject for the labeled human spreadsheet report. Distinct from sharePidCsvSubject and shareTorqueSubsetCsvSubject.
  ///
  /// In en, this message translates to:
  /// **'Telltale human PID report'**
  String get shareHumanReportCsvSubject;

  /// No description provided for @transcriptExportUnidentified.
  ///
  /// In en, this message translates to:
  /// **'Export failed.'**
  String get transcriptExportUnidentified;

  /// InitNote.unexpected. The exception text stays on the transcript; the screen must not interpolate the raw exception.
  ///
  /// In en, this message translates to:
  /// **'This step failed with an unexpected error. The full error is kept in the transcript.'**
  String get handshakeNoteUnexpected;

  /// FormulaIssue.unsupportedConstruct. {term} is the wiki function name (INT16, EWMAF, …). Distinct from an unparsable typo. BARO() has its own issue.
  ///
  /// In en, this message translates to:
  /// **'{term} is a Torque function this dialect does not implement, so the formula cannot be evaluated here.'**
  String pidFormulaUnsupportedConstruct(String term);

  /// PidCsvIssue.rowFormulaRejected. {line} is the 1-based spreadsheet line. {reason} is already-rendered formulaIssueText.
  ///
  /// In en, this message translates to:
  /// **'Row {line}: {reason}'**
  String pidImportRowFormulaRejected(int line, String reason);

  /// TelemetryHistoryAccess.background and TelemetrySessionActionFailure.background. Distinct from telemetryStartNeedsForeground, which is about starting a recording.
  ///
  /// In en, this message translates to:
  /// **'Return to Telltale before continuing.'**
  String get telemetryHistoryNeedsForeground;

  /// No description provided for @telemetrySessionPolicyChanged.
  ///
  /// In en, this message translates to:
  /// **'Driving or connection state changed during this operation.'**
  String get telemetrySessionPolicyChanged;

  /// No description provided for @telemetrySessionInvalidId.
  ///
  /// In en, this message translates to:
  /// **'This recording id is not valid.'**
  String get telemetrySessionInvalidId;

  /// No description provided for @telemetrySessionNotFound.
  ///
  /// In en, this message translates to:
  /// **'This local recording was not found.'**
  String get telemetrySessionNotFound;

  /// No description provided for @telemetrySessionStorageFailed.
  ///
  /// In en, this message translates to:
  /// **'A local storage operation failed.'**
  String get telemetrySessionStorageFailed;

  /// No description provided for @telemetrySessionShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare or open sharing.'**
  String get telemetrySessionShareFailed;

  /// PidMutationFailure.persistFailed. SharedPreferences reported false; in-memory custom PIDs are left unchanged.
  ///
  /// In en, this message translates to:
  /// **'The custom PID list could not be saved. Nothing was changed.'**
  String get pidMutationPersistFailed;

  /// Connection-confirm refusal when an installed profile's saved vehicle year is outside the catalog range. Not an install sentence; install copy stays on powertrainInstallYearOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'That model year is outside this profile\'s documented year range.'**
  String get powertrainAuthorizeYearOutOfRange;

  /// Connect diagnostic row: phone↔adapter path. Distinct from protocol, ECU answers, and evidence.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get connectionLayerTransport;

  /// Connect diagnostic row: adapter-settled bus protocol. Empty is unknown, not AUTO.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get connectionLayerProtocol;

  /// Connect diagnostic row: controllers that answered. No answers is not observed, not unsupported.
  ///
  /// In en, this message translates to:
  /// **'ECU replies'**
  String get connectionLayerEcu;

  /// Connect diagnostic row: software/bench/field. Demo is software, never field.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get connectionLayerEvidence;

  /// No description provided for @connectionLayerUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get connectionLayerUnknown;

  /// No description provided for @connectionLayerNotObserved.
  ///
  /// In en, this message translates to:
  /// **'Not observed'**
  String get connectionLayerNotObserved;

  /// No description provided for @connectionLayerObserved.
  ///
  /// In en, this message translates to:
  /// **'Observed'**
  String get connectionLayerObserved;

  /// No description provided for @connectionLayerAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get connectionLayerAnswered;

  /// No description provided for @connectionLayerSoftware.
  ///
  /// In en, this message translates to:
  /// **'Software'**
  String get connectionLayerSoftware;

  /// No description provided for @connectionLayerDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get connectionLayerDemo;

  /// No description provided for @connectionLayerBle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth LE'**
  String get connectionLayerBle;

  /// No description provided for @connectionLayerClassic.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Classic'**
  String get connectionLayerClassic;

  /// No description provided for @connectionLayerWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get connectionLayerWifi;

  /// Connect protocol row when ATSP (asked) and ATDPN (settled) differ. Keep both numbers.
  ///
  /// In en, this message translates to:
  /// **'asked {requested}, settled {observed}'**
  String connectionLayerRequestedObserved(String requested, String observed);

  /// Connect protocol row when ATDP names ISO 14230-4 / KWP but ATDPN is not 4 or 5. An ATDP sentence that includes KWP FAST is still not ATDPN 5.
  ///
  /// In en, this message translates to:
  /// **'KWP, 5-baud vs fast not distinguished'**
  String get connectionLayerKwpSubtypeUnknown;

  /// ConnectionFailureAction.openSettings. Permission permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Open system settings.'**
  String get connectionFailureOpenSettings;

  /// ConnectionFailureAction.turnRadioOn. Radio off.
  ///
  /// In en, this message translates to:
  /// **'Turn Bluetooth on.'**
  String get connectionFailureTurnRadioOn;

  /// ConnectionFailureAction.checkDistanceOrPower. Distance and power are possible causes, not a claim that the adapter is dead.
  ///
  /// In en, this message translates to:
  /// **'The adapter may be out of range or unpowered. That is a possible cause, not a finding.'**
  String get connectionFailureCheckDistanceOrPower;

  /// ConnectionFailureAction.checkIgnitionProtocolAdapter. Adapter is up, ECU silent. Not 'the car has no OBD'.
  ///
  /// In en, this message translates to:
  /// **'Check the ignition, the protocol, or the adapter\'s capability. Silence is not proof the vehicle has no OBD.'**
  String get connectionFailureCheckIgnitionProtocolAdapter;

  /// ConnectionFailureAction.retryOrAuto. BUS INIT. Not vehicle unsupported. Auto stays that word.
  ///
  /// In en, this message translates to:
  /// **'Retry, or set the protocol to Auto.'**
  String get connectionFailureRetryOrAuto;

  /// ConnectionFailureAction.keepInvalidAndExport. DATA ERROR / malformed handshake reply. Not a sensor value.
  ///
  /// In en, this message translates to:
  /// **'The reply is invalid. Keep it invalid and export the limited diagnostic; it is not a reading.'**
  String get connectionFailureKeepInvalidAndExport;

  /// No description provided for @settingsCatalogMarketCa.
  ///
  /// In en, this message translates to:
  /// **'Canada (NRCan)'**
  String get settingsCatalogMarketCa;

  /// No description provided for @settingsCaPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Official Canada vehicle catalog'**
  String get settingsCaPickerTitle;

  /// Stops CA/US/TW namesake join. ICE/BEV/PHEV are not collapsed.
  ///
  /// In en, this message translates to:
  /// **'Canada-market Fuel Consumption Ratings rows for {firstYear}–{lastYear} only. ICE, battery-electric, and plug-in hybrid stay separate classes. A matching make/model string is not an EPA or Taiwan configuration.'**
  String settingsCaPickerScope(int firstYear, int lastYear);

  /// No description provided for @settingsCaMotorNotPower.
  ///
  /// In en, this message translates to:
  /// **'Motor power in kilowatts is not wheel horsepower and is not applied.'**
  String get settingsCaMotorNotPower;

  /// No description provided for @settingsCaClassIce.
  ///
  /// In en, this message translates to:
  /// **'ICE'**
  String get settingsCaClassIce;

  /// No description provided for @settingsCaClassBev.
  ///
  /// In en, this message translates to:
  /// **'BEV'**
  String get settingsCaClassBev;

  /// No description provided for @settingsCaClassPhev.
  ///
  /// In en, this message translates to:
  /// **'PHEV'**
  String get settingsCaClassPhev;

  /// No description provided for @settingsCaWillApplyOnly.
  ///
  /// In en, this message translates to:
  /// **'Only {fields} will be applied. Motor kW, fuel consumption, range, CO2, VE, Cd, frontal area, Crr and transmission efficiency stay unresolved.'**
  String settingsCaWillApplyOnly(String fields);

  /// No description provided for @serviceRecipesTitle.
  ///
  /// In en, this message translates to:
  /// **'Service Recipes & Active Diagnostics'**
  String get serviceRecipesTitle;

  /// No description provided for @serviceRecipesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Standard-referenced service recipes and non-actuating capability discovery'**
  String get serviceRecipesSubtitle;

  /// No description provided for @serviceRecipesSafetyBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Zero Live Candidates'**
  String get serviceRecipesSafetyBannerTitle;

  /// No description provided for @serviceRecipesSafetyBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Live physical vehicle actuation is strictly prohibited (0 qualified vehicles). Available recipes are simulation fixtures only.'**
  String get serviceRecipesSafetyBannerBody;

  /// No description provided for @serviceRecipesDiscoverySection.
  ///
  /// In en, this message translates to:
  /// **'Mode 08 Non-Actuating Discovery'**
  String get serviceRecipesDiscoverySection;

  /// No description provided for @serviceRecipesDiscoveryDescription.
  ///
  /// In en, this message translates to:
  /// **'Queries standard base Test IDs (\$00, \$20, ...) over CAN without actuating any component.'**
  String get serviceRecipesDiscoveryDescription;

  /// No description provided for @serviceRecipesDiscoveryButton.
  ///
  /// In en, this message translates to:
  /// **'Discover Mode 08 Supported TIDs'**
  String get serviceRecipesDiscoveryButton;

  /// No description provided for @serviceRecipesDiscovering.
  ///
  /// In en, this message translates to:
  /// **'Querying supported TIDs...'**
  String get serviceRecipesDiscovering;

  /// No description provided for @serviceRecipesDiscoverySuccess.
  ///
  /// In en, this message translates to:
  /// **'Mode 08 is supported by ECU. Supported TIDs: {tids}'**
  String serviceRecipesDiscoverySuccess(String tids);

  /// No description provided for @serviceRecipesDiscoveryUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Mode 08 is not supported by this ECU'**
  String get serviceRecipesDiscoveryUnsupported;

  /// No description provided for @serviceRecipesDiscoveryUnknown.
  ///
  /// In en, this message translates to:
  /// **'Mode 08 support is unknown: {reason}'**
  String serviceRecipesDiscoveryUnknown(String reason);

  /// No description provided for @serviceRecipesDiscoveryPartialWarning.
  ///
  /// In en, this message translates to:
  /// **'Discovery partially completed ({reason}). Uncompleted blocks: {blocks}. Note: Not found does not mean unsupported.'**
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks);

  /// No description provided for @serviceRecipesCatalogSection.
  ///
  /// In en, this message translates to:
  /// **'Available Service Recipes'**
  String get serviceRecipesCatalogSection;

  /// No description provided for @serviceRecipesSimulationBadge.
  ///
  /// In en, this message translates to:
  /// **'Simulation Ready'**
  String get serviceRecipesSimulationBadge;

  /// No description provided for @serviceRecipesLiveBlockedBadge.
  ///
  /// In en, this message translates to:
  /// **'Live Blocked (0 Live Candidates)'**
  String get serviceRecipesLiveBlockedBadge;

  /// No description provided for @serviceRecipesStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard: {standard}'**
  String serviceRecipesStandard(String standard);

  /// No description provided for @serviceRecipesEcuHeader.
  ///
  /// In en, this message translates to:
  /// **'ECU Header: {header}'**
  String serviceRecipesEcuHeader(String header);

  /// No description provided for @serviceRecipesHash.
  ///
  /// In en, this message translates to:
  /// **'Canonical Hash: {hash}'**
  String serviceRecipesHash(String hash);

  /// No description provided for @serviceRecipesDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Service Recipe Details'**
  String get serviceRecipesDetailTitle;

  /// No description provided for @serviceRecipesPreconditions.
  ///
  /// In en, this message translates to:
  /// **'Safety Preconditions'**
  String get serviceRecipesPreconditions;

  /// No description provided for @serviceRecipesRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery Command'**
  String get serviceRecipesRecovery;

  /// No description provided for @serviceRecipesClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get serviceRecipesClose;

  /// No description provided for @serviceRecipesDiscoveryRequiresCan.
  ///
  /// In en, this message translates to:
  /// **'Requires an active OBD-II CAN bus connection.'**
  String get serviceRecipesDiscoveryRequiresCan;

  /// No description provided for @serviceRecipesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading service recipes: {error}'**
  String serviceRecipesLoadError(String error);

  /// No description provided for @serviceRecipesNoPreconditions.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get serviceRecipesNoPreconditions;

  /// No description provided for @settingsServiceRecipesEntry.
  ///
  /// In en, this message translates to:
  /// **'Service Recipes & Active Tests'**
  String get settingsServiceRecipesEntry;

  /// No description provided for @settingsServiceRecipesDesc.
  ///
  /// In en, this message translates to:
  /// **'Inspect workshop service recipes and discover supported Mode 08 tests'**
  String get settingsServiceRecipesDesc;

  /// No description provided for @mode08ReasonUnheaderedLimitation.
  ///
  /// In en, this message translates to:
  /// **'Source attribution and coverage unconfirmed: unheadered responses cannot establish cross-block ECU identity'**
  String get mode08ReasonUnheaderedLimitation;

  /// No description provided for @mode08ReasonNoResponseWithEcu.
  ///
  /// In en, this message translates to:
  /// **'No response on block {block} from {ecu}: {marker}'**
  String mode08ReasonNoResponseWithEcu(String block, String ecu, String marker);

  /// No description provided for @mode08ReasonNoResponse.
  ///
  /// In en, this message translates to:
  /// **'No response on block {block}: {marker}'**
  String mode08ReasonNoResponse(String block, String marker);

  /// No description provided for @mode08ReasonNegativeWithEcu.
  ///
  /// In en, this message translates to:
  /// **'Negative response on block {block} from {ecu} (NRC {nrc})'**
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc);

  /// No description provided for @mode08ReasonNegative.
  ///
  /// In en, this message translates to:
  /// **'Negative response on block {block} (NRC {nrc})'**
  String mode08ReasonNegative(String block, String nrc);

  /// No description provided for @mode08ReasonMalformedWithEcu.
  ///
  /// In en, this message translates to:
  /// **'Malformed response on block {block} from {ecu}: {details}'**
  String mode08ReasonMalformedWithEcu(String block, String ecu, String details);

  /// No description provided for @mode08ReasonMalformed.
  ///
  /// In en, this message translates to:
  /// **'Malformed response on block {block}: {details}'**
  String mode08ReasonMalformed(String block, String details);

  /// No description provided for @mode08ReasonTimeout.
  ///
  /// In en, this message translates to:
  /// **'Query timed out for block {block}'**
  String mode08ReasonTimeout(String block);

  /// No description provided for @mode08ReasonBudgetExceeded.
  ///
  /// In en, this message translates to:
  /// **'Discovery budget reached before all blocks queried'**
  String get mode08ReasonBudgetExceeded;

  /// No description provided for @mode08ReasonSessionDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Session disconnected or superseded during discovery'**
  String get mode08ReasonSessionDisconnected;

  /// No description provided for @mode08ReasonUnqueriedAnnounced.
  ///
  /// In en, this message translates to:
  /// **'Unqueried blocks announced by ECUs: {blocks}'**
  String mode08ReasonUnqueriedAnnounced(String blocks);

  /// No description provided for @mode08ReasonRequiresCanBus.
  ///
  /// In en, this message translates to:
  /// **'Mode 08 capability discovery requires a resolved OBD-II CAN bus'**
  String get mode08ReasonRequiresCanBus;

  /// No description provided for @mode08ReasonUnexpectedExecution.
  ///
  /// In en, this message translates to:
  /// **'Unexpected execution response for supported TID query'**
  String get mode08ReasonUnexpectedExecution;

  /// Title shown in the PID detail pane when no PID is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a PID'**
  String get pidDetailEmptyTitle;

  /// Body copy shown in the PID detail pane when no PID is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose a PID from the list to inspect its definition and live status.'**
  String get pidDetailEmptyBody;

  /// Label for the gauge range row in the PID detail pane.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get pidDetailRangeLabel;

  /// Label for the polling priority row in the PID detail pane.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get pidDetailPriorityLabel;

  /// Label for default CAN header in the PID detail pane.
  ///
  /// In en, this message translates to:
  /// **'Default ({header})'**
  String pidDetailHeaderDefault(String header);

  /// Item in DTC master pane to return to whole-vehicle health and readiness overview.
  ///
  /// In en, this message translates to:
  /// **'System overview'**
  String get dtcSystemOverview;

  /// Badge indicating that this fault code was read during an incomplete category scan.
  ///
  /// In en, this message translates to:
  /// **'Partial scan'**
  String get dtcPartialObservationBadge;

  /// Warning in detail pane when viewing a DTC that came from an incomplete category read.
  ///
  /// In en, this message translates to:
  /// **'This fault code was read, but the scan for this category did not complete across all controllers.'**
  String get dtcPartialObservationBody;

  /// Header for freeze frame snapshot directly associated with the selected DTC.
  ///
  /// In en, this message translates to:
  /// **'Associated freeze frame'**
  String get dtcLinkedFreezeFrameTitle;

  /// Note in detail pane when no freeze frame matches the selected DTC.
  ///
  /// In en, this message translates to:
  /// **'This scan has no freeze frame that can be safely associated with this fault code and controller.'**
  String get dtcNoLinkedFreezeFrame;

  /// Title of the acceleration run instructions panel in performance screen secondary pane.
  ///
  /// In en, this message translates to:
  /// **'Acceleration run guide'**
  String get performanceGuideTitle;

  /// Step 1 of acceleration run instructions.
  ///
  /// In en, this message translates to:
  /// **'1. Choose a target speed, then arm the timer'**
  String get performanceGuideStep1;

  /// Step 2 of acceleration run instructions.
  ///
  /// In en, this message translates to:
  /// **'2. Bring vehicle to a full stop and wait until the run is ready'**
  String get performanceGuideStep2;

  /// Step 3 of acceleration run instructions.
  ///
  /// In en, this message translates to:
  /// **'3. Start accelerating; timing begins automatically when movement is detected'**
  String get performanceGuideStep3;

  /// Step 4 of acceleration run instructions.
  ///
  /// In en, this message translates to:
  /// **'4. Reach the target speed to complete the run'**
  String get performanceGuideStep4;

  /// Status in secondary pane when run is actively underway and initial points are gathering.
  ///
  /// In en, this message translates to:
  /// **'Accelerating... recording speed trace'**
  String get performanceRecordingTrace;

  /// Heading in secondary pane when run is aborted before sufficient data was gathered.
  ///
  /// In en, this message translates to:
  /// **'No analysis data'**
  String get performanceNoAnalysisTitle;

  /// Body in secondary pane explaining why no speed trace or splits are shown after an aborted run.
  ///
  /// In en, this message translates to:
  /// **'This run stopped before enough speed samples were recorded to build a trace or split result.'**
  String get performanceNoAnalysisBody;

  /// ObdConnectionActivity.reconnectingAutomatically. The link dropped after the adapter stopped answering and the app is trying the same adapter once more without being asked; says why a connection started by itself.
  ///
  /// In en, this message translates to:
  /// **'The adapter stopped answering. Reconnecting automatically…'**
  String get connectActivityReconnectingAutomatically;

  /// ObdConnectionActivity.waitingForAdapter. iPhone, Bluetooth LE: the link dropped and the app is waiting for the same adapter to be back in range, for up to half an hour, without being asked.
  ///
  /// In en, this message translates to:
  /// **'The Bluetooth link dropped. Waiting for the adapter to come back…'**
  String get connectActivityWaitingForAdapter;

  /// Dashboard notice after the phone was locked or the app was away and the app went on reading. {duration} is h:mm:ss or m:ss.
  ///
  /// In en, this message translates to:
  /// **'Background monitoring, {duration}'**
  String backgroundMonitoringTitle(String duration);

  /// Second line of the background monitoring notice. {readings} counts the values the car returned meanwhile; {seconds} is the longest stretch without one.
  ///
  /// In en, this message translates to:
  /// **'Readings: {readings} · longest gap: {seconds} s'**
  String backgroundMonitoringReadings(int readings, String seconds);

  /// Third line of the background monitoring notice: how often the Bluetooth link went, and how often it came back and finished its handshake.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth drops: {drops} · reconnected: {returns}'**
  String backgroundMonitoringLinks(int drops, int returns);

  /// Background monitoring notice: the reading stopped by itself. {minutes} comes from BackgroundMonitoringLimits.noVehicleData. Says nothing about why the car did not answer.
  ///
  /// In en, this message translates to:
  /// **'The car sent no data for {minutes} minutes, so reading stopped.'**
  String backgroundMonitoringNoVehicleData(int minutes);

  /// Background monitoring notice: the connection ended while the app was away and was not picked up again.
  ///
  /// In en, this message translates to:
  /// **'The connection ended and was not restored.'**
  String get backgroundMonitoringNotRestored;

  /// ROM workspace and its review page: heading of the panel that lists the files this workspace exported into the app's private storage.
  ///
  /// In en, this message translates to:
  /// **'Exported files in this app'**
  String get ecuStudioRomExportFilesHeading;

  /// ROM workspace, exported files panel: says where exports stay, what 'Save a copy' hands over, and that a copy saved to a cloud folder leaves the phone. The quoted button label must match ecuStudioExportFileSaveCopy.
  ///
  /// In en, this message translates to:
  /// **'Exported files stay in this app\'s private storage until you delete them. Save a copy hands one file to the place you choose in the system dialog. An edited ROM image is your private data: a copy saved to a cloud folder leaves this phone.'**
  String get ecuStudioRomExportFilesNotice;

  /// Logger screen: heading of the panel that lists the CSV logs exported into the app's private storage.
  ///
  /// In en, this message translates to:
  /// **'Exported logs in this app'**
  String get ecuStudioLoggerExportFilesHeading;

  /// Logger screen, exported logs panel: says where logs stay, what 'Save a copy' hands over (the logged values, and the ECU ID only if the user included it), and that a copy saved to a cloud folder leaves the phone. The quoted button label must match ecuStudioExportFileSaveCopy.
  ///
  /// In en, this message translates to:
  /// **'Exported logs stay in this app\'s private storage until you delete them. Save a copy hands one CSV file to the place you choose in the system dialog: its logged values, and the ECU ID if you included it. A copy saved to a cloud folder leaves this phone.'**
  String get ecuStudioLoggerExportFilesNotice;

  /// Exported files panel (ROM workspace and logger): shown while the folder is being listed.
  ///
  /// In en, this message translates to:
  /// **'Reading the list of exported files.'**
  String get ecuStudioExportFilesLoading;

  /// Exported files panel: the folder could not be listed. This does not mean there are no files.
  ///
  /// In en, this message translates to:
  /// **'The list of exported files could not be read.'**
  String get ecuStudioExportFilesListFailed;

  /// Exported files panel: the folder holds no exported file.
  ///
  /// In en, this message translates to:
  /// **'No exported files are stored in this app.'**
  String get ecuStudioExportFilesEmpty;

  /// Exported files panel: the list is cut to the newest files; shown is how many are listed, total how many the folder holds.
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {shown} of {total} files.'**
  String ecuStudioExportFilesMore(int shown, int total);

  /// Exported files panel: size of one listed file in bytes.
  ///
  /// In en, this message translates to:
  /// **'Size in bytes: {count}'**
  String ecuStudioExportFileSize(int count);

  /// Exported files panel: button that opens the system 'save as' dialog for one file. Quoted in the panel notices.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get ecuStudioExportFileSaveCopy;

  /// Exported files panel: what a screen reader says for the 'Save a copy' button of one file.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of {name}'**
  String ecuStudioExportFileSaveCopyOf(String name);

  /// Exported files panel: button that deletes one file from the app's storage, after asking.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ecuStudioExportFileDelete;

  /// Exported files panel: what a screen reader says for the 'Delete' button of one file.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} from this app'**
  String ecuStudioExportFileDeleteOf(String name);

  /// Title of the dialog that asks before an exported file is deleted from the app's storage.
  ///
  /// In en, this message translates to:
  /// **'Delete from this app?'**
  String get ecuStudioExportDeleteTitle;

  /// Body of the delete dialog for one exported file: what is removed, that copies saved elsewhere stay, and that it cannot be undone.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from this app\'s storage. Copies you saved elsewhere are not affected. This cannot be undone.'**
  String ecuStudioExportDeleteBody(String name);

  /// Delete dialog for an exported file: keeps the file.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ecuStudioExportDeleteCancel;

  /// Delete dialog for an exported file: deletes it from the app's storage.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ecuStudioExportDeleteConfirm;

  /// Exported files panel: the system dialog wrote a copy where the user chose.
  ///
  /// In en, this message translates to:
  /// **'A copy of {name} was saved where you chose.'**
  String ecuStudioExportCopySaved(String name);

  /// Exported files panel: the system dialog was closed without choosing a place; nothing was handed over.
  ///
  /// In en, this message translates to:
  /// **'No copy of {name} was saved: the dialog was closed without choosing a place.'**
  String ecuStudioExportCopyCancelled(String name);

  /// Exported files panel: the dialog could not be shown or the copy could not be written; the dialog may already have created an empty or partial file.
  ///
  /// In en, this message translates to:
  /// **'A copy of {name} could not be saved. If the dialog created a file, it may be empty or incomplete.'**
  String ecuStudioExportCopyFailed(String name);

  /// Exported files panel: the file could not be read (or is too large to hand over), so the dialog was not opened.
  ///
  /// In en, this message translates to:
  /// **'{name} could not be read, so nothing was handed over.'**
  String ecuStudioExportUnreadable(String name);

  /// Exported files panel: the file was deleted from the app's storage.
  ///
  /// In en, this message translates to:
  /// **'{name} was deleted from this app.'**
  String ecuStudioExportDeleted(String name);

  /// Exported files panel: the file could not be deleted and is still in the app's storage.
  ///
  /// In en, this message translates to:
  /// **'{name} could not be deleted. It is still in this app\'s storage.'**
  String ecuStudioExportDeleteFailed(String name);

  /// Exported files panel: nothing was copied or deleted because another recording, export or share holds the app's files.
  ///
  /// In en, this message translates to:
  /// **'Nothing was done: another recording, export or share is in progress. Try again when it has finished.'**
  String get ecuStudioExportBusy;

  /// Exported files panel: the file the user acted on is no longer in the app's storage.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer in this app\'s storage.'**
  String ecuStudioExportMissing(String name);

  /// Persistent adapter and identity provenance label when the Android rig uses its network simulator.
  ///
  /// In en, this message translates to:
  /// **'Simulated adapter (rig build)'**
  String get ecuStudioRigAdapter;

  /// Selectable network simulator in the rig adapter list.
  ///
  /// In en, this message translates to:
  /// **'Simulated OpenPort (network)'**
  String get ecuStudioRigCandidate;

  /// Explains the adapter's phone requirement and names the tools available offline.
  ///
  /// In en, this message translates to:
  /// **'The adapter link requires an Android phone with USB host support. You can use the ROM workspace and the simulator offline.'**
  String get ecuStudioOfflineToolsNotice;

  /// Hub and logger refusal when no identity was read on this connection generation.
  ///
  /// In en, this message translates to:
  /// **'Read the ECU identity for this connection in the hub.'**
  String get ecuStudioReadCurrentIdentity;

  /// Explicit action that restores the original synthetic model on the same unit.
  ///
  /// In en, this message translates to:
  /// **'Apply simulated recipe'**
  String get ecuStudioSimApplyRecipe;

  /// The journal panel shows this only after the restored model is durably installed.
  ///
  /// In en, this message translates to:
  /// **'The simulated recipe restored the model’s original contents and normal mode.'**
  String get ecuStudioSimRecipeApplied;

  /// Shown when the interrupted synthetic model cannot be reconstructed from its saved state.
  ///
  /// In en, this message translates to:
  /// **'The interrupted model’s saved state is unavailable. Its outcome is still unknown.'**
  String get ecuStudioSimModelUnavailable;

  /// The operator can see that a recipe request failed before recovery was established.
  ///
  /// In en, this message translates to:
  /// **'The simulated recipe could not finish. Recovery is still required.'**
  String get ecuStudioSimRecipeFailed;

  /// Explains the filename marker displayed on individual exported rig logs.
  ///
  /// In en, this message translates to:
  /// **'Files named ssm-log-simulated-rig-network-… contain data from the network simulator in the rig build.'**
  String get ecuStudioLoggerRigFiles;

  /// Name of the in-memory backup operation.
  ///
  /// In en, this message translates to:
  /// **'Simulated backup'**
  String get ecuStudioSimOperationBackup;

  /// Name of the in-memory programming operation.
  ///
  /// In en, this message translates to:
  /// **'Simulated programming'**
  String get ecuStudioSimOperationProgram;

  /// Preflight check that the reviewed requirements digest matches.
  ///
  /// In en, this message translates to:
  /// **'The requirements match a reviewed digest'**
  String get ecuStudioSimRequirementsTrusted;

  /// Preflight check that connection and app lifecycle remained stable.
  ///
  /// In en, this message translates to:
  /// **'The connection and app stayed active during preflight'**
  String get ecuStudioSimStableContext;

  /// Operator action to observe the reference unit and establish a new simulated journal after loss.
  ///
  /// In en, this message translates to:
  /// **'Recover lost simulation journal'**
  String get ecuStudioSimRecoverJournal;

  /// Shown after a durable recovery observation for the reference unit.
  ///
  /// In en, this message translates to:
  /// **'Simulated recovery recorded'**
  String get ecuStudioSimRecoveryResolved;

  /// Identity panel: the identity read stopped because the link held a request back without sending it (an answer to an earlier request may still arrive). Temporary; not a connection problem.
  ///
  /// In en, this message translates to:
  /// **'The identity read was temporarily refused because an answer to an earlier request may still arrive. Try again in a moment.'**
  String get ecuStudioHubTemporarilyRefused;

  /// ECU Studio logger screen: reason a logging run ended: during the run, the ECU answered a check (ECU init after an unanswered read) with another ECU id or with different supported parameters; nothing more was read.
  ///
  /// In en, this message translates to:
  /// **'While logging, the ECU answered a check with a different ECU ID or different supported parameters. Logging stopped and nothing more was read. Connect to the ECU again.'**
  String get ecuStudioLoggerStopEcuChangedDuringRun;

  /// Identity panel: the read ended without a usable 09 00 support bitmap, so nobody said which identity fields exist; the identity is incomplete.
  ///
  /// In en, this message translates to:
  /// **'The vehicle did not report which identity fields it supports, so this identity is incomplete.'**
  String get ecuStudioHubSupportUnknown;

  /// Identity panel, one field of one responder: this field was never requested (no support bitmap said it exists).
  ///
  /// In en, this message translates to:
  /// **'Not requested'**
  String get ecuStudioHubFieldNotRequested;

  /// Identity panel, one field of one responder: the identity read was interrupted before this field was requested.
  ///
  /// In en, this message translates to:
  /// **'Not read: the read stopped before this field'**
  String get ecuStudioHubFieldNotRead;

  /// Identity panel: during the read, a reply arrived that could not be matched to its request (held back as a possible late reply, cut short, or not an answer); the identity is incomplete and no VIN is confirmed. A new read within about five seconds meets the same hold.
  ///
  /// In en, this message translates to:
  /// **'Some replies during the identity read could not be matched to the request that drew them, so this identity is incomplete and no VIN is confirmed. Wait a few seconds before reading again.'**
  String get ecuStudioHubUncertainReply;

  /// Shown when one or more simulated preflight checks block the run.
  ///
  /// In en, this message translates to:
  /// **'A simulated preflight check blocked the run.'**
  String get ecuStudioSimStopReasonPreflightBlocked;

  /// Shown when the operator declines consent in the simulator.
  ///
  /// In en, this message translates to:
  /// **'Consent was declined for this simulated run.'**
  String get ecuStudioSimStopReasonConsentDenied;

  /// Shown for a cancelled simulated run, including cancellation after a setup change.
  ///
  /// In en, this message translates to:
  /// **'The simulated run was cancelled.'**
  String get ecuStudioSimStopReasonCancelledByOperator;

  /// The existing grant cannot authorize this simulated run. Expiry is one possible cause.
  ///
  /// In en, this message translates to:
  /// **'Consent for this simulated run is no longer valid.'**
  String get ecuStudioSimStopReasonAuthorizationInvalid;

  /// The simulated connection changed since preflight.
  ///
  /// In en, this message translates to:
  /// **'The simulated connection changed after preflight.'**
  String get ecuStudioSimStopReasonConnectionGenerationChanged;

  /// The app lifecycle changed since simulated preflight. The specific lifecycle event is unknown.
  ///
  /// In en, this message translates to:
  /// **'The app changed state after simulated preflight.'**
  String get ecuStudioSimStopReasonLifecycleEpochChanged;

  /// The session lacks exclusive use of the simulated link.
  ///
  /// In en, this message translates to:
  /// **'The simulator lost exclusive use of the link.'**
  String get ecuStudioSimStopReasonLinkOwnershipLost;

  /// The timestamp of the simulated supply reading is outside the permitted freshness window.
  ///
  /// In en, this message translates to:
  /// **'The simulated voltage reading is no longer current.'**
  String get ecuStudioSimStopReasonSupplyStale;

  /// The simulated supply measurement was outside the configured range.
  ///
  /// In en, this message translates to:
  /// **'The simulated voltage reading was outside the allowed range.'**
  String get ecuStudioSimStopReasonSupplyOutOfRange;

  /// The simulator has no usable supply measurement and cannot infer a voltage.
  ///
  /// In en, this message translates to:
  /// **'The simulator has no usable voltage measurement.'**
  String get ecuStudioSimStopReasonSupplyNotMeasured;

  /// A current observation of standstill is unavailable. The actual movement of the simulated vehicle is unknown.
  ///
  /// In en, this message translates to:
  /// **'The simulator cannot confirm the model is currently stationary.'**
  String get ecuStudioSimStopReasonStationaryObservationStale;

  /// The simulated ECU identifier or calibration no longer matches the preflight observation.
  ///
  /// In en, this message translates to:
  /// **'The simulated ECU identity no longer matches preflight.'**
  String get ecuStudioSimStopReasonIdentityChanged;

  /// There is no usable identity observation for the model.
  ///
  /// In en, this message translates to:
  /// **'The simulator could not read the model’s identity.'**
  String get ecuStudioSimStopReasonIdentityNotObserved;

  /// The simulated read returned no usable data for a requested block.
  ///
  /// In en, this message translates to:
  /// **'The simulator could not read the requested memory block.'**
  String get ecuStudioSimStopReasonReadFailed;

  /// The comparison between the simulated memory read and the existing backup did not match.
  ///
  /// In en, this message translates to:
  /// **'The simulated memory read did not match the backup.'**
  String get ecuStudioSimStopReasonBackupMismatch;

  /// The second simulated backup read did not establish that it was identical to the first.
  ///
  /// In en, this message translates to:
  /// **'The simulator could not confirm that both backup reads matched.'**
  String get ecuStudioSimStopReasonBackupNotRepeatable;

  /// The simulated backup check lacked a complete usable read of the required data.
  ///
  /// In en, this message translates to:
  /// **'The simulator could not obtain a complete read for the backup check.'**
  String get ecuStudioSimStopReasonBackupIncomplete;

  /// Only the last simulated request is known to have remained unsent.
  ///
  /// In en, this message translates to:
  /// **'The simulator did not send the last request.'**
  String get ecuStudioSimStopReasonDispatchNotSent;

  /// The effect of the last simulated request is unknown. Preserve this uncertainty.
  ///
  /// In en, this message translates to:
  /// **'The simulator cannot tell whether the last request took effect.'**
  String get ecuStudioSimStopReasonDispatchUncertain;

  /// The model returned a refusal for the last request. That alone does not establish what happened to memory.
  ///
  /// In en, this message translates to:
  /// **'The simulated ECU refused the last request.'**
  String get ecuStudioSimStopReasonDispatchRefusedByEcu;

  /// The verification comparison returned a mismatch for a region of the simulated image.
  ///
  /// In en, this message translates to:
  /// **'Verification reported a mismatch with the simulated image.'**
  String get ecuStudioSimStopReasonVerifyMismatch;

  /// The verification result is unavailable and the simulator cannot infer whether the data matches.
  ///
  /// In en, this message translates to:
  /// **'The simulator received no usable verification result.'**
  String get ecuStudioSimStopReasonVerifyNotObserved;

  /// The simulator could not confirm the model state after the last step. Completion is unverified.
  ///
  /// In en, this message translates to:
  /// **'The simulator could not confirm the model’s final state.'**
  String get ecuStudioSimStopReasonPostObservationFailed;

  /// The final check did not establish all expected conditions for the simulated unit. Do not imply a specific identity or calibration change.
  ///
  /// In en, this message translates to:
  /// **'The final check could not confirm the expected simulated ECU, mode and calibration.'**
  String get ecuStudioSimStopReasonPostIdentityMismatch;

  /// The simulator failed to persist a session record. The fate of any earlier simulated request is a separate fact.
  ///
  /// In en, this message translates to:
  /// **'The simulator could not save the session record.'**
  String get ecuStudioSimStopReasonJournalFailure;

  /// After checking the journal on restart the simulator opens a session for observation only, even if the earlier outcome is unknown.
  ///
  /// In en, this message translates to:
  /// **'After restart, the simulated session is open for observation only.'**
  String get ecuStudioSimStopReasonRestoredFromJournal;

  /// A recovery observation was attempted after the simulated interruption. The result is reported separately.
  ///
  /// In en, this message translates to:
  /// **'The simulator attempted to observe the model after the interruption.'**
  String get ecuStudioSimStopReasonObservedAfterInterruption;

  /// Appends an available retry action to the localized simulator stop reason.
  ///
  /// In en, this message translates to:
  /// **'{reason} Run preflight again.'**
  String ecuStudioSimStopNextPreflight(String reason);

  /// Appends the read-only observation action when available, before the first recovery observation.
  ///
  /// In en, this message translates to:
  /// **'{reason} Observe the simulated ECU to check its current state.'**
  String ecuStudioSimStopNextObserve(String reason);

  /// Appends directions to the simulated result and journal when recovery needs review or the usual actions are unavailable.
  ///
  /// In en, this message translates to:
  /// **'{reason} Review the simulated result and journal for recovery details.'**
  String ecuStudioSimStopNextReview(String reason);

  /// A current observation of standstill is unavailable. The actual movement of the simulated vehicle is unknown.
  ///
  /// In en, this message translates to:
  /// **'The simulator cannot confirm the simulated vehicle is currently stationary.'**
  String get ecuStudioSimVehicleStationarityUnconfirmed;

  /// Simulator-only action and confirmation button for an unresolved rehearsal with no applicable recovery recipe.
  ///
  /// In en, this message translates to:
  /// **'Archive simulated history and start over'**
  String get ecuStudioSimArchiveHistory;

  /// Explains the effect of confirming an archive, the unresolved outcome, local retention and the fresh simulator journal.
  ///
  /// In en, this message translates to:
  /// **'Leave this simulated session unresolved? The simulator will keep its history and any saved checkpoint in a dated archive on this device, then start a new journal.'**
  String get ecuStudioSimArchiveConfirmation;

  /// Status after a simulated archive could not be confirmed or finished.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the archive. Restart the simulator from its journal to check the saved history.'**
  String get ecuStudioSimArchiveFailed;

  /// ROM workspace, file summary: snackbar after the copy-hash button when the system refused to put the hash on the clipboard. Replaces 'Hash copied.' in that case.
  ///
  /// In en, this message translates to:
  /// **'The hash could not be copied.'**
  String get ecuStudioRomHashCopyFailed;

  /// Exported files panel (ROM workspace and logger): outcome after 'Save a copy' when the place chosen in the system dialog gave the app no way to write the file. The operator did not cancel; the place refused. {name} is the file name.
  ///
  /// In en, this message translates to:
  /// **'No copy of {name} was saved: the place you chose did not accept the file.'**
  String ecuStudioExportCopyRefused(String name);

  /// Exported files panel (Android): outcome after 'Save a copy' when the document the operator chose in the system dialog already holds data (an existing file they chose to replace). Nothing was written into it or removed. {name} is the export's file name.
  ///
  /// In en, this message translates to:
  /// **'No copy of {name} was saved: the document you chose already holds data, and this app never writes over a document. Save again and choose a new name.'**
  String ecuStudioExportCopyExists(String name);

  /// Exported files panel on a computer where this build cannot write outside the app (macOS): says why there is no 'Save a copy' button and that the files stay in the app.
  ///
  /// In en, this message translates to:
  /// **'Saving a copy outside the app is not available in this build on this computer. The files stay in the app\'s storage until you delete them.'**
  String get ecuStudioExportSaveCopyUnavailable;

  /// ROM workspace: a file pick (ROM, manifest, definitions or compare file) where the system could not hand over every chosen file; nothing of the pick was used.
  ///
  /// In en, this message translates to:
  /// **'The system could not hand over every chosen file, so none of them was used.'**
  String get ecuStudioRomPickIncomplete;

  /// ROM workspace: opening or comparing a ROM file whose bytes did not add up to the size the system reported for it (a cut-off read or a file that changed while it was read). The file was not used.
  ///
  /// In en, this message translates to:
  /// **'The bytes read do not match the size the system reported for the file. The file was not used.'**
  String get ecuStudioRomLengthMismatch;

  /// ROM workspace review page: result of an export confirmed after the working copy changed (edit, undo, redo or reopen) since its summary was shown. Nothing was written.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: the edits changed after the summary was shown. Review the changes and export again.'**
  String get ecuStudioRomSaveFailedStale;

  /// ROM workspace and review page: the changes summary when the list of changed cells was cut at its cap, so {cells} is a lower bound, not a count. {tables} and {bytes} are exact. Same wording as ecuStudioRomChangesSummary otherwise.
  ///
  /// In en, this message translates to:
  /// **'Changed cells: at least {cells} (the list stops there), in {tables} tables. Bytes that differ from the opened file: {bytes}.'**
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes);

  /// ROM export summary: what an export changed when the list of changed cells was cut at its cap, so {cells} is a lower bound, not a count. {bytes} is exact. Same wording as ecuStudioRomExportChanged otherwise.
  ///
  /// In en, this message translates to:
  /// **'What changed: at least {cells} table cells (the list stops there); {bytes} bytes differ from the opened file.'**
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes);

  /// ROM table page, above the grid of a large table: which rows and columns the grid shows now. The grid shows one window of up to 32 rows by 32 columns; the buttons below move it. Rows and columns are counted from 1.
  ///
  /// In en, this message translates to:
  /// **'Rows {rowFirst} to {rowLast} of {rows}, columns {columnFirst} to {columnLast} of {columns}.'**
  String ecuStudioRomGridWindow(
    int rowFirst,
    int rowLast,
    int rows,
    int columnFirst,
    int columnLast,
    int columns,
  );

  /// ROM table page, large table: button that moves the grid's window up to the previous 32 rows.
  ///
  /// In en, this message translates to:
  /// **'Previous rows'**
  String get ecuStudioRomGridPreviousRows;

  /// ROM table page, large table: button that moves the grid's window down to the next 32 rows.
  ///
  /// In en, this message translates to:
  /// **'Next rows'**
  String get ecuStudioRomGridNextRows;

  /// ROM table page, large table: button that moves the grid's window to the previous 32 columns.
  ///
  /// In en, this message translates to:
  /// **'Previous columns'**
  String get ecuStudioRomGridPreviousColumns;

  /// ROM table page, large table: button that moves the grid's window to the next 32 columns.
  ///
  /// In en, this message translates to:
  /// **'Next columns'**
  String get ecuStudioRomGridNextColumns;

  /// Exported files panel (iOS, and wherever the system dialog writes the file itself): outcome after 'Save a copy' when the system dialog took the file and reported a place. The app could not read the file back there, so it claims no more than the hand-over. {name} is the file name.
  ///
  /// In en, this message translates to:
  /// **'{name} was handed to the place you chose. This app cannot read it back there, and a cloud folder may still be uploading it.'**
  String ecuStudioExportCopyHandedOver(String name);

  /// Exported files panel (Android): outcome after 'Save a copy' when the app wrote the file into the document the operator chose and read it back unchanged. It does not claim the copy is stored for good: a cloud folder may still be uploading it. {name} is the file name.
  ///
  /// In en, this message translates to:
  /// **'{name} was written to the place you chose and read back unchanged. A cloud folder may still be uploading it.'**
  String ecuStudioExportCopyReadBack(String name);

  /// Exported files panel (Android): outcome after 'Save a copy' when no copy was saved and the document the system dialog handed back stays at the chosen place. The app cannot prove it made that document, so it left it there (or removing an incomplete copy failed). It must not ask the user to delete it. {name} is the file name.
  ///
  /// In en, this message translates to:
  /// **'No copy of {name} was saved. The document you chose may remain at that place, empty or holding an incomplete copy.'**
  String ecuStudioExportCopyLeftBehind(String name);

  /// Exported files panel (ROM workspace): outcome after 'Save a copy' when the export's image no longer matches the length and SHA-256 its manifest recorded, so nothing was handed over. {name} is the file name.
  ///
  /// In en, this message translates to:
  /// **'{name} no longer matches what its export recorded, so nothing was handed over.'**
  String ecuStudioExportDamaged(String name);

  /// Exported files panel (ROM workspace): outcome after Delete, which removes both files of an export (the image and its manifest) together. {name} is the file the operator chose to delete.
  ///
  /// In en, this message translates to:
  /// **'{name} and the other file of its export were deleted from this app.'**
  String ecuStudioExportPairDeleted(String name);

  /// Exported files panel (ROM workspace): body of the delete confirmation. An export is an image and its manifest, and Delete removes both. {name} is the file the operator chose, {partner} the other file of the same export.
  ///
  /// In en, this message translates to:
  /// **'{name} and {partner}, the two files of this export, will be removed from this app\'s storage. Copies you saved elsewhere are not affected. This cannot be undone.'**
  String ecuStudioExportDeletePairBody(String name, String partner);

  /// Exported files panel: notice shown when the folder holds items the list does not offer, because they are not part of a complete export the app could check (for example a lone file left by an interrupted export). They are left as they are.
  ///
  /// In en, this message translates to:
  /// **'Some items in this folder are not listed: they are not part of a complete export this app could check. They are left as they are.'**
  String get ecuStudioExportFilesWithheld;

  /// Exported files panel on Windows and Linux: says why there is no 'Save a copy' button. The app's export folders are inside the user's Documents folder there (ecu_studio/exports, ecu_studio/logs), so the files can be copied from there. 'ecu_studio' is a folder name and stays as is.
  ///
  /// In en, this message translates to:
  /// **'Save a copy is not offered on this computer: your exports are already in your Documents folder, under ecu_studio. Copy them from there.'**
  String get ecuStudioExportSaveCopyInDocuments;

  /// ROM workspace export: result when ECU Studio was switched off in Settings while the export files were being written. The export stopped and nothing was kept.
  ///
  /// In en, this message translates to:
  /// **'Nothing was kept: ECU Studio was switched off while the export was being written.'**
  String get ecuStudioRomSaveFailedWithdrawn;

  /// Shown when an external provisioning marker survives loss of the simulation journal directory.
  ///
  /// In en, this message translates to:
  /// **'The simulation journal folder is missing. Restore the folder, then restart from the journal.'**
  String get ecuStudioSimJournalFolderMissing;

  /// Shown when a previously provisioned simulator folder has lost its journal file.
  ///
  /// In en, this message translates to:
  /// **'The simulation journal file is missing. Journal recovery is required.'**
  String get ecuStudioSimJournalFileMissing;

  /// Shown when storage did not supply a readable simulator journal.
  ///
  /// In en, this message translates to:
  /// **'The simulation journal could not be read. Check storage, then restart from the journal.'**
  String get ecuStudioSimJournalReadFailed;

  /// Scope of the model's physical effect counters, which start at zero when the simulator loads or resets.
  ///
  /// In en, this message translates to:
  /// **'Model counters since simulator launch or reset'**
  String get ecuStudioSimCounterScope;

  /// Attempts for a step, including a call proven unsent.
  ///
  /// In en, this message translates to:
  /// **'Simulated backend attempts: {count}'**
  String ecuStudioSimBackendAttempts(int count);

  /// Backend calls that attempted to change model state, including pre-send failures.
  ///
  /// In en, this message translates to:
  /// **'State-changing attempts by the simulated backend: {count}'**
  String ecuStudioSimBackendMutatingAttempts(int count);

  /// Calls issued by the session before learning their dispatch certainty.
  ///
  /// In en, this message translates to:
  /// **'State-changing calls made by the simulated session: {count}'**
  String ecuStudioSimSessionMutatingCalls(int count);

  /// Settings and the ECU Studio opt-in gate. ECU Studio (experimental)
  ///
  /// In en, this message translates to:
  /// **'ECU Studio (experimental)'**
  String get ecuStudioAccessTitle;

  /// Settings and the ECU Studio opt-in gate. ECU Studio is experimental. It has not been verified with a physical adapter or ECU. Vehicle access is read-only. ECU programming is unavailable in this app.
  ///
  /// In en, this message translates to:
  /// **'ECU Studio is experimental. It has not been verified with a physical adapter or ECU. Vehicle access is read-only. ECU programming is unavailable in this app.'**
  String get ecuStudioAccessConsent;

  /// Settings and the ECU Studio opt-in gate. Enable read-only access
  ///
  /// In en, this message translates to:
  /// **'Enable read-only access'**
  String get ecuStudioAccessEnable;

  /// Settings and the ECU Studio opt-in gate. The setting could not be saved. Check it again after restarting the app.
  ///
  /// In en, this message translates to:
  /// **'The setting could not be saved. Check it again after restarting the app.'**
  String get ecuStudioAccessSaveFailed;

  /// Settings and the ECU Studio opt-in gate. Open ECU Studio
  ///
  /// In en, this message translates to:
  /// **'Open ECU Studio'**
  String get ecuStudioAccessOpen;

  /// Settings and the ECU Studio opt-in gate. ECU Studio is off. You can enable it under Experimental in Settings.
  ///
  /// In en, this message translates to:
  /// **'ECU Studio is off. You can enable it under Experimental in Settings.'**
  String get ecuStudioAccessDisabled;

  /// Adapter panel status or control. Use only while parked. This experimental feature only reads vehicle data. ECU programming is unavailable. ECU Studio has no speed reading or automatic speed lockout.
  ///
  /// In en, this message translates to:
  /// **'Use only while parked. This experimental feature only reads vehicle data. ECU programming is unavailable. ECU Studio has no speed reading or automatic speed lockout.'**
  String get ecuStudioHubNotice;

  /// Adapter panel status or control. USB adapter
  ///
  /// In en, this message translates to:
  /// **'USB adapter'**
  String get ecuStudioHubAdapter;

  /// Adapter panel status or control. ISO 15765 with 11-bit CAN at 500 kbit/s only.
  ///
  /// In en, this message translates to:
  /// **'ISO 15765 with 11-bit CAN at 500 kbit/s only.'**
  String get ecuStudioHubConfig;

  /// Adapter panel status or control. Android may end a background session. Closing ECU Studio releases the adapter.
  ///
  /// In en, this message translates to:
  /// **'Android may end a background session. Closing ECU Studio releases the adapter.'**
  String get ecuStudioHubBackground;

  /// Adapter panel status or control. No adapter session
  ///
  /// In en, this message translates to:
  /// **'No adapter session'**
  String get ecuStudioHubIdle;

  /// Adapter panel status or control. Looking for USB adapters
  ///
  /// In en, this message translates to:
  /// **'Looking for USB adapters'**
  String get ecuStudioHubListing;

  /// Adapter panel status or control. Choose an attached device
  ///
  /// In en, this message translates to:
  /// **'Choose an attached device'**
  String get ecuStudioHubCandidates;

  /// Adapter panel status or control. No OpenPort devices found. Check the USB cable.
  ///
  /// In en, this message translates to:
  /// **'No OpenPort devices found. Check the USB cable.'**
  String get ecuStudioHubEmpty;

  /// Adapter panel status or control. Waiting for USB permission
  ///
  /// In en, this message translates to:
  /// **'Waiting for USB permission'**
  String get ecuStudioHubRequesting;

  /// Adapter panel status or control. Opening and identifying the adapter
  ///
  /// In en, this message translates to:
  /// **'Opening and identifying the adapter'**
  String get ecuStudioHubOpening;

  /// Adapter panel status or control. Adapter identified
  ///
  /// In en, this message translates to:
  /// **'Adapter identified'**
  String get ecuStudioHubIdentified;

  /// Adapter panel status or control. Opening the CAN channel
  ///
  /// In en, this message translates to:
  /// **'Opening the CAN channel'**
  String get ecuStudioHubOpeningChannel;

  /// Adapter panel status or control. CAN channel open
  ///
  /// In en, this message translates to:
  /// **'CAN channel open'**
  String get ecuStudioHubChannelOpen;

  /// Adapter panel status or control. Adapter session closed
  ///
  /// In en, this message translates to:
  /// **'Adapter session closed'**
  String get ecuStudioHubClosed;

  /// Adapter panel status or control. Find USB devices
  ///
  /// In en, this message translates to:
  /// **'Find USB devices'**
  String get ecuStudioHubList;

  /// Adapter panel status or control. Request access to {device}
  ///
  /// In en, this message translates to:
  /// **'Request access to {device}'**
  String ecuStudioHubSelect(String device);

  /// Adapter panel status or control. Open CAN channel
  ///
  /// In en, this message translates to:
  /// **'Open CAN channel'**
  String get ecuStudioHubOpenChannel;

  /// Adapter panel status or control. Close session
  ///
  /// In en, this message translates to:
  /// **'Close session'**
  String get ecuStudioHubClose;

  /// Adapter panel status or control. Adapter firmware {version}
  ///
  /// In en, this message translates to:
  /// **'Adapter firmware {version}'**
  String ecuStudioHubFirmware(String version);

  /// Adapter panel status or control. Read adapter pin 16
  ///
  /// In en, this message translates to:
  /// **'Read adapter pin 16'**
  String get ecuStudioHubMeasure;

  /// Adapter panel status or control. Adapter pin 16 has no reading yet.
  ///
  /// In en, this message translates to:
  /// **'Adapter pin 16 has no reading yet.'**
  String get ecuStudioHubPinUnknown;

  /// Reason and next step shown for a USB candidate or adapter session. USB host unavailable. Use an Android phone or tablet with USB host support.
  ///
  /// In en, this message translates to:
  /// **'USB host unavailable. Use an Android phone or tablet with USB host support.'**
  String get ecuStudioHubNoHost;

  /// Reason and next step shown for a USB candidate or adapter session. The adapter disconnected. Reattach it and find devices again.
  ///
  /// In en, this message translates to:
  /// **'The adapter disconnected. Reattach it and find devices again.'**
  String get ecuStudioHubDetached;

  /// Reason and next step shown for a USB candidate or adapter session. The USB device changed. Find devices and select it again.
  ///
  /// In en, this message translates to:
  /// **'The USB device changed. Find devices and select it again.'**
  String get ecuStudioHubChanged;

  /// Reason and next step shown for a USB candidate or adapter session. This device is unsupported. Choose an OpenPort 2.0.
  ///
  /// In en, this message translates to:
  /// **'This device is unsupported. Choose an OpenPort 2.0.'**
  String get ecuStudioHubWrongDevice;

  /// Reason and next step shown for a USB candidate or adapter session. Bootloader mode. Reconnect the adapter in normal mode.
  ///
  /// In en, this message translates to:
  /// **'Bootloader mode. Reconnect the adapter in normal mode.'**
  String get ecuStudioHubBootloader;

  /// Reason and next step shown for a USB candidate or adapter session. Storage mode. Remove the microSD card and reconnect the adapter.
  ///
  /// In en, this message translates to:
  /// **'Storage mode. Remove the microSD card and reconnect the adapter.'**
  String get ecuStudioHubStorage;

  /// Reason and next step shown for a USB candidate or adapter session. USB data interface missing. Choose a normal-mode OpenPort.
  ///
  /// In en, this message translates to:
  /// **'USB data interface missing. Choose a normal-mode OpenPort.'**
  String get ecuStudioHubInterface;

  /// Reason and next step shown for a USB candidate or adapter session. Unexpected USB endpoints. Choose a compatible OpenPort.
  ///
  /// In en, this message translates to:
  /// **'Unexpected USB endpoints. Choose a compatible OpenPort.'**
  String get ecuStudioHubEndpoints;

  /// Reason and next step shown for a USB candidate or adapter session. USB permission denied. Select the device again to request access.
  ///
  /// In en, this message translates to:
  /// **'USB permission denied. Select the device again to request access.'**
  String get ecuStudioHubDenied;

  /// Reason and next step shown for a USB candidate or adapter session. USB permission was withdrawn. Request access again.
  ///
  /// In en, this message translates to:
  /// **'USB permission was withdrawn. Request access again.'**
  String get ecuStudioHubRevoked;

  /// Reason and next step shown for a USB candidate or adapter session. USB access was not granted. Select the device to request permission.
  ///
  /// In en, this message translates to:
  /// **'USB access was not granted. Select the device to request permission.'**
  String get ecuStudioHubGrant;

  /// Reason and next step shown for a USB candidate or adapter session. The adapter is busy. Wait for the current USB operation to finish.
  ///
  /// In en, this message translates to:
  /// **'The adapter is busy. Wait for the current USB operation to finish.'**
  String get ecuStudioHubBusy;

  /// Reason and next step shown for a USB candidate or adapter session. The USB request timed out. Check the adapter connection.
  ///
  /// In en, this message translates to:
  /// **'The USB request timed out. Check the adapter connection.'**
  String get ecuStudioHubTimeout;

  /// Reason and next step shown for a USB candidate or adapter session. USB communication failed. Check the cable before starting a new session.
  ///
  /// In en, this message translates to:
  /// **'USB communication failed. Check the cable before starting a new session.'**
  String get ecuStudioHubIo;

  /// Reason and next step shown for a USB candidate or adapter session. The adapter could not complete the command. Check its connection and mode.
  ///
  /// In en, this message translates to:
  /// **'The adapter could not complete the command. Check its connection and mode.'**
  String get ecuStudioHubAdapterFault;

  /// Reason and next step shown for a USB candidate or adapter session. A command may have been sent. Check the adapter before starting a new session.
  ///
  /// In en, this message translates to:
  /// **'A command may have been sent. Check the adapter before starting a new session.'**
  String get ecuStudioHubUnknownWrite;

  /// Reason and next step shown for a USB candidate or adapter session. An ELM session is connected. Disconnect it before using OpenPort.
  ///
  /// In en, this message translates to:
  /// **'An ELM session is connected. Disconnect it before using OpenPort.'**
  String get ecuStudioHubElm;

  /// Identity panel field, state or disclosure. The session was closed locally.
  ///
  /// In en, this message translates to:
  /// **'The session was closed locally.'**
  String get ecuStudioHubOwner;

  /// Identity panel field, state or disclosure. ECU identity
  ///
  /// In en, this message translates to:
  /// **'ECU identity'**
  String get ecuStudioHubIdentity;

  /// Identity panel field, state or disclosure. Read ECU identity
  ///
  /// In en, this message translates to:
  /// **'Read ECU identity'**
  String get ecuStudioHubReadIdentity;

  /// Identity panel field, state or disclosure. Identity has not been read.
  ///
  /// In en, this message translates to:
  /// **'Identity has not been read.'**
  String get ecuStudioHubNotRead;

  /// Identity panel field, state or disclosure. Reading ECU identity
  ///
  /// In en, this message translates to:
  /// **'Reading ECU identity'**
  String get ecuStudioHubReadingIdentity;

  /// Identity panel field, state or disclosure. The identity read was interrupted. Check the adapter connection.
  ///
  /// In en, this message translates to:
  /// **'The identity read was interrupted. Check the adapter connection.'**
  String get ecuStudioHubInterrupted;

  /// Identity panel field, state or disclosure. Bundled profiles could not be loaded. Reopen ECU Studio to check again.
  ///
  /// In en, this message translates to:
  /// **'Bundled profiles could not be loaded. Reopen ECU Studio to check again.'**
  String get ecuStudioHubProfilesFailed;

  /// Identity panel field, state or disclosure. Responding ECU {address}
  ///
  /// In en, this message translates to:
  /// **'Responding ECU {address}'**
  String ecuStudioHubResponder(String address);

  /// Identity panel field, state or disclosure. Vehicle identification number (VIN)
  ///
  /// In en, this message translates to:
  /// **'Vehicle identification number (VIN)'**
  String get ecuStudioHubVin;

  /// Identity panel field, state or disclosure. Calibration IDs
  ///
  /// In en, this message translates to:
  /// **'Calibration IDs'**
  String get ecuStudioHubCal;

  /// Identity panel field, state or disclosure. Calibration verification numbers (CVNs)
  ///
  /// In en, this message translates to:
  /// **'Calibration verification numbers (CVNs)'**
  String get ecuStudioHubCvns;

  /// Identity panel field, state or disclosure. ECU name
  ///
  /// In en, this message translates to:
  /// **'ECU name'**
  String get ecuStudioHubName;

  /// Identity panel field, state or disclosure. Reveal VIN
  ///
  /// In en, this message translates to:
  /// **'Reveal VIN'**
  String get ecuStudioHubShowVin;

  /// Identity panel field, state or disclosure. Hide VIN
  ///
  /// In en, this message translates to:
  /// **'Hide VIN'**
  String get ecuStudioHubHideVin;

  /// Identity panel field, state or disclosure. Show raw bytes for {field}
  ///
  /// In en, this message translates to:
  /// **'Show raw bytes for {field}'**
  String ecuStudioHubRaw(String field);

  /// Identity panel field, state or disclosure. Value received
  ///
  /// In en, this message translates to:
  /// **'Value received'**
  String get ecuStudioHubOk;

  /// Identity panel field, state or disclosure. No value reported
  ///
  /// In en, this message translates to:
  /// **'No value reported'**
  String get ecuStudioHubAbsent;

  /// Identity panel field, state or disclosure. Unsupported by this ECU
  ///
  /// In en, this message translates to:
  /// **'Unsupported by this ECU'**
  String get ecuStudioHubUnsupported;

  /// Identity panel field, state or disclosure. Malformed reply
  ///
  /// In en, this message translates to:
  /// **'Malformed reply'**
  String get ecuStudioHubMalformed;

  /// Identity panel field, state or disclosure. Negative ECU response
  ///
  /// In en, this message translates to:
  /// **'Negative ECU response'**
  String get ecuStudioHubNegative;

  /// Identity panel field, state or disclosure. One distinct VIN reported
  ///
  /// In en, this message translates to:
  /// **'One distinct VIN reported'**
  String get ecuStudioHubSingle;

  /// Identity panel field, state or disclosure. Responders reported conflicting VINs
  ///
  /// In en, this message translates to:
  /// **'Responders reported conflicting VINs'**
  String get ecuStudioHubConflict;

  /// Profile, eligibility table or tool entry in the hub. ECU profile
  ///
  /// In en, this message translates to:
  /// **'ECU profile'**
  String get ecuStudioHubProfile;

  /// Profile, eligibility table or tool entry in the hub. Profile unknown
  ///
  /// In en, this message translates to:
  /// **'Profile unknown'**
  String get ecuStudioHubProfileUnknown;

  /// Profile, eligibility table or tool entry in the hub. Candidate profile. Still unconfirmed:
  ///
  /// In en, this message translates to:
  /// **'Candidate profile. Still unconfirmed:'**
  String get ecuStudioHubCandidate;

  /// Profile, eligibility table or tool entry in the hub. Multiple profiles match
  ///
  /// In en, this message translates to:
  /// **'Multiple profiles match'**
  String get ecuStudioHubAmbiguous;

  /// Profile, eligibility table or tool entry in the hub. Exact profile match
  ///
  /// In en, this message translates to:
  /// **'Exact profile match'**
  String get ecuStudioHubExact;

  /// Profile, eligibility table or tool entry in the hub. Hardware part number
  ///
  /// In en, this message translates to:
  /// **'Hardware part number'**
  String get ecuStudioHubHardware;

  /// Profile, eligibility table or tool entry in the hub. Vehicle market
  ///
  /// In en, this message translates to:
  /// **'Vehicle market'**
  String get ecuStudioHubMarket;

  /// Profile, eligibility table or tool entry in the hub. Vehicle model year
  ///
  /// In en, this message translates to:
  /// **'Vehicle model year'**
  String get ecuStudioHubYear;

  /// Profile, eligibility table or tool entry in the hub. Transmission type
  ///
  /// In en, this message translates to:
  /// **'Transmission type'**
  String get ecuStudioHubTransmission;

  /// Profile, eligibility table or tool entry in the hub. Evidence claims: {confirmed} confirmed, {inferred} inferred, {unverified} unverified.
  ///
  /// In en, this message translates to:
  /// **'Evidence claims: {confirmed} confirmed, {inferred} inferred, {unverified} unverified.'**
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified);

  /// Profile, eligibility table or tool entry in the hub. Simulated ECU profile
  ///
  /// In en, this message translates to:
  /// **'Simulated ECU profile'**
  String get ecuStudioHubSynthetic;

  /// Profile, eligibility table or tool entry in the hub. Operation eligibility
  ///
  /// In en, this message translates to:
  /// **'Operation eligibility'**
  String get ecuStudioHubOperations;

  /// Profile, eligibility table or tool entry in the hub. Allowed by profile rules
  ///
  /// In en, this message translates to:
  /// **'Allowed by profile rules'**
  String get ecuStudioHubAllowed;

  /// Profile, eligibility table or tool entry in the hub. Blocked by profile rules
  ///
  /// In en, this message translates to:
  /// **'Blocked by profile rules'**
  String get ecuStudioHubBlocked;

  /// Profile, eligibility table or tool entry in the hub. Generic OBD reads
  ///
  /// In en, this message translates to:
  /// **'Generic OBD reads'**
  String get ecuStudioHubGenericRead;

  /// Profile, eligibility table or tool entry in the hub. Enhanced logging
  ///
  /// In en, this message translates to:
  /// **'Enhanced logging'**
  String get ecuStudioHubEnhanced;

  /// Profile, eligibility table or tool entry in the hub. ECU flash backup
  ///
  /// In en, this message translates to:
  /// **'ECU flash backup'**
  String get ecuStudioHubBackup;

  /// Profile, eligibility table or tool entry in the hub. Offline ROM editing
  ///
  /// In en, this message translates to:
  /// **'Offline ROM editing'**
  String get ecuStudioHubEdit;

  /// Profile, eligibility table or tool entry in the hub. Bench ECU programming
  ///
  /// In en, this message translates to:
  /// **'Bench ECU programming'**
  String get ecuStudioHubBench;

  /// Profile, eligibility table or tool entry in the hub. In-vehicle ECU programming
  ///
  /// In en, this message translates to:
  /// **'In-vehicle ECU programming'**
  String get ecuStudioHubLive;

  /// Profile, eligibility table or tool entry in the hub. A live vehicle identity is required.
  ///
  /// In en, this message translates to:
  /// **'A live vehicle identity is required.'**
  String get ecuStudioHubNeedIdentity;

  /// Profile, eligibility table or tool entry in the hub. The identity did not come from a live vehicle.
  ///
  /// In en, this message translates to:
  /// **'The identity did not come from a live vehicle.'**
  String get ecuStudioHubNotLive;

  /// Profile, eligibility table or tool entry in the hub. No ECU profile has been identified.
  ///
  /// In en, this message translates to:
  /// **'No ECU profile has been identified.'**
  String get ecuStudioHubNeedProfile;

  /// Profile, eligibility table or tool entry in the hub. The profile is only a candidate.
  ///
  /// In en, this message translates to:
  /// **'The profile is only a candidate.'**
  String get ecuStudioHubNeedExact;

  /// Profile, eligibility table or tool entry in the hub. The profile has been withdrawn.
  ///
  /// In en, this message translates to:
  /// **'The profile has been withdrawn.'**
  String get ecuStudioHubRevokedProfile;

  /// Profile, eligibility table or tool entry in the hub. The profile does not grant this operation.
  ///
  /// In en, this message translates to:
  /// **'The profile does not grant this operation.'**
  String get ecuStudioHubNotGranted;

  /// Profile, eligibility table or tool entry in the hub. The evidence falls below the required qualification level.
  ///
  /// In en, this message translates to:
  /// **'The evidence falls below the required qualification level.'**
  String get ecuStudioHubLowTier;

  /// Profile, eligibility table or tool entry in the hub. Simulated profiles cannot qualify vehicle operations.
  ///
  /// In en, this message translates to:
  /// **'Simulated profiles cannot qualify vehicle operations.'**
  String get ecuStudioHubFixtureOnly;

  /// Profile, eligibility table or tool entry in the hub. Studio tools
  ///
  /// In en, this message translates to:
  /// **'Studio tools'**
  String get ecuStudioHubTools;

  /// Profile, eligibility table or tool entry in the hub. Offline ROM workspace
  ///
  /// In en, this message translates to:
  /// **'Offline ROM workspace'**
  String get ecuStudioHubRomTool;

  /// Profile, eligibility table or tool entry in the hub. Diagnostic logger
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logger'**
  String get ecuStudioHubLoggerTool;

  /// Profile, eligibility table or tool entry in the hub. Simulated ECU, no adapter traffic
  ///
  /// In en, this message translates to:
  /// **'Simulated ECU, no adapter traffic'**
  String get ecuStudioHubSimTool;

  /// Adapter identification result or provenance of displayed identity. The adapter did not identify itself. Reconnect it in normal mode.
  ///
  /// In en, this message translates to:
  /// **'The adapter did not identify itself. Reconnect it in normal mode.'**
  String get ecuStudioHubIdentifyFailed;

  /// Adapter identification result or provenance of displayed identity. Demo identity (simulated)
  ///
  /// In en, this message translates to:
  /// **'Demo identity (simulated)'**
  String get ecuStudioHubDemo;

  /// Adapter identification result or provenance of displayed identity. Identity from replay
  ///
  /// In en, this message translates to:
  /// **'Identity from replay'**
  String get ecuStudioHubReplay;

  /// Adapter identification result or provenance of displayed identity. Imported identity
  ///
  /// In en, this message translates to:
  /// **'Imported identity'**
  String get ecuStudioHubImported;

  /// Eligibility table blocker. This profile match belongs to another identity.
  ///
  /// In en, this message translates to:
  /// **'This profile match belongs to another identity.'**
  String get ecuStudioHubOtherIdentity;

  /// Eligibility table blocker. This profile revision is no longer current.
  ///
  /// In en, this message translates to:
  /// **'This profile revision is no longer current.'**
  String get ecuStudioHubOldProfile;

  /// Eligibility table blocker. The expected ECU did not report a matching calibration ID.
  ///
  /// In en, this message translates to:
  /// **'The expected ECU did not report a matching calibration ID.'**
  String get ecuStudioHubMissingCal;

  /// Observed adapter reading, identity verdict or raw field disclosure. No identified responder reported a valid VIN
  ///
  /// In en, this message translates to:
  /// **'No identified responder reported a valid VIN'**
  String get ecuStudioHubNone;

  /// Observed adapter reading, identity verdict or raw field disclosure. Adapter pin 16 measured {mv} mV on {date} at {time}.
  ///
  /// In en, this message translates to:
  /// **'Adapter pin 16 measured {mv} mV on {date} at {time}.'**
  String ecuStudioHubReading(int mv, String date, String time);

  /// Observed adapter reading, identity verdict or raw field disclosure. Measured {seconds} s ago
  ///
  /// In en, this message translates to:
  /// **'Measured {seconds} s ago'**
  String ecuStudioHubObservedAge(int seconds);

  /// Observed adapter reading, identity verdict or raw field disclosure. No raw bytes retained.
  ///
  /// In en, this message translates to:
  /// **'No raw bytes retained.'**
  String get ecuStudioHubNoRaw;

  /// Specific refusal and next step in the adapter panel. A USB permission request is pending. Answer the Android permission prompt.
  ///
  /// In en, this message translates to:
  /// **'A USB permission request is pending. Answer the Android permission prompt.'**
  String get ecuStudioHubPermissionPrompt;

  /// Specific refusal and next step in the adapter panel. Android could not request USB access. Select the device again.
  ///
  /// In en, this message translates to:
  /// **'Android could not request USB access. Select the device again.'**
  String get ecuStudioHubPermissionFailed;

  /// Specific refusal and next step in the adapter panel. The adapter is already open. Close its current session.
  ///
  /// In en, this message translates to:
  /// **'The adapter is already open. Close its current session.'**
  String get ecuStudioHubAlreadyOpen;

  /// Specific refusal and next step in the adapter panel. The previous session is releasing the USB interface. Wait for it to finish.
  ///
  /// In en, this message translates to:
  /// **'The previous session is releasing the USB interface. Wait for it to finish.'**
  String get ecuStudioHubReleasing;

  /// Specific refusal and next step in the adapter panel. USB events are unavailable. Reopen ECU Studio.
  ///
  /// In en, this message translates to:
  /// **'USB events are unavailable. Reopen ECU Studio.'**
  String get ecuStudioHubEvents;

  /// Specific refusal and next step in the adapter panel. The USB device could not be opened. Reconnect it.
  ///
  /// In en, this message translates to:
  /// **'The USB device could not be opened. Reconnect it.'**
  String get ecuStudioHubOpenFailed;

  /// Specific refusal and next step in the adapter panel. The USB interface could not be reserved. Close any app using the adapter.
  ///
  /// In en, this message translates to:
  /// **'The USB interface could not be reserved. Close any app using the adapter.'**
  String get ecuStudioHubClaimFailed;

  /// Specific refusal and next step in the adapter panel. USB opening was cancelled. Select the device again.
  ///
  /// In en, this message translates to:
  /// **'USB opening was cancelled. Select the device again.'**
  String get ecuStudioHubCancelled;

  /// Specific refusal and next step in the adapter panel. The Android USB service failed. Restart the app.
  ///
  /// In en, this message translates to:
  /// **'The Android USB service failed. Restart the app.'**
  String get ecuStudioHubPlatform;

  /// Specific refusal and next step in the adapter panel. The USB service returned an unreadable reply. Restart the app.
  ///
  /// In en, this message translates to:
  /// **'The USB service returned an unreadable reply. Restart the app.'**
  String get ecuStudioHubUsbReply;

  /// Specific refusal and next step in the adapter panel. The USB command was not sent. Check the adapter connection.
  ///
  /// In en, this message translates to:
  /// **'The USB command was not sent. Check the adapter connection.'**
  String get ecuStudioHubNotSent;

  /// Specific refusal and next step in the adapter panel. The adapter rejected the command. Check its operating mode.
  ///
  /// In en, this message translates to:
  /// **'The adapter rejected the command. Check its operating mode.'**
  String get ecuStudioHubRejected;

  /// Specific refusal and next step in the adapter panel. The adapter returned an unexpected reply. Check its operating mode.
  ///
  /// In en, this message translates to:
  /// **'The adapter returned an unexpected reply. Check its operating mode.'**
  String get ecuStudioHubAdapterReply;

  /// Specific refusal and next step in the adapter panel. The adapter data stream lost synchronization. Reconnect the adapter.
  ///
  /// In en, this message translates to:
  /// **'The adapter data stream lost synchronization. Reconnect the adapter.'**
  String get ecuStudioHubSyncLost;

  /// Specific refusal and next step in the adapter panel. The command does not apply to this session stage. Start a new session.
  ///
  /// In en, this message translates to:
  /// **'The command does not apply to this session stage. Start a new session.'**
  String get ecuStudioHubStageChanged;

  /// Operation eligibility reason when this profile revision is absent from the registry of revisions reviewed for vehicle use.
  ///
  /// In en, this message translates to:
  /// **'This profile revision has not been approved for use with a vehicle.'**
  String get ecuStudioHubProfileNotTrusted;

  /// App bar title of the offline ROM workspace screen.
  ///
  /// In en, this message translates to:
  /// **'ROM workspace'**
  String get ecuStudioRomTitle;

  /// First paragraph of the ROM workspace. Tells the reader that the screen is offline and sends nothing anywhere.
  ///
  /// In en, this message translates to:
  /// **'Everything on this screen works on files on this device. Nothing is sent to a vehicle, an adapter or the network.'**
  String get ecuStudioRomIntro;

  /// Section heading above the opened ROM file summary.
  ///
  /// In en, this message translates to:
  /// **'ROM file'**
  String get ecuStudioRomFileSection;

  /// Headline of the empty state shown before any ROM file is opened.
  ///
  /// In en, this message translates to:
  /// **'No ROM file open'**
  String get ecuStudioRomFileEmptyTitle;

  /// Body of the empty state. Says what opening a file does: the file is read into memory and not uploaded, and on Android the temporary copy the file picker makes in the app cache is deleted as soon as the app is done with the file.
  ///
  /// In en, this message translates to:
  /// **'Open a ROM file you own to view its tables. The file is read into memory and is not uploaded. On Android, choosing a file makes a temporary copy of it in this app\'s cache; the app deletes that copy as soon as it is done with the file.'**
  String get ecuStudioRomFileEmptyBody;

  /// Button that opens the system file dialog to choose a ROM file.
  ///
  /// In en, this message translates to:
  /// **'Open ROM file'**
  String get ecuStudioRomOpenFile;

  /// Button shown once a ROM file is open; it opens a different one.
  ///
  /// In en, this message translates to:
  /// **'Open another ROM file'**
  String get ecuStudioRomOpenAnotherFile;

  /// Label before the base name of the opened file.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get ecuStudioRomFileNameLabel;

  /// Label before the length of the opened file, given as a number of bytes.
  ///
  /// In en, this message translates to:
  /// **'Length in bytes'**
  String get ecuStudioRomFileLengthLabel;

  /// Label before the shortened SHA-256 hash of a file's content.
  ///
  /// In en, this message translates to:
  /// **'Content hash (SHA-256)'**
  String get ecuStudioRomHashLabel;

  /// Tooltip and screen-reader label of the button that copies the full hash to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy the full hash'**
  String get ecuStudioRomCopyHash;

  /// Short confirmation after the hash was copied.
  ///
  /// In en, this message translates to:
  /// **'Hash copied.'**
  String get ecuStudioRomHashCopied;

  /// Provenance statement shown for a file with no validated manifest. It must say the origin of the bytes is unknown.
  ///
  /// In en, this message translates to:
  /// **'Imported file. Which of its bytes were really read from an ECU is not known.'**
  String get ecuStudioRomProvenanceImported;

  /// Provenance statement when a manifest validated against the file. It repeats the manifest's claim and says the app cannot check it.
  ///
  /// In en, this message translates to:
  /// **'The manifest states that {read} of {total} bytes were read from an ECU. This app cannot check that statement.'**
  String ecuStudioRomProvenanceManifest(int read, int total);

  /// Origin recorded in a validated manifest: the image was imported from a desktop tool.
  ///
  /// In en, this message translates to:
  /// **'Origin recorded in the manifest: imported from a desktop tool.'**
  String get ecuStudioRomOriginDesktopImport;

  /// Origin recorded in a validated manifest: the image was read back from an ECU.
  ///
  /// In en, this message translates to:
  /// **'Origin recorded in the manifest: read back from an ECU.'**
  String get ecuStudioRomOriginEcuReadback;

  /// Origin recorded in a validated manifest: synthetic test data. Must say it is not from a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Origin recorded in the manifest: synthetic test data, not from a vehicle.'**
  String get ecuStudioRomOriginSynthetic;

  /// Origin recorded in a validated manifest: an edited export of another image.
  ///
  /// In en, this message translates to:
  /// **'Origin recorded in the manifest: an edited export of another image.'**
  String get ecuStudioRomOriginEditedExport;

  /// Button that opens the file dialog to choose a backup manifest for the opened ROM file.
  ///
  /// In en, this message translates to:
  /// **'Open backup manifest'**
  String get ecuStudioRomOpenManifest;

  /// Button that drops the opened manifest so the file counts as a plain import again.
  ///
  /// In en, this message translates to:
  /// **'Remove manifest'**
  String get ecuStudioRomRemoveManifest;

  /// Label before the base name of the opened manifest file.
  ///
  /// In en, this message translates to:
  /// **'Manifest file'**
  String get ecuStudioRomManifestFileLabel;

  /// Manifest verdict: no manifest is open.
  ///
  /// In en, this message translates to:
  /// **'No manifest is open for this file.'**
  String get ecuStudioRomManifestNone;

  /// Manifest verdict: the manifest agrees with the file in length, hash and declared fill bytes.
  ///
  /// In en, this message translates to:
  /// **'The manifest matches this file: same length, same hash, and the fill bytes it declares are present.'**
  String get ecuStudioRomManifestValidated;

  /// Manifest verdict: the manifest describes a file of another length.
  ///
  /// In en, this message translates to:
  /// **'The manifest describes a file of a different length than this one.'**
  String get ecuStudioRomManifestLengthMismatch;

  /// Manifest verdict: the manifest's hash differs from the file's.
  ///
  /// In en, this message translates to:
  /// **'The manifest describes different content: its hash differs from this file\'s.'**
  String get ecuStudioRomManifestShaMismatch;

  /// Manifest verdict: the manifest declares a filled region that the file does not contain.
  ///
  /// In en, this message translates to:
  /// **'The manifest declares a filled region that this file does not contain.'**
  String get ecuStudioRomManifestFillMismatch;

  /// Rejection of a chosen ROM file: it has no bytes.
  ///
  /// In en, this message translates to:
  /// **'The file is empty.'**
  String get ecuStudioRomImageEmpty;

  /// Rejection of a chosen ROM file: larger than the 8 MiB cap.
  ///
  /// In en, this message translates to:
  /// **'The file is larger than the 8 MiB this workspace accepts.'**
  String get ecuStudioRomImageOversize;

  /// Rejection of a chosen ROM file: the content is not a sequence of byte values.
  ///
  /// In en, this message translates to:
  /// **'The file content is not a sequence of bytes.'**
  String get ecuStudioRomImageNonByte;

  /// Failure: the system file dialog could not be shown.
  ///
  /// In en, this message translates to:
  /// **'The file dialog could not be opened.'**
  String get ecuStudioRomPickerFailed;

  /// Failure: the chosen file could not be read.
  ///
  /// In en, this message translates to:
  /// **'The file could not be read.'**
  String get ecuStudioRomReadFailed;

  /// Failure: two chosen definition files have the same file name.
  ///
  /// In en, this message translates to:
  /// **'Two of the files have the same name. Rename one and import again.'**
  String get ecuStudioRomDuplicateFileName;

  /// Manifest rejection: the file is larger than the app accepts.
  ///
  /// In en, this message translates to:
  /// **'The manifest is larger than this app accepts.'**
  String get ecuStudioRomManifestTooLarge;

  /// Manifest rejection: the file is not a JSON object, so it is not a manifest written by this app.
  ///
  /// In en, this message translates to:
  /// **'This is not a manifest written by this app: the file is not a JSON object.'**
  String get ecuStudioRomManifestNotJson;

  /// Manifest rejection: it contains a field the app does not know.
  ///
  /// In en, this message translates to:
  /// **'The manifest contains a field this app does not know.'**
  String get ecuStudioRomManifestUnknownKey;

  /// Manifest rejection: a required field is absent.
  ///
  /// In en, this message translates to:
  /// **'The manifest lacks a required field.'**
  String get ecuStudioRomManifestMissingKey;

  /// Manifest rejection: a field has the wrong JSON type.
  ///
  /// In en, this message translates to:
  /// **'A manifest field has the wrong type.'**
  String get ecuStudioRomManifestWrongType;

  /// Manifest rejection: unsupported schema version.
  ///
  /// In en, this message translates to:
  /// **'The manifest uses a schema version this app does not support.'**
  String get ecuStudioRomManifestSchemaVersion;

  /// Manifest rejection: a field holds a value outside the set the app knows.
  ///
  /// In en, this message translates to:
  /// **'A manifest field holds a value this app does not know.'**
  String get ecuStudioRomManifestUnknownValue;

  /// Manifest rejection: a field holds an invalid value (hash, length, text, timestamp, interval, revision or fill byte).
  ///
  /// In en, this message translates to:
  /// **'A manifest field holds an invalid value.'**
  String get ecuStudioRomManifestInvalidValue;

  /// Manifest rejection: the coverage list has a gap, an overlap, runs past the end, is empty or has too many segments.
  ///
  /// In en, this message translates to:
  /// **'The manifest\'s coverage list does not describe every byte of the file exactly once.'**
  String get ecuStudioRomManifestCoverage;

  /// Manifest rejection: fields contradict each other (baseline, parent, verification or origin rules).
  ///
  /// In en, this message translates to:
  /// **'Fields of the manifest contradict each other.'**
  String get ecuStudioRomManifestContradiction;

  /// Small line under a rejection sentence giving the engine's reason code, which is an identifier and is not translated.
  ///
  /// In en, this message translates to:
  /// **'Reason code: {code}'**
  String ecuStudioRomDetailCode(String code);

  /// Small line under a manifest rejection naming the schema field at fault.
  ///
  /// In en, this message translates to:
  /// **'Field at fault: {field}'**
  String ecuStudioRomDetailField(String field);

  /// Small line under a definition rejection naming the file at fault by its base name.
  ///
  /// In en, this message translates to:
  /// **'File at fault: {file}'**
  String ecuStudioRomDetailFile(String file);

  /// Small line under a definition rejection quoting the id or reference the rejection names.
  ///
  /// In en, this message translates to:
  /// **'Named by the rejection: {subject}'**
  String ecuStudioRomDetailSubject(String subject);

  /// Section heading above the ECU profile choice.
  ///
  /// In en, this message translates to:
  /// **'ECU profile'**
  String get ecuStudioRomProfileSection;

  /// Explains that choosing a profile is the operator's own statement and is not detected from the file.
  ///
  /// In en, this message translates to:
  /// **'Choose the ECU this file is meant for. The choice is your statement; the app does not detect it from the file or its name.'**
  String get ecuStudioRomProfileIntro;

  /// Button that opens the list of bundled ECU profiles.
  ///
  /// In en, this message translates to:
  /// **'Choose ECU profile'**
  String get ecuStudioRomChooseProfile;

  /// Title of the dialog listing the bundled ECU profiles.
  ///
  /// In en, this message translates to:
  /// **'Which ECU is this file for?'**
  String get ecuStudioRomProfilePickerTitle;

  /// Option in the profile list that withdraws the choice.
  ///
  /// In en, this message translates to:
  /// **'No profile'**
  String get ecuStudioRomProfileNoneOption;

  /// Shown once a profile is chosen. Labels the choice as the operator's statement.
  ///
  /// In en, this message translates to:
  /// **'Your statement: this file is for profile {id}, revision {revision}.'**
  String ecuStudioRomProfileStatement(String id, int revision);

  /// Second line of a profile in the list and in the panel: microcontroller name and ROM size from the profile.
  ///
  /// In en, this message translates to:
  /// **'Microcontroller {mcu}, ROM size {size} bytes'**
  String ecuStudioRomProfileRowDetail(String mcu, int size);

  /// Screen-reader label of the progress indicator while bundled profiles load.
  ///
  /// In en, this message translates to:
  /// **'Loading the bundled ECU profiles'**
  String get ecuStudioRomProfilesLoading;

  /// Shown when the build bundles no ECU profile.
  ///
  /// In en, this message translates to:
  /// **'No ECU profile is bundled with this build, so tables stay view only.'**
  String get ecuStudioRomProfilesEmpty;

  /// Shown when the bundled ECU profiles failed to load or validate.
  ///
  /// In en, this message translates to:
  /// **'The bundled ECU profiles could not be loaded, so none can be chosen.'**
  String get ecuStudioRomProfilesError;

  /// Label on a synthetic profile, in the list and in the panel. Must say it describes no real ECU.
  ///
  /// In en, this message translates to:
  /// **'Synthetic profile for testing. It describes no real ECU.'**
  String get ecuStudioRomProfileSynthetic;

  /// Geometry check: the ROM size the profile states next to the length of the opened file.
  ///
  /// In en, this message translates to:
  /// **'ROM size in the profile: {expected} bytes. Length of this file: {actual} bytes.'**
  String ecuStudioRomProfileSizes(int expected, int actual);

  /// Profile verdict: no profile is chosen.
  ///
  /// In en, this message translates to:
  /// **'No profile is chosen, so tables stay view only.'**
  String get ecuStudioRomProfileCompatNone;

  /// Profile verdict: the file length equals the profile's ROM size. Says nothing more than that.
  ///
  /// In en, this message translates to:
  /// **'The file length equals the profile\'s ROM size. Nothing else about the file was checked against the profile.'**
  String get ecuStudioRomProfileCompatMatch;

  /// Profile verdict: the file length differs from the profile's ROM size.
  ///
  /// In en, this message translates to:
  /// **'The file length differs from the profile\'s ROM size, so tables stay view only.'**
  String get ecuStudioRomProfileCompatMismatch;

  /// Evidence status of the profile's offline-edit grant: synthetic fixture.
  ///
  /// In en, this message translates to:
  /// **'Evidence behind this profile: a synthetic fixture, with no real ECU behind it.'**
  String get ecuStudioRomTierSynthetic;

  /// Evidence status of the profile's offline-edit grant: no reviewed source yet.
  ///
  /// In en, this message translates to:
  /// **'Evidence behind this profile: no reviewed source yet.'**
  String get ecuStudioRomTierNeedsSource;

  /// Evidence status of the profile's offline-edit grant: source reviewed, not checked on a bench.
  ///
  /// In en, this message translates to:
  /// **'Evidence behind this profile: a source was reviewed; nothing was checked on a bench.'**
  String get ecuStudioRomTierNeedsBench;

  /// Evidence status of the profile's offline-edit grant: checked on a bench.
  ///
  /// In en, this message translates to:
  /// **'Evidence behind this profile: checked on a bench, not on a vehicle.'**
  String get ecuStudioRomTierBench;

  /// Evidence status of the profile's offline-edit grant: checked on a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Evidence behind this profile: checked on a vehicle.'**
  String get ecuStudioRomTierVehicle;

  /// Why editing is off: the chosen profile has been revoked.
  ///
  /// In en, this message translates to:
  /// **'This profile has been revoked, so editing is off.'**
  String get ecuStudioRomEditBlockRevoked;

  /// Why editing is off: the chosen profile is not a current revision of the bundled profiles (superseded or not loaded from them).
  ///
  /// In en, this message translates to:
  /// **'This profile is not a current revision in the bundled set, so editing is off.'**
  String get ecuStudioRomEditBlockNotCurrent;

  /// Why editing is off: the chosen profile does not grant offline editing.
  ///
  /// In en, this message translates to:
  /// **'This profile does not grant offline editing, so editing is off.'**
  String get ecuStudioRomEditBlockNotGranted;

  /// Why editing is off: a profile rule this screen does not list.
  ///
  /// In en, this message translates to:
  /// **'A rule of this profile blocks editing for a reason this screen does not list, so editing is off.'**
  String get ecuStudioRomEditBlockOther;

  /// Section heading above the imported definition files.
  ///
  /// In en, this message translates to:
  /// **'Definition files'**
  String get ecuStudioRomDefinitionSection;

  /// Explains what to import in the definition section.
  ///
  /// In en, this message translates to:
  /// **'Import the XML definition files for this ROM (RomRaider or EcuFlash style). One definition may need several files.'**
  String get ecuStudioRomDefinitionIntro;

  /// Button that opens the file dialog to add definition files.
  ///
  /// In en, this message translates to:
  /// **'Import definition files'**
  String get ecuStudioRomImportDefinitions;

  /// Button that forgets every imported definition file.
  ///
  /// In en, this message translates to:
  /// **'Remove all definition files'**
  String get ecuStudioRomClearDefinitions;

  /// Shown when no definition file has been imported.
  ///
  /// In en, this message translates to:
  /// **'No definition file imported.'**
  String get ecuStudioRomDefinitionNone;

  /// Heading above the list of definition ids found in the imported files.
  ///
  /// In en, this message translates to:
  /// **'Definitions found in the files: {count}'**
  String ecuStudioRomDefinitionIdsFound(int count);

  /// Prompt shown when the files hold several definitions and none is chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Several definitions were found. Choose the one for this file; the app does not choose for you.'**
  String get ecuStudioRomDefinitionChoose;

  /// Button that opens the list of definition IDs found in the imported files, so the operator picks the one for this ROM file.
  ///
  /// In en, this message translates to:
  /// **'Choose definition'**
  String get ecuStudioRomChooseDefinition;

  /// Label of the search field above the list of definition IDs.
  ///
  /// In en, this message translates to:
  /// **'Search definitions by ID'**
  String get ecuStudioRomSearchDefinitions;

  /// Shown in the definition ID list when the search matches no ID.
  ///
  /// In en, this message translates to:
  /// **'No definition ID matches the search.'**
  String get ecuStudioRomNoDefinitionMatches;

  /// Names the chosen definition by its id.
  ///
  /// In en, this message translates to:
  /// **'Chosen definition: {id}'**
  String ecuStudioRomDefinitionChosen(String id);

  /// Lists the inheritance chain of the chosen definition, base first.
  ///
  /// In en, this message translates to:
  /// **'Inherits in this order, base first: {chain}'**
  String ecuStudioRomDefinitionChain(String chain);

  /// Screen-reader label of a progress indicator while files are read or parsed.
  ///
  /// In en, this message translates to:
  /// **'Working on the files'**
  String get ecuStudioRomWorking;

  /// Definition verdict: no definition is chosen.
  ///
  /// In en, this message translates to:
  /// **'No definition is chosen, so no table can be listed.'**
  String get ecuStudioRomDefCompatNone;

  /// Definition verdict: file size and internal id agree with the definition.
  ///
  /// In en, this message translates to:
  /// **'The definition matches this file: the size and the internal ID agree.'**
  String get ecuStudioRomDefCompatMatch;

  /// Definition verdict: the definition is for a file of another size.
  ///
  /// In en, this message translates to:
  /// **'Size mismatch: the definition is for a file of a different size. Tables are view only.'**
  String get ecuStudioRomDefCompatSize;

  /// Definition verdict: the internal id in the file differs from the definition's.
  ///
  /// In en, this message translates to:
  /// **'ID mismatch: the internal ID in this file differs from the definition\'s. Tables are view only.'**
  String get ecuStudioRomDefCompatId;

  /// Definition verdict: the definition gives nothing to check it against the file.
  ///
  /// In en, this message translates to:
  /// **'Not checkable: the definition gives no way to check that it belongs to this file. Tables are view only.'**
  String get ecuStudioRomDefCompatNotCheckable;

  /// Definition rejection: no file was given.
  ///
  /// In en, this message translates to:
  /// **'No definition file was given.'**
  String get ecuStudioRomDefFailEmptySet;

  /// Definition rejection: more files in the set than the importer accepts. {limit} is that number of files.
  ///
  /// In en, this message translates to:
  /// **'Too many files: one set holds at most {limit}.'**
  String ecuStudioRomDefFailTooManyFiles(int limit);

  /// Definition rejection: the files together exceed the size the importer accepts. {limit} is that size in MiB.
  ///
  /// In en, this message translates to:
  /// **'The files together are larger than the {limit} MiB limit.'**
  String ecuStudioRomDefFailSetTooLarge(int limit);

  /// Definition rejection: one file exceeds the size the importer accepts. {limit} is that size in MiB.
  ///
  /// In en, this message translates to:
  /// **'Too large: a file is over the {limit} MiB limit.'**
  String ecuStudioRomDefFailFileTooLarge(int limit);

  /// Definition rejection: a file has no content.
  ///
  /// In en, this message translates to:
  /// **'A definition file is empty.'**
  String get ecuStudioRomDefFailFileEmpty;

  /// Definition rejection: a file name is not acceptable.
  ///
  /// In en, this message translates to:
  /// **'A file name is not acceptable as a definition name.'**
  String get ecuStudioRomDefFailFileName;

  /// Definition rejection: the text encoding is malformed or unsupported.
  ///
  /// In en, this message translates to:
  /// **'The text encoding of a file cannot be read.'**
  String get ecuStudioRomDefFailEncoding;

  /// Definition rejection: a file has a document type declaration (DOCTYPE) the importer does not accept, because it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.
  ///
  /// In en, this message translates to:
  /// **'A file contains a DOCTYPE declaration this app does not accept: it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.'**
  String get ecuStudioRomDefFailDoctype;

  /// Definition rejection: a file declares XML entities or refers to an entity other than the five standard ones and numeric character references.
  ///
  /// In en, this message translates to:
  /// **'A file declares or uses XML entities other than the standard ones. Such files are refused.'**
  String get ecuStudioRomDefFailEntity;

  /// Definition rejection: the file is not well-formed XML.
  ///
  /// In en, this message translates to:
  /// **'A file is not well-formed XML.'**
  String get ecuStudioRomDefFailMalformedXml;

  /// Definition rejection: the file exceeds a limit of the XML reader (elements, depth, attributes, text or tables).
  ///
  /// In en, this message translates to:
  /// **'A file exceeds a limit of the XML reader.'**
  String get ecuStudioRomDefFailXmlLimit;

  /// Definition rejection: the file is neither a RomRaider nor an EcuFlash definition.
  ///
  /// In en, this message translates to:
  /// **'A file is neither a RomRaider nor an EcuFlash definition.'**
  String get ecuStudioRomDefFailUnexpectedRoot;

  /// Definition rejection: one inheritance chain mixes the two formats.
  ///
  /// In en, this message translates to:
  /// **'One inheritance chain mixes RomRaider and EcuFlash definitions.'**
  String get ecuStudioRomDefFailMixedFormat;

  /// Definition rejection: a definition has no id.
  ///
  /// In en, this message translates to:
  /// **'A definition has no ID.'**
  String get ecuStudioRomDefFailMissingId;

  /// Definition rejection: two definitions share one id.
  ///
  /// In en, this message translates to:
  /// **'Two definitions share the same ID.'**
  String get ecuStudioRomDefFailDuplicateId;

  /// Definition rejection: a number or a byte order in a definition cannot be read.
  ///
  /// In en, this message translates to:
  /// **'A definition holds a number or a byte order that cannot be read.'**
  String get ecuStudioRomDefFailBadValue;

  /// Definition rejection: a definition names the same scaling or the same base twice.
  ///
  /// In en, this message translates to:
  /// **'A definition names the same scaling or the same base twice.'**
  String get ecuStudioRomDefFailDuplicateName;

  /// Definition rejection: a definition refers to another file by path.
  ///
  /// In en, this message translates to:
  /// **'A definition refers to another file by a path. Only plain names are accepted.'**
  String get ecuStudioRomDefFailPathReference;

  /// Definition rejection: a base definition is not among the imported files.
  ///
  /// In en, this message translates to:
  /// **'Missing base: a definition inherits from one that is not in the imported files. Import the file that contains it.'**
  String get ecuStudioRomDefFailMissingBase;

  /// Definition rejection: definitions inherit from each other in a cycle.
  ///
  /// In en, this message translates to:
  /// **'Inheritance cycle: the definitions inherit from each other in a circle.'**
  String get ecuStudioRomDefFailCycle;

  /// Definition rejection: the inheritance chain is deeper than eight levels.
  ///
  /// In en, this message translates to:
  /// **'The inheritance chain is deeper than 8 levels.'**
  String get ecuStudioRomDefFailTooDeep;

  /// Definition rejection: the chosen id is not in the imported files.
  ///
  /// In en, this message translates to:
  /// **'The chosen definition is not in the imported files.'**
  String get ecuStudioRomDefFailUnknownDefinition;

  /// Section heading above the table browser.
  ///
  /// In en, this message translates to:
  /// **'Calibration tables'**
  String get ecuStudioRomTablesSection;

  /// Shown in the table browser when no definition is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a definition to list the tables of this file.'**
  String get ecuStudioRomTablesNeedDefinition;

  /// Count of tables that can be edited, at the top of the table browser.
  ///
  /// In en, this message translates to:
  /// **'Can be edited: {count}'**
  String ecuStudioRomCountEditable(int count);

  /// Count of view-only tables, at the top of the table browser.
  ///
  /// In en, this message translates to:
  /// **'View only: {count}'**
  String ecuStudioRomCountViewOnly(int count);

  /// Count of tables that cannot be shown, at the top of the table browser.
  ///
  /// In en, this message translates to:
  /// **'Cannot be shown: {count}'**
  String ecuStudioRomCountUnavailable(int count);

  /// Label and hint of the search field above the table list.
  ///
  /// In en, this message translates to:
  /// **'Search tables by name'**
  String get ecuStudioRomSearchTables;

  /// Shown when the search matches no table.
  ///
  /// In en, this message translates to:
  /// **'No table matches the search.'**
  String get ecuStudioRomNoTableMatches;

  /// Group heading for tables whose definition names no category.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get ecuStudioRomUncategorized;

  /// Screen-reader hint on a table row: activating it opens the table.
  ///
  /// In en, this message translates to:
  /// **'Opens the table'**
  String get ecuStudioRomOpenTable;

  /// Access tier of a table: its cells can be edited.
  ///
  /// In en, this message translates to:
  /// **'Can be edited'**
  String get ecuStudioRomTierEditable;

  /// Access tier of a table: it is shown but cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'View only'**
  String get ecuStudioRomTierViewOnly;

  /// Access tier of a table: it cannot be shown.
  ///
  /// In en, this message translates to:
  /// **'Cannot be shown'**
  String get ecuStudioRomTierUnavailable;

  /// Why a table cannot be shown: its definition lacks an address, type, size or byte order.
  ///
  /// In en, this message translates to:
  /// **'The definition leaves out something needed to read this table (address, storage type, size or byte order).'**
  String get ecuStudioRomWhyUnresolved;

  /// Why a table cannot be shown: it uses a definition feature the app does not decode.
  ///
  /// In en, this message translates to:
  /// **'The definition uses a feature for this table that this app does not decode.'**
  String get ecuStudioRomWhyUnsupported;

  /// Why a table cannot be shown: its definition is inconsistent.
  ///
  /// In en, this message translates to:
  /// **'The definition of this table contradicts itself or cannot be read.'**
  String get ecuStudioRomWhyInvalid;

  /// Why a table cannot be shown: its bytes lie outside the file.
  ///
  /// In en, this message translates to:
  /// **'The table or one of its axes lies outside this file.'**
  String get ecuStudioRomWhyOutsideImage;

  /// Why a table is view only: the definition is for another file size.
  ///
  /// In en, this message translates to:
  /// **'The definition is for a file of a different size.'**
  String get ecuStudioRomWhyDefSize;

  /// Why a table is view only: the internal id differs from the definition's.
  ///
  /// In en, this message translates to:
  /// **'The internal ID in this file differs from the definition\'s.'**
  String get ecuStudioRomWhyDefId;

  /// Why a table is view only: the definition cannot be checked against the file.
  ///
  /// In en, this message translates to:
  /// **'It cannot be checked that the definition belongs to this file.'**
  String get ecuStudioRomWhyDefNotCheckable;

  /// Why a table is view only: the definition gives no reverse formula.
  ///
  /// In en, this message translates to:
  /// **'The definition gives no formula for turning a value back into stored data.'**
  String get ecuStudioRomWhyNoInverse;

  /// Why a table is view only: the reverse formula cannot be read.
  ///
  /// In en, this message translates to:
  /// **'The definition\'s reverse formula cannot be read.'**
  String get ecuStudioRomWhyInverseInvalid;

  /// Why a table is view only: the reverse formula does not undo the forward one.
  ///
  /// In en, this message translates to:
  /// **'The definition\'s reverse formula does not undo its forward formula.'**
  String get ecuStudioRomWhyInverseInconsistent;

  /// Why a table is view only: it holds fixed labels, not stored values.
  ///
  /// In en, this message translates to:
  /// **'This entry holds fixed labels, not values stored in the file.'**
  String get ecuStudioRomWhyNothingToEdit;

  /// Why a table is view only: no ECU profile is chosen.
  ///
  /// In en, this message translates to:
  /// **'No ECU profile is chosen.'**
  String get ecuStudioRomWhyNoProfile;

  /// Why a table is view only: the file length differs from the profile's ROM size.
  ///
  /// In en, this message translates to:
  /// **'The file length differs from the chosen profile\'s ROM size.'**
  String get ecuStudioRomWhyProfileGeometry;

  /// Why a table is view only: it touches a region the profile marks as protected.
  ///
  /// In en, this message translates to:
  /// **'The table touches a region the profile marks as protected.'**
  String get ecuStudioRomWhyProtected;

  /// Why a table is view only: it touches a region the profile says cannot be read over OBD.
  ///
  /// In en, this message translates to:
  /// **'The table touches a region the profile says cannot be read over OBD.'**
  String get ecuStudioRomWhyUnreadable;

  /// Why a table is view only: it touches the region the profile reserves for the checksum table.
  ///
  /// In en, this message translates to:
  /// **'The table touches the region the profile reserves for the checksum table.'**
  String get ecuStudioRomWhyChecksumRegion;

  /// Why a table is view only: it overlaps the checksum table itself.
  ///
  /// In en, this message translates to:
  /// **'The table overlaps the checksum table itself.'**
  String get ecuStudioRomWhyChecksumTable;

  /// Why a table is view only: it covers the bytes that identify the file to the definition.
  ///
  /// In en, this message translates to:
  /// **'The table covers the bytes the definition identifies this file by.'**
  String get ecuStudioRomWhyInternalId;

  /// Why a table is view only: the open manifest contradicts the file. Tells the way out.
  ///
  /// In en, this message translates to:
  /// **'The open manifest does not describe this file. Open the right manifest or remove this one.'**
  String get ecuStudioRomWhyManifestMismatch;

  /// Why a table is view only: the manifest says its bytes are fill, not ECU content.
  ///
  /// In en, this message translates to:
  /// **'The manifest says these bytes are fill, not content read from an ECU.'**
  String get ecuStudioRomWhyCoverageFill;

  /// Why a table is view only: the manifest says its bytes were not read.
  ///
  /// In en, this message translates to:
  /// **'The manifest says these bytes were not read from the ECU.'**
  String get ecuStudioRomWhyCoverageNotRead;

  /// Size line of a table: number of columns and rows.
  ///
  /// In en, this message translates to:
  /// **'{columns} columns by {rows} rows'**
  String ecuStudioRomTableSize(int columns, int rows);

  /// Unit of the table's values as the definition states it.
  ///
  /// In en, this message translates to:
  /// **'Values are in {units}'**
  String ecuStudioRomTableUnits(String units);

  /// Used where the definition states no unit. Never replaced by a guessed unit.
  ///
  /// In en, this message translates to:
  /// **'unit not stated'**
  String get ecuStudioRomUnitNotStated;

  /// Names the axis that labels the columns, with its unit.
  ///
  /// In en, this message translates to:
  /// **'Column axis: {name} ({units})'**
  String ecuStudioRomAxisColumns(String name, String units);

  /// Names the axis that labels the rows, with its unit.
  ///
  /// In en, this message translates to:
  /// **'Row axis: {name} ({units})'**
  String ecuStudioRomAxisRows(String name, String units);

  /// Screen-reader label of a grid cell: its position only. Rows and columns count from 1.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {column}'**
  String ecuStudioRomCellLabel(int row, int column);

  /// Screen-reader label of a grid cell that differs from the opened file.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {column}, changed'**
  String ecuStudioRomCellLabelChanged(int row, int column);

  /// Short visible mark beside a value that differs from the opened file.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get ecuStudioRomChangedMark;

  /// Shown in a cell whose scaled value cannot be computed. Never a placeholder number.
  ///
  /// In en, this message translates to:
  /// **'no value'**
  String get ecuStudioRomNoScaledValue;

  /// Shown under the grid before any cell is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a cell to see its values.'**
  String get ecuStudioRomSelectCellHint;

  /// Heading of the selected-cell panel. Rows and columns count from 1.
  ///
  /// In en, this message translates to:
  /// **'Selected cell: row {row}, column {column}'**
  String ecuStudioRomSelectedCell(int row, int column);

  /// Scaled (engineering) value of the selected cell.
  ///
  /// In en, this message translates to:
  /// **'Scaled value: {value}'**
  String ecuStudioRomScaledValue(String value);

  /// Shown when the scaled value of the selected cell cannot be computed.
  ///
  /// In en, this message translates to:
  /// **'Scaled value: cannot be computed from the definition'**
  String get ecuStudioRomScaledValueUnavailable;

  /// Stored raw value of the selected cell.
  ///
  /// In en, this message translates to:
  /// **'Stored raw value: {value}'**
  String ecuStudioRomRawValue(String value);

  /// Switch that reveals hex addresses and raw bytes, hidden by default.
  ///
  /// In en, this message translates to:
  /// **'Show addresses and raw bytes'**
  String get ecuStudioRomAdvancedToggle;

  /// Advanced detail: offset of the selected cell in the file, in hexadecimal.
  ///
  /// In en, this message translates to:
  /// **'Offset in the file: {address}'**
  String ecuStudioRomCellAddress(String address);

  /// Advanced detail: the bytes of the selected cell as they are in the OPENED file, in hexadecimal. Not the edited value.
  ///
  /// In en, this message translates to:
  /// **'Bytes in the opened file, before any edit: {bytes}'**
  String ecuStudioRomCellOriginalBytes(String bytes);

  /// Table view status: the table is shown from the working copy.
  ///
  /// In en, this message translates to:
  /// **'Values shown are those of the working copy, including your edits.'**
  String get ecuStudioRomViewStatusOk;

  /// Table view status: the table is not in the chosen definition.
  ///
  /// In en, this message translates to:
  /// **'This table is not in the chosen definition.'**
  String get ecuStudioRomViewStatusUnknown;

  /// Table view status: the table cannot be shown; the reasons follow.
  ///
  /// In en, this message translates to:
  /// **'This table cannot be shown, for the reasons below.'**
  String get ecuStudioRomViewStatusUnavailable;

  /// Label of the number field for a new cell value, in the table's unit.
  ///
  /// In en, this message translates to:
  /// **'New value ({units})'**
  String ecuStudioRomEditFieldLabel(String units);

  /// Button that writes the entered value into the selected cell of the working copy.
  ///
  /// In en, this message translates to:
  /// **'Write to working copy'**
  String get ecuStudioRomEditApply;

  /// Shown when the entered text is not a number.
  ///
  /// In en, this message translates to:
  /// **'Enter a number.'**
  String get ecuStudioRomEditNotANumber;

  /// Feedback after an edit: the value actually stored after rounding, next to what was entered.
  ///
  /// In en, this message translates to:
  /// **'Stored after rounding: {stored}. You entered {requested}.'**
  String ecuStudioRomEditStored(String stored, String requested);

  /// Edit rejection: the table is view only.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: this table is view only.'**
  String get ecuStudioRomEditRejectNotEditable;

  /// Edit rejection: the cell is outside the table.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: that cell is outside the table.'**
  String get ecuStudioRomEditRejectCellRange;

  /// Edit rejection: the value is not a finite number.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: the value is not a finite number.'**
  String get ecuStudioRomEditRejectNonFinite;

  /// Edit rejection: the value is outside the range the definition declares.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: the value is outside the range the definition declares for this table.'**
  String get ecuStudioRomEditRejectDeclaredRange;

  /// Edit rejection: the value does not fit the storage type.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: the value does not fit this table\'s storage type.'**
  String get ecuStudioRomEditRejectStorageRange;

  /// Edit rejection: the reverse formula could not turn the value into stored data.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: the definition\'s reverse formula could not convert this value.'**
  String get ecuStudioRomEditRejectInverse;

  /// Edit rejection: the cell already stores that value.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed: the cell already stores that value.'**
  String get ecuStudioRomEditRejectNoChange;

  /// Edit rejection: the edit would have changed bytes outside its table and was discarded.
  ///
  /// In en, this message translates to:
  /// **'The edit was discarded: it would have changed bytes outside this table.'**
  String get ecuStudioRomEditRejectInconsistent;

  /// Feedback after undo or redo moved one step.
  ///
  /// In en, this message translates to:
  /// **'The edit history moved one step.'**
  String get ecuStudioRomHistoryApplied;

  /// Feedback when there is nothing to undo or redo.
  ///
  /// In en, this message translates to:
  /// **'There is no step to take in the edit history.'**
  String get ecuStudioRomHistoryNothing;

  /// Feedback when an undo or redo step was discarded because it would have changed bytes outside its table.
  ///
  /// In en, this message translates to:
  /// **'The step was discarded: it would have changed bytes outside its table.'**
  String get ecuStudioRomHistoryInconsistent;

  /// Tooltip and label of the undo button.
  ///
  /// In en, this message translates to:
  /// **'Undo the last edit'**
  String get ecuStudioRomUndo;

  /// Tooltip and label of the redo button.
  ///
  /// In en, this message translates to:
  /// **'Redo the undone edit'**
  String get ecuStudioRomRedo;

  /// Section heading above the summary of edits on the main screen.
  ///
  /// In en, this message translates to:
  /// **'Your edits'**
  String get ecuStudioRomChangesSection;

  /// Title of the screen that lists every change against the opened file.
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get ecuStudioRomChangesTitle;

  /// Summary of the working copy against the opened file.
  ///
  /// In en, this message translates to:
  /// **'Changed cells: {cells}, in {tables} tables. Bytes that differ from the opened file: {bytes}.'**
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes);

  /// Shown when the working copy equals the opened file.
  ///
  /// In en, this message translates to:
  /// **'No changes. The working copy equals the opened file.'**
  String get ecuStudioRomNoChanges;

  /// Button on the main screen that opens the change review and export screen.
  ///
  /// In en, this message translates to:
  /// **'Review changes and export'**
  String get ecuStudioRomReviewChanges;

  /// Heading above the per-cell list of changes.
  ///
  /// In en, this message translates to:
  /// **'Changed cells, before and after'**
  String get ecuStudioRomChangedCellsHeading;

  /// One changed cell: position, value before and value after. Rows and columns count from 1.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {column}: {before} became {after}'**
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  );

  /// Heading above the list of byte ranges that differ from the opened file.
  ///
  /// In en, this message translates to:
  /// **'Byte ranges that differ from the opened file'**
  String get ecuStudioRomChangedRangesHeading;

  /// One byte range: first offset, offset just past the end (both hexadecimal) and its length.
  ///
  /// In en, this message translates to:
  /// **'From {start} up to, not including, {end}: {count} bytes'**
  String ecuStudioRomByteRange(String start, String end, int count);

  /// Shown when a long list is cut: how many entries are shown out of how many.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {shown} of {total}.'**
  String ecuStudioRomListFirstOf(int shown, int total);

  /// Shown when the engine itself cut a list short, so the total is not known.
  ///
  /// In en, this message translates to:
  /// **'The list was cut short; more entries exist than are shown.'**
  String get ecuStudioRomListCut;

  /// Heading above the checksum status of the working copy.
  ///
  /// In en, this message translates to:
  /// **'Checksum status'**
  String get ecuStudioRomChecksumHeading;

  /// Checksum state: the app has no layout for this ROM's checksum table. It must not offer to guess.
  ///
  /// In en, this message translates to:
  /// **'This app does not know where this ROM\'s checksum table is. Checksums are not checked and are not updated.'**
  String get ecuStudioRomChecksumUnknownLayout;

  /// Checksum state: the stated checksum table location lies outside the file.
  ///
  /// In en, this message translates to:
  /// **'The stated location of the checksum table lies outside this file.'**
  String get ecuStudioRomChecksumOutOfBounds;

  /// Checksum state: the checksum table was read; the verdict follows.
  ///
  /// In en, this message translates to:
  /// **'The checksum table of the working copy was read.'**
  String get ecuStudioRomChecksumReported;

  /// Checksum verdict: every active entry is internally consistent. Must not imply the ECU accepts the file.
  ///
  /// In en, this message translates to:
  /// **'Every active checksum entry agrees with the bytes it covers. This says nothing about what an ECU accepts.'**
  String get ecuStudioRomChecksumVerdictOk;

  /// Checksum verdict: every entry is disabled.
  ///
  /// In en, this message translates to:
  /// **'Every checksum entry is marked as disabled.'**
  String get ecuStudioRomChecksumVerdictDisabled;

  /// Checksum verdict: at least one entry does not match.
  ///
  /// In en, this message translates to:
  /// **'At least one checksum entry does not agree with the bytes it covers.'**
  String get ecuStudioRomChecksumVerdictMismatch;

  /// Checksum verdict: at least one entry cannot be computed.
  ///
  /// In en, this message translates to:
  /// **'At least one checksum entry cannot be computed.'**
  String get ecuStudioRomChecksumVerdictUncomputable;

  /// Button that builds the export and opens its summary before anything is written.
  ///
  /// In en, this message translates to:
  /// **'Export to a new file'**
  String get ecuStudioRomExport;

  /// Title of the summary dialog shown before an export is written.
  ///
  /// In en, this message translates to:
  /// **'Before you export'**
  String get ecuStudioRomExportTitle;

  /// Export summary: what changed against the opened file.
  ///
  /// In en, this message translates to:
  /// **'What changed: {cells} table cells; {bytes} bytes differ from the opened file.'**
  String ecuStudioRomExportChanged(int cells, int bytes);

  /// Export summary: checksums were not updated because the app has no checksum layout for this ROM.
  ///
  /// In en, this message translates to:
  /// **'Checksums were not updated: this app does not know where this ROM\'s checksum table is.'**
  String get ecuStudioRomExportChecksumsNotUpdated;

  /// Export summary: how many checksum entries were rewritten.
  ///
  /// In en, this message translates to:
  /// **'Checksum entries rewritten in the export: {count}.'**
  String ecuStudioRomExportChecksumsUpdated(int count);

  /// Export summary: shortened hash of the opened file.
  ///
  /// In en, this message translates to:
  /// **'Hash of the opened file: {hash}'**
  String ecuStudioRomExportHashOriginal(String hash);

  /// Export summary: shortened hash of the image that would be written.
  ///
  /// In en, this message translates to:
  /// **'Hash of the export: {hash}'**
  String ecuStudioRomExportHashNew(String hash);

  /// Export summary verdict, stated as a fact and not as an error: the export is not eligible for programming review.
  ///
  /// In en, this message translates to:
  /// **'This export is not eligible for programming review.'**
  String get ecuStudioRomReviewNotEligible;

  /// Export summary verdict when no blocker was found. Must say the app cannot program an ECU.
  ///
  /// In en, this message translates to:
  /// **'This app found nothing that rules the export out of a programming review. The app itself cannot program an ECU.'**
  String get ecuStudioRomReviewEligible;

  /// Heading above the list of reasons the export is not eligible for programming review.
  ///
  /// In en, this message translates to:
  /// **'Why it is not eligible'**
  String get ecuStudioRomReviewReasonsHeading;

  /// Programming-review blocker: no ECU profile was chosen.
  ///
  /// In en, this message translates to:
  /// **'No ECU profile was chosen.'**
  String get ecuStudioRomBlockerNoProfile;

  /// Programming-review blocker: file length differs from the profile's ROM size.
  ///
  /// In en, this message translates to:
  /// **'The file length differs from the profile\'s ROM size.'**
  String get ecuStudioRomBlockerProfileGeometry;

  /// Programming-review blocker: no definition was chosen.
  ///
  /// In en, this message translates to:
  /// **'No definition was chosen.'**
  String get ecuStudioRomBlockerNoDefinition;

  /// Programming-review blocker: no backup manifest came with the file.
  ///
  /// In en, this message translates to:
  /// **'The file came without a backup manifest, so nothing states where its bytes come from.'**
  String get ecuStudioRomBlockerNoManifest;

  /// Programming-review blocker: the manifest does not describe the file.
  ///
  /// In en, this message translates to:
  /// **'The manifest does not describe this file.'**
  String get ecuStudioRomBlockerManifestNotValidated;

  /// Programming-review blocker: the app has no checksum table layout for this ROM.
  ///
  /// In en, this message translates to:
  /// **'This app does not know where the checksum table is, so checksums were not updated.'**
  String get ecuStudioRomBlockerNoChecksumLayout;

  /// Programming-review blocker: not every checksum entry is consistent after recomputing.
  ///
  /// In en, this message translates to:
  /// **'Not every checksum entry is consistent after recomputing.'**
  String get ecuStudioRomBlockerChecksumEntries;

  /// Programming-review blocker: some changed bytes belong to no table.
  ///
  /// In en, this message translates to:
  /// **'Some changed bytes belong to no table.'**
  String get ecuStudioRomBlockerUnattributed;

  /// Programming-review blocker: an edit also changed a table that is not editable.
  ///
  /// In en, this message translates to:
  /// **'An edit also changed a table that shares its bytes and is not editable.'**
  String get ecuStudioRomBlockerChangedNotEditable;

  /// Export summary: the export goes to new files and the opened file is left as it is.
  ///
  /// In en, this message translates to:
  /// **'The export is written as a new file with its own manifest. The opened file is not changed.'**
  String get ecuStudioRomExportNewFileNote;

  /// Button in the export summary that writes the new files.
  ///
  /// In en, this message translates to:
  /// **'Write the new files'**
  String get ecuStudioRomExportConfirm;

  /// Button that closes a dialog of the ROM workspace without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ecuStudioRomCancel;

  /// Button that closes an informational dialog of the ROM workspace.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get ecuStudioRomClose;

  /// Export refusal: the working copy differs from the opened file outside any table.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: the working copy differs from the opened file outside any table.'**
  String get ecuStudioRomRefusedUnattributed;

  /// Export refusal: the checksum table location lies outside the file.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: the checksum table location lies outside the file.'**
  String get ecuStudioRomRefusedChecksumBounds;

  /// Export refusal: a checksum entry cannot be recomputed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: a checksum entry cannot be recomputed.'**
  String get ecuStudioRomRefusedChecksumEntry;

  /// Export refusal: the manifest for the export could not be built.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: the manifest for the export could not be built.'**
  String get ecuStudioRomRefusedManifest;

  /// Export refusal: a recomputed checksum would land in bytes the manifest declares as fill.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: a recomputed checksum would be written into bytes the manifest declares as fill.'**
  String get ecuStudioRomRefusedCoverage;

  /// Screen-reader label of the progress indicator while the export files are written.
  ///
  /// In en, this message translates to:
  /// **'Writing the export files'**
  String get ecuStudioRomSaving;

  /// Shown after a successful export: where the two new files are, relative to the app's documents folder.
  ///
  /// In en, this message translates to:
  /// **'Written to the app\'s documents folder: {image} and {manifest}.'**
  String ecuStudioRomSaved(String image, String manifest);

  /// Export failure: the target would be the opened file itself.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: the target would be the opened file itself.'**
  String get ecuStudioRomSaveFailedTargetIsSource;

  /// Export failure: another recording, export or share is in progress.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: another recording, export or share is in progress. Try again when it has finished.'**
  String get ecuStudioRomSaveFailedBusy;

  /// Export failure: the files could not be written; nothing was kept.
  ///
  /// In en, this message translates to:
  /// **'The export files could not be written. Nothing was kept.'**
  String get ecuStudioRomSaveFailedStorage;

  /// Title of the confirmation shown before an action that reopens the workspace while edits exist.
  ///
  /// In en, this message translates to:
  /// **'Discard your edits?'**
  String get ecuStudioRomDiscardTitle;

  /// Body of the discard confirmation. Says what is lost and what is kept.
  ///
  /// In en, this message translates to:
  /// **'This step reopens the workspace. Edits that were not exported are lost; files already exported stay where they are.'**
  String get ecuStudioRomDiscardBody;

  /// Button that confirms discarding the edits.
  ///
  /// In en, this message translates to:
  /// **'Discard edits'**
  String get ecuStudioRomDiscardConfirm;

  /// Button on the main screen that opens the comparison with a second ROM file.
  ///
  /// In en, this message translates to:
  /// **'Compare with another file'**
  String get ecuStudioRomCompare;

  /// Title of the comparison screen.
  ///
  /// In en, this message translates to:
  /// **'Compare ROM files'**
  String get ecuStudioRomCompareTitle;

  /// Tells the reader that the comparison uses the file as opened, not the working copy with edits.
  ///
  /// In en, this message translates to:
  /// **'The comparison uses the file as it was opened, not your edits.'**
  String get ecuStudioRomCompareNote;

  /// Button that opens the file dialog to choose the second ROM file.
  ///
  /// In en, this message translates to:
  /// **'Choose the second file'**
  String get ecuStudioRomComparePick;

  /// Heading above the name, length and hash of the second file.
  ///
  /// In en, this message translates to:
  /// **'Second file'**
  String get ecuStudioRomCompareSecondFile;

  /// Comparison verdict: the two files have the same bytes.
  ///
  /// In en, this message translates to:
  /// **'Identical: the two files have the same bytes.'**
  String get ecuStudioRomCompareIdentical;

  /// Comparison verdict: the two files differ.
  ///
  /// In en, this message translates to:
  /// **'Different: the two files do not have the same bytes.'**
  String get ecuStudioRomCompareDifferent;

  /// Comparison verdict: the two files cannot be compared; the reason follows.
  ///
  /// In en, this message translates to:
  /// **'Not comparable: the two files cannot be compared byte by byte.'**
  String get ecuStudioRomCompareNotComparable;

  /// Reason two files are not comparable: different lengths.
  ///
  /// In en, this message translates to:
  /// **'The two files have different lengths.'**
  String get ecuStudioRomCompareReasonLength;

  /// Reason two files are not comparable: there is no byte to compare.
  ///
  /// In en, this message translates to:
  /// **'There is no byte to compare.'**
  String get ecuStudioRomCompareReasonNothing;

  /// How many bytes differ out of how many were compared.
  ///
  /// In en, this message translates to:
  /// **'Bytes that differ: {differing} of the {compared} compared.'**
  String ecuStudioRomCompareCounts(int differing, int compared);

  /// Heading above the first differing byte ranges of the comparison.
  ///
  /// In en, this message translates to:
  /// **'First ranges that differ'**
  String get ecuStudioRomCompareRangesHeading;

  /// Names the tables of the chosen definition whose bytes overlap a differing range.
  ///
  /// In en, this message translates to:
  /// **'Tables that touch this range: {tables}'**
  String ecuStudioRomCompareTables(String tables);

  /// Shown for a differing range that no table of the chosen definition covers.
  ///
  /// In en, this message translates to:
  /// **'No table of the chosen definition covers this range.'**
  String get ecuStudioRomCompareNoTable;

  /// Shown when no definition is chosen, so differing ranges are not matched to tables.
  ///
  /// In en, this message translates to:
  /// **'No definition is chosen, so ranges are not matched to tables.'**
  String get ecuStudioRomCompareNoDefinition;

  /// ECU Studio logger screen: app bar title. The logger only reads values.
  ///
  /// In en, this message translates to:
  /// **'SSM logger (read-only)'**
  String get ecuStudioLoggerTitle;

  /// ECU Studio logger screen: fixed safety notice at the top, always visible.
  ///
  /// In en, this message translates to:
  /// **'Use only while the vehicle is stationary. Do not operate this screen while driving.'**
  String get ecuStudioLoggerNoticeStationary;

  /// ECU Studio logger screen: fixed one-line notice. There is no background service, so logging ends when the screen is left or the app is backgrounded.
  ///
  /// In en, this message translates to:
  /// **'Logging runs only while this screen is open. It stops when you leave the screen or the app goes to the background.'**
  String get ecuStudioLoggerNoticeScreenOnly;

  /// ECU Studio logger screen: empty state title when no adapter session is open.
  ///
  /// In en, this message translates to:
  /// **'No adapter session is open'**
  String get ecuStudioLoggerNoLinkTitle;

  /// ECU Studio logger screen: empty state body when no adapter session is open. Tells the reader where to open one and that this screen never shows demo data.
  ///
  /// In en, this message translates to:
  /// **'Open an adapter session from the ECU Studio hub first. This screen has no demo data.'**
  String get ecuStudioLoggerNoLinkBody;

  /// ECU Studio logger screen: button in the no-session empty state that navigates to the ECU Studio hub.
  ///
  /// In en, this message translates to:
  /// **'Back to the ECU Studio hub'**
  String get ecuStudioLoggerBackToHub;

  /// ECU Studio logger screen: label shown when the open session is not a live vehicle, so every value on the screen is demo or replayed data.
  ///
  /// In en, this message translates to:
  /// **'The open session is not a live vehicle. Values come from demo or replayed data.'**
  String get ecuStudioLoggerOriginNotVehicle;

  /// ECU Studio logger screen: section heading for the imported logger definition file.
  ///
  /// In en, this message translates to:
  /// **'Logger definition'**
  String get ecuStudioLoggerDefinitionHeading;

  /// ECU Studio logger screen: shown when no definition is imported. States that the app ships none and the user must supply a RomRaider-style logger.xml.
  ///
  /// In en, this message translates to:
  /// **'No logger definition is imported. The app ships none: import a RomRaider-style logger.xml file that you supply.'**
  String get ecuStudioLoggerDefinitionEmpty;

  /// ECU Studio logger screen: button that opens the system file picker to import a logger definition.
  ///
  /// In en, this message translates to:
  /// **'Import a logger definition'**
  String get ecuStudioLoggerDefinitionImport;

  /// ECU Studio logger screen: title of the system file picker dialog for the logger definition.
  ///
  /// In en, this message translates to:
  /// **'Choose a logger definition file'**
  String get ecuStudioLoggerDefinitionPickerTitle;

  /// ECU Studio logger screen: progress text while the chosen definition file is being read.
  ///
  /// In en, this message translates to:
  /// **'Reading the file…'**
  String get ecuStudioLoggerDefinitionLoading;

  /// ECU Studio logger screen: base name of the imported definition file.
  ///
  /// In en, this message translates to:
  /// **'Imported file: {name}'**
  String ecuStudioLoggerDefinitionFile(String name);

  /// ECU Studio logger screen: first twelve hex digits of the SHA-256 of the imported definition file.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 (first 12 digits): {hash}'**
  String ecuStudioLoggerDefinitionSha(String hash);

  /// ECU Studio logger screen: how many entries of each kind were parsed from the definition file.
  ///
  /// In en, this message translates to:
  /// **'Parsed entries. Parameters: {parameters}. Switches: {switches}. ECU-specific parameters: {extended}.'**
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  );

  /// ECU Studio logger screen: shown when a chosen file was rejected. The reason placeholder is a full sentence from the rejection reasons.
  ///
  /// In en, this message translates to:
  /// **'{name} was not imported. {reason}'**
  String ecuStudioLoggerDefinitionNotImported(String name, String reason);

  /// ECU Studio logger screen: shown when the system file picker failed or the file could not be read.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened or read. Nothing was imported.'**
  String get ecuStudioLoggerDefinitionPickerFailed;

  /// ECU Studio logger screen: reason a logger definition file was rejected: larger than the size limit.
  ///
  /// In en, this message translates to:
  /// **'The file is larger than the size limit for definition files.'**
  String get ecuStudioLoggerRejectTooLarge;

  /// ECU Studio logger screen: reason a logger definition file was rejected: the file is empty.
  ///
  /// In en, this message translates to:
  /// **'The file is empty.'**
  String get ecuStudioLoggerRejectEmpty;

  /// ECU Studio logger screen: reason a logger definition file was rejected: bytes are not valid text in the declared encoding.
  ///
  /// In en, this message translates to:
  /// **'The file is not valid text in its declared encoding.'**
  String get ecuStudioLoggerRejectMalformedEncoding;

  /// ECU Studio logger screen: reason a logger definition file was rejected: the text encoding is not supported.
  ///
  /// In en, this message translates to:
  /// **'The file uses a text encoding that is not supported.'**
  String get ecuStudioLoggerRejectUnsupportedEncoding;

  /// ECU Studio logger screen: reason a logger definition file was rejected: it contains a DOCTYPE declaration that is refused because it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.
  ///
  /// In en, this message translates to:
  /// **'The file contains a DOCTYPE declaration that is refused: it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.'**
  String get ecuStudioLoggerRejectDoctype;

  /// ECU Studio logger screen: reason a logger definition file was rejected: it declares XML entities.
  ///
  /// In en, this message translates to:
  /// **'The file declares XML entities, which is refused.'**
  String get ecuStudioLoggerRejectEntity;

  /// ECU Studio logger screen: reason a logger definition file was rejected: it is not well-formed XML.
  ///
  /// In en, this message translates to:
  /// **'The file is not well-formed XML.'**
  String get ecuStudioLoggerRejectXmlSyntax;

  /// ECU Studio logger screen: reason a logger definition file was rejected: it exceeds one of the XML reader's structural limits.
  ///
  /// In en, this message translates to:
  /// **'The file exceeds a limit of the XML reader (number of elements, nesting depth, attributes per element, attribute length or text length).'**
  String get ecuStudioLoggerRejectStructureLimit;

  /// ECU Studio logger screen: reason a logger definition file was rejected: an element repeats an attribute.
  ///
  /// In en, this message translates to:
  /// **'An element in the file repeats the same attribute.'**
  String get ecuStudioLoggerRejectDuplicateAttribute;

  /// ECU Studio logger screen: reason a logger definition file was rejected: the root element is not logger, so it is not a RomRaider logger definition.
  ///
  /// In en, this message translates to:
  /// **'The root element is not <logger>, so this is not a RomRaider-style logger definition.'**
  String get ecuStudioLoggerRejectWrongRoot;

  /// ECU Studio logger screen: reason a logger definition file was rejected: no protocol with the id SSM.
  ///
  /// In en, this message translates to:
  /// **'The file has no protocol with the id SSM.'**
  String get ecuStudioLoggerRejectNoSsm;

  /// ECU Studio logger screen: reason a logger definition file was rejected: more than one protocol with the id SSM.
  ///
  /// In en, this message translates to:
  /// **'The file has more than one protocol with the id SSM.'**
  String get ecuStudioLoggerRejectDuplicateSsm;

  /// ECU Studio logger screen: reason a logger definition file was rejected: more entries than the limit.
  ///
  /// In en, this message translates to:
  /// **'The file lists more entries than the limit allows.'**
  String get ecuStudioLoggerRejectTooManyEntries;

  /// ECU Studio logger screen: reason a logger definition file was rejected: an entry has a missing or overlong id.
  ///
  /// In en, this message translates to:
  /// **'An entry in the file has a missing or overlong id.'**
  String get ecuStudioLoggerRejectInvalidEntryId;

  /// ECU Studio logger screen: reason a logger definition file was rejected: two entries share one id.
  ///
  /// In en, this message translates to:
  /// **'Two entries in the file share the same id.'**
  String get ecuStudioLoggerRejectDuplicateEntryId;

  /// ECU Studio logger screen: section heading for the SSM ECU init step.
  ///
  /// In en, this message translates to:
  /// **'ECU connection for logging'**
  String get ecuStudioLoggerEcuHeading;

  /// ECU Studio logger screen: the CAN identifiers the logger addresses. They are an assumption of the bundled profile and cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'Engine ECU address assumed by this profile: request {request}, response {response}. It cannot be changed here.'**
  String ecuStudioLoggerEcuAddress(String request, String response);

  /// ECU Studio logger screen: button that performs one SSM ECU init through the open adapter session.
  ///
  /// In en, this message translates to:
  /// **'Connect to the ECU for logging'**
  String get ecuStudioLoggerEcuConnect;

  /// ECU Studio logger screen: explains what the connect button sends. The logger never writes to the ECU.
  ///
  /// In en, this message translates to:
  /// **'Sends one SSM init request through the open adapter session. The logger only reads; it writes nothing to the ECU.'**
  String get ecuStudioLoggerEcuConnectHint;

  /// ECU Studio logger screen: progress text while waiting for the ECU init answer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the ECU answer…'**
  String get ecuStudioLoggerEcuConnecting;

  /// ECU Studio logger screen: shown in the ECU section while no definition is imported.
  ///
  /// In en, this message translates to:
  /// **'Import a logger definition first.'**
  String get ecuStudioLoggerEcuNeedsDefinition;

  /// ECU Studio logger screen: shown when the ECU init did not succeed. The reason placeholder is a full sentence.
  ///
  /// In en, this message translates to:
  /// **'The ECU connection was not established. {reason}'**
  String ecuStudioLoggerEcuNotConnected(String reason);

  /// ECU Studio logger screen: the ECU id the ECU returned in its init answer, as hex digits.
  ///
  /// In en, this message translates to:
  /// **'ECU ID returned (hex): {id}'**
  String ecuStudioLoggerEcuId(String id);

  /// ECU Studio logger screen: shown when the ECU answered but supports no entry; the engine reports no id in that case, so it stays unknown.
  ///
  /// In en, this message translates to:
  /// **'ECU ID: unknown. The ECU answered, but it supports no entry of this definition, and the ID is not reported in that case.'**
  String get ecuStudioLoggerEcuIdUnknown;

  /// ECU Studio logger screen: how many entries of the imported definition this ECU is known to support, out of all entries.
  ///
  /// In en, this message translates to:
  /// **'This ECU supports {supported} of the {total} entries in the definition.'**
  String ecuStudioLoggerEcuSupported(int supported, int total);

  /// ECU Studio logger screen: heading above the list of unavailable entries grouped by reason.
  ///
  /// In en, this message translates to:
  /// **'Unavailable entries, by reason'**
  String get ecuStudioLoggerEcuUnavailableHeading;

  /// ECU Studio logger screen: number of unavailable entries that share one reason; tapping the row lists them.
  ///
  /// In en, this message translates to:
  /// **'Entries with this reason: {count}. Tap to list them.'**
  String ecuStudioLoggerEcuUnavailableCount(int count);

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the request named an id that does not exist, named it twice, or named a conversion that does not exist. Not reachable from the screen's own selection.
  ///
  /// In en, this message translates to:
  /// **'The entry was requested in a way the definition does not allow (unknown id, repeated id or missing conversion number).'**
  String get ecuStudioLoggerUnavailableSelectionError;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: it is a derived parameter calculated from other parameters, which the logger does not support.
  ///
  /// In en, this message translates to:
  /// **'Derived parameter: it is calculated from other parameters, which this logger does not support.'**
  String get ecuStudioLoggerUnavailableDerived;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the entry is defective in the definition file.
  ///
  /// In en, this message translates to:
  /// **'The entry is defective in the definition file (address, length, bit, capability gate or label).'**
  String get ecuStudioLoggerUnavailableDefinitionDefect;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the definition names no capability bit, so nothing shows the ECU supports it.
  ///
  /// In en, this message translates to:
  /// **'The definition names no capability bit for this entry, so nothing shows that the ECU supports it.'**
  String get ecuStudioLoggerUnavailableNoGate;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the capability byte named by the definition lies outside the ECU's answer, so support is unknown.
  ///
  /// In en, this message translates to:
  /// **'The capability byte named by the definition lies outside the ECU answer, so support is unknown.'**
  String get ecuStudioLoggerUnavailableGateUnknown;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: its capability bit is not set in the ECU's answer.
  ///
  /// In en, this message translates to:
  /// **'The capability bit for this entry is not set in the ECU answer.'**
  String get ecuStudioLoggerUnavailableBitClear;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the definition does not list this ECU id for it.
  ///
  /// In en, this message translates to:
  /// **'The definition does not list this ECU ID for the entry.'**
  String get ecuStudioLoggerUnavailableEcuIdNotListed;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the definition lists this ECU id more than once, or with an address that is refused.
  ///
  /// In en, this message translates to:
  /// **'The definition lists this ECU ID more than once for the entry, or with an address that is refused.'**
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: it has no conversion, so its bytes cannot be turned into a value.
  ///
  /// In en, this message translates to:
  /// **'The entry has no conversion, so its bytes cannot be turned into a value.'**
  String get ecuStudioLoggerUnavailableNoConversion;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: its conversion is not supported (expression, number format, storage type or byte order).
  ///
  /// In en, this message translates to:
  /// **'The conversion of this entry is not supported (expression, number format, storage type or byte order).'**
  String get ecuStudioLoggerUnavailableConversionUnsupported;

  /// ECU Studio logger screen: reason an entry of the definition is unavailable on the connected ECU: the declared storage type does not match the number of bytes of the entry.
  ///
  /// In en, this message translates to:
  /// **'The storage type of the conversion does not match the number of bytes of the entry.'**
  String get ecuStudioLoggerUnavailableWidthMismatch;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: another logger operation is running.
  ///
  /// In en, this message translates to:
  /// **'Another logger operation is already running.'**
  String get ecuStudioLoggerStartAlreadyActive;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the open adapter session cannot address a single ECU.
  ///
  /// In en, this message translates to:
  /// **'The open adapter session cannot address a single ECU, which this logger needs.'**
  String get ecuStudioLoggerStartCapabilityMissing;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: no parameter is selected.
  ///
  /// In en, this message translates to:
  /// **'No parameter is selected.'**
  String get ecuStudioLoggerStartNoSelection;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: an earlier request is still held by the adapter link.
  ///
  /// In en, this message translates to:
  /// **'An earlier request has not been released by the adapter yet. Wait a moment and try again.'**
  String get ecuStudioLoggerStartLinkBusy;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the adapter connection changed before the ECU answered.
  ///
  /// In en, this message translates to:
  /// **'The adapter connection changed before the ECU answered.'**
  String get ecuStudioLoggerStartRetired;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: it was stopped before the ECU answered.
  ///
  /// In en, this message translates to:
  /// **'It was stopped before the ECU answered.'**
  String get ecuStudioLoggerStartStopped;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the ECU did not answer the init request.
  ///
  /// In en, this message translates to:
  /// **'The ECU did not answer the init request.'**
  String get ecuStudioLoggerStartInitNoAnswer;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the ECU's answer to the init request could not be read.
  ///
  /// In en, this message translates to:
  /// **'The ECU answer to the init request could not be read.'**
  String get ecuStudioLoggerStartInitMalformed;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the ECU refused the init request.
  ///
  /// In en, this message translates to:
  /// **'The ECU refused the init request.'**
  String get ecuStudioLoggerStartInitNegative;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the adapter link reported a failure while sending.
  ///
  /// In en, this message translates to:
  /// **'The adapter reported a failure while sending the request.'**
  String get ecuStudioLoggerStartLinkFailure;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: the ECU supports none of the selected parameters.
  ///
  /// In en, this message translates to:
  /// **'This ECU supports none of the selected parameters.'**
  String get ecuStudioLoggerStartNothingAvailable;

  /// ECU Studio logger screen: reason the ECU init or the start of logging failed: one selected parameter spans more addresses than one request may carry.
  ///
  /// In en, this message translates to:
  /// **'A selected parameter spans more addresses than one request may carry.'**
  String get ecuStudioLoggerStartExceedsCap;

  /// ECU Studio logger screen: section heading for choosing the parameters to log.
  ///
  /// In en, this message translates to:
  /// **'Parameters to log'**
  String get ecuStudioLoggerSelectionHeading;

  /// ECU Studio logger screen: how many parameters are selected and the most one run may log.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count} of at most {cap}'**
  String ecuStudioLoggerSelectionCount(int count, int cap);

  /// ECU Studio logger screen: how many read requests one polling cycle sends for the current selection.
  ///
  /// In en, this message translates to:
  /// **'Read requests per cycle for this selection: {count}'**
  String ecuStudioLoggerSelectionRequests(int count);

  /// ECU Studio logger screen: button that opens the searchable multi-select list of supported parameters.
  ///
  /// In en, this message translates to:
  /// **'Choose parameters'**
  String get ecuStudioLoggerSelectionChoose;

  /// ECU Studio logger screen: shown in the parameter section before the ECU init succeeded.
  ///
  /// In en, this message translates to:
  /// **'Connect to the ECU first. Only parameters it supports can be chosen.'**
  String get ecuStudioLoggerSelectionNeedsEcu;

  /// ECU Studio logger screen: label of the search field in the parameter list.
  ///
  /// In en, this message translates to:
  /// **'Search by name or id'**
  String get ecuStudioLoggerSelectionSearch;

  /// ECU Studio logger screen: shown in the parameter list when the search matches nothing.
  ///
  /// In en, this message translates to:
  /// **'No supported parameter matches the search.'**
  String get ecuStudioLoggerSelectionNoMatch;

  /// ECU Studio logger screen: shown in the parameter list when the selection holds the most parameters a run may log.
  ///
  /// In en, this message translates to:
  /// **'The limit of {cap} parameters is reached. Remove one to add another.'**
  String ecuStudioLoggerSelectionCapReached(int cap);

  /// ECU Studio logger screen: shown instead of the choose button while a run is active.
  ///
  /// In en, this message translates to:
  /// **'The selection cannot change while logging. Stop logging to change it.'**
  String get ecuStudioLoggerSelectionLocked;

  /// ECU Studio logger screen: button that closes the parameter list or the list of unavailable entries.
  ///
  /// In en, this message translates to:
  /// **'Close the list'**
  String get ecuStudioLoggerListClose;

  /// ECU Studio logger screen: section heading for starting and stopping logging and the live values.
  ///
  /// In en, this message translates to:
  /// **'Live logging'**
  String get ecuStudioLoggerRunHeading;

  /// ECU Studio logger screen: button that starts logging the selected parameters.
  ///
  /// In en, this message translates to:
  /// **'Start logging'**
  String get ecuStudioLoggerRunStart;

  /// ECU Studio logger screen: button that stops logging.
  ///
  /// In en, this message translates to:
  /// **'Stop logging'**
  String get ecuStudioLoggerRunStop;

  /// ECU Studio logger screen: progress text while a run is starting (a fresh ECU init is in flight).
  ///
  /// In en, this message translates to:
  /// **'Starting: waiting for the ECU answer…'**
  String get ecuStudioLoggerRunStarting;

  /// ECU Studio logger screen: shown when a start attempt failed. The reason placeholder is a full sentence.
  ///
  /// In en, this message translates to:
  /// **'Logging did not start. {reason}'**
  String ecuStudioLoggerRunNotStarted(String reason);

  /// ECU Studio logger screen: shown after a run ended. The reason placeholder is a full sentence saying why.
  ///
  /// In en, this message translates to:
  /// **'Logging stopped. {reason}'**
  String ecuStudioLoggerRunStopped(String reason);

  /// ECU Studio logger screen: shown while a run is active and no sample has arrived yet.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first sample…'**
  String get ecuStudioLoggerRunWaitingFirst;

  /// ECU Studio logger screen: shown in place of a number when a reading failed. A failed reading never shows an older number.
  ///
  /// In en, this message translates to:
  /// **'No value'**
  String get ecuStudioLoggerRunNoValue;

  /// ECU Studio logger screen: how long ago a parameter was last read successfully, in seconds with one decimal.
  ///
  /// In en, this message translates to:
  /// **'Last good reading: {seconds} s ago'**
  String ecuStudioLoggerRunAge(String seconds);

  /// ECU Studio logger screen: shown when a parameter has not been read successfully in this run.
  ///
  /// In en, this message translates to:
  /// **'No good reading yet in this run'**
  String get ecuStudioLoggerRunAgeNever;

  /// ECU Studio logger screen: reason a logging run ended: the user pressed stop.
  ///
  /// In en, this message translates to:
  /// **'You stopped it.'**
  String get ecuStudioLoggerStopRequested;

  /// ECU Studio logger screen: reason a logging run ended: the adapter session was closed or the adapter went away.
  ///
  /// In en, this message translates to:
  /// **'The adapter session was closed or the adapter was disconnected.'**
  String get ecuStudioLoggerStopAdapterClosed;

  /// ECU Studio logger screen: reason a logging run ended: the adapter connection was replaced, so the ECU behind it may not be the same one.
  ///
  /// In en, this message translates to:
  /// **'The adapter connection changed, so the ECU behind it may not be the same one.'**
  String get ecuStudioLoggerStopGenerationChanged;

  /// ECU Studio logger screen: reason a logging run ended: too many consecutive read requests failed.
  ///
  /// In en, this message translates to:
  /// **'Too many read requests failed in a row.'**
  String get ecuStudioLoggerStopTooManyFailures;

  /// ECU Studio logger screen: reason a logging run ended: the app could not process a sample.
  ///
  /// In en, this message translates to:
  /// **'The app could not process a sample.'**
  String get ecuStudioLoggerStopConsumerFailed;

  /// ECU Studio logger screen: reason a logging run ended: the logger screen was left.
  ///
  /// In en, this message translates to:
  /// **'This screen was left.'**
  String get ecuStudioLoggerStopScreenLeft;

  /// ECU Studio logger screen: reason a logging run ended: the app went to the background.
  ///
  /// In en, this message translates to:
  /// **'The app went to the background.'**
  String get ecuStudioLoggerStopBackgrounded;

  /// ECU Studio logger screen: reason a logging run ended: a different ECU answered at start than the one the parameters were chosen for; nothing was read.
  ///
  /// In en, this message translates to:
  /// **'A different ECU answered than the one the parameters were chosen for. Nothing was read. Connect to the ECU again.'**
  String get ecuStudioLoggerStopEcuChanged;

  /// ECU Studio logger screen: reason a logging run ended: the adapter session refused to open the addresses of this run for reading, so the run ended before its first read.
  ///
  /// In en, this message translates to:
  /// **'The adapter session did not open this run\'s addresses for reading. Nothing was read.'**
  String get ecuStudioLoggerStopGateRefused;

  /// ECU Studio logger screen: status of one value in the live table: read successfully in this cycle.
  ///
  /// In en, this message translates to:
  /// **'Read successfully'**
  String get ecuStudioLoggerValueOk;

  /// ECU Studio logger screen: status of one value in the live table: not read in this cycle because an earlier request of the cycle failed; labelled stale.
  ///
  /// In en, this message translates to:
  /// **'Stale: not read in this cycle'**
  String get ecuStudioLoggerValueStale;

  /// ECU Studio logger screen: status of one value in the live table: an answer arrived but could not be used.
  ///
  /// In en, this message translates to:
  /// **'Answer could not be used'**
  String get ecuStudioLoggerValueMalformed;

  /// ECU Studio logger screen: status of one value in the live table: the ECU did not answer the read request.
  ///
  /// In en, this message translates to:
  /// **'No answer from the ECU'**
  String get ecuStudioLoggerValueNoAnswer;

  /// ECU Studio logger screen: status of one value in the live table: the ECU refused the read request.
  ///
  /// In en, this message translates to:
  /// **'Refused by the ECU'**
  String get ecuStudioLoggerValueNegative;

  /// ECU Studio logger screen: heading of the statistics strip. Every figure below it was measured in this session; none is a target or a promise.
  ///
  /// In en, this message translates to:
  /// **'Measured in this session'**
  String get ecuStudioLoggerStatsHeading;

  /// ECU Studio logger screen: measured successful samples per second. The value is a number or the word for unknown.
  ///
  /// In en, this message translates to:
  /// **'Samples per second (measured): {value}'**
  String ecuStudioLoggerStatsRate(String value);

  /// ECU Studio logger screen: measured median and 95th percentile request latency in milliseconds. Each value is a number or the word for unknown.
  ///
  /// In en, this message translates to:
  /// **'Request latency (measured): p50 {p50} ms, p95 {p95} ms'**
  String ecuStudioLoggerStatsLatency(String p50, String p95);

  /// ECU Studio logger screen: number of failed read requests plus values that could not be scaled, in this session.
  ///
  /// In en, this message translates to:
  /// **'Failed reads: {count}'**
  String ecuStudioLoggerStatsErrors(int count);

  /// ECU Studio logger screen: number of polling cycles skipped because the app had not finished the previous sample.
  ///
  /// In en, this message translates to:
  /// **'Skipped cycles: {count}'**
  String ecuStudioLoggerStatsSkipped(int count);

  /// ECU Studio logger screen: time since the run started, as minutes and seconds, or the word for unknown.
  ///
  /// In en, this message translates to:
  /// **'Elapsed time: {time}'**
  String ecuStudioLoggerStatsElapsed(String time);

  /// ECU Studio logger screen: shown in place of a figure that is not known. Never replaced by a placeholder number.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get ecuStudioLoggerUnknown;

  /// ECU Studio logger screen: section heading for exporting the session's samples as CSV.
  ///
  /// In en, this message translates to:
  /// **'Export this session'**
  String get ecuStudioLoggerExportHeading;

  /// ECU Studio logger screen: states that samples live in memory only and nothing is saved without an explicit export.
  ///
  /// In en, this message translates to:
  /// **'Samples are kept in memory only. Nothing is saved unless you export.'**
  String get ecuStudioLoggerExportNotPersisted;

  /// ECU Studio logger screen: number of samples currently held in memory for export.
  ///
  /// In en, this message translates to:
  /// **'Samples held in memory: {count}'**
  String ecuStudioLoggerExportBuffered(int count);

  /// ECU Studio logger screen: notice that the bounded buffer discarded older samples, with the count and the cap.
  ///
  /// In en, this message translates to:
  /// **'Older samples dropped: {count}. Memory holds at most {cap} samples, so the export will not contain them.'**
  String ecuStudioLoggerExportDropped(int count, int cap);

  /// ECU Studio logger screen: checkbox, off by default. When ticked the exported file names the ECU id.
  ///
  /// In en, this message translates to:
  /// **'Include the ECU ID in the file'**
  String get ecuStudioLoggerExportIncludeEcuId;

  /// ECU Studio logger screen: button that writes the buffered samples to a CSV file in the app's documents folder.
  ///
  /// In en, this message translates to:
  /// **'Export a CSV file'**
  String get ecuStudioLoggerExportButton;

  /// ECU Studio logger screen: progress text while the CSV file is being written.
  ///
  /// In en, this message translates to:
  /// **'Writing the file…'**
  String get ecuStudioLoggerExportWriting;

  /// ECU Studio logger screen: shown after an export, with the number of samples written and the full path of the file.
  ///
  /// In en, this message translates to:
  /// **'Exported {count} samples to: {path}'**
  String ecuStudioLoggerExportDone(int count, String path);

  /// ECU Studio logger screen: export failure: there are no samples.
  ///
  /// In en, this message translates to:
  /// **'There are no samples to export.'**
  String get ecuStudioLoggerExportFailedNoSamples;

  /// ECU Studio logger screen: export failure: another file operation of the app is in progress.
  ///
  /// In en, this message translates to:
  /// **'Another file operation is in progress. Try again when it has finished.'**
  String get ecuStudioLoggerExportFailedBusy;

  /// ECU Studio logger screen: export failure: the file could not be written.
  ///
  /// In en, this message translates to:
  /// **'The file could not be written. Nothing was exported.'**
  String get ecuStudioLoggerExportFailedStorage;

  /// ECU Studio programming simulator: app bar title.
  ///
  /// In en, this message translates to:
  /// **'Programming workflow simulator'**
  String get ecuStudioSimTitle;

  /// Simulator screen: permanent banner on every state. Must say it is a simulation with no adapter or vehicle and that nothing programs a real ECU.
  ///
  /// In en, this message translates to:
  /// **'Simulation. No adapter or vehicle is involved. Nothing here programs a real ECU.'**
  String get ecuStudioSimBanner;

  /// Simulator screen: one plain sentence that real ECU programming is not available and is gated on bench qualification and human approval.
  ///
  /// In en, this message translates to:
  /// **'Programming a real ECU is not available in this app. It stays disabled until it has passed bench qualification and human approval.'**
  String get ecuStudioSimNotAvailable;

  /// Simulator screen: shown while the synthetic profile is loaded.
  ///
  /// In en, this message translates to:
  /// **'Loading the simulated ECU'**
  String get ecuStudioSimLoading;

  /// Simulator screen: the synthetic profile could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'The synthetic reference profile could not be loaded, so the simulation cannot start.'**
  String get ecuStudioSimLoadFailed;

  /// Simulator screen: section heading for what the simulation runs against.
  ///
  /// In en, this message translates to:
  /// **'Simulated setup'**
  String get ecuStudioSimSetupHeading;

  /// Simulator screen: section heading for switches that make one simulated preflight input fail.
  ///
  /// In en, this message translates to:
  /// **'Simulated preflight inputs (switch on to make one fail)'**
  String get ecuStudioSimInputsHeading;

  /// Simulator screen: section heading for the fault injected into the next simulated programming run.
  ///
  /// In en, this message translates to:
  /// **'Simulated fault for the next programming run'**
  String get ecuStudioSimFaultHeading;

  /// Simulator screen: section heading for the run controls.
  ///
  /// In en, this message translates to:
  /// **'Simulated run'**
  String get ecuStudioSimRunHeading;

  /// Simulator screen: section heading for the list of preflight checks of the simulated session.
  ///
  /// In en, this message translates to:
  /// **'Simulated preflight checks'**
  String get ecuStudioSimChecksHeading;

  /// Simulator screen: section heading for the list of backend steps with the dispatch certainty the engine reported.
  ///
  /// In en, this message translates to:
  /// **'Simulated steps'**
  String get ecuStudioSimStepsHeading;

  /// Simulator screen: section heading for the state and recovery guidance of the simulated session.
  ///
  /// In en, this message translates to:
  /// **'Simulated result'**
  String get ecuStudioSimResultHeading;

  /// Simulator screen: section heading for the read-only list of journal records.
  ///
  /// In en, this message translates to:
  /// **'Simulated journal (read-only)'**
  String get ecuStudioSimJournalHeading;

  /// Simulator screen: section heading for what the model ECU physically experienced, next to what the session believes.
  ///
  /// In en, this message translates to:
  /// **'Simulated ECU: what physically happened in the model'**
  String get ecuStudioSimOracleHeading;

  /// Simulator setup: which profile the simulation uses.
  ///
  /// In en, this message translates to:
  /// **'Profile: synthetic reference ECU (simulated, not a real vehicle)'**
  String get ecuStudioSimProfile;

  /// Simulator setup: the SHA-256 of the image generated in memory for the simulation.
  ///
  /// In en, this message translates to:
  /// **'Simulated image to write, SHA-256: {hash}'**
  String ecuStudioSimImage(String hash);

  /// Simulator setup: no simulated backup has been read yet.
  ///
  /// In en, this message translates to:
  /// **'No simulated backup yet. Run the simulated backup read first.'**
  String get ecuStudioSimBackupNone;

  /// Simulator setup: the simulated backup was read twice by the simulation and both passes were identical.
  ///
  /// In en, this message translates to:
  /// **'Simulated backup: read twice by the simulation, both passes identical. SHA-256: {hash}'**
  String ecuStudioSimBackupVerified(String hash);

  /// Simulator setup: the simulated backup was read completely once, but the second pass did not confirm it.
  ///
  /// In en, this message translates to:
  /// **'Simulated backup read completely once only; the second pass did not confirm it.'**
  String get ecuStudioSimBackupUnverified;

  /// Simulator setup: the simulated backup is incomplete.
  ///
  /// In en, this message translates to:
  /// **'Simulated backup incomplete: some bytes were never read.'**
  String get ecuStudioSimBackupPartial;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Supply reading too old'**
  String get ecuStudioSimInputSupplyStale;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Supply outside the simulated range'**
  String get ecuStudioSimInputSupplyOutOfRange;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Phone storage too low'**
  String get ecuStudioSimInputStorageLow;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Vehicle reported as moving'**
  String get ecuStudioSimInputVehicleMoving;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Link not held exclusively'**
  String get ecuStudioSimInputLinkNotOwned;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Adapter not on the allowed list'**
  String get ecuStudioSimInputAdapterNotAllowed;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'No backup supplied'**
  String get ecuStudioSimInputBackupMissing;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Image checksum wrong'**
  String get ecuStudioSimInputChecksumMismatch;

  /// Simulator screen: switch label. When on, this simulated preflight input fails so the matching check blocks.
  ///
  /// In en, this message translates to:
  /// **'Image differs from the one reviewed'**
  String get ecuStudioSimInputImageNotReviewed;

  /// Simulator screen: label of the fault picker.
  ///
  /// In en, this message translates to:
  /// **'Fault to inject (simulated)'**
  String get ecuStudioSimFaultKindLabel;

  /// Simulator screen: label of the picker for the step the fault happens at.
  ///
  /// In en, this message translates to:
  /// **'At step (simulated)'**
  String get ecuStudioSimFaultStepLabel;

  /// Simulator fault picker: no fault.
  ///
  /// In en, this message translates to:
  /// **'No fault'**
  String get ecuStudioSimFaultNone;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Link lost before any byte left'**
  String get ecuStudioSimFaultLinkLossBeforeBytes;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Link lost after part of the request'**
  String get ecuStudioSimFaultLinkLossAfterPartialBytes;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Link lost after the ECU accepted, before its reply'**
  String get ecuStudioSimFaultLinkLossAfterAcceptance;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Negative response'**
  String get ecuStudioSimFaultNegativeResponse;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'No response (the request was lost)'**
  String get ecuStudioSimFaultMissingResponse;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Timeout (the ECU acted, its reply came too late)'**
  String get ecuStudioSimFaultTimeout;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Watchdog expiry (the ECU leaves programming mode)'**
  String get ecuStudioSimFaultWatchdogExpiry;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Bus error'**
  String get ecuStudioSimFaultBusError;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Another ECU answers'**
  String get ecuStudioSimFaultIdentityChanged;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'A competing request keeps ours off the bus'**
  String get ecuStudioSimFaultCompetingRequest;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Supply drop'**
  String get ecuStudioSimFaultSupplyDrop;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Written block damaged in transit'**
  String get ecuStudioSimFaultCorruptedImageBlock;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Verification mismatch'**
  String get ecuStudioSimFaultVerificationMismatch;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Read block damaged in transit'**
  String get ecuStudioSimFaultCorruptedReadBlock;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Acknowledged without effect'**
  String get ecuStudioSimFaultAcknowledgedWithoutEffect;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Journal storage failure'**
  String get ecuStudioSimFaultJournalStorageFailure;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'App process stopped'**
  String get ecuStudioSimFaultProcessDeath;

  /// Simulator fault picker: name of one fault the simulation can inject.
  ///
  /// In en, this message translates to:
  /// **'Duplicate consent and start taps'**
  String get ecuStudioSimFaultDuplicateTaps;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Identify the ECU (simulated)'**
  String get ecuStudioSimStepIdentify;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Measure the supply (simulated)'**
  String get ecuStudioSimStepMeasureSupply;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Enter programming mode (simulated)'**
  String get ecuStudioSimStepEnterProgramming;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Read memory (simulated)'**
  String get ecuStudioSimStepRead;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Erase (simulated)'**
  String get ecuStudioSimStepErase;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Write (simulated)'**
  String get ecuStudioSimStepWrite;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Verify (simulated)'**
  String get ecuStudioSimStepVerify;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Leave programming mode (simulated)'**
  String get ecuStudioSimStepLeaveProgramming;

  /// Simulator step list: one backend step of the simulated run, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Observe the ECU (simulated)'**
  String get ecuStudioSimStepObserve;

  /// Simulator step list: how many requests of this step the simulated backend received.
  ///
  /// In en, this message translates to:
  /// **'Requests received by the simulated ECU: {count}'**
  String ecuStudioSimStepRequests(int count);

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Not supported (simulated)'**
  String get ecuStudioSimStateUnsupported;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Preflight (simulated)'**
  String get ecuStudioSimStatePreflight;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Waiting for consent (simulated)'**
  String get ecuStudioSimStateAwaitingAuthorization;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Ready to start (simulated)'**
  String get ecuStudioSimStatePrepared;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Reading the ECU (simulated)'**
  String get ecuStudioSimStateBackingUp;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Backup checked (simulated)'**
  String get ecuStudioSimStateBackupVerified;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Erasing (simulated)'**
  String get ecuStudioSimStateErasing;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Writing (simulated)'**
  String get ecuStudioSimStateWriting;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Verifying (simulated)'**
  String get ecuStudioSimStateVerifying;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Stopped, nothing destructive done (simulated)'**
  String get ecuStudioSimStateRefused;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interrupted, observation needed (simulated)'**
  String get ecuStudioSimStateInterrupted;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Outcome unknown (simulated)'**
  String get ecuStudioSimStateOutcomeUnknown;

  /// Simulator: name of one programming session state, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Recovery required (simulated)'**
  String get ecuStudioSimStateRecoveryRequired;

  /// Simulator: name of the device-verified state. A simulated run never reaches it; the text says so.
  ///
  /// In en, this message translates to:
  /// **'Verified on a device (never reached in a simulation)'**
  String get ecuStudioSimStateVerified;

  /// Simulator: the terminal success state of a simulated run. Never called programmed, flashed or verified.
  ///
  /// In en, this message translates to:
  /// **'Simulation completed'**
  String get ecuStudioSimStateCompletedSimulated;

  /// Simulator result: no simulated session has been opened yet.
  ///
  /// In en, this message translates to:
  /// **'No simulated session yet'**
  String get ecuStudioSimNoSession;

  /// Simulator step list: the dispatch certainty the engine reported for the last request of this step, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Not sent (simulated)'**
  String get ecuStudioSimCertaintyNotSent;

  /// Simulator step list: the dispatch certainty the engine reported for the last request of this step, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Sent and acknowledged (simulated)'**
  String get ecuStudioSimCertaintyAcknowledged;

  /// Simulator step list: the dispatch certainty the engine reported for the last request of this step, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Sent, no answer (simulated)'**
  String get ecuStudioSimCertaintyNoAnswer;

  /// Simulator step list: the dispatch certainty the engine reported for the last request of this step, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Partially sent or unknown (simulated)'**
  String get ecuStudioSimCertaintyPartial;

  /// Simulator step list: the dispatch certainty the engine reported for the last request of this step, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Refused by the ECU (simulated)'**
  String get ecuStudioSimCertaintyRefused;

  /// Simulator step list: the dispatch certainty the engine reported for the last request of this step, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'No request of this kind yet (simulated)'**
  String get ecuStudioSimCertaintyNone;

  /// Simulator preflight check list: status of one check, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Passed (simulated)'**
  String get ecuStudioSimCheckPassed;

  /// Simulator preflight check list: status of one check, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Blocked (simulated)'**
  String get ecuStudioSimCheckBlocked;

  /// Simulator preflight check list: status of one check, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed (simulated)'**
  String get ecuStudioSimCheckNotConfirmed;

  /// Simulator preflight check list: why a check that is not blocked is not shown as passed.
  ///
  /// In en, this message translates to:
  /// **'A check is shown as passed only when the whole simulated preflight is clear. Some checks are not evaluated once another one blocks.'**
  String get ecuStudioSimChecksNote;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The profile allows this operation'**
  String get ecuStudioSimBlockerEligibility;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The identity was read on this connection'**
  String get ecuStudioSimBlockerIdentityConnection;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The operation fits the job'**
  String get ecuStudioSimBlockerOperation;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'Programming requirements are declared'**
  String get ecuStudioSimBlockerRequirementsAbsent;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The requirements belong to this exact profile revision'**
  String get ecuStudioSimBlockerRequirementsBinding;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'Readable regions are declared inside the memory'**
  String get ecuStudioSimBlockerReadableRegions;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'Programmable regions are permitted and do not overlap'**
  String get ecuStudioSimBlockerProgrammableRegions;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'A recovery was demonstrated for this profile'**
  String get ecuStudioSimBlockerRecovery;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The image is the one that was reviewed'**
  String get ecuStudioSimBlockerImageHash;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The image length fits the profile'**
  String get ecuStudioSimBlockerImageLength;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The checksum table is declared'**
  String get ecuStudioSimBlockerChecksumLayout;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The image checksum is correct'**
  String get ecuStudioSimBlockerChecksum;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'Changes stay inside the permitted regions'**
  String get ecuStudioSimBlockerEditOutside;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'A backup is present'**
  String get ecuStudioSimBlockerBackupAbsent;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The backup is complete and belongs to this profile'**
  String get ecuStudioSimBlockerBackupInvalid;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The backup was read twice with identical results'**
  String get ecuStudioSimBlockerBackupNotVerified;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'A supply range is declared'**
  String get ecuStudioSimBlockerSupplyRange;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The supply was measured'**
  String get ecuStudioSimBlockerSupplyMeasured;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The supply reading is recent'**
  String get ecuStudioSimBlockerSupplyFresh;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The supply is inside the declared range'**
  String get ecuStudioSimBlockerSupplyInRange;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'Enough free storage'**
  String get ecuStudioSimBlockerStorage;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The vehicle was measured as stationary'**
  String get ecuStudioSimBlockerStationary;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The link is held exclusively'**
  String get ecuStudioSimBlockerLinkOwnership;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'No other session is active'**
  String get ecuStudioSimBlockerCompetingSession;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'No other diagnostic activity on the link'**
  String get ecuStudioSimBlockerCompetingActivity;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The adapter is on the allowed list'**
  String get ecuStudioSimBlockerAdapter;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The ECU identified itself'**
  String get ecuStudioSimBlockerBackendIdentityObserved;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The ECU is the one the backup came from'**
  String get ecuStudioSimBlockerBackendIdentityMatch;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'No earlier session is left unobserved'**
  String get ecuStudioSimBlockerPriorSession;

  /// Simulator preflight check list: the name of one check of the programming preflight.
  ///
  /// In en, this message translates to:
  /// **'The journal can be written'**
  String get ecuStudioSimBlockerJournal;

  /// Simulator result: the interruption class the engine reported, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interruption: request proven not sent (simulated)'**
  String get ecuStudioSimInterruptionNotSent;

  /// Simulator result: the interruption class the engine reported, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interruption: request possibly accepted (simulated)'**
  String get ecuStudioSimInterruptionAccepted;

  /// Simulator result: the interruption class the engine reported, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interruption: programming in progress (simulated)'**
  String get ecuStudioSimInterruptionInProgress;

  /// Simulator result: the interruption class the engine reported, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interruption: outcome unknown (simulated)'**
  String get ecuStudioSimInterruptionUnknown;

  /// Simulator result: the interruption class the engine reported, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interruption: completed but not verified (simulated)'**
  String get ecuStudioSimInterruptionNotVerified;

  /// Simulator result: the interruption class the engine reported, with the simulated tag.
  ///
  /// In en, this message translates to:
  /// **'Interruption: verified but not answering (simulated)'**
  String get ecuStudioSimInterruptionNonresponsive;

  /// Simulator result: recovery guidance when the profile declares a recovery recipe demonstrated for this interruption class. {recipes} is a list of opaque recipe ids.
  ///
  /// In en, this message translates to:
  /// **'Recovery (simulated): the profile declares a recipe demonstrated for this kind of interruption: {recipes}'**
  String ecuStudioSimGuidanceRecipe(String recipes);

  /// Simulator result: recovery guidance when nothing was demonstrated for this interruption class. No generic advice.
  ///
  /// In en, this message translates to:
  /// **'Recovery (simulated): no recovery was demonstrated for this kind of interruption. Refer to a qualified technician or the manufacturer.'**
  String get ecuStudioSimGuidanceExternal;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: the simulated session stopped cleanly.'**
  String get ecuStudioSimCancelStopped;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Cancel requested: the simulated run stops at its next safe point.'**
  String get ecuStudioSimCancelRequested;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Cancel is not available in the destructive phase (simulated). Nothing was changed.'**
  String get ecuStudioSimCancelRefusedDestructive;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Nothing to cancel (simulated).'**
  String get ecuStudioSimCancelNothing;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Restart from the journal (simulated): nothing to recover.'**
  String get ecuStudioSimReentryNothing;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Restart from the journal (simulated): the earlier session was rebuilt for observation only. It cannot continue.'**
  String get ecuStudioSimReentryRebuilt;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Restart from the journal (simulated): another session holds the slot.'**
  String get ecuStudioSimReentryBusy;

  /// Simulator result: what a cancel request or a restart from the journal led to.
  ///
  /// In en, this message translates to:
  /// **'Restart from the journal (simulated): the journal was written by another kind of backend.'**
  String get ecuStudioSimReentryOtherBackend;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Preflight: simulated backup read'**
  String get ecuStudioSimPreflightBackup;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Preflight: simulated programming'**
  String get ecuStudioSimPreflightProgram;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Give consent (simulated)'**
  String get ecuStudioSimConsent;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Do not consent'**
  String get ecuStudioSimDecline;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Start simulated run'**
  String get ecuStudioSimStart;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Cancel simulated run'**
  String get ecuStudioSimCancel;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Observe simulated ECU'**
  String get ecuStudioSimObserve;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Simulate process death and restart'**
  String get ecuStudioSimRestart;

  /// Simulator screen: button label. Every action is part of the simulation only.
  ///
  /// In en, this message translates to:
  /// **'Reset simulation'**
  String get ecuStudioSimReset;

  /// Simulator consent dialog: title.
  ///
  /// In en, this message translates to:
  /// **'Consent for this simulated session'**
  String get ecuStudioSimConsentTitle;

  /// Simulator consent dialog: what the simulated backup read would do.
  ///
  /// In en, this message translates to:
  /// **'The simulation will put the simulated ECU into programming mode and read all of its memory twice. Nothing is erased or written. No adapter or vehicle is involved.'**
  String get ecuStudioSimConsentBackup;

  /// Simulator consent dialog: what the simulated programming would erase and write. {regions} lists address ranges, {hash} is the image SHA-256.
  ///
  /// In en, this message translates to:
  /// **'The simulation will read the simulated ECU to check it against the simulated backup, then erase and write these simulated regions: {regions}, with the simulated image (SHA-256 {hash}), and verify them. No adapter or vehicle is involved.'**
  String ecuStudioSimConsentProgram(String regions, String hash);

  /// Simulator result: a simulated run is in progress.
  ///
  /// In en, this message translates to:
  /// **'Simulated run in progress'**
  String get ecuStudioSimRunning;

  /// Simulator result: the simulated app process was stopped; only a restart from the journal can continue, and it only observes.
  ///
  /// In en, this message translates to:
  /// **'The simulated app process was stopped. The session object is gone. Only a restart from the journal can go on, and it will only observe.'**
  String get ecuStudioSimProcessStopped;

  /// Simulator result: a second consent and a second start were rejected because the first were still in progress.
  ///
  /// In en, this message translates to:
  /// **'A second consent and a second start arrived while the first were in progress and were rejected (simulated).'**
  String get ecuStudioSimSecondTapRejected;

  /// Simulator journal view: there are no journal lines yet.
  ///
  /// In en, this message translates to:
  /// **'No simulated journal lines yet.'**
  String get ecuStudioSimJournalEmpty;

  /// Simulator journal view: a line that cannot be read as a journal record.
  ///
  /// In en, this message translates to:
  /// **'Damaged line (cannot be read)'**
  String get ecuStudioSimJournalDamaged;

  /// Simulator journal view: one record. {state} is the state name, {time} the UTC time it was written, {session} the simulated session id.
  ///
  /// In en, this message translates to:
  /// **'{state} at {time}, session {session}'**
  String ecuStudioSimJournalLine(String state, String time, String session);

  /// Simulator journal view: the record carries the simulated label.
  ///
  /// In en, this message translates to:
  /// **'Labelled simulated'**
  String get ecuStudioSimJournalSimulatedFlag;

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'Erases carried out by the model: {count}'**
  String ecuStudioSimOracleErases(int count);

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'Writes carried out by the model: {count}'**
  String ecuStudioSimOracleWrites(int count);

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'Bytes the model wrote: {count}'**
  String ecuStudioSimOracleBytesWritten(int count);

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'Requests the model refused: {count}'**
  String ecuStudioSimOracleRefusals(int count);

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'Watchdog resets in the model: {count}'**
  String ecuStudioSimOracleWatchdog(int count);

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'What the session believes it sent: {count} changing requests'**
  String ecuStudioSimOracleBelief(int count);

  /// Simulator oracle view: one count kept by the model ECU or the session, kept apart so acknowledgement and effect can be compared.
  ///
  /// In en, this message translates to:
  /// **'What the simulated ECU received: {count} changing requests'**
  String ecuStudioSimOracleReceived(int count);

  /// Simulator oracle view: what the model ECU physically holds.
  ///
  /// In en, this message translates to:
  /// **'The model is in programming mode'**
  String get ecuStudioSimOracleInProgramming;

  /// Simulator oracle view: what the model ECU physically holds.
  ///
  /// In en, this message translates to:
  /// **'The model is not in programming mode'**
  String get ecuStudioSimOracleNotInProgramming;

  /// Simulator oracle view: what the model ECU physically holds.
  ///
  /// In en, this message translates to:
  /// **'The model memory now holds the simulated image'**
  String get ecuStudioSimOracleMemoryImage;

  /// Simulator oracle view: what the model ECU physically holds.
  ///
  /// In en, this message translates to:
  /// **'The model memory still holds its original content'**
  String get ecuStudioSimOracleMemoryOriginal;

  /// Simulator oracle view: what the model ECU physically holds.
  ///
  /// In en, this message translates to:
  /// **'The model memory holds neither the original nor the simulated image'**
  String get ecuStudioSimOracleMemoryNeither;

  /// Simulator oracle view: the SHA-256 of what the model ECU memory holds now, to compare with the simulated image hash shown above.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 of the model memory now: {hash}'**
  String ecuStudioSimOracleMemoryHash(String hash);

  /// Profile verdict: the file length equals the profile's ROM size and the validated manifest names this same profile (ID, revision, hash). Documents agree; it is not proof of which ECU the file came from.
  ///
  /// In en, this message translates to:
  /// **'The file length equals the profile\'s ROM size, and the manifest names this same profile (ID, revision and hash). That is what the documents state. It does not show which ECU the file came from.'**
  String get ecuStudioRomProfileCompatReferenceMatch;

  /// Profile verdict: the validated manifest names a different profile (ID, revision or hash) than the one the operator chose, so no table may be edited.
  ///
  /// In en, this message translates to:
  /// **'The manifest names a different profile (ID, revision or hash) than the one chosen, so tables stay view only.'**
  String get ecuStudioRomProfileCompatReferenceMismatch;

  /// Why a table is view only, and why an export is not eligible for programming review: the validated manifest names another profile than the chosen one.
  ///
  /// In en, this message translates to:
  /// **'The manifest names a different ECU profile (ID, revision or hash) than the one chosen.'**
  String get ecuStudioRomWhyProfileReference;

  /// Why a table is view only, and why an export is not eligible for programming review: the chosen profile's rules (judged against the bundled profile set) do not allow offline editing.
  ///
  /// In en, this message translates to:
  /// **'The chosen profile\'s rules do not allow offline editing.'**
  String get ecuStudioRomWhyOfflineEditDenied;

  /// Edit refusal: the bytes the edit would write also belong to a table or axis that may not be edited (an alias of a view-only or unavailable table). Nothing changed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written: these bytes also belong to a table or axis that may not be edited.'**
  String get ecuStudioRomEditRejectSharedBytes;

  /// Checksum state: the definition declares a checksum table but its location, entry count or method could not be confirmed for this file, definition and profile, or the file's current checksums do not verify. Export is refused.
  ///
  /// In en, this message translates to:
  /// **'The checksum table could not be confirmed for this file, definition and profile. Checksums are not updated, and nothing can be exported.'**
  String get ecuStudioRomChecksumLayoutUnconfirmed;

  /// Checksum state: a recomputed checksum value would be written into bytes that must not change (protected, unread or fill bytes, the internal ID or another table). Export is refused.
  ///
  /// In en, this message translates to:
  /// **'A checksum value would be written into bytes that must not change, such as protected, unread or fill bytes, the internal ID or another table. Nothing can be exported.'**
  String get ecuStudioRomChecksumDestinationConflict;

  /// Programming-review blocker: the validated manifest does not name the ECU profile the file is for.
  ///
  /// In en, this message translates to:
  /// **'The manifest does not name the ECU profile the file is for.'**
  String get ecuStudioRomBlockerReferenceMissing;

  /// Programming-review blocker: the chosen profile is a synthetic test profile.
  ///
  /// In en, this message translates to:
  /// **'The chosen profile is a synthetic test profile and describes no real ECU.'**
  String get ecuStudioRomBlockerSyntheticProfile;

  /// Programming-review blocker: the opened file is an edited export that the app cannot trace back to an original that had a matching (validated) manifest. Tracing needs the export record of this session AND an original opened with its manifest; reopening saved files never restores it.
  ///
  /// In en, this message translates to:
  /// **'This file is an edited export that this app cannot trace back to an original with a matching manifest. Only an export continued in this session can be traced, and only if its original was opened with its manifest.'**
  String get ecuStudioRomBlockerAncestry;

  /// Programming-review blocker, raised for every file with a valid manifest: this app has no ECU readback of its own, so it has verified no file as read from an ECU, and a manifest's statement does not replace that. Must not suggest that reading an ECU is available, and must not say that bytes are missing (a manifest may claim every byte).
  ///
  /// In en, this message translates to:
  /// **'This app does not read ROM files from an ECU, so it has not verified any file as an ECU readback. What a manifest states does not count for this.'**
  String get ecuStudioRomBlockerNotReadHere;

  /// Export refusal: the definition and profile do not confirm the checksum table's location, entry count or method, so no checksum can be written.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: the definition and profile do not confirm where the checksum table is, how many entries it has or how it is computed.'**
  String get ecuStudioRomRefusedLayoutUnconfirmed;

  /// Export refusal: a recomputed checksum value would be written into bytes that must not change.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: a checksum value would be written into bytes that must not change.'**
  String get ecuStudioRomRefusedDestination;

  /// Export refusal: the edited file would no longer carry the internal ID its definition identifies it by.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: the edited file would no longer match its definition\'s internal ID.'**
  String get ecuStudioRomRefusedIdentification;

  /// Button on the review page after a successful save: reopen the workspace on the export just saved, keeping this session's record of the edit.
  ///
  /// In en, this message translates to:
  /// **'Continue editing the saved export'**
  String get ecuStudioRomContinueExport;

  /// Notice in the file section when the open file is an export saved earlier in this session and continued with its edit record.
  ///
  /// In en, this message translates to:
  /// **'Continued from an export saved in this session. The record of that edit is kept only while this screen stays open.'**
  String get ecuStudioRomContinuedExport;

  /// Notice in the file section when an opened manifest records the file as read back from an ECU (historical record). The app cannot confirm that and treats the file as an import; it must not suggest the file was read from an ECU.
  ///
  /// In en, this message translates to:
  /// **'The manifest records this file as read back from an ECU. This app cannot confirm that, so it treats the file as an import.'**
  String get ecuStudioRomOriginRecordedReadback;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'nl',
    'pt',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppLocalizationsZhHans();
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'nl':
      return AppLocalizationsNl();
    case 'pt':
      return AppLocalizationsPt();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
