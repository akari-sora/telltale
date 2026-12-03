// Every sentence below is typed by hand, one per enum value and language.
// Nothing here is derived from the ARB files or from the mapper under test,
// so a value mapped to the wrong sentence fails by name.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/state/ecu_studio/simulator_controller.dart' show SimulatorJournalProblem;
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';
import 'package:torque_obd/ui/screens/ecu_studio/simulator/simulator_copy.dart';

import '../../state/simulator/support/simulator_harness.dart';

final AppLocalizations _en = lookupAppLocalizations(const Locale('en'));
final AppLocalizations _zh = lookupAppLocalizations(
  const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
);

void _check<E>(
  List<E> values,
  String Function(AppLocalizations, E) mapper,
  Map<E, (String, String)> expected,
) {
  expect(expected.keys.toSet(), values.toSet(), reason: 'table is incomplete');
  for (final value in values) {
    final (en, zh) = expected[value]!;
    expect(mapper(_en, value), en, reason: '$value in English');
    expect(mapper(_zh, value), zh, reason: '$value in Traditional Chinese');
  }
}

void main() {
  test('journal storage problems name the required recovery', () {
    _check(SimulatorJournalProblem.values, simulatorJournalProblemText, {
      SimulatorJournalProblem.directoryMissing: (
        'The simulation journal folder is missing. Restore the folder, then restart from the journal.',
        '模擬紀錄資料夾遺失。請還原資料夾，再從紀錄重新啟動。',
      ),
      SimulatorJournalProblem.fileMissing: (
        'The simulation journal file is missing. Journal recovery is required.',
        '模擬紀錄檔遺失。請先復原紀錄。',
      ),
      SimulatorJournalProblem.unreadable: (
        'The simulation journal could not be read. Check storage, then restart from the journal.',
        '無法讀取模擬紀錄。請檢查儲存空間，再從紀錄重新啟動。',
      ),
    });
  });

  test('session states', () {
    _check(ProgrammingState.values, simulatorStateText, {
      ProgrammingState.unsupported: ('Not supported (simulated)', '不支援 (模擬)'),
      ProgrammingState.preflight: ('Preflight (simulated)', '事前檢查 (模擬)'),
      ProgrammingState.awaitingAuthorization: (
        'Waiting for consent (simulated)',
        '等待同意 (模擬)',
      ),
      ProgrammingState.prepared: ('Ready to start (simulated)', '準備開始 (模擬)'),
      ProgrammingState.backingUp: (
        'Reading the ECU (simulated)',
        '讀取 ECU 中 (模擬)',
      ),
      ProgrammingState.backupVerified: (
        'Backup checked (simulated)',
        '備份已核對 (模擬)',
      ),
      ProgrammingState.erasing: ('Erasing (simulated)', '清除中 (模擬)'),
      ProgrammingState.writing: ('Writing (simulated)', '寫入中 (模擬)'),
      ProgrammingState.verifying: ('Verifying (simulated)', '驗證中 (模擬)'),
      ProgrammingState.verified: (
        'Verified on a device (never reached in a simulation)',
        '已在實體裝置上驗證 (模擬中不會出現)',
      ),
      ProgrammingState.refused: (
        'Stopped, nothing destructive done (simulated)',
        '已停止，未執行任何破壞性步驟 (模擬)',
      ),
      ProgrammingState.interrupted: (
        'Interrupted, observation needed (simulated)',
        '已中斷，需要觀察 (模擬)',
      ),
      ProgrammingState.outcomeUnknown: (
        'Outcome unknown (simulated)',
        '結果未知 (模擬)',
      ),
      ProgrammingState.recoveryRequired: (
        'Recovery required (simulated)',
        '需要復原 (模擬)',
      ),
      ProgrammingState.completedSimulated: ('Simulation completed', '模擬完成'),
    });
  });

  test('every stop reason has English and Traditional Chinese text', () {
    _check(SessionStopReason.values, simulatorStopReasonText, {
      SessionStopReason.preflightBlocked: (
        'A simulated preflight check blocked the run.',
        '模擬事前檢查有項目未通過，因此無法開始。',
      ),
      SessionStopReason.consentDenied: (
        'Consent was declined for this simulated run.',
        '使用者未同意執行這次模擬。',
      ),
      SessionStopReason.cancelledByOperator: (
        'The simulated run was cancelled.',
        '這次模擬已取消。',
      ),
      SessionStopReason.authorizationInvalid: (
        'Consent for this simulated run is no longer valid.',
        '這次模擬的操作授權已失效。',
      ),
      SessionStopReason.connectionGenerationChanged: (
        'The simulated connection changed after preflight.',
        '模擬連線在事前檢查後已變更。',
      ),
      SessionStopReason.lifecycleEpochChanged: (
        'The app changed state after simulated preflight.',
        '模擬事前檢查後，應用程式的執行狀態已變更。',
      ),
      SessionStopReason.linkOwnershipLost: (
        'The simulator lost exclusive use of the link.',
        '模擬器已無法獨占連線。',
      ),
      SessionStopReason.supplyStale: (
        'The simulated voltage reading is no longer current.',
        '模擬供電電壓讀值的時間不在有效範圍內。',
      ),
      SessionStopReason.supplyOutOfRange: (
        'The simulated voltage reading was outside the allowed range.',
        '模擬供電電壓讀值超出允許範圍。',
      ),
      SessionStopReason.supplyNotMeasured: (
        'The simulator has no usable voltage measurement.',
        '模擬器沒有可用的供電電壓量測值。',
      ),
      SessionStopReason.stationaryObservationStale: (
        'The simulator cannot confirm the simulated vehicle is currently stationary.',
        '目前無法確認模擬車輛是否靜止。',
      ),
      SessionStopReason.identityChanged: (
        'The simulated ECU identity no longer matches preflight.',
        '模擬 ECU 的識別資料與事前檢查時不符。',
      ),
      SessionStopReason.identityNotObserved: (
        'The simulator could not read the model’s identity.',
        '無法讀取模擬 ECU 的識別資料。',
      ),
      SessionStopReason.readFailed: (
        'The simulator could not read the requested memory block.',
        '模擬器無法讀取指定的記憶體區塊。',
      ),
      SessionStopReason.backupMismatch: (
        'The simulated memory read did not match the backup.',
        '模擬記憶體的讀取結果與備份不符。',
      ),
      SessionStopReason.backupNotRepeatable: (
        'The simulator could not confirm that both backup reads matched.',
        '模擬器無法確認兩次備份讀取的內容一致。',
      ),
      SessionStopReason.backupIncomplete: (
        'The simulator could not obtain a complete read for the backup check.',
        '模擬器未能完整讀取核對備份所需的資料。',
      ),
      SessionStopReason.dispatchNotSent: (
        'The simulator did not send the last request.',
        '模擬器未送出最後一個請求。',
      ),
      SessionStopReason.dispatchUncertain: (
        'The simulator cannot tell whether the last request took effect.',
        '模擬器無法確認最後一個請求是否生效。',
      ),
      SessionStopReason.dispatchRefusedByEcu: (
        'The simulated ECU refused the last request.',
        '模擬 ECU 拒絕了最後一個請求。',
      ),
      SessionStopReason.verifyMismatch: (
        'Verification reported a mismatch with the simulated image.',
        '驗證結果顯示資料與模擬映像檔不符。',
      ),
      SessionStopReason.verifyNotObserved: (
        'The simulator received no usable verification result.',
        '模擬器未取得可用的驗證結果。',
      ),
      SessionStopReason.postObservationFailed: (
        'The simulator could not confirm the model’s final state.',
        '無法確認模擬 ECU 的最終狀態。',
      ),
      SessionStopReason.postIdentityMismatch: (
        'The final check could not confirm the expected simulated ECU, mode and calibration.',
        '最後檢查未能確認模擬 ECU 的身分、模式與校正資料皆符合預期。',
      ),
      SessionStopReason.journalFailure: (
        'The simulator could not save the session record.',
        '模擬器無法儲存工作階段紀錄。',
      ),
      SessionStopReason.restoredFromJournal: (
        'After restart, the simulated session is open for observation only.',
        '重新啟動後，模擬工作階段僅能用於觀察。',
      ),
      SessionStopReason.observedAfterInterruption: (
        'The simulator attempted to observe the model after the interruption.',
        '模擬器已在中斷後嘗試觀察模型狀態。',
      ),
    });
  });

  test('dispatch certainty, and no request yet', () {
    _check<DispatchCertainty?>(
      [...DispatchCertainty.values, null],
      simulatorCertaintyText,
      {
        DispatchCertainty.provenNotSent: ('Not sent (simulated)', '未送出 (模擬)'),
        DispatchCertainty.sentAndAcknowledged: (
          'Sent and acknowledged (simulated)',
          '已送出並獲確認 (模擬)',
        ),
        DispatchCertainty.sentNoAnswer: (
          'Sent, no answer (simulated)',
          '已送出，無回應 (模擬)',
        ),
        DispatchCertainty.partiallySentOrUnknown: (
          'Partially sent or unknown (simulated)',
          '部分送出或未知 (模擬)',
        ),
        DispatchCertainty.refusedByEcu: (
          'Refused by the ECU (simulated)',
          'ECU 拒絕 (模擬)',
        ),
        null: ('No request of this kind yet (simulated)', '尚未送出此類請求 (模擬)'),
      },
    );
  });

  test('backend steps', () {
    _check(BackendStep.values, simulatorStepText, {
      BackendStep.identify: ('Identify the ECU (simulated)', '識別 ECU (模擬)'),
      BackendStep.measureSupply: (
        'Measure the supply (simulated)',
        '量測供電 (模擬)',
      ),
      BackendStep.enterProgramming: (
        'Enter programming mode (simulated)',
        '進入燒錄模式 (模擬)',
      ),
      BackendStep.readRegion: ('Read memory (simulated)', '讀取記憶體 (模擬)'),
      BackendStep.eraseRegion: ('Erase (simulated)', '清除 (模擬)'),
      BackendStep.writeBlock: ('Write (simulated)', '寫入 (模擬)'),
      BackendStep.verifyRegion: ('Verify (simulated)', '驗證 (模擬)'),
      BackendStep.leaveProgramming: (
        'Leave programming mode (simulated)',
        '離開燒錄模式 (模擬)',
      ),
      BackendStep.observe: ('Observe the ECU (simulated)', '觀察 ECU (模擬)'),
    });
  });

  test('fault names, and no fault', () {
    _check<FaultKind?>(
      [...FaultKind.values, null],
      simulatorFaultText,
      {
        null: ('No fault', '不注入故障'),
        FaultKind.linkLossBeforeBytes: (
          'Link lost before any byte left',
          '送出任何位元組前連線中斷',
        ),
        FaultKind.linkLossAfterPartialBytes: (
          'Link lost after part of the request',
          '送出部分請求後連線中斷',
        ),
        FaultKind.linkLossAfterAcceptanceBeforeReply: (
          'Link lost after the ECU accepted, before its reply',
          'ECU 接受後，回覆前連線中斷',
        ),
        FaultKind.negativeResponse: ('Negative response', '否定回應'),
        FaultKind.missingResponse: (
          'No response (the request was lost)',
          '無回應 (請求遺失)',
        ),
        FaultKind.timeout: (
          'Timeout (the ECU acted, its reply came too late)',
          '逾時 (ECU 已執行，回覆太晚)',
        ),
        FaultKind.watchdogExpiry: (
          'Watchdog expiry (the ECU leaves programming mode)',
          '看門狗逾時 (ECU 離開燒錄模式)',
        ),
        FaultKind.busError: ('Bus error', '匯流排錯誤'),
        FaultKind.identityChanged: ('Another ECU answers', '改由另一顆 ECU 回應'),
        FaultKind.competingRequest: (
          'A competing request keeps ours off the bus',
          '競爭請求使我方請求無法送出',
        ),
        FaultKind.supplyDrop: ('Supply drop', '供電下降'),
        FaultKind.corruptedImageBlock: (
          'Written block damaged in transit',
          '寫入區塊在傳輸中損壞',
        ),
        FaultKind.verificationMismatch: ('Verification mismatch', '驗證不符'),
        FaultKind.corruptedReadBlock: (
          'Read block damaged in transit',
          '讀取區塊在傳輸中損壞',
        ),
        FaultKind.acknowledgedWithoutEffect: (
          'Acknowledged without effect',
          '已確認但未生效',
        ),
        FaultKind.journalStorageFailure: ('Journal storage failure', '紀錄儲存失敗'),
        FaultKind.processDeath: ('App process stopped', 'App 程序被終止'),
        FaultKind.duplicateConfirmTap: (
          'Duplicate consent and start taps',
          '重複點按同意與開始',
        ),
      },
    );
  });

  test('preflight input switches', () {
    _check(SimulatorInput.values, simulatorInputText, {
      SimulatorInput.supplyStale: ('Supply reading too old', '供電讀值過舊'),
      SimulatorInput.supplyOutOfRange: (
        'Supply outside the simulated range',
        '供電超出模擬範圍',
      ),
      SimulatorInput.storageLow: ('Phone storage too low', '手機儲存空間不足'),
      SimulatorInput.vehicleMoving: ('Vehicle reported as moving', '回報車輛移動中'),
      SimulatorInput.linkNotOwned: ('Link not held exclusively', '未獨占連線'),
      SimulatorInput.adapterNotAllowed: (
        'Adapter not on the allowed list',
        '轉接器不在允許清單中',
      ),
      SimulatorInput.backupMissing: ('No backup supplied', '未提供備份'),
      SimulatorInput.checksumMismatch: ('Image checksum wrong', '映像檢查碼錯誤'),
      SimulatorInput.imageNotReviewed: (
        'Image differs from the one reviewed',
        '映像與審閱過的不同',
      ),
    });
  });

  test('preflight checks', () {
    _check(PreflightBlocker.values, simulatorCheckText, {
      PreflightBlocker.eligibilityNotAllowed: (
        'The profile allows this operation',
        '設定檔允許此操作',
      ),
      PreflightBlocker.identityNotFromThisConnection: (
        'The identity was read on this connection',
        '身分是在本次連線讀取',
      ),
      PreflightBlocker.operationNotSupported: (
        'The operation fits the job',
        '操作符合此工作',
      ),
      PreflightBlocker.requirementsNotTrusted: (
        'The requirements match a reviewed digest',
        '需求符合已審閱的雜湊值',
      ),
      PreflightBlocker.preflightContextChanged: (
        'The connection and app stayed active during preflight',
        '預檢期間連線與應用程式皆維持作用中',
      ),
      PreflightBlocker.requirementsAbsent: (
        'Programming requirements are declared',
        '已宣告燒錄需求',
      ),
      PreflightBlocker.requirementsNotBoundToProfile: (
        'The requirements belong to this exact profile revision',
        '需求屬於此設定檔的確切版本',
      ),
      PreflightBlocker.readableRegionsNotDeclared: (
        'Readable regions are declared inside the memory',
        '已在記憶體範圍內宣告可讀區域',
      ),
      PreflightBlocker.programmableRegionsNotPermitted: (
        'Programmable regions are permitted and do not overlap',
        '可燒錄區域獲允許且互不重疊',
      ),
      PreflightBlocker.noValidatedRecovery: (
        'A recovery was demonstrated for this profile',
        '此設定檔已示範過復原',
      ),
      PreflightBlocker.imageHashMismatch: (
        'The image is the one that was reviewed',
        '映像即為已審閱的映像',
      ),
      PreflightBlocker.imageLengthMismatch: (
        'The image length fits the profile',
        '映像長度符合設定檔',
      ),
      PreflightBlocker.checksumLayoutNotDeclared: (
        'The checksum table is declared',
        '已宣告檢查碼表',
      ),
      PreflightBlocker.checksumNotOk: (
        'The image checksum is correct',
        '映像檢查碼正確',
      ),
      PreflightBlocker.editOutsidePermittedRegions: (
        'Changes stay inside the permitted regions',
        '修改僅在允許的區域內',
      ),
      PreflightBlocker.backupAbsent: ('A backup is present', '已有備份'),
      PreflightBlocker.backupManifestInvalid: (
        'The backup is complete and belongs to this profile',
        '備份完整且屬於此設定檔',
      ),
      PreflightBlocker.backupNotVerified: (
        'The backup was read twice with identical results',
        '備份經兩次讀取且結果一致',
      ),
      PreflightBlocker.supplyRangeNotDeclared: (
        'A supply range is declared',
        '已宣告供電範圍',
      ),
      PreflightBlocker.supplyNotMeasured: ('The supply was measured', '已量測供電'),
      PreflightBlocker.supplyStale: ('The supply reading is recent', '供電讀值夠新'),
      PreflightBlocker.supplyOutOfRange: (
        'The supply is inside the declared range',
        '供電在宣告範圍內',
      ),
      PreflightBlocker.storageInsufficient: ('Enough free storage', '可用儲存空間足夠'),
      PreflightBlocker.vehicleStationaryNotConfirmed: (
        'The vehicle was measured as stationary',
        '已量測車輛靜止',
      ),
      PreflightBlocker.linkOwnershipNotHeld: (
        'The link is held exclusively',
        '已獨占連線',
      ),
      PreflightBlocker.competingSession: (
        'No other session is active',
        '沒有其他工作階段進行中',
      ),
      PreflightBlocker.competingDiagnosticActivity: (
        'No other diagnostic activity on the link',
        '連線上沒有其他診斷活動',
      ),
      PreflightBlocker.adapterNotAllowed: (
        'The adapter is on the allowed list',
        '轉接器在允許清單中',
      ),
      PreflightBlocker.backendIdentityNotObserved: (
        'The ECU identified itself',
        'ECU 已回報身分',
      ),
      PreflightBlocker.backendIdentityMismatch: (
        'The ECU is the one the backup came from',
        'ECU 與備份來源相同',
      ),
      PreflightBlocker.priorSessionUnresolved: (
        'No earlier session is left unobserved',
        '沒有尚未觀察的先前工作階段',
      ),
      PreflightBlocker.journalUnavailable: (
        'The journal can be written',
        '紀錄可寫入',
      ),
    });
  });

  test('check statuses', () {
    _check(SimulatorCheckStatus.values, simulatorCheckStatusText, {
      SimulatorCheckStatus.passed: ('Passed (simulated)', '通過 (模擬)'),
      SimulatorCheckStatus.blocked: ('Blocked (simulated)', '受阻 (模擬)'),
      SimulatorCheckStatus.notConfirmed: (
        'Not confirmed (simulated)',
        '未確認 (模擬)',
      ),
    });
  });

  test('interruption classes', () {
    _check(InterruptionClass.values, simulatorInterruptionText, {
      InterruptionClass.provenNotSent: (
        'Interruption: request proven not sent (simulated)',
        '中斷類型：請求確定未送出 (模擬)',
      ),
      InterruptionClass.potentiallyAccepted: (
        'Interruption: request possibly accepted (simulated)',
        '中斷類型：請求可能已被接受 (模擬)',
      ),
      InterruptionClass.programmingInProgress: (
        'Interruption: programming in progress (simulated)',
        '中斷類型：燒錄進行中 (模擬)',
      ),
      InterruptionClass.unknownOutcome: (
        'Interruption: outcome unknown (simulated)',
        '中斷類型：結果未知 (模擬)',
      ),
      InterruptionClass.completedNotVerified: (
        'Interruption: completed but not verified (simulated)',
        '中斷類型：已完成但未驗證 (模擬)',
      ),
      InterruptionClass.verifiedNonresponsive: (
        'Interruption: verified but not answering (simulated)',
        '中斷類型：已驗證但無回應 (模擬)',
      ),
    });
  });

  test('cancel results', () {
    _check(CancelResult.values, simulatorCancelText, {
      CancelResult.stopped: (
        'Cancelled: the simulated session stopped cleanly.',
        '已取消：模擬工作階段已安全停止。',
      ),
      CancelResult.stopRequested: (
        'Cancel requested: the simulated run stops at its next safe point.',
        '已要求取消：模擬執行會在下一個安全點停止。',
      ),
      CancelResult.cancelNotAvailableInDestructivePhase: (
        'Cancel is not available in the destructive phase (simulated). '
            'Nothing was changed.',
        '破壞性階段無法取消 (模擬)。未做任何變更。',
      ),
      CancelResult.nothingToCancel: (
        'Nothing to cancel (simulated).',
        '沒有可取消的項目 (模擬)。',
      ),
    });
  });

  test('restart from the journal', () {
    _check(ReentryStatus.values, simulatorReentryText, {
      ReentryStatus.nothingToRecover: (
        'Restart from the journal (simulated): nothing to recover.',
        '從紀錄重新啟動 (模擬)：沒有需要復原的項目。',
      ),
      ReentryStatus.reentered: (
        'Restart from the journal (simulated): the earlier session was '
            'rebuilt for observation only. It cannot continue.',
        '從紀錄重新啟動 (模擬)：先前的工作階段已重建，僅供觀察，無法繼續。',
      ),
      ReentryStatus.registryBusy: (
        'Restart from the journal (simulated): another session holds the '
            'slot.',
        '從紀錄重新啟動 (模擬)：另一個工作階段占用中。',
      ),
      ReentryStatus.backendKindMismatch: (
        'Restart from the journal (simulated): the journal was written by '
            'another kind of backend.',
        '從紀錄重新啟動 (模擬)：紀錄是由另一種後端寫入。',
      ),
    });
  });

  test('recovery guidance, as the engine returns it', () async {
    // RecoveryGuidance has no public constructor: each kind is obtained
    // from a real simulated run.
    Future<RecoveryGuidance> after(FaultKind kind, BackendStep step) async {
      final h = SimulatorHarness();
      addTearDown(h.dispose);
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      h.controller
        ..selectFault(kind)
        ..selectFaultStep(step);
      await h.run(SimulatorRunKind.programming);
      await h.controller.observe();
      return h.state.recovery!.guidance!;
    }

    final recipe = await after(
      FaultKind.missingResponse,
      BackendStep.eraseRegion,
    );
    expect(recipe.kind, RecoveryGuidanceKind.validatedRecipeAvailable);
    expect(
      simulatorGuidanceText(_en, recipe),
      'Recovery (simulated): the profile declares a recipe demonstrated for '
      'this kind of interruption: simulated_recipe_unknown_outcome',
    );
    expect(
      simulatorGuidanceText(_zh, recipe),
      '復原 (模擬)：設定檔宣告了針對此類中斷示範過的程序：'
      'simulated_recipe_unknown_outcome',
    );

    final external = await after(
      FaultKind.competingRequest,
      BackendStep.writeBlock,
    );
    expect(external.kind, RecoveryGuidanceKind.externalServiceRequired);
    expect(
      simulatorGuidanceText(_en, external),
      'Recovery (simulated): no recovery was demonstrated for this kind of '
      'interruption. Refer to a qualified technician or the manufacturer.',
    );
    expect(
      simulatorGuidanceText(_zh, external),
      '復原 (模擬)：此類中斷沒有示範過的復原方式。請洽合格技師或製造商。',
    );
  });
}
