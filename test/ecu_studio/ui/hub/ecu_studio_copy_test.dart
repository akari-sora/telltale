import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_copy.dart';

import '../../../support/localized_app.dart';
import '../../identity/support/identity_fixtures.dart';

typedef Words = (String?, String?);

const noHost = (
  'USB host unavailable. Use an Android phone or tablet with USB host support.',
  '無法使用 USB 主機模式。請使用支援此模式的 Android 手機或平板。',
);
const detached = (
  'The adapter disconnected. Reattach it and find devices again.',
  '轉接器已拔除。請重新接上後再尋找裝置。',
);
const changed = (
  'The USB device changed. Find devices and select it again.',
  'USB 裝置已變更。請重新尋找並選取裝置。',
);
const denied = (
  'USB permission denied. Select the device again to request access.',
  'USB 權限未獲准。請重新選取裝置以要求存取。',
);
const grant = (
  'USB access was not granted. Select the device to request permission.',
  '尚未取得 USB 權限。請選取裝置以要求存取。',
);
const revoked = (
  'USB permission was withdrawn. Request access again.',
  'USB 權限已撤銷。請重新要求存取。',
);
const busy = (
  'The adapter is busy. Wait for the current USB operation to finish.',
  '轉接器忙碌中。請等候目前的 USB 操作完成。',
);
const timedOut = (
  'The USB request timed out. Check the adapter connection.',
  'USB 要求逾時。請檢查轉接器連接狀態。',
);
const io = (
  'USB communication failed. Check the cable before starting a new session.',
  'USB 通訊失敗。請先檢查線材再建立新的工作階段。',
);
const fault = (
  'The adapter could not complete the command. Check its connection and mode.',
  '轉接器未能完成指令。請檢查連接狀態與模式。',
);
const unknownWrite = (
  'A command may have been sent. Check the adapter before starting a new session.',
  '指令可能已送出。請先檢查轉接器再建立新的工作階段。',
);
const conflict = ('Responders reported conflicting VINs', '各 ECU 回報的車身號碼不一致');
const none = (
  'No identified responder reported a valid VIN',
  '沒有已知位址的 ECU 回報有效車身號碼',
);
const ambiguous = ('Multiple profiles match', '符合多個設定檔');

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final zh = lookupAppLocalizations(testUiLocale);
  void verify<T>(
    Iterable<T> values,
    Map<T, Words> table,
    String? Function(AppLocalizations, T) render,
  ) {
    expect(table.keys, unorderedEquals(values));
    for (final entry in table.entries) {
      expect(
        (render(en, entry.key), render(zh, entry.key)),
        entry.value,
        reason: entry.key.toString(),
      );
    }
  }

  test('read-only eligibility explains the current connection in both locales', () {
    for (final operation in [
      EcuStudioOperation.genericObdRead,
      EcuStudioOperation.enhancedLogging,
    ]) {
      expect(
        studioOperationBlockerText(
          en,
          operation,
          EligibilityBlocker.noLiveIdentity,
        ),
        'Read the ECU identity for this connection in the hub.',
      );
      expect(
        studioOperationBlockerText(
          zh,
          operation,
          EligibilityBlocker.noLiveIdentity,
        ),
        '請在 ECU 工作室讀取目前連線的 ECU 識別資料。',
      );
    }
    expect(
      studioOperationBlockerText(
        en,
        EcuStudioOperation.enhancedLogging,
        EligibilityBlocker.profileUnknown,
      ),
      'Bundled profiles could not be loaded. Reopen ECU Studio to check again.',
    );
    expect(
      studioOperationBlockerText(
        zh,
        EcuStudioOperation.enhancedLogging,
        EligibilityBlocker.profileUnknown,
      ),
      '無法載入內建設定檔。請重新開啟 ECU 工作室後再檢查。',
    );
  });

  test(
    'each session stage and cause has the expected English and Taiwan text',
    () {
      verify(StudioSessionStage.values, const {
        StudioSessionStage.unavailable: noHost,
        StudioSessionStage.idle: ('No adapter session', '尚無轉接器工作階段'),
        StudioSessionStage.listing: (
          'Looking for USB adapters',
          '正在尋找 USB 轉接器',
        ),
        StudioSessionStage.candidates: (
          'Choose an attached device',
          '選擇已接上的裝置',
        ),
        StudioSessionStage.requestingPermission: (
          'Waiting for USB permission',
          '等候 USB 存取權限',
        ),
        StudioSessionStage.permissionDenied: denied,
        StudioSessionStage.opening: (
          'Opening and identifying the adapter',
          '正在連線並辨識轉接器',
        ),
        StudioSessionStage.adapterIdentified: ('Adapter identified', '已辨識轉接器'),
        StudioSessionStage.openingChannel: (
          'Opening the CAN channel',
          '正在開啟 CAN 通道',
        ),
        StudioSessionStage.channelOpen: ('CAN channel open', 'CAN 通道已開啟'),
        StudioSessionStage.closed: ('Adapter session closed', '轉接器工作階段已關閉'),
      }, studioStageText);
      verify(StudioCloseCause.values, const {
        StudioCloseCause.owner: (
          'The session was closed locally.',
          '已在本機關閉工作階段。',
        ),
        StudioCloseCause.detached: detached,
        StudioCloseCause.permissionRevoked: revoked,
        StudioCloseCause.ioFailure: io,
        StudioCloseCause.adapterError: fault,
        StudioCloseCause.writeOutcomeUnknown: unknownWrite,
        StudioCloseCause.usbRefused: io,
        StudioCloseCause.elmConnected: (
          'An ELM session is connected. Disconnect it before using OpenPort.',
          'ELM 已連線。請先中斷 ELM 連線再使用 OpenPort。',
        ),
      }, studioCloseText);
    },
  );

  test('each USB refusal and adapter failure has an actionable translation', () {
    verify(UsbRefusalReason.values, const {
      UsbRefusalReason.usbHostUnavailable: noHost,
      UsbRefusalReason.deviceNotFound: detached,
      UsbRefusalReason.identityMismatch: changed,
      UsbRefusalReason.notOpenPort: (
        'This device is unsupported. Choose an OpenPort 2.0.',
        '不支援此裝置。請選擇 OpenPort 2.0。',
      ),
      UsbRefusalReason.bootloaderMode: (
        'Bootloader mode. Reconnect the adapter in normal mode.',
        '轉接器處於開機載入模式。請以一般模式重新連接。',
      ),
      UsbRefusalReason.storageModeRemoveSdCard: (
        'Storage mode. Remove the microSD card and reconnect the adapter.',
        '轉接器處於儲存模式。請取出 microSD 卡後重新連接。',
      ),
      UsbRefusalReason.dataInterfaceMissing: (
        'USB data interface missing. Choose a normal-mode OpenPort.',
        '缺少 USB 資料介面。請選擇一般模式的 OpenPort。',
      ),
      UsbRefusalReason.endpointsUnexpected: (
        'Unexpected USB endpoints. Choose a compatible OpenPort.',
        'USB 端點不符。請選擇相容的 OpenPort。',
      ),
      UsbRefusalReason.permissionDenied: denied,
      UsbRefusalReason.permissionNotGranted: grant,
      UsbRefusalReason.permissionRevoked: revoked,
      UsbRefusalReason.permissionRequestPending: (
        'A USB permission request is pending. Answer the Android permission prompt.',
        '已有 USB 權限要求。請回應 Android 的權限提示。',
      ),
      UsbRefusalReason.permissionRequestFailed: (
        'Android could not request USB access. Select the device again.',
        'Android 無法要求 USB 存取權限。請重新選取裝置。',
      ),
      UsbRefusalReason.permissionTimedOut: timedOut,
      UsbRefusalReason.detached: detached,
      UsbRefusalReason.alreadyOpen: (
        'The adapter is already open. Close its current session.',
        '轉接器已有連線。請先關閉目前的工作階段。',
      ),
      UsbRefusalReason.releaseInProgress: (
        'The previous session is releasing the USB interface. Wait for it to finish.',
        '上一個工作階段正在釋放 USB 介面。請等候作業完成。',
      ),
      UsbRefusalReason.eventStreamNotListening: (
        'USB events are unavailable. Reopen ECU Studio.',
        '無法接收 USB 事件。請重新開啟 ECU 工作室。',
      ),
      UsbRefusalReason.openFailed: (
        'The USB device could not be opened. Reconnect it.',
        '無法開啟 USB 裝置。請重新連接裝置。',
      ),
      UsbRefusalReason.claimFailed: (
        'The USB interface could not be reserved. Close any app using the adapter.',
        '無法取得 USB 介面。請關閉正在使用轉接器的 App。',
      ),
      UsbRefusalReason.deviceChanged: changed,
      UsbRefusalReason.openCancelled: (
        'USB opening was cancelled. Select the device again.',
        '開啟 USB 裝置的作業已取消。請重新選取裝置。',
      ),
      UsbRefusalReason.platformError: (
        'The Android USB service failed. Restart the app.',
        'Android USB 服務發生錯誤。請重新啟動 App。',
      ),
      UsbRefusalReason.malformedReply: (
        'The USB service returned an unreadable reply. Restart the app.',
        'USB 服務傳回無法辨識的回覆。請重新啟動 App。',
      ),
      UsbRefusalReason.timedOut: timedOut,
    }, studioUsbText);
    verify(OpenPortFailureKind.values, const {
      OpenPortFailureKind.pipeClosed: io,
      OpenPortFailureKind.writeRefused: (
        'The USB command was not sent. Check the adapter connection.',
        'USB 指令未送出。請檢查轉接器連接狀態。',
      ),
      OpenPortFailureKind.writeOutcomeUnknown: unknownWrite,
      OpenPortFailureKind.adapterDidNotIdentify: (
        'The adapter did not identify itself. Reconnect it in normal mode.',
        '無法辨識轉接器。請以一般模式重新連接。',
      ),
      OpenPortFailureKind.adapterRejected: (
        'The adapter rejected the command. Check its operating mode.',
        '轉接器拒絕指令。請檢查運作模式。',
      ),
      OpenPortFailureKind.noReply: timedOut,
      OpenPortFailureKind.unexpectedReply: (
        'The adapter returned an unexpected reply. Check its operating mode.',
        '轉接器回覆與預期不符。請檢查運作模式。',
      ),
      OpenPortFailureKind.syncLost: (
        'The adapter data stream lost synchronization. Reconnect the adapter.',
        '轉接器資料串流失去同步。請重新連接轉接器。',
      ),
      OpenPortFailureKind.invalidState: (
        'The command does not apply to this session stage. Start a new session.',
        '此指令不適用於工作階段目前的階段。請建立新的工作階段。',
      ),
      OpenPortFailureKind.busy: busy,
    }, studioAdapterText);
  });

  test('each identity field, source, interruption and VIN verdict', () {
    verify(IdentityFieldStatus.values, const {
      IdentityFieldStatus.ok: ('Value received', '已收到數值'),
      IdentityFieldStatus.absent: ('No value reported', '未回報數值'),
      IdentityFieldStatus.unsupported: ('Unsupported by this ECU', '此 ECU 不支援'),
      IdentityFieldStatus.malformed: ('Malformed reply', '回應格式異常'),
      IdentityFieldStatus.negative: ('Negative ECU response', 'ECU 回覆否定回應'),
    }, studioFieldText);
    verify(VinVerdict.values, const {
      VinVerdict.singleVin: ('One distinct VIN reported', '僅回報一組車身號碼'),
      VinVerdict.noVin: none,
      VinVerdict.conflictingVins: conflict,
    }, studioVinText);
    verify(IdentityOrigin.values, const {
      IdentityOrigin.liveVehicle: (null, null),
      IdentityOrigin.rigNetwork: (
        'Simulated adapter (rig build)',
        '模擬轉接器 (測試版)',
      ),
      IdentityOrigin.demo: ('Demo identity (simulated)', '示範識別資料 (模擬)'),
      IdentityOrigin.replay: ('Identity from replay', '來自回放的識別資料'),
      IdentityOrigin.imported: ('Imported identity', '匯入的識別資料'),
    }, studioOriginText);
    verify(StudioIdentityFailure.values, const {
      StudioIdentityFailure.readFailed: (
        'The identity read was interrupted. Check the adapter connection.',
        '識別資料讀取中斷。請檢查轉接器連接狀態。',
      ),
      StudioIdentityFailure.profilesUnavailable: (
        'Bundled profiles could not be loaded. Reopen ECU Studio to check again.',
        '無法載入內建設定檔。請重新開啟 ECU 工作室後再檢查。',
      ),
    }, studioIdentityFailureText);
  });

  test('each match and unresolved profile fact', () {
    final base = seal(profileDocument());
    final registry = EcuProfileRegistry.fromJsonStrings([base]);
    final identity = snapshotWith();
    final matches = <ProfileMatch, Words>{
      ProfileMatch.notEvaluated: ('Profile unknown', '設定檔未知'),
      registry.match(identity): (
        'Candidate profile. Still unconfirmed:',
        '候選設定檔。下列項目仍待確認：',
      ),
      EcuProfileRegistry.fromJsonStrings([
        base,
        seal(profileDocument(id: 'other')),
      ]).match(identity): ambiguous,
      registry.match(
        identity,
        confirmed: const OperatorConfirmedFacts(
          hardwarePartNumber: ConfirmedFact(
            'SYNTH-PN-0001',
            FactProvenance.ecuLabelInspection,
          ),
          market: ConfirmedFact(
            'synthetic_market',
            FactProvenance.vehicleDocument,
          ),
          modelYear: ConfirmedFact(2000, FactProvenance.vehicleDocument),
          transmission: ConfirmedFact(
            EcuTransmission.manual,
            FactProvenance.vehicleDocument,
          ),
        ),
      ): (
        'Exact profile match',
        '設定檔完全相符',
      ),
    };
    verify(matches.keys, matches, studioProfileText);
    verify(ProfileFactKind.values, const {
      ProfileFactKind.hardwarePartNumber: ('Hardware part number', '硬體零件編號'),
      ProfileFactKind.market: ('Vehicle market', '車輛銷售市場'),
      ProfileFactKind.modelYear: ('Vehicle model year', '車輛年式'),
      ProfileFactKind.transmission: ('Transmission type', '變速箱型式'),
    }, studioFactText);
  });

  test('all six operations and every evidence blocker', () {
    verify(EcuStudioOperation.values, const {
      EcuStudioOperation.simulatedBackup: ('Simulated backup', '模擬備份'),
      EcuStudioOperation.simulatedProgram: ('Simulated programming', '模擬寫入'),
      EcuStudioOperation.genericObdRead: ('Generic OBD reads', '通用 OBD 讀取'),
      EcuStudioOperation.enhancedLogging: ('Enhanced logging', '進階資料紀錄'),
      EcuStudioOperation.romBackup: ('ECU flash backup', 'ECU 韌體備份'),
      EcuStudioOperation.offlineEdit: ('Offline ROM editing', '離線 ROM 編輯'),
      EcuStudioOperation.benchProgram: (
        'Bench ECU programming',
        '測試台 ECU 程式寫入',
      ),
      EcuStudioOperation.liveProgram: (
        'In-vehicle ECU programming',
        '實車 ECU 程式寫入',
      ),
    }, studioOperationText);
    verify(EligibilityBlocker.values, const {
      EligibilityBlocker.noLiveIdentity: (
        'A live vehicle identity is required.',
        '需要實車識別資料。',
      ),
      EligibilityBlocker.identityNotFromLiveVehicle: (
        'The identity did not come from a live vehicle.',
        '識別資料並非來自實車。',
      ),
      EligibilityBlocker.vinConflict: conflict,
      EligibilityBlocker.identityReadInterrupted: (
        'The identity read was interrupted. Check the adapter connection.',
        '識別資料讀取中斷。請檢查轉接器連接狀態。',
      ),
      EligibilityBlocker.profileNotTrusted: (
        'This profile revision has not been approved for use with a vehicle.',
        '此設定檔版本尚未獲准用於實車。',
      ),
      EligibilityBlocker.vinNotRead: none,
      EligibilityBlocker.profileUnknown: (
        'No ECU profile has been identified.',
        '尚未辨識出 ECU 設定檔。',
      ),
      EligibilityBlocker.profileAmbiguous: ambiguous,
      EligibilityBlocker.profileCandidateOnly: (
        'The profile is only a candidate.',
        '目前僅有候選設定檔。',
      ),
      EligibilityBlocker.profileRevoked: (
        'The profile has been withdrawn.',
        '此設定檔已撤銷。',
      ),
      EligibilityBlocker.matchNotForThisIdentity: (
        'This profile match belongs to another identity.',
        '此設定檔比對結果屬於另一組識別資料。',
      ),
      EligibilityBlocker.profileNotCurrent: (
        'This profile revision is no longer current.',
        '此設定檔版本已非現行版本。',
      ),
      EligibilityBlocker.calibrationIdNotObserved: (
        'The expected ECU did not report a matching calibration ID.',
        '預期的 ECU 未回報相符的校正 ID。',
      ),
      EligibilityBlocker.operationNotGranted: (
        'The profile does not grant this operation.',
        '此設定檔未授權這項操作。',
      ),
      EligibilityBlocker.qualificationBelowRequired: (
        'The evidence falls below the required qualification level.',
        '證據未達所需的驗證等級。',
      ),
      EligibilityBlocker.syntheticProfile: (
        'Simulated profiles cannot qualify vehicle operations.',
        '模擬設定檔無法授權實車操作。',
      ),
    }, studioBlockerText);
  });
}
