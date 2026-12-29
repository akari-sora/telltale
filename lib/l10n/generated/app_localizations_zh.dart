// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get adapterErrorActivityAlert => '匯流排活動警示';

  @override
  String get adapterErrorBufferFull => '轉接器緩衝區溢位';

  @override
  String get adapterErrorBus => '匯流排錯誤，可能是接線問題';

  @override
  String get adapterErrorBusBusy => '匯流排忙碌';

  @override
  String get adapterErrorBusInit => '匯流排初始化失敗';

  @override
  String get adapterErrorCan => 'CAN 匯流排錯誤';

  @override
  String get adapterErrorData => '收到的資料不正確';

  @override
  String get adapterErrorFeedback => '訊號回授錯誤';

  @override
  String get adapterErrorInternal => '轉接器內部錯誤';

  @override
  String get adapterErrorLowPowerAlert => '轉接器即將進入低功耗模式';

  @override
  String get adapterErrorLowVoltageReset => '電壓過低導致轉接器重置';

  @override
  String get adapterErrorNoData => '沒有收到回應（可能是暫時無回應，或車輛不支援）';

  @override
  String get adapterErrorStopped => '傳輸被中斷';

  @override
  String get adapterErrorUnableToConnect => '無法與 ECU 通訊，請確認電門已開啟';

  @override
  String get adapterErrorUnknownCommand => '轉接器不支援此指令';

  @override
  String get appTagline => '車輛即時遙測';

  @override
  String get appTitle => 'Telltale';

  @override
  String get appearanceSectionTitle => '外觀';

  @override
  String get connectActivityAbortingPreviousConnection => '正在中止上一個連線，請稍候…';

  @override
  String get connectAnswerBleWithClassic =>
      '選 Bluetooth LE。不需要事先配對，直接在 App 裡掃描 —— 就算它出現在系統的藍牙配對清單裡，也不要去配對，那條路走不通。如果掃描不到，那盒子上的 4.0 只是晶片規格，改用 Bluetooth Classic。';

  @override
  String get connectAnswerBleWithoutClassic =>
      '選 Bluetooth LE。不需要事先配對，直接在 App 裡掃描 —— 就算它出現在系統的藍牙配對清單裡，也不要去配對，那條路走不通。如果掃描不到，先確認轉接器有通電，或改試 Wi‑Fi；此主機未開放 Bluetooth Classic。';

  @override
  String get connectAnswerClassic =>
      '選 Bluetooth Classic。先在系統設定裡配對完成，App 不能代替你配對。配對碼多半是 1234 或 0000。';

  @override
  String get connectAnswerWifiDesktop => '選 Wi-Fi。先把這台裝置連上那個網路，再回來輸入位址。';

  @override
  String get connectAnswerWifiPhone => '選 Wi-Fi。先把手機連上那個網路，再回來輸入位址。';

  @override
  String get connectBleBody =>
      'BLE 轉接器不需事先配對。搜尋後選擇你的裝置即可，常見名稱為 OBDII、V-LINK、Vgate 或 IOS-Vlink。';

  @override
  String connectBleEmptyScan(String next) {
    return '搜尋結束，沒有找到 BLE 轉接器。依序確認：轉接器的燈有沒有亮 —— 多數 OBD 插座要電門轉到 ON 才供電；再來是距離，先坐進車裡再搜尋；${next}BLE 轉接器不需要、也不應該在系統設定裡配對，那條路走不通。';
  }

  @override
  String get connectBleEmptyScanNextClassic =>
      '最後看盒子上的規格，如果寫的是 2.0 或 3.0，那是 Bluetooth Classic，不會出現在這份清單裡，請改用上面的 Bluetooth Classic。';

  @override
  String get connectBleEmptyScanNextWifi =>
      '最後看盒子上的規格：若寫的是 2.0／3.0 或只有 Wi‑Fi，請改試 Wi‑Fi（此主機未開放 Bluetooth Classic）。';

  @override
  String get connectBlePermissionDeniedForever =>
      '藍牙權限已被永久拒絕。系統不會再顯示授權對話框，請到應用程式設定開啟。';

  @override
  String get connectBlePermissionNeeded => '需要藍牙權限才能搜尋。';

  @override
  String get connectBleScan => '搜尋 BLE 裝置';

  @override
  String get connectBleScanning => '搜尋中…';

  @override
  String get connectBleUnavailableHost => 'Bluetooth LE 在此主機尚不可用';

  @override
  String get connectBluetoothOff => '藍牙未開啟，請先在系統設定開啟藍牙。';

  @override
  String get connectBluetoothPermissionDeniedForever =>
      '藍牙權限已被永久拒絕，請到系統設定開啟後再試。';

  @override
  String get connectBluetoothPermissionNeededForPairedList =>
      '需要藍牙權限才能列出已配對的轉接器。';

  @override
  String get connectBody => '插上 ELM327 轉接器並開啟電門，或直接使用內建模擬器體驗完整功能。';

  @override
  String get connectCancel => '取消';

  @override
  String get connectClassicEmptyLinuxPort =>
      '找不到藍牙序列埠（/dev/rfcomm*）。請先以 BlueZ 配對 ELM327，再用 rfcomm bind（或等效）建立 RFCOMM TTY 後重試。';

  @override
  String get connectClassicEmptyPaired =>
      '找不到已配對的轉接器。請先到系統藍牙設定完成配對（多數 ELM327 的配對碼為 1234 或 0000）。';

  @override
  String get connectClassicEmptyWindowsPort =>
      '找不到藍牙序列埠（COMx）。請先在 Windows 藍牙設定配對 ELM327，確認裝置管理員出現「Standard Serial over Bluetooth link」。';

  @override
  String get connectClassicListLinuxPort =>
      '這裡列出 BlueZ 已綁定的藍牙序列埠（/dev/rfcomm* 或等效）。空清單代表系統尚未建立 RFCOMM 節點，不是 App 壞掉。';

  @override
  String get connectClassicListPaired =>
      '這裡列出系統上所有已配對的裝置 — 耳機、喇叭也會在內，看起來像轉接器的排在前面。選錯了就按「取消」，不必等它自己失敗，取消後可以馬上改選別的。';

  @override
  String get connectClassicListWindowsPort =>
      '這裡列出與藍牙關聯的 COM 埠（「Standard Serial over Bluetooth link」）。空清單代表系統尚未建立虛擬序列埠，不是 App 壞掉。';

  @override
  String get connectClassicUnavailableHost =>
      'Bluetooth Classic（SPP）目前在 Android、macOS（IOBluetooth RFCOMM）、Windows（COM）與 Linux（/dev/rfcomm*）可用';

  @override
  String get connectClassicUnavailableIos => 'iOS 不開放第三方 App 使用藍牙 SPP';

  @override
  String get connectConnect => '連線';

  @override
  String get connectDemoBody =>
      '模擬一具 2.0L 渦輪四缸引擎，含怠速、加速、巡航與減速循環，訊號彼此物理相關（換檔時轉速下降但車速續增）。故障碼、VIN 讀取與 fastMode 批次查詢皆可完整操作。';

  @override
  String get connectDemoStart => '啟動模擬器';

  @override
  String get connectHandshakeTitle => 'ELM327 初始化';

  @override
  String get connectHandshakeTitleLastAttempt => 'ELM327 初始化（上次嘗試）';

  @override
  String get connectHeadline => '選擇連線方式';

  @override
  String get connectIssueAdapterAcceptedThenSilent =>
      '轉接器接受了連線，但在時限內沒有回應。通常是它還沒通電 —— 多數 OBD 插座要電門轉到 ON 才供電；也可能是它正被另一個 App 連著，先關掉那個再試。';

  @override
  String connectIssueAdapterSilentOnReset(String command) {
    return '轉接器沒有回應重置指令（$command）。這個裝置可能不是 ELM327 轉接器，或是連到了錯誤的裝置。';
  }

  @override
  String get connectIssueAdapterStoppedResponding => '轉接器停止回應，連線已中斷。';

  @override
  String get connectIssueConnectionSetupFailed =>
      '連線在建立過程中失敗了。請確認轉接器已通電、就在附近，然後再試一次。完整的錯誤留在下方的紀錄裡。';

  @override
  String get connectIssueHandshakeIncomplete => '初始化未通過，轉接器可能不相容。';

  @override
  String connectIssueHandshakeStepFailed(String command, String reason) {
    return '初始化在 $command 失敗（$reason）。請確認轉接器已插好、車輛電門已開啟。';
  }

  @override
  String get connectIssuePreviousConnectionStillAborting =>
      '上一個連線仍在中止中，轉接器還沒有釋放。請等幾秒再試一次。';

  @override
  String get connectLastAdapterConnect => '直接連線';

  @override
  String get connectLastAdapterForget => '忘記';

  @override
  String get connectLastAdapterTitle => '上次用的轉接器';

  @override
  String get connectOpenAppSettings => '開啟應用程式設定';

  @override
  String get connectOpenSystemSettings => '開啟系統設定';

  @override
  String get connectOpeningConnection => '建立連線中…';

  @override
  String get connectPairedPill => '已配對';

  @override
  String get connectQuestionBle => '盒子、賣場標題或裝置名稱上有 BLE、4.0、5.0 這些字？';

  @override
  String get connectQuestionClassic => '都不是 —— 比較舊、盒子上寫 2.0 或 3.0？';

  @override
  String get connectQuestionWifiDesktop =>
      '系統的 Wi-Fi 清單裡多出一個網路（像 V-LINK、WiFi_OBDII）？';

  @override
  String get connectQuestionWifiPhone =>
      '手機的 Wi-Fi 清單裡多出一個網路（像 V-LINK、WiFi_OBDII）？';

  @override
  String get connectSearchAgain => '重新搜尋';

  @override
  String connectSignalStrength(int bars, int total) {
    return '訊號強度 $bars/$total';
  }

  @override
  String get connectTranscriptKept => '這次嘗試的完整往返紀錄留著了。帶回來比一句訊息有用。';

  @override
  String get connectTransportBleDescription => 'GATT UART — 較新的低功耗轉接器';

  @override
  String get connectTransportBleTitle => 'Bluetooth LE';

  @override
  String get connectTransportClassicDescription =>
      'RFCOMM / SPP — 最常見的平價 ELM327';

  @override
  String get connectTransportClassicTitle => 'Bluetooth Classic';

  @override
  String get connectTransportDemoDescription => '內建模擬 ECU，無需硬體即可完整體驗';

  @override
  String get connectTransportDemoTitle => 'Demo 模擬器';

  @override
  String get connectTransportWifiDescription => 'TCP 通訊埠，多為 192.168.0.10:35000';

  @override
  String get connectTransportWifiTitle => 'Wi-Fi';

  @override
  String get connectWhichIntro => '不用管 SPP、GATT 這些名詞。看你的轉接器插上去之後怎麼運作就好：';

  @override
  String get connectWhichNoteGuessing =>
      '猜錯不會怎麼樣 —— 連不上就退回來換另一個試。真的卡住，先用最下面的「Demo 模擬器」確認 App 本身正常。';

  @override
  String get connectWhichNoteIos =>
      'iPhone 只能用 Wi-Fi 或 BLE —— 一般的藍牙 ELM327 在 iOS 上完全不能用，這是系統限制，換 App 也一樣。';

  @override
  String get connectWhichTitle => '不確定要選哪一個？';

  @override
  String get connectWifiHostLabel => 'IP 位址';

  @override
  String get connectWifiHostRequired => '請輸入轉接器的 IP 位址。';

  @override
  String get connectWifiInstructionsDesktop =>
      '請先將這台電腦連上轉接器發出的 Wi-Fi 熱點，再輸入其位址。系統若提示此網路無法連上網際網路，請選擇繼續使用。桌面系統通常會把熱點當預設路由；不需要 Android 那套 Wi-Fi 路由綁定。';

  @override
  String get connectWifiInstructionsPhone =>
      '請先將手機連上轉接器發出的 Wi-Fi 熱點，再輸入其位址。系統若問「此 Wi-Fi 無法連上網際網路，是否繼續使用」，選繼續使用。在 Android 上，App 連線時會嘗試把流量固定在 Wi-Fi 路由，避免被行動數據搶走。';

  @override
  String connectWifiPortInvalid(String value, int min, int max) {
    return '「$value」不是有效的通訊埠，範圍是 $min–$max。';
  }

  @override
  String get connectWifiPortLabel => '埠';

  @override
  String connectWifiPortRequired(int port) {
    return '請輸入通訊埠（多數轉接器為 $port）。';
  }

  @override
  String get dashboardBatchedPolling => '批次讀取';

  @override
  String get dashboardBatchingEnabled => '已啟用批次';

  @override
  String get dashboardChoosePids => '選擇 PID';

  @override
  String get dashboardEmptyBody => '到 PID 頁面挑選想要監看的訊號，它們會出現在這裡。';

  @override
  String get dashboardEmptyTitle => '儀表板是空的';

  @override
  String get dashboardGenericObd => '通用 OBD';

  @override
  String get dashboardLocalRecordings => '本機紀錄';

  @override
  String get dashboardNotConnected => '未連線';

  @override
  String get dashboardPollingModeHelpAction => '關於讀取模式';

  @override
  String get dashboardPollingModeHelpBatching =>
      '「已啟用批次」代表 Telltale 可以把多個 PID 請求併成一次交握，以減少來回次數：這條匯流排允許嘗試併批，而且併批沒有被關掉。它仍然是授權而不是量測，因為某一次交握到底有沒有併起來，還要看這輛車確認支援哪些 PID，以及當下排了幾筆。';

  @override
  String get dashboardPollingModeHelpObserved =>
      '「批次讀取」代表這次連線裡，有一筆 Mode 01 指令在線路上一次帶了超過一個 PID。那是對那一次交握的紀錄，不是下一筆也會併批的保證，也不是對吞吐量的主張。';

  @override
  String get dashboardPollingModeHelpRate =>
      'PIDs/s 是過去一秒觀測到的速率，不是對延遲、新鮮度或準確度的保證。它會隨轉接器、匯流排、ECU、你選的 PID、每次回覆的大小以及錯誤而變動。';

  @override
  String get dashboardPollingModeHelpSingle =>
      '「單筆模式」代表每個 Mode 01 PID 各自讀取。三種情況會用到它：匯流排根本不接受併批請求（所有非 CAN 車輛都是如此）；還沒有任何支援區塊回應過，因為把車輛尚未確認的 PID 併起來問，正是回覆會過短的原因；以及併批的請求沒有回來成一份能拆回各 PID 的答覆（被截斷、轉接器回報緩衝區已滿，或根本沒有回應）。讀數仍會持續更新，這本身不等於連線失敗。';

  @override
  String get dashboardPollingModeHelpTitle => '讀取模式';

  @override
  String get dashboardSingleRequestMode => '單筆模式';

  @override
  String get dashboardVinRead => '已讀 VIN';

  @override
  String get dashboardWorkspaceGauges => '儀表';

  @override
  String get dashboardWorkspaceTrends => '趨勢';

  @override
  String get datumBadgeCommunityDecode => '社群解碼';

  @override
  String get datumBadgeDemo => '示範';

  @override
  String get datumBadgeEstimated => '估算';

  @override
  String get datumBadgeExperimental => '實驗';

  @override
  String get datumBadgeFieldVerified => '已驗證';

  @override
  String get datumBadgeInvalid => '無效';

  @override
  String get datumBadgeJustUpdated => '剛更新';

  @override
  String get datumBadgeOutOfReferenceRange => '異常';

  @override
  String get datumBadgePartial => '部分';

  @override
  String get datumBadgeStale => '過期';

  @override
  String get datumBadgeTentativeDecode => '暫定解碼';

  @override
  String get datumBadgeUnverified => '未驗證';

  @override
  String get datumBadgeUnverifiedOnThisVehicle => '本車未驗證';

  @override
  String get datumBadgeUserSupplied => '使用者提供';

  @override
  String get datumGapModelYearUnknown => '年式未知';

  @override
  String get datumGapNoCatalogMatch => '型錄無匹配';

  @override
  String get datumGapVinNotRead => 'VIN 未讀到';

  @override
  String get datumNextStepEstimateOnly => '只影響此估算，其他讀值照用';

  @override
  String get datumNextStepGenericObd => '可繼續通用 OBD，或手動選車、補參數';

  @override
  String get datumNextStepOtherReadings => '失敗只影響此項，其他讀值照用';

  @override
  String get datumNextStepRawOnly => '可看 raw / error，不可當成正常數值';

  @override
  String get datumReasonAssumptionsUnconfirmed => '假設尚未確認，仍可估算';

  @override
  String get datumReasonBusError => '匯流排錯誤';

  @override
  String get datumReasonFormulaError => '公式錯誤';

  @override
  String get datumReasonFuelEstimateMissingInputs => '油耗缺少必要輸入';

  @override
  String get datumReasonHeaderNotOnThisBus => '標頭不符本車匯流排';

  @override
  String get datumReasonHorsepowerEstimateMissingInputs => '馬力缺少必要輸入';

  @override
  String get datumReasonMalformedPacket => '壞封包，只可查看原文';

  @override
  String get datumReasonNoAnswer => '無回應，稍後重試';

  @override
  String get datumReasonNoReadingYet => '尚無讀值';

  @override
  String get datumReasonNonFiniteValue => '非有限數值';

  @override
  String get datumReasonOutOfReferenceRangeKept => '超出一般參考範圍，已保留';

  @override
  String get datumReasonPidUnsupported => '此車輛不支援這個 PID';

  @override
  String get datumReasonUnsafeService => '此服務不是唯讀查詢';

  @override
  String get datumReasonUnsafeServiceStopped => '此服務不是唯讀查詢，已停止發送';

  @override
  String get datumStatusAssumptions => '假設';

  @override
  String get datumStatusClose => '關閉';

  @override
  String get datumStatusFollowsData => '狀態隨資料';

  @override
  String get datumStatusDetailsHint => '點按查看讀值狀態說明';

  @override
  String get datumStatusUnverifiedExplanation =>
      '未驗證表示此處沒有這個解碼與本車實際比對的驗證紀錄，不代表讀值錯誤，也不保證讀值準確。更新狀態與異常會另外標示。';

  @override
  String get datumStatusFormula => '公式';

  @override
  String get derivedAirflow => '空氣流量';

  @override
  String get derivedEcuFuelTitle => 'ECU 油耗資料';

  @override
  String get derivedEcuReported => 'ECU 回報';

  @override
  String get derivedEngineHorsepower => '引擎馬力';

  @override
  String get derivedEstimatedFuelTitle => '估算油耗';

  @override
  String get derivedEstimatesDetailsTitle => '估算公式與假設';

  @override
  String get derivedEstimatesTitle => '推算數值';

  @override
  String get derivedFuelUse => '油耗';

  @override
  String get derivedTorque => '扭力';

  @override
  String get derivedUnavailableMessage => '等待車速與加速度資料後才能推算馬力';

  @override
  String dtcBothSilentDetail(Object mode) {
    return '車輛沒有回應 Mode $mode 查詢，而 Mode 03 同樣沒有回應 — 因此無法判斷這是車輛不支援，還是這次連線沒有讀到。';
  }

  @override
  String dtcCategoryFault(Object category) {
    return '$category相關故障';
  }

  @override
  String get dtcClear => '清除';

  @override
  String get dtcClearCancel => '取消';

  @override
  String get dtcClearConfirm => '確定清除';

  @override
  String get dtcClearDialogBody =>
      '這會清掉已儲存與待確認的故障碼並熄滅故障燈，同時重置排放就緒狀態 — 車輛需要重新完成一輪自我診斷才能通過驗車。永久故障碼（Mode 0A）無法清除。';

  @override
  String get dtcClearDialogFrameUnread =>
      '這次沒有讀到凍結幀，但不代表車上沒有。先重新掃描一次，再決定要不要清除。';

  @override
  String dtcClearDialogFrames(Object codes) {
    return '連同 $codes 的凍結幀 —— 故障發生當下的轉速、水溫、負荷那一整份紀錄 —— 也會一起消失，而且故障再次發生前讀不回來。';
  }

  @override
  String get dtcClearDialogTitle => '清除故障碼？';

  @override
  String dtcClearDialogUnanswered(int count, Object categories) {
    return '這次掃描有 $count 個類別沒有得到完整回應（$categories），可能還有你沒看到的故障碼。清除後就再也讀不到了。';
  }

  @override
  String get dtcClearCancelledBeforeSend => '清除已取消，指令還沒送出到車上。可以重新掃描後再試一次。';

  @override
  String get dtcClearConfirmed => '已送出清除指令。';

  @override
  String get dtcClearFailureDoNotRepeat =>
      '清除指令可能已經送到車上。不要再送一次 —— 第二次全車清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認還剩下什麼。';

  @override
  String get dtcClearFailureGeneric => '清除沒有完成。請先重新掃描，看目前的故障碼，再決定要不要再試。';

  @override
  String get dtcClearNotAccepted => '清除失敗，沒有控制器接受指令。可以再試一次。';

  @override
  String get dtcClearPartiallyConfirmed =>
      '已有控制器回報清除完成，但其餘控制器無法確認。不要再送一次清除 —— 重複清除會讓已完成的控制器再一次重置排放就緒狀態。請重新掃描確認結果。';

  @override
  String get dtcClearPreviousConnectionUnconfirmed =>
      '上一次連線送出過清除指令，結果沒有確認。請先重新掃描，確認哪些故障碼還在，再決定要不要清除。';

  @override
  String get dtcClearRescanSettled => '上一次清除的結果無法完全確認，以下是重新掃描後的實際狀況。';

  @override
  String get dtcClearSentUnconfirmed =>
      '清除指令已送出，但回應在傳輸過程中損毀，無法確認車輛是否已清除。請重新掃描確認結果，不要直接再清除一次 —— 如果其實已經清除成功，再清一次會重置排放就緒狀態。';

  @override
  String get dtcClearTimeout => '清除指令送出後沒有回應，無法確認是否已清除。請重新掃描確認。不要直接再清除一次。';

  @override
  String get dtcClearUnexpected => '清除失敗，無法確認車輛是否已清除，請重新掃描確認。不要直接再清除一次。';

  @override
  String get dtcClearing => '清除中…';

  @override
  String get dtcScanDisconnectedMidScan => '連線在掃描途中中斷，這次掃描沒有完成。';

  @override
  String get dtcScanInterrupted =>
      '掃描在中途被中斷（可能是切換到其他 App 或連線變更），沒有得到完整結果。請重新掃描。';

  @override
  String get dtcCompleteCleanBody => '這代表每個回覆的控制器都回報無故障碼，不代表車上每個模組都已被問到。';

  @override
  String get dtcCompleteCleanTitle => '已回應的控制器都沒有故障碼。';

  @override
  String dtcControllerLabel(Object controller) {
    return '控制器 $controller';
  }

  @override
  String get dtcDismiss => '關閉';

  @override
  String dtcFreezeFrameBody(Object code) {
    return '$code 被確認的那一刻，這個控制器記下的數值。清除故障碼會一併銷毀這份紀錄。';
  }

  @override
  String get dtcFreezeFrameContentsUnknown =>
      '這個控制器有凍結幀，但沒有回應「裡面有哪些項目」的查詢，所以讀不到內容。可以重新掃描再試一次。';

  @override
  String get dtcFreezeFrameNothingDecodable => '這個控制器有凍結幀，但其中沒有本 App 能解讀的項目。';

  @override
  String get dtcFreezeFrameTitle => '故障發生當下的車況';

  @override
  String dtcFreezeFrameUndecodable(int count) {
    return '另有 $count 個項目在這份凍結幀裡，本 App 沒有對應的換算公式，所以沒有列出。';
  }

  @override
  String dtcFreezeFrameUnreadItems(int count) {
    return '有 $count 個項目這次沒有讀回來（可能是時間不夠或控制器沒回應）。重新掃描可能會讀到。';
  }

  @override
  String get dtcFreezeFrameUnreadPanel =>
      '這次沒有讀到凍結幀 —— 不代表車上沒有。請先重新掃描再決定要不要清除故障碼，因為清除會永久銷毀故障當下的紀錄。如果每次掃描都一樣，可能是這台車不提供。';

  @override
  String dtcGroupHeader(Object label, Object mode, int count) {
    return '$label（Mode $mode）· $count';
  }

  @override
  String get dtcHeadline => '故障碼';

  @override
  String get dtcListSeparator => '、';

  @override
  String get dtcManufacturerSpecific => '原廠自訂碼 — 需查閱該車系維修手冊';

  @override
  String get dtcMilOff => '故障燈沒有亮';

  @override
  String get dtcMilOn => '故障燈亮著';

  @override
  String get dtcMonitorBoostPressure => '增壓壓力';

  @override
  String get dtcMonitorCatalyst => '觸媒轉換器';

  @override
  String get dtcMonitorComponents => '綜合元件監控';

  @override
  String get dtcMonitorEgr => 'EGR / VVT 系統';

  @override
  String get dtcMonitorEvaporative => '蒸發排放系統';

  @override
  String get dtcMonitorExhaustSensor => '排氣感知器';

  @override
  String get dtcMonitorFuelSystem => '燃油系統監控';

  @override
  String get dtcMonitorGasolineParticulateFilter => '汽油微粒濾清器（GPF）';

  @override
  String get dtcMonitorHeatedCatalyst => '觸媒加熱';

  @override
  String get dtcMonitorMisfire => '失火監控';

  @override
  String get dtcMonitorNmhcCatalyst => 'NMHC 觸媒';

  @override
  String get dtcMonitorNoxAftertreatment => 'NOx / SCR 後處理';

  @override
  String get dtcMonitorOxygenSensor => '含氧感知器';

  @override
  String get dtcMonitorOxygenSensorHeater => '含氧感知器加熱';

  @override
  String get dtcMonitorParticulateFilter => '微粒濾清器';

  @override
  String get dtcMonitorSecondaryAir => '二次空氣噴射';

  @override
  String dtcNoDescriptionForSubsystem(Object subsystem) {
    return '$subsystem — 本 App 沒有這一碼的詳細說明';
  }

  @override
  String get dtcNotConnectedBody => '需要連上 ELM327 轉接器或啟動模擬器才能讀取故障碼。';

  @override
  String get dtcNotConnectedTitle => '尚未連線';

  @override
  String get dtcNotScanned => '尚未掃描';

  @override
  String dtcPartialCleanOptionalGaps(int count, Object controllers) {
    return '三個類別都查詢完成了。有 $count 個控制器（$controllers）沒有實作待確認或永久故障碼 —— 這在很多車上是正常的，但也因此不能宣告全車都沒有故障碼。';
  }

  @override
  String get dtcPartialCleanTitle => '已回應的項目沒有故障碼。';

  @override
  String dtcPartialCleanUnanswered(Object categories) {
    return '$categories 沒有回應，狀態無法確認 — 這不等於車輛沒有問題。';
  }

  @override
  String dtcPartialCodesRead(int count) {
    return '這個類別中止前已讀到 $count 筆故障碼，但涵蓋範圍不完整：';
  }

  @override
  String dtcPartiallyAnsweredDetail(Object message) {
    return '這個類別只有部分控制器回應，其餘沒有回覆，因此不能當作全車的結果。$message';
  }

  @override
  String get dtcReadFailed => '讀取失敗';

  @override
  String dtcReadFailureDetail(Object label, Object mode, Object message) {
    return '$label（Mode $mode）：$message';
  }

  @override
  String get dtcReadinessAllComplete => '這個控制器負責的監控項目都已完成。';

  @override
  String dtcReadinessIncomplete(int count) {
    return '還有 $count 項沒有完成，現在去驗車可能不會過。';
  }

  @override
  String get dtcReadinessSaysNothing =>
      '這個控制器沒有回報任何監控項目 —— 它可能不負責排放監控，這不代表已經就緒。';

  @override
  String get dtcReadinessTitle => '排放就緒狀態';

  @override
  String get dtcRescanFirst => '請先重新掃描';

  @override
  String get dtcRetry => '重試';

  @override
  String get dtcScanBody => '讀取 Mode 03 已儲存、Mode 07 待確認與 Mode 0A 永久故障碼。';

  @override
  String get dtcScanTitle => '掃描車輛故障碼';

  @override
  String get dtcScanning => '掃描中…';

  @override
  String dtcSelfReportedCodes(int count) {
    return '這個控制器自報有 $count 個已確認的故障碼。';
  }

  @override
  String get dtcSelfReportedNoCodes => '這個控制器自報沒有已確認的故障碼。';

  @override
  String get dtcSilentCategoryHeadline => '這個類別沒有回應';

  @override
  String get dtcSilentPendingDetail =>
      '待確認故障碼（Mode 07）沒有回應。可能是這具 ECU 未實作這個服務，也可能是這次沒有讀到 —— 沒有回應無法分辨兩者，也不能當作「沒有待確認故障」。已儲存故障碼的結果不受影響。';

  @override
  String get dtcSilentPermanentDetail =>
      '永久故障碼（Mode 0A）沒有回應。這個類別在 2010 年前後才隨新一代 OBD-II 導入，較舊的車輛不一定支援 —— 但沒有回應也可能只是這次沒讀到，兩者無法分辨。已儲存故障碼的結果不受影響。';

  @override
  String get dtcStartScan => '開始掃描';

  @override
  String dtcStoredSilentDetail(Object mode) {
    return '車輛沒有回應 Mode $mode 查詢，因此無法確認是否有已儲存的故障碼。這與「沒有故障碼」不是同一件事。';
  }

  @override
  String dtcTotalCodes(int count) {
    return '共 $count 筆';
  }

  @override
  String get dtcUnconfirmed => '無法確認';

  @override
  String get dtcUnknownError => '未知錯誤';

  @override
  String get dtcUnknownMonitor => '未知監控項目';

  @override
  String get dtcVerdictCompleteClean => '已回應的控制器沒有故障碼';

  @override
  String get dtcVerdictPartialClean => '部分未確認';

  @override
  String get fieldEventBody =>
      '只在車輛完全停妥時，由乘客或停車中的操作人員按下。事件會與 OBD 原始資料使用同一條時間軸並嘗試立即保存。';

  @override
  String get fieldEventEngineStarted => '引擎發動';

  @override
  String get fieldEventHeading => '實車事件標記';

  @override
  String get fieldEventIgnitionOn => '電門 ON';

  @override
  String get fieldEventMemoryOnly => '已記在目前工作階段，但自動保存失敗；請立刻匯出紀錄。';

  @override
  String fieldEventRecorded(String marker) {
    return '已記錄並保存：$marker';
  }

  @override
  String get fieldEventRoadTestStarted => '道路測試開始';

  @override
  String get fieldEventThrottleBlip => '輕踩油門';

  @override
  String get fieldEventUnavailable => '目前沒有可記錄的實車連線。';

  @override
  String get gaugeNoData => '無資料';

  @override
  String gaugeNoDataBecause(String reason) {
    return '無資料 — $reason';
  }

  @override
  String gaugeReadingStale(String reading) {
    return '$reading（資料已過期）';
  }

  @override
  String get gaugeUnsupportedByVehicle => '此車輛不支援';

  @override
  String get handshakeNoteAborted => '已中止';

  @override
  String get handshakeNoteEcuRefusedSupportQuery =>
      'ECU 拒絕了支援度查詢（negative response）';

  @override
  String get handshakeNoteEcuSilent => 'ECU 沒有回應';

  @override
  String get handshakeNoteNotAcknowledged => '轉接器未確認此指令';

  @override
  String get handshakeNoteNotModeOnePositiveReply => '回應不是 Mode 01 的正向回覆';

  @override
  String get handshakeNotePidEchoMismatch => '回應的 PID 與查詢不符';

  @override
  String get handshakeNoteSupportMaskTooShort => '支援度回應過短（需要 41 00 加四個位元組）';

  @override
  String get handshakeNoteTimedOut => '逾時';

  @override
  String get handshakeStepAdapterVersion => '讀取轉接器版本';

  @override
  String get handshakeStepAdaptiveTiming => '啟用自適應計時（datasheet 建議值）';

  @override
  String get handshakeStepBatteryVoltage => '讀取電瓶電壓';

  @override
  String get handshakeStepDeviceIdentity => '讀取裝置識別字串';

  @override
  String get handshakeStepEchoOff => '關閉指令回音';

  @override
  String get handshakeStepLinefeedsOff => '關閉換行字元';

  @override
  String get handshakeStepMemoryOff => '關閉記憶體寫入';

  @override
  String get handshakeStepNoReason => '無回應';

  @override
  String get handshakeStepProtocolAuto => '自動偵測匯流排協定';

  @override
  String get handshakeStepProtocolDescription => '讀取協定描述';

  @override
  String get handshakeStepProtocolNumber => '讀取協定編號';

  @override
  String get handshakeStepReset => '軟體重置轉接器';

  @override
  String get handshakeStepResponseTimeout => '設定回應逾時 ~408ms';

  @override
  String get handshakeStepSpacesOff => '關閉空白字元，減少 33% 傳輸量';

  @override
  String get handshakeStepSupportProbe => '查詢 ECU 支援的 PID（確認車輛已回應）';

  @override
  String get languageSaveFailed => '無法儲存語言設定，請再試一次。';

  @override
  String get languageSectionTitle => 'Language / 語言';

  @override
  String get navDashboard => '儀表板';

  @override
  String get navDtc => '故障碼';

  @override
  String get navPerformance => '性能';

  @override
  String get navPid => 'PID';

  @override
  String get navSettings => '設定';

  @override
  String get performanceArm => '準備計時';

  @override
  String get performanceDisclaimer =>
      '成績以 OBD 車速訊號為準。多數車輛的車速表本身有 1–3 km/h 的正偏差，且訊號更新率約每秒 10–20 次，因此結果僅供參考，不等同於專業測試設備。';

  @override
  String get performanceHeadline => '加速測試';

  @override
  String get performanceNoSpeedSignal => '目前沒有有效的車速訊號（PID 010D）。加速測試需要它才能計時。';

  @override
  String get performanceNotConnectedBody => '加速測試需要即時車速資料，請先連線或啟動模擬器。';

  @override
  String get performanceNotConnectedTitle => '尚未連線';

  @override
  String get performancePeakSpeed => '最高車速';

  @override
  String get performanceReset => '重置';

  @override
  String get performanceSecondsUnit => '秒';

  @override
  String get performanceSpeedGaugeLabel => '車速';

  @override
  String get performanceSpeedTraceHeading => '速度軌跡';

  @override
  String get performanceSplitsHeading => '分段成績';

  @override
  String get performanceStateAborted => '這次計時未完成，以下為中止前的紀錄';

  @override
  String get performanceStateAwaitingSpeedSignal => '等待車速訊號';

  @override
  String performanceStateAwaitingStandstill(String speed) {
    return '請先完全停車 — 目前 $speed km/h';
  }

  @override
  String performanceStateFinished(int target) {
    return '完成 0 → $target km/h';
  }

  @override
  String get performanceStateIdle => '選擇目標車速後開始';

  @override
  String get performanceStateRunning => '計時中';

  @override
  String get performanceStateStaged => '已就緒 — 起步即開始計時';

  @override
  String get performanceSubhead => '由靜止起步計時至目標車速';

  @override
  String get performanceTargetSpeedHeading => '目標車速';

  @override
  String get pidActionCancel => '取消';

  @override
  String get pidActionDelete => '刪除';

  @override
  String get pidArrangeBody => '拖曳調整順序。儀表板由左至右、由上而下填滿，排在前面的最先看到。';

  @override
  String get pidArrangeEmptyMessage => '先在清單中啟用幾項，再回來排列順序。';

  @override
  String get pidArrangeEmptyTitle => '還沒有啟用任何 PID';

  @override
  String pidBulkActionAddConfirmed(int count) {
    return '加入已確認的 $count 項';
  }

  @override
  String get pidBulkActionAllActive => '已全部啟用';

  @override
  String get pidBulkActionIncomplete => '掃描資料不完整';

  @override
  String get pidBulkActionLocked => '錄製中無法變更';

  @override
  String get pidBulkActionPending => '等待掃描結果';

  @override
  String get pidBulkActionZero => '沒有確認支援項目';

  @override
  String pidBulkAddCount(int count) {
    return '加入 $count 項';
  }

  @override
  String pidBulkAddDialogTitle(int count) {
    return '加入 $count 項已確認支援 PID？';
  }

  @override
  String pidBulkAdded(int count) {
    return '已加入 $count 項已確認支援 PID。';
  }

  @override
  String pidBulkUnconfirmedBlocks(int count) {
    return '仍有 $count 個支援區塊未確認，這次只加入已有正面證據的項目。';
  }

  @override
  String pidBulkWillAdd(int count) {
    return '將加入 $count 項。啟用越多 PID，單項資料的更新頻率可能降低。';
  }

  @override
  String pidCapabilityConfirmedCount(int confirmed) {
    return '確認 $confirmed 項';
  }

  @override
  String get pidCapabilityCoverageNone => '連續涵蓋尚未建立';

  @override
  String pidCapabilityCoverageThroughEnd(String through) {
    return '連續涵蓋 01–$through（已到終點）';
  }

  @override
  String pidCapabilityCoverageThroughUnknown(String through) {
    return '連續涵蓋 01–$through（後續未知）';
  }

  @override
  String get pidCapabilityPhaseAttemptFinished => '本次支援掃描已完成';

  @override
  String get pidCapabilityPhaseInterrupted => '支援掃描已中斷';

  @override
  String get pidCapabilityPhaseNotStarted => '尚未開始掃描';

  @override
  String get pidCapabilityPhaseRunning => '正在確認車輛支援項目';

  @override
  String pidCapabilitySemantics(String phase, int confirmed, int unknown) {
    return '車輛支援 PID。$phase。確認 $confirmed 項。未知區塊 $unknown 個。';
  }

  @override
  String get pidCapabilityTitle => '車輛支援 PID';

  @override
  String pidCapabilityUnknownBlocks(int unknown) {
    return '未知區塊 $unknown';
  }

  @override
  String pidEditorCollision(String name) {
    return '已經有一個自訂 PID 使用這組設定（$name）。請改用不同的模式 + PID、標頭或名稱後綴。';
  }

  @override
  String pidEditorDeleteBody(String name) {
    return '「$name」的定義會被移除，儀表板上的這個錶也會一起消失，而且無法復原。';
  }

  @override
  String get pidEditorDeleteTitle => '刪除這個 PID？';

  @override
  String get pidEditorDiscard => '放棄';

  @override
  String get pidEditorDiscardBody => '這個 PID 的修改還沒有儲存，離開後會遺失。';

  @override
  String get pidEditorDiscardTitle => '放棄未儲存的變更？';

  @override
  String pidEditorEquationHelper(String valSyntax) {
    return 'A..N 對應回應位元組；可用 SIGNED()、ABS()、LOG10()、$valSyntax、BARO';
  }

  @override
  String get pidEditorFieldEquation => '運算式';

  @override
  String get pidEditorFieldHeader => 'CAN 標頭';

  @override
  String get pidEditorFieldMax => '最大值';

  @override
  String get pidEditorFieldMin => '最小值';

  @override
  String get pidEditorFieldModeAndPid => '模式 + PID';

  @override
  String get pidEditorFieldName => '名稱';

  @override
  String get pidEditorFieldSample => '測試用回應位元組';

  @override
  String get pidEditorFieldShortName => '簡稱（顯示於錶面）';

  @override
  String get pidEditorFieldUnits => '單位';

  @override
  String get pidEditorHeaderHelper => '7E0 = 引擎';

  @override
  String get pidEditorKeepEditing => '繼續編輯';

  @override
  String get pidEditorModeAndPidHelper => '例如 010C 或 221101';

  @override
  String get pidEditorSampleHelper => '輸入十六進位，即時預覽計算結果';

  @override
  String get pidEditorSave => '儲存';

  @override
  String get pidEditorSectionFormula => '公式';

  @override
  String get pidEditorSectionIdentity => '識別';

  @override
  String get pidEditorSectionQuery => '查詢';

  @override
  String get pidEditorSectionRangeAndPriority => '錶面範圍與優先權';

  @override
  String get pidEditorTitleEdit => '編輯 PID';

  @override
  String get pidEditorTitleNew => '新增自訂 PID';

  @override
  String pidExportFailed(String error) {
    return '匯出失敗：$error';
  }

  @override
  String get pidExportNoCustomPids => '目前沒有自訂 PID 可匯出。';

  @override
  String get pidImportNothingToImport => '沒有可匯入的定義。';

  @override
  String pidImportLandedClean(int count) {
    return '已匯入 $count 項自訂 PID。';
  }

  @override
  String pidImportLandedWithNotes(int count, String notes) {
    return '匯入 $count 項，$notes。';
  }

  @override
  String pidImportNoteSkippedRows(int count) {
    return '$count 行有問題已略過';
  }

  @override
  String pidImportNoteDefaultedRanges(int count) {
    return '$count 行套用了預設量程';
  }

  @override
  String pidImportNoteReplaced(int count) {
    return '$count 項覆蓋了現有定義';
  }

  @override
  String pidImportNoteDuplicatesInFile(int count) {
    return '$count 行與檔案內其他行重複已略過';
  }

  @override
  String get pidImportPickerFailed => '無法開啟檔案選擇器。';

  @override
  String get pidImportReadFailed => '讀取檔案失敗。';

  @override
  String get pidListSeparator => '、';

  @override
  String get pidManagerActiveOnly => '只顯示已啟用';

  @override
  String get pidManagerAdd => '新增';

  @override
  String get pidManagerArrangeDashboard => '排列儀表板';

  @override
  String pidManagerCounts(int active, int total) {
    return '已啟用 $active 項 · 共 $total 項可用';
  }

  @override
  String get pidManagerExportCsv => '匯出自訂 PID';

  @override
  String get pidManagerExportTorqueCsv => '匯出 Torque 相容 CSV';

  @override
  String get pidManagerExportHumanReport => '匯出人類可讀 PID 報表';

  @override
  String get pidManagerHeadline => 'PID 管理';

  @override
  String get pidManagerImportCsv => '匯入 CSV';

  @override
  String get pidManagerMoreActions => '更多';

  @override
  String get pidManagerNoMatchMessage => '換個關鍵字，或建立一個自訂 PID。';

  @override
  String get pidManagerNoMatchTitle => '沒有符合的 PID';

  @override
  String get pidManagerPowertrainBatteryCatalog => '大電池目錄';

  @override
  String get pidManagerSearchHint => '搜尋名稱或 PID 代碼…';

  @override
  String get pidPickCsvDialogTitle => '選擇 PID 定義 CSV';

  @override
  String get pidPillCustom => '自訂';

  @override
  String get pidPillUnsupported => '不支援';

  @override
  String get pidPreviewCannotEvaluate => '無法計算';

  @override
  String get pidPreviewResultLabel => '計算結果';

  @override
  String pidPreviewSubstituted(double value, String dependencies) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '預覽時以 $valueString 代入 $dependencies；實際數值會在連線後由該 PID 提供。';
  }

  @override
  String get pidPreviewTitle => '即時預覽';

  @override
  String get pidPriorityHigh => '高';

  @override
  String get pidPriorityLow => '低';

  @override
  String get pidPriorityMedium => '中';

  @override
  String get pidPriorityVeryLow => '極低';

  @override
  String get pidRowEdit => '編輯';

  @override
  String pidRowShowOnDashboard(String name) {
    return '在儀表板顯示 $name';
  }

  @override
  String pidRowStaleUnits(String units) {
    return '$units · 已過期';
  }

  @override
  String powertrainAuthorizationGranted(String profile) {
    return '已啟用 $profile 的電池訊號（本次連線）';
  }

  @override
  String powertrainAuthorizationRefused(String reason) {
    return '無法啟用：$reason';
  }

  @override
  String get powertrainCancel => '取消';

  @override
  String powertrainCatalogCounts(int profiles, int probeable) {
    return '$profiles 個車型 · $probeable 個可單次讀取';
  }

  @override
  String get powertrainCatalogLoadFailedBody => '完整性驗證沒有通過，因此沒有顯示或安裝任何車型資料。';

  @override
  String get powertrainCatalogLoadFailedTitle => '離線目錄無法載入';

  @override
  String get powertrainCatalogNotVerified => '目錄尚未通過驗證，無法安裝。';

  @override
  String get powertrainCatalogRevalidate => '重新驗證';

  @override
  String get powertrainCatalogScopeNote =>
      '目錄很廣，但「找到資料」不等於「已支援」。僅研究項目永遠沒有指令。Mode 22 實驗項目可安裝並輪詢，但每個數值都標為未驗證；Mode 21 實驗項目每次確認後只讀一次。';

  @override
  String get powertrainCatalogSearchHint => '搜尋品牌、車型、版本或市場…';

  @override
  String get powertrainCatalogTitle => '大電池車型目錄';

  @override
  String get powertrainChooseCommandNote => '每次只送一條，不掃描、不批次、不自動重試。';

  @override
  String get powertrainChooseCommandTitle => '選擇一條固定唯讀查詢';

  @override
  String get powertrainClose => '關閉';

  @override
  String get powertrainConfirmAccept => '就是這台車';

  @override
  String get powertrainConfirmBody =>
      '已安裝的車型訊號要先確認這台車就是該車型，本次連線才會開始讀取。確認只對這次連線有效。';

  @override
  String get powertrainConfirmButton => '確認車輛';

  @override
  String get powertrainConfirmDialogBody =>
      '確認後，這個車型的唯讀電池查詢會在本次連線內定期輪詢。接錯車型可能得到看似合理但錯誤的數字——不確定就取消。';

  @override
  String get powertrainConfirmDialogTitle => '確認連線中的車輛';

  @override
  String get powertrainConfirmTitle => '車輛電池訊號待確認';

  @override
  String get powertrainConnectFirst => '請先連線；實驗授權不會跨連線保留。';

  @override
  String get powertrainConnectionChanged => '連線已改變，請對新的連線重新確認車輛。';

  @override
  String get powertrainEnableLabInSettings => '請先到設定開啟「大電池證據實驗室」。';

  @override
  String get powertrainEvidencePhysicalVehicle => '專案實車';

  @override
  String get powertrainEvidenceSourceBacked => '來源資料';

  @override
  String get powertrainEvidenceSyntheticRig => '合成測試台';

  @override
  String get powertrainExperimentalDataDisclosure =>
      '這是來源作者標示的候選讀取，不是原廠或跨車款安全保證；ELM327 只負責轉送命令。原始指令與回覆會留在本機診斷紀錄，不會由此功能自動上傳；解碼值不會安裝成 PID 或加入儀表。取消不影響一般 OBD 功能。';

  @override
  String get powertrainExperimentalDialogTitle => '單次實驗唯讀確認';

  @override
  String get powertrainExperimentalIdentityAck => '我已核對來源已知的市場、車型與年式，並接受未證實欄位';

  @override
  String get powertrainExperimentalParkedAck => '車輛已安全停妥；我知道這只讀一次，數字仍可能不適用';

  @override
  String powertrainExperimentalWireLine(String responder, int bytes) {
    return '只接受 RX $responder，資料長度 $bytes bytes';
  }

  @override
  String get powertrainFieldListSeparator => '、';

  @override
  String get powertrainFieldMarket => '市場';

  @override
  String get powertrainFieldModel => '車型';

  @override
  String get powertrainFieldModelYear => '年式';

  @override
  String get powertrainFieldVariant => '版本';

  @override
  String get powertrainFilterAll => '全部';

  @override
  String get powertrainIdentityEvidenceExact => '直接證據';

  @override
  String get powertrainIdentityEvidenceNone => '無';

  @override
  String get powertrainIdentityEvidenceSourcePartial => '部分證據';

  @override
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed) {
    return '來源身分證據：$fields\n未證實欄位：$unconfirmed';
  }

  @override
  String get powertrainIdentityEvidenceUnknown => '未知';

  @override
  String get powertrainInstallButton => '安裝電池訊號';

  @override
  String get powertrainInstallConfirm => '安裝';

  @override
  String get powertrainInstallDialogTitle => '安裝車型電池訊號';

  @override
  String get powertrainInstallDisclosureCommunity =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。資料來自社群來源並經獨立比對，仍非原廠保證。';

  @override
  String get powertrainInstallDisclosureExperimental =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。這是實驗解碼，沒有獨立佐證要求，本車未驗證，仍非原廠保證。';

  @override
  String get powertrainInstallDisclosureReady =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。來源資料較完整，仍非原廠保證。';

  @override
  String get powertrainInstallDisclosureResearchOnly =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。此列僅供研究，不應安裝。';

  @override
  String get powertrainInstallCatalogShaMissing =>
      '無法安裝：這份目錄快照沒有已驗證的 SHA-256，因此其中任何內容都不能信任。';

  @override
  String get powertrainInstallPersistFailed =>
      '無法安裝：已安裝設定檔清單無法寫入。請再試一次；PID 管理沒有新增任何項目。';

  @override
  String get powertrainInstallProfileNotInCatalog => '無法安裝：這個設定檔不在已驗證的目錄中。';

  @override
  String get powertrainInstallProfileNotInstallable =>
      '無法安裝：這個設定檔目前不能變成實際的 PID。';

  @override
  String get powertrainInstallYearOutOfRange => '無法安裝：該年式不在這個設定檔記載的年份範圍內。';

  @override
  String get powertrainInstallIdentityAck => '我的車輛符合上述市場、車型與年式';

  @override
  String get powertrainInstalledRemoveButton => '已安裝 · 移除訊號';

  @override
  String powertrainInstalledSignalsSnack(int count) {
    return '已安裝 $count 個訊號。到 PID 頁面加入儀表板；每次連線需確認車輛。';
  }

  @override
  String get powertrainNoMatchBody => '改用品牌、車型名稱，或切換其他動力型式。';

  @override
  String get powertrainNoMatchTitle => '沒有符合的車型';

  @override
  String get powertrainNotInstallableInThisRelease => '此版本不可安裝';

  @override
  String powertrainPrimarySource(String name, String license) {
    return '主要來源：$name（$license）';
  }

  @override
  String get powertrainProbeChecksPassed =>
      '已通過 responder、echo、exact length、公式與範圍檢查。';

  @override
  String get powertrainProbeConnectForOneShot => '連線後單次唯讀';

  @override
  String get powertrainProbeConnectToTryOnce => '連線後可先單次試讀';

  @override
  String get powertrainProbeDidNotFinish => '單次查詢沒有完成；沒有發布或保留數值。';

  @override
  String get powertrainProbeEnableLabFirst => '先在設定開啟實驗室';

  @override
  String get powertrainProbeInProgress => '單次查詢中…';

  @override
  String get powertrainProbeNoValuePublished => '沒有發布數值；結構或解碼錯誤會隔離到重新連線。';

  @override
  String get powertrainProbeOnceButton => '只讀這一次';

  @override
  String get powertrainProbePassedTitle => '單次查詢通過';

  @override
  String get powertrainProbePickOneRead => '選一條，唯讀一次';

  @override
  String get powertrainProbeReconnectFirst => '重新連線後再試';

  @override
  String get powertrainProbeRefusedTitle => '單次查詢已拒絕';

  @override
  String get powertrainProbeTryOnceFirst => '先試讀一次';

  @override
  String get powertrainProfileNotVerified => '設定檔不在已驗證目錄中';

  @override
  String get powertrainQuarantinedPill => '本次連線已隔離';

  @override
  String get powertrainRefusedCatalogHashInvalid =>
      '未授權：目錄的完整性雜湊無效，因此其中任何內容都不能讀取。';

  @override
  String get powertrainRefusedCommandNotInProfile =>
      '未授權：這個指令不屬於這份已驗證設定檔本身的指令。';

  @override
  String get powertrainRefusedLabClosed => '在這次讀取取得授權之前，大電池證據實驗室已被關閉。';

  @override
  String get powertrainRefusedProfileFailedValidation =>
      '未授權：這個設定檔沒有通過你所選車輛年份的目錄驗證。';

  @override
  String get powertrainRefusedProfileNotInCatalog => '未授權：這個設定檔不在已驗證的目錄中。';

  @override
  String get powertrainRefusedProfileNotProbeable => '未授權：這個設定檔不是可以單次實驗讀取的設定檔。';

  @override
  String get powertrainRefusedQuarantinedAfterRejectedRead =>
      '本次連線已隔離：先前一次單次讀取沒有通過結構檢查。請重新連線後再試。';

  @override
  String get powertrainRefusedNotConnectedOrNotInForeground =>
      '這次單次讀取沒有開始：目前沒有連線，或 App 不在前景。';

  @override
  String get powertrainRefusedNoLiveAuthorization =>
      '這次單次讀取沒有開始：目前沒有持有單次授權。授權不存在、已過期、冷卻中或已被隔離。';

  @override
  String get powertrainRefusedDiscardedAtLifecycleBoundary =>
      '單次讀取進行中，連線或前景狀態改變了，因此它的結果被丟棄而沒有顯示。沒有任何失敗，也沒有保留任何結果。';

  @override
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap) {
    return '本次連線已隔離：同一個指令已經嘗試 $attemptCap 次。請重新連線後再試。';
  }

  @override
  String get powertrainResearchOnlyNeverQueries => '僅研究，不會查詢';

  @override
  String get powertrainRestoreStorageErrorRetry => '還原先前安裝時發生儲存錯誤，已重新排程，請再試一次。';

  @override
  String powertrainSecondarySource(String name, String license) {
    return '獨立佐證：$name（$license）';
  }

  @override
  String powertrainSignalCount(int count) {
    return '$count 個訊號';
  }

  @override
  String powertrainSourceSha256(String hash) {
    return '來源檔 SHA-256：$hash…';
  }

  @override
  String get powertrainStatusCommunity => '社群資料 · 未驗證';

  @override
  String get powertrainStatusExperimental => '實驗 · 未驗證';

  @override
  String get powertrainStatusExperimentalProbeOnly => '實驗單次唯讀';

  @override
  String get powertrainStatusReady => '來源較完整';

  @override
  String get powertrainStatusResearchOnly => '僅研究';

  @override
  String powertrainUninstalledSignalsSnack(String name) {
    return '已移除 $name 的已安裝訊號。';
  }

  @override
  String powertrainVehicleYearFixed(int year) {
    return '車輛年式：$year';
  }

  @override
  String get powertrainVehicleYearLabel => '車輛年式';

  @override
  String get recommendedPurchaseDisclosure =>
      '這是維護者的推廣分潤連結；符合條件的購買可能產生佣金。不是轉接器認證或購買保證。賣場內容與硬體版本可能變更，購買前請核對完整型號與 NCC 號碼。你也可以自行搜尋其他通路。';

  @override
  String get recommendedPurchaseHeading => '推薦轉接器';

  @override
  String recommendedPurchaseModelLine(String model, String approval) {
    return '型號 $model · NCC $approval';
  }

  @override
  String recommendedPurchaseNoAdapterYet(String store) {
    return '還沒有轉接器？在$store看推薦款';
  }

  @override
  String recommendedPurchaseOpenFailed(String store) {
    return '無法開啟$store連結';
  }

  @override
  String get recommendedPurchaseShortDisclosureAction => '完整說明在設定';

  @override
  String get recommendedPurchaseShortDisclosureLead => '這是推廣分潤連結，不是轉接器認證。';

  @override
  String get recommendedPurchaseStoreShopee => '蝦皮';

  @override
  String recommendedPurchaseViewOnStore(String store) {
    return '在$store查看';
  }

  @override
  String get semanticsFieldSeparator => '，';

  @override
  String get settingsAdapterConcernsFooter =>
      '這些是轉接器對自己的描述對不起來，不是它讀錯了車。要確認數值，只能拿第二個獨立量測去對（見速查表）。';

  @override
  String get settingsAdapterNoContradictions =>
      '沒有發現自述矛盾。這只表示它對自己的描述前後一致 —— 既不代表它是原廠晶片，也不代表它回報的數值正確。版本號在仿製品上就是一段可以任意填的文字。';

  @override
  String get settingsAdapterNoVersion => '（未回報版本）';

  @override
  String get settingsAdapterSelfReportTitle => '轉接器自述';

  @override
  String get settingsBatteryLabDialogBody =>
      '這些是逆向工程來源的候選資料，不是原廠文件，也不是 Telltale 實車支援。即使是唯讀查詢也可能喚醒控制器；解碼後的數字可能看似合理但其實不適用。';

  @override
  String get settingsBatteryLabDialogTitle => '開啟大電池證據實驗室';

  @override
  String get settingsBatteryLabDisableNotSaved =>
      '本次執行已關閉大電池實驗功能，但無法儲存設定；下次啟動可能再顯示實驗入口，每條查詢仍需重新確認。';

  @override
  String get settingsBatteryLabEnableNotSaved => '無法儲存大電池實驗功能設定，功能維持關閉。';

  @override
  String get settingsBatteryLabEvidenceAck => '我知道來源資料與合成測試不能證明我的實車適用';

  @override
  String get settingsBatteryLabSwitchSubtitle =>
      '只顯示來源完整、受雜湊約束的單次唯讀查詢。不會自動安裝 PID、輪詢、加入儀表或把研究資料當成支援。';

  @override
  String get settingsBatteryLabSwitchTitle => '大電池證據實驗室（實驗）';

  @override
  String get settingsBatteryLabUnlockReadOnly => '只解鎖單次唯讀查詢';

  @override
  String get settingsBatteryLabWireAck =>
      '我知道只會解鎖目錄內固定 Mode 21/22 的單次查詢；不會解鎖掃描、診斷 session、安全存取、寫入或控制';

  @override
  String get settingsCancel => '取消';

  @override
  String get settingsCatalogChoose => '從官方目錄選擇';

  @override
  String get settingsCatalogCorrupt => '官方離線目錄損壞或無法載入，沒有套用任何資料。';

  @override
  String get settingsCatalogNothingApplicable =>
      '這筆官方配置沒有可安全套用到目前公式的欄位，原設定保持不變。';

  @override
  String get settingsCatalogScope =>
      '官方目錄：美國 EPA、臺灣經濟部能源署、加拿大 NRCan。各快照只代表該市場，不是全球所有品牌或年式。';

  @override
  String get settingsCatalogVerifying => '驗證離線目錄中…';

  @override
  String get settingsCatalogChooseMarket => '選擇要瀏覽的官方目錄';

  @override
  String get settingsCatalogMarketTw => '臺灣（經濟部能源署）';

  @override
  String get settingsCatalogMarketUs => '美國（EPA）';

  @override
  String get settingsTwCertificationYear => '核發年份';

  @override
  String get settingsTwMake => '臺灣廠牌';

  @override
  String settingsTwPickerScope(int firstYear, int lastYear) {
    return '僅含 $firstYear–$lastYear 的臺灣核發列。這個年份是能源署核發西元年，不是美國 model year。名稱相同也不等於 EPA 配置。';
  }

  @override
  String get settingsTwPickerTitle => '臺灣官方車輛目錄';

  @override
  String get settingsTwReferenceMassNotCurb => '參考車重不是 curb mass，不會套用。';

  @override
  String settingsTwWillApplyOnly(String fields) {
    return '只會套用：$fields。參考車重、VE、Cd、正面面積、Crr 與傳動效率仍保持未解析。';
  }

  @override
  String get settingsClose => '關閉';

  @override
  String get settingsConnectionSection => '連線';

  @override
  String get settingsDiagnosticsSection => '診斷紀錄';

  @override
  String get settingsDisconnect => '中斷連線';

  @override
  String settingsDrivetrainEfficiency(int percent) {
    return '傳動效率 $percent %';
  }

  @override
  String settingsEpaApplyFields(int count) {
    return '套用 $count 個官方欄位';
  }

  @override
  String get settingsEpaChooseExact => '選擇一個精確配置';

  @override
  String get settingsEpaCloseNoFields => '關閉（沒有可套用欄位）';

  @override
  String settingsEpaConfiguration(int epaId) {
    return 'EPA 配置 $epaId';
  }

  @override
  String settingsEpaCylinders(int count) {
    return '$count 缸';
  }

  @override
  String get settingsEpaDriveUnknown => '驅動未知';

  @override
  String get settingsEpaFuelUnknown => '燃料未知';

  @override
  String get settingsEpaMake => '廠牌（EPA make）';

  @override
  String get settingsEpaModel => '車型';

  @override
  String get settingsEpaNoConfigurations => '這個車型沒有可用配置';

  @override
  String get settingsEpaNoSafeFields => '此配置沒有能安全套用到目前公式的欄位；不會猜測。';

  @override
  String get settingsEpaPickInOrder => '依序選擇年式、品牌與車型';

  @override
  String settingsEpaPickerScope(int firstYear, int lastYear) {
    return '僅限美國市場 $firstYear–$lastYear 的快照配置。選到同名車系仍要以年式、變速箱、燃料與 EPA ID 消歧。';
  }

  @override
  String get settingsEpaPickerTitle => '美國 EPA 官方車型目錄';

  @override
  String settingsEpaWillApplyOnly(String fields) {
    return '只會套用：$fields。車重、VE、Cd、正面面積、Crr 與傳動效率仍保持未解析。';
  }

  @override
  String get settingsEpaYear => '年式';

  @override
  String get settingsExperimentalSection => '實驗功能';

  @override
  String get settingsFieldDisplacement => '排氣量';

  @override
  String get settingsFieldDragCoefficient => '風阻係數 Cd';

  @override
  String get settingsFieldDrivetrain => '驅動方式';

  @override
  String get settingsFieldFrontalArea => '正面投影面積';

  @override
  String get settingsFieldFuel => '燃料';

  @override
  String get settingsFieldMass => '車重';

  @override
  String get settingsFieldMassWithDriver => '車重（含駕駛）';

  @override
  String get settingsFieldRollingResistance => '滾動阻力係數 Crr';

  @override
  String get settingsFieldVolumetricEfficiency => '容積效率 VE';

  @override
  String settingsFuelAfrAndDensity(double afr, int density) {
    return '空燃比 $afr · 密度 $density g/L';
  }

  @override
  String get settingsFuelAndDrivetrainSection => '燃料與驅動';

  @override
  String get settingsFuelTypeLabel => '燃料種類';

  @override
  String get settingsGaugeSkinBody =>
      '不只是換顏色 —— 每一種的刻度盤形狀、指針、動態都不一樣。深色與淺色底下都可以用。';

  @override
  String get settingsGaugeSkinTitle => '儀表樣式';

  @override
  String get settingsGoToConnect => '前往連線';

  @override
  String get settingsHeadline => '設定';

  @override
  String get settingsLicenseLegalese => '大電池資料的來源、轉換方式與重用條款都隨本 App 一併附上。';

  @override
  String get settingsListSeparator => '、';

  @override
  String get settingsManualCommandBody =>
      '直接送一條指令給轉接器，例如 ATI、ATDPN、0100。會排在一般輪詢的同一條佇列上，不會插隊。';

  @override
  String get settingsManualCommandFieldLabel => '指令';

  @override
  String get settingsManualCommandNoContent => '（沒有回應內容）';

  @override
  String get settingsManualCommandSend => '送出';

  @override
  String get settingsManualCommandTitle => '手動指令';

  @override
  String get settingsNotConnected => '未連線';

  @override
  String get settingsOpenSourceLicenses => '開放原始碼與資料授權';

  @override
  String get settingsProfileConfirmAfterConnect => '連線後確認此車資料';

  @override
  String get settingsProfileConfirmButton => '確認本次連線車輛資料';

  @override
  String get settingsProfileConfirmedButton => '本次連線資料已確認';

  @override
  String get settingsProfileConfirmedDetail => '已確認本次連線的設定。修改任一項或重新連線後都要再確認。';

  @override
  String get settingsProfileEstimatesIntro =>
      '馬力、扭力與油耗都是由這些參數推算出來的，填得越接近實車，推算值才越有意義。';

  @override
  String get settingsProfileNameProvesNothing =>
      '品牌名稱或 VIN 本身都不能證明重量、風阻、VE 與傳動效率。';

  @override
  String get settingsProfileUnconfirmedConnectedDetail =>
      '本次連線尚未確認。仍可讀取 OBD 實測資料，但不顯示依車重、VE 與風阻推算的數值。';

  @override
  String get settingsProfileUnconfirmedDisconnectedDetail =>
      '先連上目前這台車再確認。每次重新連線都會自動失效，避免把上一台車的設定套到下一台。';

  @override
  String get settingsProvenanceNoneExact =>
      '目前沒有欄位已精確解析到這次車輛；通用值、手動值或舊來源值仍須確認。';

  @override
  String settingsProvenanceOnlyExact(String fields) {
    return '目前只有$fields有官方精確來源；其他欄位仍須逐項確認。';
  }

  @override
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  ) {
    return '來源：官方／原廠 $official / $total 欄 · 手動 $user / $total 欄 · 通用 $generic / $total 欄 · 科學模型 $scientific / $total 欄';
  }

  @override
  String settingsProvenancePublishers(String publishers) {
    return '來源：$publishers';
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
    return '解析：官方精確 $exact / $total 欄 · 本次確認 $sessionConfirmed / $total 欄 · 未解析 $unresolved / $total 欄 · 歧義 $ambiguous / $total 欄 · 衝突 $conflict / $total 欄';
  }

  @override
  String get settingsStandardsFooter =>
      '本 App 的 OBD2 實作依據 SAE J1979 與 ELM327 datasheet 等公開標準；每一條影響硬體行為的公式與 AT 指令都經過交叉驗證，結果記錄於 docs/protocol-deviations.zh-TW.md。本 App 與 Torque / Torque Pro 無關聯。';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '淺色';

  @override
  String get settingsThemeSystem => '跟隨系統';

  @override
  String get settingsVehicleProfileSection => '車輛設定檔';

  @override
  String get settingsVinConflict => 'VIN 衝突';

  @override
  String get settingsVinConflictDetail => '不同控制器回報不同 VIN，無法確認車輛身分；所有候選都已丟棄。';

  @override
  String get settingsVinNotRead => 'VIN 尚未讀取';

  @override
  String get settingsVinNotReadConnectedDetail =>
      '可向目前車輛讀取 Mode 09 VIN；身分狀態只保留在這次連線中。原始診斷紀錄仍可能包含 VIN。';

  @override
  String get settingsVinNotReadDisconnectedDetail =>
      '連線後可讀取目前車輛自報的 VIN；身分狀態不會帶到下一次連線。原始診斷紀錄仍可能包含 VIN。';

  @override
  String get settingsVinRead => '讀取 VIN';

  @override
  String get settingsVinReading => '讀取中…';

  @override
  String get settingsVinReportedDetail =>
      'VIN 是車輛自報身分，不代表車型規格已驗證。身分狀態不跨連線；診斷紀錄仍可能包含 VIN。';

  @override
  String get settingsVinSimulatorReported => '模擬器回報 VIN';

  @override
  String get settingsVinUnavailable => 'VIN 無法取得';

  @override
  String get settingsVinUnavailableDetail => '可能是車輛未提供、回覆不完整或這次連線沒有讀到；不會猜測或補字。';

  @override
  String get settingsVinVehicleReported => '車輛回報 VIN';

  @override
  String get startupCannotComplete => '目前無法完成啟動檢查';

  @override
  String get startupChecking => '正在檢查本機分享暫存與遙測紀錄';

  @override
  String get startupRestartHint =>
      '本機分享暫存或遙測紀錄的狀態無法確認。為避免覆寫、刪除或分享錯誤檔案，請完全關閉後重新開啟 Telltale。';

  @override
  String get startupRestartRequired => '需要重新啟動才能安全繼續';

  @override
  String get startupRetry => '重試';

  @override
  String get startupRetryHint =>
      '請讓 Telltale 保持在前景，並在其他檔案作業完成後重試。啟動完成前不會開放紀錄、回放、匯出或刪除。';

  @override
  String get telemetryArtifactRestartRequired =>
      '本機檔案作業狀態無法確認；請完全關閉並重新啟動 App 後再操作';

  @override
  String get telemetryBlockedByRecorder => '請先停止並儲存';

  @override
  String get telemetryCancel => '取消';

  @override
  String get telemetryDamagedCollision => '同一識別碼同時存在完成與未完成檔，未選擇任何一份';

  @override
  String get telemetryDamagedCorrupt => '紀錄損壞，無法安全讀取';

  @override
  String telemetryDamagedFileTime(String time) {
    return '檔案時間 $time';
  }

  @override
  String get telemetryDelete => '刪除';

  @override
  String telemetryDeleteDamagedBody(String id, String time) {
    return '將刪除 $id（檔案時間 $time）。刪除後無法復原。';
  }

  @override
  String get telemetryDeleteDamagedTitle => '刪除損壞紀錄？';

  @override
  String get telemetryDeleteDamagedTooltip => '刪除損壞紀錄';

  @override
  String telemetryDeleteFailed(String reason) {
    return '刪除未完成：$reason';
  }

  @override
  String get telemetryDeleteNeedsConfirmation => '請先確認這個刪除操作';

  @override
  String telemetryDeleteSessionBody(String time) {
    return '將刪除 $time 的紀錄。此操作無法復原。';
  }

  @override
  String get telemetryDeleteSessionTitle => '刪除本機紀錄？';

  @override
  String get telemetryDemoData => '內建模擬資料';

  @override
  String get telemetryDismissNotice => '關閉提示';

  @override
  String get telemetryEndedByBackground => 'App 進入背景後已停止';

  @override
  String get telemetryEndedByConfigurationChanged => 'PID 設定已變更';

  @override
  String get telemetryEndedByDisconnect => '連線中斷後已停止';

  @override
  String telemetryEndedByDurationLimit(int minutes) {
    return '已達 $minutes 分鐘上限';
  }

  @override
  String get telemetryEndedByLibrarySizeLimit => '本機紀錄空間已滿';

  @override
  String get telemetryEndedByRecoveredAfterInterruption => '上次中斷後已復原';

  @override
  String get telemetryEndedBySessionReplacement => '連線工作階段已更換';

  @override
  String get telemetryEndedBySessionSizeLimit => '已達單筆紀錄容量上限';

  @override
  String get telemetryEndedByStorageBackpressure => '儲存速度不足';

  @override
  String get telemetryEndedByStorageFailure => '儲存失敗';

  @override
  String get telemetryEndedByUser => '已手動停止';

  @override
  String get telemetryExport => '匯出';

  @override
  String get telemetryExportCsv => '匯出 CSV';

  @override
  String telemetryExportFailed(String reason) {
    return '匯出未完成：$reason';
  }

  @override
  String get telemetryExportJson => '匯出 JSON';

  @override
  String get telemetryExportSheetTitle => '匯出本機紀錄';

  @override
  String telemetryGapCount(int count) {
    return '$count 個缺口';
  }

  @override
  String telemetryHistoryEntrySubtitle(int count) {
    return '已儲存 $count 組，可離線回放與匯出';
  }

  @override
  String telemetryLibraryBytes(String used, int limit) {
    return '$used/$limit MiB';
  }

  @override
  String telemetryLibraryGroupCount(int groups, int limit) {
    return '$groups/$limit 組';
  }

  @override
  String telemetryLibraryOmitted(int count) {
    return '另有 $count 組未顯示';
  }

  @override
  String telemetryLibraryQuotaSemantics(
    int groups,
    int groupLimit,
    String used,
    int byteLimit,
  ) {
    return '本機儲存 $groups / $groupLimit 組，$used / $byteLimit MiB';
  }

  @override
  String get telemetryNotConnected => '目前未連線';

  @override
  String get telemetryOfflineSampledReplay => '離線抽樣回放';

  @override
  String get telemetryOpenHistory => '查看本機紀錄';

  @override
  String get telemetryPause => '暫停';

  @override
  String get telemetryPendingOwnerRecovery =>
      '作業仍由目前程序持有；若持續停在此狀態，請完全關閉並重新啟動 App';

  @override
  String telemetryPhraseJoin(String first, String second) {
    return '$first，$second';
  }

  @override
  String get telemetryPlay => '播放';

  @override
  String telemetryRecorderDisclosure(int laneLimit, int activeCount) {
    return '只紀錄已啟用的 OBD 訊號，不含位置、VIN 或帳號資料。趨勢圖最多顯示 $laneLimit 項，錄製會保留全部 $activeCount 項已啟用訊號，並自動加上估算馬力與估算油耗（含車輛假設）。';
  }

  @override
  String get telemetryRecorderPhaseAwaitingValues => '準備錄製';

  @override
  String get telemetryRecorderPhaseCompleted => '紀錄已儲存';

  @override
  String get telemetryRecorderPhaseFailed => '紀錄儲存失敗';

  @override
  String get telemetryRecorderPhaseFinalizing => '正在儲存紀錄';

  @override
  String get telemetryRecorderPhaseIdle => '前景本機紀錄';

  @override
  String get telemetryRecorderPhasePreparing => '正在準備錄製';

  @override
  String get telemetryRecorderPhaseRecording => '紀錄中';

  @override
  String telemetryRecorderStripRecording(String duration) {
    return '錄製中 $duration';
  }

  @override
  String telemetryRecoveryCleaned(int count) {
    return '$count 組沒有有效值的未完成檔已清理';
  }

  @override
  String telemetryRecoveryDamaged(int count) {
    return '$count 組損壞或衝突檔未自動修改';
  }

  @override
  String get telemetryRecoveryDamagedNote => '損壞內容不會用於回放或匯出，只能在安全狀態下手動刪除。';

  @override
  String telemetryRecoveryInstalled(int count) {
    return '$count 組中斷紀錄已完成安全封存';
  }

  @override
  String get telemetryRecoveryTitle => '啟動紀錄檢查已完成';

  @override
  String get telemetryReload => '重新載入';

  @override
  String telemetryReplayBreakCount(int count) {
    return '$count 個中斷';
  }

  @override
  String get telemetryReplayLoadFailed => '無法載入紀錄';

  @override
  String telemetryReplayPositionSemantics(int percent) {
    return '回放位置 $percent%';
  }

  @override
  String telemetryReplaySampleCount(int count) {
    return '$count 個抽樣節點';
  }

  @override
  String get telemetryReplayTitle => '紀錄回放';

  @override
  String get telemetryReplayUnreadable => '紀錄損壞或無法讀取';

  @override
  String get telemetryRestartToRepairSave => '儲存作業未完成；請重新啟動 App 以修復紀錄';

  @override
  String get telemetryRestartToRepairStartup => '啟動清理未完成；請重新啟動 App 以修復紀錄';

  @override
  String get telemetryReturnToTrends => '返回趨勢';

  @override
  String get telemetryRigData => '測試馬具資料';

  @override
  String telemetrySentenceJoin(String first, String second) {
    return '$first。$second';
  }

  @override
  String get telemetrySessionsDamaged => '損壞的紀錄檔';

  @override
  String get telemetrySessionsEmpty => '還沒有本機紀錄\n連線後開始錄製';

  @override
  String get telemetrySessionsLoadFailed => '無法載入，請重試';

  @override
  String get telemetrySessionsReplayable => '可回放的紀錄';

  @override
  String get telemetrySessionsTitle => '本機紀錄';

  @override
  String telemetrySignalCount(int count) {
    return '$count 項訊號';
  }

  @override
  String get telemetryStartBusy => '另一個紀錄或檔案作業尚未完成';

  @override
  String get telemetryStartCannotCreateFile => '無法建立紀錄檔';

  @override
  String get telemetryStartInvalidConfiguration => 'PID 設定無法安全紀錄，請檢查定義';

  @override
  String get telemetryStartInvalidatedBackground => 'App 已進入背景，未開始紀錄';

  @override
  String get telemetryStartInvalidatedDisconnect => '連線已中斷，未開始紀錄';

  @override
  String get telemetryStartInvalidatedSessionReplacement => '連線工作階段已更換，未開始紀錄';

  @override
  String get telemetryStartLibraryByteLimit => '本機紀錄空間不足，請先匯出或刪除';

  @override
  String telemetryStartLibraryGroupLimit(int limit) {
    return '本機紀錄已達 $limit 組上限，請先匯出或刪除';
  }

  @override
  String get telemetryStartMoving => '請停車後操作';

  @override
  String get telemetryStartNeedsActivePid => '請先啟用至少一項 PID';

  @override
  String get telemetryStartNeedsConnection => '請先連線再開始紀錄';

  @override
  String get telemetryStartNeedsForeground => '請回到 App 前景再開始紀錄';

  @override
  String get telemetryStartRecording => '已開始紀錄';

  @override
  String get telemetryStartRecordingButton => '開始紀錄';

  @override
  String get telemetryStartSpeedUnknown => '無法確認車輛已停止；請先中斷連線';

  @override
  String get telemetryStartTooManyPids => '錄製需保留估算馬力與估算油耗欄位，請先停用 PID';

  @override
  String get telemetryStarting => '正在開始';

  @override
  String get telemetryStatusBusError => '匯流排錯誤';

  @override
  String telemetryStatusCount(int count) {
    return '$count 個狀態';
  }

  @override
  String get telemetryStatusFormulaError => '公式錯誤';

  @override
  String get telemetryStatusHeaderMismatch => '標頭不符目前匯流排';

  @override
  String get telemetryStatusNoAnswer => '無回應，稍後重試';

  @override
  String get telemetryStatusStale => '資料已過期';

  @override
  String get telemetryStatusUnsafeServiceRefusal => '此服務不是唯讀查詢，已停止發送';

  @override
  String get telemetryStatusUnsupported => '目前引擎控制器已確認不支援';

  @override
  String get telemetryStopAndSave => '停止並儲存';

  @override
  String telemetryValueCount(int count) {
    return '$count 筆有效值';
  }

  @override
  String get transcriptDelete => '刪除';

  @override
  String get transcriptDeleteBusy => '另一個檔案作業尚未完成。';

  @override
  String get transcriptDeleteFailed => '無法刪除上一次連線的紀錄。';

  @override
  String get transcriptDeleteRefusedBySafety => '目前車速或連線狀態不允許刪除紀錄。';

  @override
  String get transcriptExport => '匯出';

  @override
  String get transcriptExportButton => '匯出紀錄';

  @override
  String get transcriptExportExplanation =>
      '這次連線會保留開頭握手與最新的原始往返資料；長時間連線若省略中段，檔案會明確標出。在車上遇到讀不到、判斷不出來的情況時，把紀錄匯出帶回來，比畫面上的一句訊息有用得多。';

  @override
  String transcriptExportFailed(String error) {
    return '匯出失敗：$error';
  }

  @override
  String get transcriptExportWithHex => '含十六進位';

  @override
  String get transcriptNothingToExport => '沒有可匯出的紀錄。';

  @override
  String transcriptRecoveredBody(String timestamp, String size) {
    return '$timestamp 留下的，$size。App 被系統關掉或手機沒電時，紀錄還是留下來了。';
  }

  @override
  String get transcriptRecoveredChanged => '上一次連線的紀錄已更新，請再確認。';

  @override
  String get transcriptRecoveredTitle => '上一次連線的紀錄';

  @override
  String transcriptSizeBytes(int bytes) {
    return '$bytes 位元組';
  }

  @override
  String get trendAxisNow => '現在';

  @override
  String get trendChooseSignals => '選擇訊號';

  @override
  String get trendLiveData => '即時資料';

  @override
  String get trendNoSignalsBody => '先到 PID 頁面啟用想要監看的訊號。';

  @override
  String get trendNoSignalsTitle => '沒有可用的趨勢訊號';

  @override
  String get trendNoUnits => '無單位';

  @override
  String trendPickSignalsBody(int limit) {
    return '最多可以比較 $limit 項訊號，不會改變已啟用的 PID 輪詢。';
  }

  @override
  String get trendPickSignalsTitle => '選擇趨勢訊號';

  @override
  String trendRemoveSignal(String name) {
    return '移除 $name';
  }

  @override
  String get trendSelectionSaveFailed => '無法儲存趨勢顯示選擇';

  @override
  String trendSheetBody(int limit) {
    return '最多選擇 $limit 項。這只會改變圖表，不會改變 PID 輪詢或正在進行的紀錄。';
  }

  @override
  String trendSheetDone(int selected, int limit) {
    return '完成 · $selected/$limit';
  }

  @override
  String get trendSignalNoLongerActive => '其中一項訊號已不在 PID 監看清單';

  @override
  String get trendSignalsHeading => '趨勢訊號';

  @override
  String trendTooManySelected(int limit) {
    return '最多選擇 $limit 項';
  }

  @override
  String trendWindowSemantics(int seconds) {
    return '顯示最近 $seconds 秒趨勢';
  }

  @override
  String get wearBack => '返回';

  @override
  String get wearBatteryVoltageLabel => '電瓶';

  @override
  String get wearBleAdapters => 'BLE 轉接器';

  @override
  String get wearCancel => '取消';

  @override
  String get wearConfirmVehicle => '確認車輛';

  @override
  String get wearConfirmVehicleAccept => '就是這台車';

  @override
  String get wearConfirmVehicleBody =>
      '確認後，這個車型的唯讀電池查詢會在本次連線內定期輪詢。接錯車型可能得到看似合理但錯誤的數字——不確定就取消。';

  @override
  String wearConnectFailed(String adapter) {
    return '連線失敗：$adapter';
  }

  @override
  String get wearConnecting => '連線中…';

  @override
  String get wearDemoSimulator => 'Demo 模擬器';

  @override
  String get wearDisconnect => '中斷';

  @override
  String get wearDisconnectQuestion => '中斷連線？';

  @override
  String get wearNoDevicesFound => '沒有找到裝置';

  @override
  String get wearPermissionBluetooth => '藍牙';

  @override
  String get wearPermissionLocation => '位置';

  @override
  String get wearScanAgain => '重新掃描';

  @override
  String get wearScanFailed => '掃描失敗，請再試一次';

  @override
  String wearScanPermissionNeeded(String permission) {
    return '需要$permission權限才能掃描';
  }

  @override
  String wearScanPermissionPermanentlyDenied(String permission) {
    return '$permission權限已被永久拒絕，請到系統設定開啟後再試';
  }

  @override
  String get wearScanning => '掃描中…';

  @override
  String get telemetryRecorderNotRecording => '未錄製';

  @override
  String get dtcKindStored => '已儲存';

  @override
  String get dtcKindPending => '待確認';

  @override
  String get dtcKindPermanent => '永久';

  @override
  String get dtcKindStoredExplanation => '已確認的故障，儀表板故障燈通常亮起';

  @override
  String get dtcKindPendingExplanation => '偵測到一次，尚未達到確認門檻';

  @override
  String get dtcKindPermanentExplanation => '無法用診斷儀清除，需修復後由 ECU 自行確認';

  @override
  String get dtcSystemPowertrain => '動力系統';

  @override
  String get dtcSystemChassis => '底盤';

  @override
  String get dtcSystemBody => '車身';

  @override
  String get dtcSystemNetwork => '網路';

  @override
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions =>
      '燃油與空氣計量、輔助排放控制';

  @override
  String get dtcSubsystemFuelAirMetering => '燃油與空氣計量';

  @override
  String get dtcSubsystemFuelAirMeteringInjectorCircuit => '燃油與空氣計量（噴油嘴迴路）';

  @override
  String get dtcSubsystemIgnitionOrMisfire => '點火系統或失火';

  @override
  String get dtcSubsystemAuxiliaryEmissionControls => '輔助排放控制';

  @override
  String get dtcSubsystemSpeedAndIdleControl => '車速控制與怠速系統';

  @override
  String get dtcSubsystemComputerOutputCircuit => '電腦輸出迴路';

  @override
  String get dtcSubsystemTransmission => '變速箱';

  @override
  String get dtcSubsystemControlModuleSignals => '控制模組輸入／輸出訊號';

  @override
  String get dtcDescriptionB0001 => '駕駛座安全氣囊裝置故障';

  @override
  String get dtcDescriptionP0011 => '「A」凸輪軸正時過前或系統效能異常（Bank 1）';

  @override
  String get dtcDescriptionP0014 => '「B」凸輪軸正時過前或系統效能異常（Bank 1）';

  @override
  String get dtcDescriptionP0016 => '曲軸與凸輪軸位置訊號不同步（Bank 1 感知器 A）';

  @override
  String get dtcDescriptionP0087 => '燃油軌／系統壓力過低';

  @override
  String get dtcDescriptionP0088 => '燃油軌／系統壓力過高';

  @override
  String get dtcDescriptionP0100 => '空氣流量感知器 (MAF) 電路故障';

  @override
  String get dtcDescriptionP0101 => '空氣流量感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0102 => '空氣流量感知器電路輸入過低';

  @override
  String get dtcDescriptionP0103 => '空氣流量感知器電路輸入過高';

  @override
  String get dtcDescriptionP0105 => '進氣歧管絕對壓力／大氣壓力感知器電路故障';

  @override
  String get dtcDescriptionP0106 => '進氣歧管絕對壓力感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0107 => '進氣歧管絕對壓力感知器電路輸入過低';

  @override
  String get dtcDescriptionP0108 => '進氣歧管絕對壓力感知器電路輸入過高';

  @override
  String get dtcDescriptionP0110 => '進氣溫度感知器電路故障';

  @override
  String get dtcDescriptionP0111 => '進氣溫度感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0112 => '進氣溫度感知器電路輸入過低';

  @override
  String get dtcDescriptionP0113 => '進氣溫度感知器電路輸入過高';

  @override
  String get dtcDescriptionP0115 => '冷卻液溫度感知器電路故障';

  @override
  String get dtcDescriptionP0116 => '冷卻液溫度感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0117 => '冷卻液溫度感知器電路輸入過低';

  @override
  String get dtcDescriptionP0118 => '冷卻液溫度感知器電路輸入過高';

  @override
  String get dtcDescriptionP0120 => '節氣門位置感知器電路故障';

  @override
  String get dtcDescriptionP0121 => '節氣門位置感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0122 => '節氣門位置感知器電路輸入過低';

  @override
  String get dtcDescriptionP0123 => '節氣門位置感知器電路輸入過高';

  @override
  String get dtcDescriptionP0125 => '冷卻液溫度不足以進入閉迴路燃油控制';

  @override
  String get dtcDescriptionP0128 => '冷卻液溫度低於節溫器調節溫度';

  @override
  String get dtcDescriptionP0130 => '含氧感知器電路故障 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0131 => '含氧感知器電路電壓過低 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0132 => '含氧感知器電路電壓過高 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0133 => '含氧感知器反應過慢 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0134 => '含氧感知器無活性訊號 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0135 => '含氧感知器加熱器電路故障 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0136 => '含氧感知器電路故障 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0137 => '含氧感知器電路電壓過低 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0138 => '含氧感知器電路電壓過高 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0140 => '含氧感知器無活性訊號 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0141 => '含氧感知器加熱器電路故障 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0150 => '含氧感知器電路故障 (Bank 2 Sensor 1)';

  @override
  String get dtcDescriptionP0155 => '含氧感知器加熱器電路故障 (Bank 2 Sensor 1)';

  @override
  String get dtcDescriptionP0156 => '含氧感知器電路故障 (Bank 2 Sensor 2)';

  @override
  String get dtcDescriptionP0161 => '含氧感知器加熱器電路故障 (Bank 2 Sensor 2)';

  @override
  String get dtcDescriptionP0170 => '燃油修正異常 (Bank 1)';

  @override
  String get dtcDescriptionP0171 => '混合比過稀 (Bank 1)';

  @override
  String get dtcDescriptionP0172 => '混合比過濃 (Bank 1)';

  @override
  String get dtcDescriptionP0173 => '燃油修正異常 (Bank 2)';

  @override
  String get dtcDescriptionP0174 => '混合比過稀 (Bank 2)';

  @override
  String get dtcDescriptionP0175 => '混合比過濃 (Bank 2)';

  @override
  String get dtcDescriptionP0190 => '燃油軌壓力感知器電路故障';

  @override
  String get dtcDescriptionP0201 => '噴油嘴電路故障／開路 — 第 1 缸';

  @override
  String get dtcDescriptionP0202 => '噴油嘴電路故障／開路 — 第 2 缸';

  @override
  String get dtcDescriptionP0203 => '噴油嘴電路故障／開路 — 第 3 缸';

  @override
  String get dtcDescriptionP0204 => '噴油嘴電路故障／開路 — 第 4 缸';

  @override
  String get dtcDescriptionP0217 => '引擎過熱';

  @override
  String get dtcDescriptionP0221 => '節氣門／油門踏板位置感知器 B 範圍或效能異常';

  @override
  String get dtcDescriptionP0222 => '節氣門／油門踏板位置感知器 B 電路輸入過低';

  @override
  String get dtcDescriptionP0223 => '節氣門／油門踏板位置感知器 B 電路輸入過高';

  @override
  String get dtcDescriptionP0234 => '渦輪／機械增壓過壓';

  @override
  String get dtcDescriptionP0299 => '渦輪／機械增壓「A」增壓不足';

  @override
  String get dtcDescriptionP0300 => '偵測到隨機/多缸失火';

  @override
  String get dtcDescriptionP0301 => '第 1 缸失火';

  @override
  String get dtcDescriptionP0302 => '第 2 缸失火';

  @override
  String get dtcDescriptionP0303 => '第 3 缸失火';

  @override
  String get dtcDescriptionP0304 => '第 4 缸失火';

  @override
  String get dtcDescriptionP0305 => '第 5 缸失火';

  @override
  String get dtcDescriptionP0306 => '第 6 缸失火';

  @override
  String get dtcDescriptionP0307 => '第 7 缸失火';

  @override
  String get dtcDescriptionP0308 => '第 8 缸失火';

  @override
  String get dtcDescriptionP0316 => '起動後隨即偵測到失火';

  @override
  String get dtcDescriptionP0325 => '爆震感知器電路故障 (Bank 1)';

  @override
  String get dtcDescriptionP0326 => '爆震感知器範圍/效能異常 (Bank 1)';

  @override
  String get dtcDescriptionP0327 => '爆震感知器電路輸入過低 (Bank 1)';

  @override
  String get dtcDescriptionP0328 => '爆震感知器電路輸入過高 (Bank 1)';

  @override
  String get dtcDescriptionP0330 => '爆震感知器電路故障 (Bank 2)';

  @override
  String get dtcDescriptionP0335 => '曲軸位置感知器電路故障';

  @override
  String get dtcDescriptionP0336 => '曲軸位置感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0340 => '凸輪軸位置感知器電路故障';

  @override
  String get dtcDescriptionP0341 => '凸輪軸位置感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0351 => '點火線圈 A 一次/二次電路故障';

  @override
  String get dtcDescriptionP0352 => '點火線圈 B 一次/二次電路故障';

  @override
  String get dtcDescriptionP0353 => '點火線圈 C 一次/二次電路故障';

  @override
  String get dtcDescriptionP0354 => '點火線圈 D 一次/二次電路故障';

  @override
  String get dtcDescriptionP0355 => '點火線圈 E 一次/二次電路故障';

  @override
  String get dtcDescriptionP0356 => '點火線圈 F 一次/二次電路故障';

  @override
  String get dtcDescriptionP0400 => '廢氣再循環 (EGR) 流量故障';

  @override
  String get dtcDescriptionP0401 => '廢氣再循環 (EGR) 流量不足';

  @override
  String get dtcDescriptionP0402 => '廢氣再循環 (EGR) 流量過大';

  @override
  String get dtcDescriptionP0403 => '廢氣再循環 (EGR) 控制電路故障';

  @override
  String get dtcDescriptionP0404 => '廢氣再循環 (EGR) 控制電路範圍/效能異常';

  @override
  String get dtcDescriptionP0410 => '二次空氣噴射系統故障';

  @override
  String get dtcDescriptionP0411 => '二次空氣噴射系統流量不正確';

  @override
  String get dtcDescriptionP0412 => '二次空氣噴射切換閥 A 電路故障';

  @override
  String get dtcDescriptionP0420 => '觸媒轉換器效率低於門檻 (Bank 1)';

  @override
  String get dtcDescriptionP0430 => '觸媒轉換器效率低於門檻 (Bank 2)';

  @override
  String get dtcDescriptionP0440 => '蒸發排放控制系統故障';

  @override
  String get dtcDescriptionP0441 => '蒸發排放系統清除流量不正確';

  @override
  String get dtcDescriptionP0442 => '蒸發排放系統偵測到小漏氣';

  @override
  String get dtcDescriptionP0443 => '蒸發排放清除閥控制電路故障';

  @override
  String get dtcDescriptionP0446 => '蒸發排放通風控制電路故障';

  @override
  String get dtcDescriptionP0447 => '蒸發排放通風控制電路開路';

  @override
  String get dtcDescriptionP0449 => '蒸發排放通風閥/電磁閥電路故障';

  @override
  String get dtcDescriptionP0451 => '蒸發排放壓力感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0452 => '蒸發排放壓力感知器電路輸入過低';

  @override
  String get dtcDescriptionP0453 => '蒸發排放壓力感知器電路輸入過高';

  @override
  String get dtcDescriptionP0455 => '蒸發排放系統偵測到大漏氣';

  @override
  String get dtcDescriptionP0456 => '蒸發排放系統偵測到極小漏氣';

  @override
  String get dtcDescriptionP0480 => '冷卻風扇 1 控制電路故障';

  @override
  String get dtcDescriptionP0500 => '車速感知器故障';

  @override
  String get dtcDescriptionP0505 => '怠速控制系統故障';

  @override
  String get dtcDescriptionP0506 => '怠速轉速低於預期';

  @override
  String get dtcDescriptionP0507 => '怠速轉速高於預期';

  @override
  String get dtcDescriptionP0508 => '怠速控制電路輸入過低';

  @override
  String get dtcDescriptionP0509 => '怠速控制電路輸入過高';

  @override
  String get dtcDescriptionP0560 => '系統電壓故障';

  @override
  String get dtcDescriptionP0562 => '系統電壓過低';

  @override
  String get dtcDescriptionP0563 => '系統電壓過高';

  @override
  String get dtcDescriptionP0603 => '控制模組內部記憶體（KAM）錯誤';

  @override
  String get dtcDescriptionP0605 => '控制模組內部唯讀記憶體（ROM）錯誤';

  @override
  String get dtcDescriptionP0606 => 'ECM/PCM 處理器故障';

  @override
  String get dtcDescriptionP0700 => '變速箱控制模組要求點亮故障燈 —— 故障碼在變速箱模組裡，請另外讀取';

  @override
  String get dtcDescriptionP0701 => '變速箱控制系統範圍/效能異常';

  @override
  String get dtcDescriptionP0702 => '變速箱控制系統電氣故障';

  @override
  String get dtcDescriptionP0705 => '排檔位置感知器電路故障';

  @override
  String get dtcDescriptionP0715 => '輸入軸／渦輪轉速感知器電路故障';

  @override
  String get dtcDescriptionP0720 => '輸出軸轉速感知器電路故障';

  @override
  String get dtcDescriptionP0730 => '檔位比不正確';

  @override
  String get dtcDescriptionP0740 => '扭力轉換器離合器電路故障';

  @override
  String get dtcDescriptionP0741 => '扭力轉換器離合器卡在未鎖定狀態';

  @override
  String get dtcDescriptionP0750 => '換檔電磁閥 A 故障';

  @override
  String get dtcDescriptionP0755 => '換檔電磁閥 B 故障';

  @override
  String get dtcDescriptionP2135 => '節氣門位置感知器 A/B 電壓不一致';

  @override
  String get dtcDescriptionU0100 => '與 ECM/PCM 失去通訊';

  @override
  String get dtcDescriptionU0101 => '與變速箱控制模組失去通訊';

  @override
  String get dtcDescriptionU0121 => '與 ABS 控制模組失去通訊';

  @override
  String get dtcDescriptionU0140 => '與車身控制模組失去通訊';

  @override
  String get dtcDescriptionU0155 => '與儀表板控制模組失去通訊';

  @override
  String get gaugeSkinCluster => '儀表艙';

  @override
  String get gaugeSkinClusterDescription => '車廠儀表板的樣子。指針、270 度刻度盤、凹陷的面盤。';

  @override
  String get gaugeSkinMinimal => '極簡';

  @override
  String get gaugeSkinMinimalDescription => '半圓弧、沒有指針、沒有刻度。要看的是數字，不是動作。';

  @override
  String get gaugeSkinTrack => '賽道';

  @override
  String get gaugeSkinTrackDescription => '分段燈條、無平滑動畫。數值到哪就是哪，不做過渡。';

  @override
  String get gaugeSkinClassic => '經典';

  @override
  String get gaugeSkinClassicDescription => '印刷式面盤、整圈數字、指針像機械錶一樣慢慢定位。';

  @override
  String get gaugeSkinNight => '夜視';

  @override
  String get gaugeSkinNightDescription => '夜間駕駛用。低亮度、淺弧、不做動畫，盡量不搶走注意力。';

  @override
  String get derivedAirflowSourceMaf => 'MAF 感測器';

  @override
  String get derivedAirflowSourceSpeedDensity => 'Speed-Density 推算';

  @override
  String get derivedAirflowSourceUnavailable => '進氣量無法取得';

  @override
  String get derivedFuelSourceStoichiometric => '化學計量比推算';

  @override
  String get derivedFuelSourceUnavailable => '油耗無法取得';

  @override
  String get telemetrySourceDemo => '內建模擬';

  @override
  String get telemetrySourceRig => '測試馬具';

  @override
  String get telemetrySourceFieldApp => '一般 field App 連線';

  @override
  String get fuelTypeGasoline => '汽油';

  @override
  String get fuelTypeDiesel => '柴油';

  @override
  String get fuelTypeLpg => '液化石油氣 (LPG)';

  @override
  String get fuelTypeEthanolE85 => 'E85 酒精汽油';

  @override
  String get drivetrainFwd => '前輪驅動';

  @override
  String get drivetrainRwd => '後輪驅動';

  @override
  String get drivetrainAwd => '四輪驅動';

  @override
  String get assumptionFieldMass => '車重';

  @override
  String get assumptionFieldDragCoefficient => 'Cd';

  @override
  String get assumptionFieldFrontalArea => '迎風面積';

  @override
  String get assumptionFieldRollingResistance => '滾動阻力';

  @override
  String get assumptionFieldDrivetrainEfficiency => '傳動效率';

  @override
  String get assumptionFieldFuelType => '燃料';

  @override
  String get assumptionFieldStoichAfr => 'AFR';

  @override
  String get assumptionFieldFuelDensity => '密度';

  @override
  String get assumptionFieldDisplacement => '排氣量';

  @override
  String get assumptionFieldVolumetricEfficiency => 'VE';

  @override
  String get vehicleFieldOriginGenericDefault => '通用預設';

  @override
  String get vehicleFieldOriginUserEntered => '手動輸入';

  @override
  String get vehicleFieldOriginOfficialRegistry => '官方型錄';

  @override
  String get vehicleFieldOriginManufacturerPublication => '原廠資料';

  @override
  String get vehicleFieldOriginScientificModel => '模型係數';

  @override
  String assumptionWithOrigin(String field, String value, String origin) {
    return '$field $value（$origin）';
  }

  @override
  String assumptionWithoutOrigin(String field, String value) {
    return '$field $value';
  }

  @override
  String get assumptionSeparator => '；';

  @override
  String get datumFormulaHorsepower =>
      'wheelWatts = (m·a + ½ρ·Cd·A·v² + Crr·m·g)·v; engineHp = wheelHp / drivetrainEfficiency';

  @override
  String get datumFormulaFuelRate =>
      'L/h = (MAF g/s) / (AFR × fuel density g/L) × 3600; MAF 可為 PID 0110 或 speed-density（RPM×MAP×排氣量×VE / T_K）; L/100km = (L/h) / speed_kmh × 100';

  @override
  String get datumAssumptionsFromRecording => '估算使用記錄當下的車輛設定';

  @override
  String adapterConcernFirmwareNeverReleasedSummary(String version) {
    return '回報的韌體版本 v$version 官方從未發行';
  }

  @override
  String get adapterConcernFirmwareNeverReleasedDetail =>
      'ELM327 的原廠 Elm Electronics 沒有出過這個版本 —— 這台轉接器上的韌體不是它自稱的那一份。很多這種轉接器仍然可用，但它對自己的描述已經不可靠，遇到讀不到的狀況時值得先懷疑它。';

  @override
  String adapterConcernPpsRefusedSummary(String version) {
    return '自稱 v$version，卻不認得 v1.1 就有的 ATPPS 指令';
  }

  @override
  String get adapterConcernPpsRefusedDetail =>
      '可程式參數摘要（ATPPS）從 ELM327 v1.1 起就存在，連 OBDLink 這類高階轉接器也支援。自稱的版本與實際實作的指令對不起來。';

  @override
  String get adapterConcernNoIdentitySummary => '不回應 AT@1（第一版就有的裝置識別指令）';

  @override
  String get adapterConcernNoIdentityDetail =>
      '這條指令從 ELM327 v1.0 就存在。不回應代表這顆晶片的指令集比任何一版官方韌體都少。';

  @override
  String get telemetryReplaySampled => '預覽已抽樣；匯出保留完整已記錄事件';

  @override
  String get telemetryExportDisclosure =>
      '匯出內容包含訊號名稱、數值、觀測與來源時間、傳輸類型、通訊協定、凍結的 PID 標籤／單位／公式，以及估算假設（車重、空氣阻力、排氣量、燃料等參數）。JSON 可能包含使用者自訂標籤、單位、公式與完整凍結定義。匯出內容不含 VIN、GPS、帳號、轉接器位址、完整車輛設定檔或原始診斷流量。';

  @override
  String get connectTransportCancelled => '連線嘗試在完成前被停止了。';

  @override
  String get connectTransportWifiRouteNoNetwork =>
      '手機沒有連上任何 Wi-Fi 網路，沒有通往轉接器的路由。請先連上轉接器的 Wi-Fi 熱點再試一次。';

  @override
  String get connectTransportWifiRouteAmbiguous =>
      '手機同時連著多個 Wi-Fi，無法判斷哪一個通往轉接器，所以沒有選任何一個。請先關閉不是轉接器的那些連線再試一次。';

  @override
  String get connectTransportWifiRouteRefused =>
      '系統拒絕讓這個連線走 Wi-Fi。手機是連著 Wi-Fi 的，只是不被允許用於這個連線。';

  @override
  String get connectTransportWifiRouteTimeout =>
      '系統沒有回應「讓這個連線走 Wi-Fi」的請求。請等幾秒再試一次。';

  @override
  String get connectTransportWifiRouteUnclassified =>
      '這個連線無法走 Wi-Fi，而系統沒有說明原因。完整的錯誤留在下方的紀錄裡。';

  @override
  String get connectTransportWifiHostUnreachable =>
      '那個位址沒有回應。請確認手機已連上轉接器的 Wi-Fi 熱點 —— 若系統問過「無法連上網際網路，是否繼續使用」，要選繼續使用。關閉行動數據也可能有幫助。';

  @override
  String get connectTransportWifiConnectTimeout => '那個位址在時限內沒有任何回應。';

  @override
  String get connectTransportWifiRouteRestoreFailed =>
      '連線本身成功了，但手機的網路路由無法恢復，所以連線被中斷，而不是把它改過的狀態留著。請重新開啟 App 再試一次。';

  @override
  String get connectTransportBleLinkFailed => '無法連線到轉接器。請確認它已通電且在範圍內。';

  @override
  String get connectTransportBleNoSerialCharacteristic =>
      '裝置連上了，但在它身上沒有找到序列埠，可能不是 ELM327 轉接器。';

  @override
  String get connectTransportClassicAllTiersRefused =>
      '無法連線到轉接器。請先在系統藍牙設定完成配對，並確認它已插上 OBD 埠且電門已開啟。';

  @override
  String get connectTransportClassicConnectTimeout =>
      '連線到轉接器逾時。它可能仍在回應中 —— 請等幾秒再試，不要立刻重試。';

  @override
  String get connectTransportSerialPortOpenFailed =>
      '無法開啟序列埠。請確認系統已為這個轉接器建立序列埠（Windows COMx / Linux /dev/rfcomm*），且電門已開啟。';

  @override
  String get connectTransportSerialDroppedOnOpen => '序列埠開啟後立刻又關閉了。';

  @override
  String get settingsManualCommandNotConnected => '目前沒有連線，這條指令沒有送出。';

  @override
  String get settingsManualCommandLinkDropped =>
      '這條指令還在等待回應時，與轉接器的連線中斷了，所以沒有任何回應。轉接器是否收到這條指令並不確定。';

  @override
  String get settingsManualCommandDisconnectedByApp =>
      '這條指令還在等待回應時，App 主動關閉了連線，所以沒有任何回應。轉接器與車輛都沒有問題。';

  @override
  String get settingsManualCommandAdapterSilentOnResync =>
      '轉接器的回應已經和送出的指令對不上，而它也沒有回應用來重新對齊的檢查，所以連線已中斷。請重新連線後再試一次。';

  @override
  String get settingsManualCommandLinkStoppedResponding =>
      '轉接器安靜得夠久，連線已被中斷。它可能仍有電；能確定的只有這段沉默。';

  @override
  String get settingsManualCommandWriteFailed =>
      '這條指令無法交給轉接器的連線。有多少內容送達轉接器並不確定。';

  @override
  String get settingsManualCommandTimedOut => '在時限內沒有收到回應。請確認轉接器已連線，且車輛電門已開啟。';

  @override
  String get settingsManualCommandOperationRetired => '這個工作階段已經結束或退到背景，指令沒有送出。';

  @override
  String get settingsManualCommandRequestUnaddressable =>
      '這條要求在這輛車使用的匯流排上無法定址，因此沒有送出。再試一次也不會改變。';

  @override
  String get commandFailureBusJ1939 =>
      '這條匯流排是 SAE J1939（重型商用車與機械），不是本 App 讀取的 OBD2 診斷協定，因此無法讀取這次查詢。';

  @override
  String commandFailureUserCanFramingUnknown(
    String protocol,
    String parameter,
  ) {
    return '轉接器設成自訂 CAN 協定 $protocol，其框架由 $parameter 決定。轉接器沒有回報該設定，因此無法確認匯流排格式，也不能安全解碼這次查詢。';
  }

  @override
  String get commandFailureBusUndetermined => '車輛匯流排協定尚未確定，因此無法安全解碼這次查詢。請重新連線。';

  @override
  String get settingsManualCommandCustomFlowControlRejected =>
      '轉接器拒絕了自訂 Flow Control 指令，因此未套用所要求的模式，也沒有產生任何量測值。';

  @override
  String get settingsManualCommandFlowControlRestoreFailed =>
      '轉接器拒絕還原預設 Flow Control（ATFCSM0），因此已停止輪詢，請重新連線後再試。';

  @override
  String get settingsManualCommandExtendedAddressingUnavailable =>
      '此 ELM327 路徑不提供延伸定址。';

  @override
  String get settingsManualCommandRawIsoTpModeUnavailable =>
      '此 ELM327 路徑不提供主機可見的 ISO-TP 重組。';

  @override
  String get settingsManualCommandCanPriorityUnavailable =>
      '此 ELM327 路徑不提供 CAN 優先權程式設計。';

  @override
  String get settingsManualCommandCanReceiveFilterUnavailable =>
      '此 ELM327 路徑不提供 CAN 接收過濾。';

  @override
  String get settingsManualCommandHeaderRestoreFailed =>
      '轉接器拒絕還原標頭（ATSH），無法歸屬回應，重連前拒絕後續指令。';

  @override
  String get manualCommandRefusedEmpty => '沒有輸入指令。';

  @override
  String get manualCommandRefusedMoreThanOneCommand =>
      '指令裡有換行或控制字元，這樣會一次送出多個指令。轉接器以換行分隔指令，所以第二個指令不會經過這裡的任何檢查 —— 包括禁止清除故障碼的那一項。請一次只輸入一個指令。';

  @override
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  ) {
    return '手動指令只接受查詢，不接受會改變轉接器設定的指令。「$command」會改動轉接器狀態，而 App 對轉接器的認知不會跟著更新 —— 接下來的讀數可能來自另一個控制器，而畫面上看不出來。\n可用的查詢：$allowed。';
  }

  @override
  String get manualCommandRefusedClearHasItsOwnButton =>
      '清除故障碼請用故障碼畫面的「清除」按鈕。從這裡送出會跳過確認、覆蓋率檢查與回應驗證，而且只會清到目前選中的那一個控制器。';

  @override
  String manualCommandRefusedCharactersNoObdCommandHas(Object command) {
    return '指令「$command」含有 OBD 指令不會出現的字元。這裡只接受十六進位的服務碼與參數（例如 0100、03、2211A6），或 AT 開頭的轉接器查詢。';
  }

  @override
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed) {
    return '不認得的指令「$command」。這裡只接受唯讀查詢（Mode $allowed）與轉接器查詢指令。';
  }

  @override
  String commandFailureQueryHeaderRefused(Object header) {
    return '轉接器拒絕將這條要求對準到控制器 $header，因此它沒有送出。如果留在轉接器實際持有的位址上，回應會來自沒有人詢問的控制器。';
  }

  @override
  String commandFailureWholeVehicleHeaderRefused(Object address) {
    return '轉接器拒絕切換到 $address 這個位址，而向全車提出的問題必須從它送出。沒有它，回應就無法對應到送出它們的控制器，因此這個要求沒有送出。';
  }

  @override
  String commandFailureLegacyScanWouldBePartial(Object installed) {
    return '這輛車使用的舊式匯流排沒有能觸及每個控制器的標準位址，而轉接器目前指定在控制器 $installed。掃描只會涵蓋那一個控制器，卻會被當成全車結果呈現，因此沒有送出。請重新連線後再掃描一次。';
  }

  @override
  String get pidFormulaEmpty => '公式是空的。';

  @override
  String get pidFormulaEmptySubExpression => '公式有一段是空的 —— 運算子後面沒有東西，或括號裡沒有內容。';

  @override
  String get pidFormulaUnbalancedParentheses => '括號沒有配對：每一個 ( 都需要一個對應的 )。';

  @override
  String pidFormulaUnparsableTerm(String term) {
    return '「$term」不是數值、運算子，也不是這個編輯器認得的名稱。';
  }

  @override
  String get pidFormulaFunctionNestingTooDeep =>
      'ABS()、LOG10()、LOG() 與 SQRT() 巢狀太深，無法求值。請簡化公式。';

  @override
  String get pidFormulaParenthesisNestingTooDeep => '括號巢狀太深，無法求值。請簡化公式。';

  @override
  String get pidFormulaDivisionByZero => '公式除以零。';

  @override
  String get pidFormulaModuloByZero => '公式對零取餘數。';

  @override
  String pidFormulaLog10NonPositiveArgument(double argument) {
    return 'LOG10 的引數必須大於 0，這裡算出來的是 $argument。';
  }

  @override
  String pidFormulaLogNonPositiveArgument(double argument) {
    return 'LOG 的引數必須大於 0，這裡算出來的是 $argument。';
  }

  @override
  String pidFormulaSqrtNegativeArgument(double argument) {
    return 'SQRT 的引數必須大於或等於 0，這裡算出來的是 $argument。';
  }

  @override
  String get pidFormulaResultNotFinite => '這串運算沒有得出可用的數值，因此沒有讀數可顯示。';

  @override
  String pidFormulaByteBeyondResponse(String letter, int count) {
    return '公式參照位元組 $letter，但回應只有 $count 個位元組。';
  }

  @override
  String get pidFormulaBaroControllerUnknown =>
      '這裡無法使用 BARO，因為無法判斷指的是哪一個控制器的大氣壓力。';

  @override
  String get pidFormulaBaroTwoDefinitions =>
      '有兩個定義同時提供大氣壓力，數值可能是其中任何一個，因此無法採用。請移除其中一個測量大氣壓力的錶。';

  @override
  String get pidFormulaBaroNotYetMeasured => '尚未取得大氣壓力量測值，無法計算。';

  @override
  String get pidFormulaBaroMeasurementStale => '大氣壓力量測值已過期，無法計算。';

  @override
  String get pidFormulaBaroParenFormUnsupported =>
      'BARO() 是 Android 氣壓計／ECU 大氣壓（psi），這個方言沒有實作。要用快取的大氣壓力請寫不帶括號的 BARO。';

  @override
  String get pidFormulaInt16Unclaimed =>
      'INT16 尚未被這個方言認領：wiki 寫可代替 (A*255)+B，那不是 (A*256)+B。請把其中一個等式直接寫進公式。';

  @override
  String pidFormulaTimeWindowUnsupported(String term) {
    return '$term 是這個方言尚未實作的延遲、平均或 totalizer Torque 函式，因此無法在這裡求值。它不是 0，也不是 MIN 或 MAX。';
  }

  @override
  String pidFormulaDependencyControllerUnknown(String reference) {
    return '這裡無法解析 $reference，因為無法判斷那個 PID 屬於哪一個控制器。';
  }

  @override
  String pidFormulaDependencyTwoDefinitions(String key) {
    return '有兩個定義同時解讀 $key，數值可能是其中任何一個，因此無法採用。請讓其中一個改用不同的模式+PID。注意：推算數值需要的 PID（010B、010C、010D）本 App 一定會讀取，把面板上的錶移掉不會停止讀取它們。';
  }

  @override
  String pidFormulaDependencyNotYetMeasured(String key) {
    return '尚未取得相依 PID $key 的有效數值。';
  }

  @override
  String get pidFormulaUnidentified => '這個公式無法求值，而編輯器沒有更具體的原因可顯示。';

  @override
  String get pidRejectionMalformedModeAndPid =>
      '不是有效的模式+PID（只接受十六進位字元，且位元組須成對）。';

  @override
  String pidRejectionServiceNotReadOnly(String service, String services) {
    return '服務 $service 不是唯讀查詢，不能週期性發送到車上。只允許 $services（現值、凍結幀、車輛資訊、ReadDataByIdentifier）。';
  }

  @override
  String get pidRejectionFreezeFrameNeedsFrame =>
      '凍結幀查詢需要 PID 與幀編號兩個位元組，例如 020500（PID 05、第 0 幀）。';

  @override
  String get pidRejectionIdentifierNeedsTwoBytes =>
      'ReadDataByIdentifier 需要兩個位元組的識別碼，例如 221101。';

  @override
  String pidRejectionIdentifierWrongLength(String service, int bytes) {
    return '服務 $service 的查詢需要 $bytes 個位元組的識別碼。';
  }

  @override
  String get pidRejectionNameRequired => '請輸入名稱。';

  @override
  String pidRejectionInvalidHeader(String text) {
    return '「$text」不是有效的標頭（11-bit CAN 為 3 碼、舊協定為 6 碼、29-bit CAN 為 8 碼）。';
  }

  @override
  String get pidRejectionBoundsRequired => '請填寫量程的上下限。';

  @override
  String pidRejectionMinNotANumber(String text) {
    return '量程下限「$text」不是有效的數值。';
  }

  @override
  String pidRejectionMaxNotANumber(String text) {
    return '量程上限「$text」不是有效的數值。';
  }

  @override
  String get pidRejectionMinNotFinite => '量程下限必須是有限的數值。';

  @override
  String get pidRejectionMaxNotFinite => '量程上限必須是有限的數值。';

  @override
  String pidRejectionRedlineNotANumber(String text) {
    return '紅線起點「$text」不是有效的數值。';
  }

  @override
  String get pidRejectionRedlineNotFinite => '紅線起點必須是有限的數值。';

  @override
  String get pidRejectionMaxNotAboveMin => '量程上限必須大於下限。';

  @override
  String pidImportMalformedCsv(String detail) {
    return '這個檔案無法以 CSV 讀取：$detail';
  }

  @override
  String get pidImportNoRows => '檔案沒有任何資料列。';

  @override
  String pidImportDuplicateHeaderColumns(String columns) {
    return '標題列有重複的欄位名稱：$columns。無法判斷該用哪一欄，請先修正檔案。';
  }

  @override
  String pidImportMissingRequiredColumns(String columns, String required) {
    return '標題列缺少必要欄位：$columns。$required 都是必要的。';
  }

  @override
  String pidImportRowTooFewColumns(int line) {
    return '第 $line 行：欄位不足，至少需要名稱、簡稱、PID、公式。';
  }

  @override
  String pidImportRowInvalidModeAndPid(int line, String text) {
    return '第 $line 行：「$text」不是有效的模式+PID（只接受十六進位字元，且位元組須成對）。';
  }

  @override
  String pidImportRowEmptyEquation(int line) {
    return '第 $line 行：公式為空。';
  }

  @override
  String pidImportRowRejected(int line, String reason) {
    return '第 $line 行：$reason';
  }

  @override
  String pidImportRowRangeDefaulted(int line, double min, double max) {
    return '第 $line 行：量程留空，已套用預設 $min–$max。請確認這個刻度適合這個感測器。';
  }

  @override
  String get pidImportNothingImportable => '檔案裡有資料列，但沒有任何一列是 PID 定義。';

  @override
  String get dtcCategoryNoAnswer => '這個類別沒有回應。請重新掃描。';

  @override
  String get dtcCategoryError => '這個類別讀取失敗。完整錯誤保留在紀錄裡。';

  @override
  String get dtcCategoryDisconnected => '讀取這個類別時連線中斷。';

  @override
  String get dtcCategoryPending => '控制器已收到請求、仍在處理中。請稍候再掃描一次——這不是拒絕。';

  @override
  String get dtcCategoryUnattributed =>
      '有讀到故障碼，但回應標頭是關閉的，因此不知道是哪些控制器回答。這是部分結果，不是車輛正常。';

  @override
  String dtcCategorySilentControllers(int count, String controllers) {
    return '有 $count 個控制器沒有回應這次查詢（$controllers）。已回應的部分仍然有效，但不能當作全車結果。';
  }

  @override
  String dtcCategoryUnresolvedSources(int count, String addresses) {
    return '有 $count 筆回應無法判斷是哪個控制器送出的（$addresses）。已讀到的結果仍然有效，但不能當作全車結果。請重新掃描。';
  }

  @override
  String dtcCategoryPendingControllers(int count, int answered) {
    return '有 $count 個控制器還在處理這次查詢，$answered 個已回應。結果尚不完整，請稍候再掃描一次。';
  }

  @override
  String dtcCategoryRefusedControllers(int refused, int answered) {
    return '有 $refused 個控制器拒絕回答（$answered 個已回應）。這次掃描無法涵蓋全車，結果並不完整。';
  }

  @override
  String dtcCategoryUnrecognisedResponses(int count, int answered) {
    return '有 $count 筆回應無法辨識（$answered 個已回應）。其餘結果仍然有效，但這次掃描並不完整。';
  }

  @override
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  ) {
    return '$controller 回報有 $claimed 筆已確認故障碼，但這次掃描只讀到 $observed 筆。請以車輛儀表為準，並洽維修廠。';
  }

  @override
  String dtcCategoryMilLitNoCodes(String controller) {
    return '$controller 回報故障燈亮著，但沒有讀到它所屬的故障碼。請以車輛儀表為準，並洽維修廠。';
  }

  @override
  String dtcCategoryMilDisagreement(String controllers) {
    return '車輛自身狀態與讀到的故障碼不符（$controllers）。請以車輛儀表為準，並洽維修廠。';
  }

  @override
  String get connectPairedListFailed => '無法讀取已配對的藍牙清單。請確認藍牙已開啟後再試。';

  @override
  String get connectBleScanUnavailable => '藍牙目前無法使用。請稍後再搜尋。';

  @override
  String get connectBleScanBluez =>
      '找不到可用的 BlueZ／D-Bus 藍牙服務。請確認系統已安裝並啟動 bluetooth 服務後再試。';

  @override
  String get connectBleScanUnclassified => 'BLE 搜尋失敗。';

  @override
  String dtcClearNrcConditions(String controller) {
    return '$controller 拒絕清除，因為目前的車輛狀態不允許。多數控制器在引擎運轉時不會清除故障記憶。請將電門轉到 ON 但不要發動引擎，然後再試一次。';
  }

  @override
  String dtcClearNrcUnsupported(String controller) {
    return '$controller 不支援清除服務（Mode 04）。這輛車的故障碼可能要用原廠或專用診斷設備才能清除。';
  }

  @override
  String dtcClearNrcBusy(String controller) {
    return '$controller 目前忙碌中。請稍候再試一次。';
  }

  @override
  String dtcClearNrcSecurity(String controller) {
    return '$controller 要求先通過安全認證才允許清除，這需要原廠或專用診斷設備。';
  }

  @override
  String dtcClearNrcOther(String controller, String code) {
    return '$controller 拒絕清除（原因碼 $code）。請稍候再試一次。';
  }

  @override
  String dtcClearSilentControllers(int count, String controllers) {
    return '有 $count 個控制器沒有回應清除指令（$controllers）。已回應的控制器已清除，其餘可能仍有故障碼。請重新掃描，不要再送一次清除。';
  }

  @override
  String dtcClearUnresolvedSources(int count, String addresses) {
    return '掃描時有 $count 筆回應無法判斷是哪個控制器送出的（$addresses），因此無法確認清除指令會送到哪些控制器。請重新掃描；若該位址一直沒有再出現，請重新連線後再試。';
  }

  @override
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses) {
    return '清除指令的回應中有 $count 筆無法判斷來源的資料（$addresses）。不要再送一次清除。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String dtcClearNrcConditionsDoNotRepeat(String controller) {
    return '$controller 拒絕清除，因為目前的車輛狀態不允許。多數控制器在引擎運轉時不會清除故障記憶。請將電門轉到 ON 但不要發動引擎，再重新掃描確認哪些故障碼還在。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。';
  }

  @override
  String dtcClearNrcUnsupportedDoNotRepeat(String controller) {
    return '$controller 不支援清除服務（Mode 04）。這輛車的故障碼可能要用原廠或專用診斷設備才能清除。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String dtcClearNrcBusyDoNotRepeat(String controller) {
    return '$controller 目前忙碌中。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String dtcClearNrcSecurityDoNotRepeat(String controller) {
    return '$controller 要求先通過安全認證才允許清除，這需要原廠或專用診斷設備。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。';
  }

  @override
  String dtcClearNrcOtherDoNotRepeat(String controller, String code) {
    return '$controller 拒絕清除（原因碼 $code）。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String get sharePolicyDenied => '目前的連線或行車狀態不允許匯出。';

  @override
  String get shareSafetyChanged => '準備匯出期間狀態已改變，未開啟分享。';

  @override
  String get shareSizeLimit => '匯出檔超過 32 MiB 上限。';

  @override
  String get shareStagingBusy => '先前的分享檔仍在保留期內，請稍後再試。';

  @override
  String get shareCleanupRequired => '分享暫存區需要在重新啟動後檢查。';

  @override
  String get shareSpaceUnknown => '無法確認分享檔所需的可用空間。';

  @override
  String get shareNoSpace => '儲存空間不足，無法準備分享檔。';

  @override
  String get shareHandoffFailed => '檔案已準備完成，但系統分享介面無法開啟。';

  @override
  String get shareStorageFailure => '準備或記錄分享結果時發生儲存錯誤。';

  @override
  String shareTelemetrySubject(String sessionId) {
    return '本機 OBD 紀錄 $sessionId';
  }

  @override
  String shareRawTranscriptSubject(String stamp) {
    return 'Telltale 傳輸紀錄 $stamp';
  }

  @override
  String get shareRecoveredTranscriptSubject => 'Telltale 傳輸紀錄（上一次連線）';

  @override
  String get sharePidCsvSubject => 'Telltale 自訂 PID 定義';

  @override
  String get shareTorqueSubsetCsvSubject => 'Torque 相容 PID 定義';

  @override
  String get shareHumanReportCsvSubject => 'Telltale 人類可讀 PID 報表';

  @override
  String get transcriptExportUnidentified => '匯出失敗。';

  @override
  String get handshakeNoteUnexpected => '此步驟發生未預期的錯誤。完整錯誤保留在紀錄裡。';

  @override
  String pidFormulaUnsupportedConstruct(String term) {
    return '$term 是這個方言尚未實作的 Torque 函式，因此無法在這裡求值。';
  }

  @override
  String pidImportRowFormulaRejected(int line, String reason) {
    return '第 $line 行：$reason';
  }

  @override
  String get telemetryHistoryNeedsForeground => '請回到 App 後再操作';

  @override
  String get telemetrySessionPolicyChanged => '操作期間行車或連線狀態已改變';

  @override
  String get telemetrySessionInvalidId => '紀錄識別碼無效';

  @override
  String get telemetrySessionNotFound => '找不到這筆本機紀錄';

  @override
  String get telemetrySessionStorageFailed => '本機儲存作業失敗';

  @override
  String get telemetrySessionShareFailed => '無法準備或開啟分享';

  @override
  String get pidMutationPersistFailed => '自訂 PID 清單無法寫入。沒有任何變更。';

  @override
  String get powertrainAuthorizeYearOutOfRange => '該年式不在這個設定檔記載的年份範圍內。';

  @override
  String get connectionLayerTransport => '連線方式';

  @override
  String get connectionLayerProtocol => '協定';

  @override
  String get connectionLayerEcu => '控制器回應';

  @override
  String get connectionLayerEvidence => '證據';

  @override
  String get connectionLayerUnknown => '未知';

  @override
  String get connectionLayerNotObserved => '未觀察到';

  @override
  String get connectionLayerObserved => '已觀察';

  @override
  String get connectionLayerAnswered => '有回應';

  @override
  String get connectionLayerSoftware => '軟體';

  @override
  String get connectionLayerDemo => '內建模擬器';

  @override
  String get connectionLayerBle => '藍牙 LE';

  @override
  String get connectionLayerClassic => '藍牙 Classic';

  @override
  String get connectionLayerWifi => '無線網路';

  @override
  String connectionLayerRequestedObserved(String requested, String observed) {
    return '要求 $requested，實際 $observed';
  }

  @override
  String get connectionLayerKwpSubtypeUnknown => 'KWP，5-baud 與 fast 無法分辨';

  @override
  String get connectionFailureOpenSettings => '開啟系統設定。';

  @override
  String get connectionFailureTurnRadioOn => '請開啟藍牙。';

  @override
  String get connectionFailureCheckDistanceOrPower =>
      '適配器可能太遠或沒有供電。那是可能的原因，不是已確認的發現。';

  @override
  String get connectionFailureCheckIgnitionProtocolAdapter =>
      '請檢查電門、協定或適配器能力。沒有回應不能當成這輛車沒有 OBD。';

  @override
  String get connectionFailureRetryOrAuto => '請重試，或把協定設成 Auto。';

  @override
  String get connectionFailureKeepInvalidAndExport =>
      '這筆回應無效。維持無效並匯出有限診斷；它不是讀數。';

  @override
  String get settingsCatalogMarketCa => '加拿大（NRCan）';

  @override
  String get settingsCaPickerTitle => '加拿大官方車輛目錄';

  @override
  String settingsCaPickerScope(int firstYear, int lastYear) {
    return '僅 $firstYear–$lastYear 的加拿大油耗標示列。內燃機、電池電動與插電混合動力維持分開的資源類。相同廠牌／車名不是 EPA 或臺灣認證列。';
  }

  @override
  String get settingsCaMotorNotPower => '電機功率（kW）不是輪馬力，不會套用。';

  @override
  String get settingsCaClassIce => '內燃機';

  @override
  String get settingsCaClassBev => '電池電動';

  @override
  String get settingsCaClassPhev => '插電混合動力';

  @override
  String settingsCaWillApplyOnly(String fields) {
    return '只會套用 $fields。電機 kW、油耗、續航、CO2、VE、Cd、迎風面積、Crr 與傳動效率維持未解。';
  }

  @override
  String get serviceRecipesTitle => '診斷配方與主動測試';

  @override
  String get serviceRecipesSubtitle => '標準規範服務配方與非致動能力探索';

  @override
  String get serviceRecipesSafetyBannerTitle => '零實車候選（Zero Live Candidates）';

  @override
  String get serviceRecipesSafetyBannerBody =>
      '嚴禁實車雙向致動執行（合格實車數：0）。現有配方僅限模擬與基準測試。';

  @override
  String get serviceRecipesDiscoverySection => 'Mode 08 非致動能力探索';

  @override
  String get serviceRecipesDiscoveryDescription =>
      '僅透過 CAN 查詢標準基準 TID（\$00、\$20…），絕不發送致動指令探測。';

  @override
  String get serviceRecipesDiscoveryButton => '探索 Mode 08 支援項目';

  @override
  String get serviceRecipesDiscovering => '正在查詢支援項目…';

  @override
  String serviceRecipesDiscoverySuccess(String tids) {
    return 'ECU 支援 Mode 08。支援 TID：$tids';
  }

  @override
  String get serviceRecipesDiscoveryUnsupported => '此 ECU 不支援 Mode 08';

  @override
  String serviceRecipesDiscoveryUnknown(String reason) {
    return 'Mode 08 支援狀態未知：$reason';
  }

  @override
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks) {
    return '探索未完全完成（$reason）。未完成區塊：$blocks。未查到不代表不支援。';
  }

  @override
  String get serviceRecipesCatalogSection => '可用服務配方清單';

  @override
  String get serviceRecipesSimulationBadge => '模擬可用';

  @override
  String get serviceRecipesLiveBlockedBadge => '禁止實車（0 實車候選）';

  @override
  String serviceRecipesStandard(String standard) {
    return '標準規範：$standard';
  }

  @override
  String serviceRecipesEcuHeader(String header) {
    return '目標 ECU 標頭：$header';
  }

  @override
  String serviceRecipesHash(String hash) {
    return '標準 SHA-256：$hash';
  }

  @override
  String get serviceRecipesDetailTitle => '服務配方詳細資訊';

  @override
  String get serviceRecipesPreconditions => '安全前置條件';

  @override
  String get serviceRecipesRecovery => '控制權釋放／恢復指令';

  @override
  String get serviceRecipesClose => '關閉';

  @override
  String get serviceRecipesDiscoveryRequiresCan => '需要作用中的 OBD-II CAN 匯流排連線。';

  @override
  String serviceRecipesLoadError(String error) {
    return '載入服務配方時發生錯誤：$error';
  }

  @override
  String get serviceRecipesNoPreconditions => '無';

  @override
  String get settingsServiceRecipesEntry => '車行診斷配方與主動測試';

  @override
  String get settingsServiceRecipesDesc => '檢視工作站服務配方並安全探索 Mode 08 支援項目';

  @override
  String get mode08ReasonUnheaderedLimitation =>
      '來源歸因與覆蓋完整度未確認：無標頭回應無法建立跨區塊 ECU 身分';

  @override
  String mode08ReasonNoResponseWithEcu(
    String block,
    String ecu,
    String marker,
  ) {
    return '區塊 $block 來自 $ecu 無回應：$marker';
  }

  @override
  String mode08ReasonNoResponse(String block, String marker) {
    return '區塊 $block 無回應：$marker';
  }

  @override
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc) {
    return '區塊 $block 來自 $ecu 負回應 (NRC $nrc)';
  }

  @override
  String mode08ReasonNegative(String block, String nrc) {
    return '區塊 $block 負回應 (NRC $nrc)';
  }

  @override
  String mode08ReasonMalformedWithEcu(
    String block,
    String ecu,
    String details,
  ) {
    return '區塊 $block 來自 $ecu 格式錯誤：$details';
  }

  @override
  String mode08ReasonMalformed(String block, String details) {
    return '區塊 $block 格式錯誤：$details';
  }

  @override
  String mode08ReasonTimeout(String block) {
    return '區塊 $block 查詢逾時';
  }

  @override
  String get mode08ReasonBudgetExceeded => '在查詢所有區塊前已超出預算時間';

  @override
  String get mode08ReasonSessionDisconnected => '探索期間連線中斷或被取代';

  @override
  String mode08ReasonUnqueriedAnnounced(String blocks) {
    return 'ECU 宣告但未查詢的區塊：$blocks';
  }

  @override
  String get mode08ReasonRequiresCanBus => 'Mode 08 功能探索需要解析的 OBD-II CAN 匯流排';

  @override
  String get mode08ReasonUnexpectedExecution => '查詢支援 TID 時收到非預期的執行回應';

  @override
  String get pidDetailEmptyTitle => '選取 PID';

  @override
  String get pidDetailEmptyBody => '從清單中選取一個 PID 以檢視其定義與即時狀態。';

  @override
  String get pidDetailRangeLabel => '範圍';

  @override
  String get pidDetailPriorityLabel => '優先權';

  @override
  String pidDetailHeaderDefault(String header) {
    return '預設 ($header)';
  }

  @override
  String get dtcSystemOverview => '系統總覽';

  @override
  String get dtcPartialObservationBadge => '部分掃描';

  @override
  String get dtcPartialObservationBody => '此故障碼已讀取，但該類別在所有控制器間的掃描未完整完成。';

  @override
  String get dtcLinkedFreezeFrameTitle => '關聯凍結幀';

  @override
  String get dtcNoLinkedFreezeFrame => '這次掃描沒有可安全歸屬於此故障碼與控制器的凍結幀。';

  @override
  String get performanceGuideTitle => '起步加速測試指南';

  @override
  String get performanceGuideStep1 => '1. 選擇目標車速，然後準備計時';

  @override
  String get performanceGuideStep2 => '2. 將車輛完全停妥，等待畫面顯示已就緒';

  @override
  String get performanceGuideStep3 => '3. 開始加速；偵測到起步後會自動開始計時';

  @override
  String get performanceGuideStep4 => '4. 到達目標車速後即完成本次計時';

  @override
  String get performanceRecordingTrace => '加速中... 正在記錄速度點位';

  @override
  String get performanceNoAnalysisTitle => '沒有足夠的分析資料';

  @override
  String get performanceNoAnalysisBody => '本次計時在取得足夠的車速樣本前已中止，因此無法產生速度軌跡或分段成績。';

  @override
  String get connectActivityReconnectingAutomatically => '轉接器停止回應，正在自動重新連線…';

  @override
  String get connectActivityWaitingForAdapter => '藍牙連線中斷，正在等轉接器回來…';

  @override
  String backgroundMonitoringTitle(String duration) {
    return '背景監看 $duration';
  }

  @override
  String backgroundMonitoringReadings(int readings, String seconds) {
    return '讀到 $readings 筆 · 最長間隔 $seconds 秒';
  }

  @override
  String backgroundMonitoringLinks(int drops, int returns) {
    return '藍牙斷線 $drops 次 · 重新連上 $returns 次';
  }

  @override
  String backgroundMonitoringNoVehicleData(int minutes) {
    return '車輛連續 $minutes 分鐘沒有回傳資料，已停止讀取。';
  }

  @override
  String get backgroundMonitoringNotRestored => '連線已結束，沒有重新連上。';

  @override
  String get ecuStudioRomExportFilesHeading => '本 App 內的匯出檔';

  @override
  String get ecuStudioRomExportFilesNotice =>
      '匯出檔會一直留在本 App 的私人儲存空間，直到你將它刪除。「儲存副本」會把一個檔案交給你在系統對話框中選擇的位置。編輯後的 ROM 映像檔是你的私人資料：若存到雲端資料夾，該副本就會離開這支手機。';

  @override
  String get ecuStudioLoggerExportFilesHeading => '本 App 內的匯出紀錄';

  @override
  String get ecuStudioLoggerExportFilesNotice =>
      '匯出的紀錄會一直留在本 App 的私人儲存空間，直到你將它刪除。「儲存副本」會把一個 CSV 檔交給你在系統對話框中選擇的位置，內容是紀錄的數值，以及你選擇加入時的 ECU ID。若存到雲端資料夾，該副本就會離開這支手機。';

  @override
  String get ecuStudioExportFilesLoading => '正在讀取匯出檔清單。';

  @override
  String get ecuStudioExportFilesListFailed => '無法讀取匯出檔清單。';

  @override
  String get ecuStudioExportFilesEmpty => '本 App 內沒有儲存任何匯出檔。';

  @override
  String ecuStudioExportFilesMore(int shown, int total) {
    return '顯示最新的 $shown 個檔案，共 $total 個。';
  }

  @override
  String ecuStudioExportFileSize(int count) {
    return '大小（位元組）：$count';
  }

  @override
  String get ecuStudioExportFileSaveCopy => '儲存副本';

  @override
  String ecuStudioExportFileSaveCopyOf(String name) {
    return '儲存 $name 的副本';
  }

  @override
  String get ecuStudioExportFileDelete => '刪除';

  @override
  String ecuStudioExportFileDeleteOf(String name) {
    return '從本 App 刪除 $name';
  }

  @override
  String get ecuStudioExportDeleteTitle => '要從本 App 刪除嗎？';

  @override
  String ecuStudioExportDeleteBody(String name) {
    return '$name 將從本 App 的儲存空間移除。你另存到其他位置的副本不受影響。此動作無法復原。';
  }

  @override
  String get ecuStudioExportDeleteCancel => '取消';

  @override
  String get ecuStudioExportDeleteConfirm => '刪除';

  @override
  String ecuStudioExportCopySaved(String name) {
    return '已將 $name 的副本儲存到你選擇的位置。';
  }

  @override
  String ecuStudioExportCopyCancelled(String name) {
    return '未儲存 $name 的副本：對話框在選擇位置前就已關閉。';
  }

  @override
  String ecuStudioExportCopyFailed(String name) {
    return '無法儲存 $name 的副本。若對話框已建立檔案，該檔案可能是空的或不完整。';
  }

  @override
  String ecuStudioExportUnreadable(String name) {
    return '無法讀取 $name，因此沒有交出任何內容。';
  }

  @override
  String ecuStudioExportDeleted(String name) {
    return '已從本 App 刪除 $name。';
  }

  @override
  String ecuStudioExportDeleteFailed(String name) {
    return '無法刪除 $name，它仍在本 App 的儲存空間中。';
  }

  @override
  String get ecuStudioExportBusy => '未執行任何動作：有其他錄製、匯出或分享正在進行。請等它完成後再試。';

  @override
  String ecuStudioExportMissing(String name) {
    return '$name 已不在本 App 的儲存空間中。';
  }

  @override
  String get ecuStudioRigAdapter => '模擬轉接器 (測試版)';

  @override
  String get ecuStudioRigCandidate => '模擬 OpenPort (網路)';

  @override
  String get ecuStudioOfflineToolsNotice =>
      '連接轉接器需要支援 USB 主機模式的 Android 手機。您可以離線使用 ROM 工作區和模擬器。';

  @override
  String get ecuStudioReadCurrentIdentity => '請在 ECU 工作室讀取目前連線的 ECU 識別資料。';

  @override
  String get ecuStudioSimApplyRecipe => '套用模擬復原程序';

  @override
  String get ecuStudioSimRecipeApplied => '模擬復原程序已還原模型的原始內容，並恢復正常模式。';

  @override
  String get ecuStudioSimModelUnavailable => '無法讀取中斷時儲存的模型狀態，結果仍不明。';

  @override
  String get ecuStudioSimRecipeFailed => '模擬復原程序未能完成，仍需復原。';

  @override
  String get ecuStudioLoggerRigFiles =>
      '檔名以 ssm-log-simulated-rig-network- 開頭的檔案，內含測試版本中網路模擬器的資料。';

  @override
  String get ecuStudioSimOperationBackup => '模擬備份';

  @override
  String get ecuStudioSimOperationProgram => '模擬寫入';

  @override
  String get ecuStudioSimRequirementsTrusted => '需求符合已審閱的雜湊值';

  @override
  String get ecuStudioSimStableContext => '預檢期間連線與應用程式皆維持作用中';

  @override
  String get ecuStudioSimRecoverJournal => '復原遺失的模擬紀錄';

  @override
  String get ecuStudioSimRecoveryResolved => '已記錄模擬復原結果';

  @override
  String get ecuStudioHubTemporarilyRefused =>
      '識別資料讀取暫時被拒絕，因為先前請求的回應可能仍會到達。請稍候再試。';

  @override
  String get ecuStudioLoggerStopEcuChangedDuringRun =>
      '紀錄期間，ECU 在確認時回報了不同的 ECU ID 或不同的支援參數。紀錄已停止，之後未再讀取任何資料。請重新連線至 ECU。';

  @override
  String get ecuStudioHubSupportUnknown => '車輛沒有回報它支援哪些識別欄位，因此這份識別資料不完整。';

  @override
  String get ecuStudioHubFieldNotRequested => '未請求';

  @override
  String get ecuStudioHubFieldNotRead => '未讀取：讀取在此欄位之前已停止';

  @override
  String get ecuStudioHubUncertainReply =>
      '讀取識別資料時，有些回覆無法對應到觸發它的請求，因此這份識別資料不完整，也無法確認 VIN。請等幾秒再重新讀取。';

  @override
  String get ecuStudioSimStopReasonPreflightBlocked => '模擬事前檢查有項目未通過，因此無法開始。';

  @override
  String get ecuStudioSimStopReasonConsentDenied => '使用者未同意執行這次模擬。';

  @override
  String get ecuStudioSimStopReasonCancelledByOperator => '這次模擬已取消。';

  @override
  String get ecuStudioSimStopReasonAuthorizationInvalid => '這次模擬的操作授權已失效。';

  @override
  String get ecuStudioSimStopReasonConnectionGenerationChanged =>
      '模擬連線在事前檢查後已變更。';

  @override
  String get ecuStudioSimStopReasonLifecycleEpochChanged =>
      '模擬事前檢查後，應用程式的執行狀態已變更。';

  @override
  String get ecuStudioSimStopReasonLinkOwnershipLost => '模擬器已無法獨占連線。';

  @override
  String get ecuStudioSimStopReasonSupplyStale => '模擬供電電壓讀值的時間不在有效範圍內。';

  @override
  String get ecuStudioSimStopReasonSupplyOutOfRange => '模擬供電電壓讀值超出允許範圍。';

  @override
  String get ecuStudioSimStopReasonSupplyNotMeasured => '模擬器沒有可用的供電電壓量測值。';

  @override
  String get ecuStudioSimStopReasonStationaryObservationStale =>
      '目前無法確認模擬車輛是否靜止。';

  @override
  String get ecuStudioSimStopReasonIdentityChanged => '模擬 ECU 的識別資料與事前檢查時不符。';

  @override
  String get ecuStudioSimStopReasonIdentityNotObserved => '無法讀取模擬 ECU 的識別資料。';

  @override
  String get ecuStudioSimStopReasonReadFailed => '模擬器無法讀取指定的記憶體區塊。';

  @override
  String get ecuStudioSimStopReasonBackupMismatch => '模擬記憶體的讀取結果與備份不符。';

  @override
  String get ecuStudioSimStopReasonBackupNotRepeatable => '模擬器無法確認兩次備份讀取的內容一致。';

  @override
  String get ecuStudioSimStopReasonBackupIncomplete => '模擬器未能完整讀取核對備份所需的資料。';

  @override
  String get ecuStudioSimStopReasonDispatchNotSent => '模擬器未送出最後一個請求。';

  @override
  String get ecuStudioSimStopReasonDispatchUncertain => '模擬器無法確認最後一個請求是否生效。';

  @override
  String get ecuStudioSimStopReasonDispatchRefusedByEcu => '模擬 ECU 拒絕了最後一個請求。';

  @override
  String get ecuStudioSimStopReasonVerifyMismatch => '驗證結果顯示資料與模擬映像檔不符。';

  @override
  String get ecuStudioSimStopReasonVerifyNotObserved => '模擬器未取得可用的驗證結果。';

  @override
  String get ecuStudioSimStopReasonPostObservationFailed => '無法確認模擬 ECU 的最終狀態。';

  @override
  String get ecuStudioSimStopReasonPostIdentityMismatch =>
      '最後檢查未能確認模擬 ECU 的身分、模式與校正資料皆符合預期。';

  @override
  String get ecuStudioSimStopReasonJournalFailure => '模擬器無法儲存工作階段紀錄。';

  @override
  String get ecuStudioSimStopReasonRestoredFromJournal => '重新啟動後，模擬工作階段僅能用於觀察。';

  @override
  String get ecuStudioSimStopReasonObservedAfterInterruption =>
      '模擬器已在中斷後嘗試觀察模型狀態。';

  @override
  String ecuStudioSimStopNextPreflight(String reason) {
    return '$reason請重新執行事前檢查。';
  }

  @override
  String ecuStudioSimStopNextObserve(String reason) {
    return '$reason請觀察模擬 ECU，查看目前狀態。';
  }

  @override
  String ecuStudioSimStopNextReview(String reason) {
    return '$reason請查看模擬結果與紀錄，瞭解復原詳情。';
  }

  @override
  String get ecuStudioSimVehicleStationarityUnconfirmed => '目前無法確認模擬車輛是否靜止。';

  @override
  String get ecuStudioSimArchiveHistory => '封存模擬紀錄並重新開始';

  @override
  String get ecuStudioSimArchiveConfirmation =>
      '要結束這個結果尚未確定的模擬工作階段嗎？模擬器會將紀錄與現有檢查點封存在此裝置上以日期命名的資料夾中，然後建立新的紀錄。';

  @override
  String get ecuStudioSimArchiveFailed => '無法確認封存是否完成。請從紀錄重新啟動模擬器，檢查已儲存的紀錄。';

  @override
  String get ecuStudioRomHashCopyFailed => '無法複製雜湊值。';

  @override
  String ecuStudioExportCopyRefused(String name) {
    return '未儲存 $name 的副本：你選擇的位置不接受這個檔案。';
  }

  @override
  String ecuStudioExportCopyExists(String name) {
    return '未儲存 $name 的副本：你選擇的文件已有內容，本 App 不會覆寫任何文件。請重新儲存並使用新的名稱。';
  }

  @override
  String get ecuStudioExportSaveCopyUnavailable =>
      '這個版本在這台電腦上無法把副本儲存到 App 之外。檔案會留在 App 的儲存空間，直到你將它刪除。';

  @override
  String get ecuStudioRomPickIncomplete => '系統無法交出所有選擇的檔案，因此沒有使用其中任何一個。';

  @override
  String get ecuStudioRomLengthMismatch => '讀到的位元組數與系統回報的檔案大小不符，因此沒有使用這個檔案。';

  @override
  String get ecuStudioRomSaveFailedStale =>
      '未寫入任何內容：顯示摘要後編輯內容已有變動。請檢視變更後再匯出一次。';

  @override
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes) {
    return '已變更的儲存格：至少 $cells 個（清單只列到這裡），分布於 $tables 個表格。與已開啟檔案不同的位元組：$bytes 個。';
  }

  @override
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes) {
    return '變更內容：至少 $cells 個表格儲存格（清單只列到這裡）；與已開啟檔案相比有 $bytes 個位元組不同。';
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
    return '第 $rowFirst 至 $rowLast 列（共 $rows 列），第 $columnFirst 至 $columnLast 欄（共 $columns 欄）。';
  }

  @override
  String get ecuStudioRomGridPreviousRows => '前面的列';

  @override
  String get ecuStudioRomGridNextRows => '後面的列';

  @override
  String get ecuStudioRomGridPreviousColumns => '前面的欄';

  @override
  String get ecuStudioRomGridNextColumns => '後面的欄';

  @override
  String ecuStudioExportCopyHandedOver(String name) {
    return '已將 $name 交給你選擇的位置。本 App 無法在那裡讀回確認；若是雲端資料夾，可能仍在上傳中。';
  }

  @override
  String ecuStudioExportCopyReadBack(String name) {
    return '已將 $name 寫入你選擇的位置，並讀回確認內容相同。若是雲端資料夾，可能仍在上傳中。';
  }

  @override
  String ecuStudioExportCopyLeftBehind(String name) {
    return '未儲存 $name 的副本。你選擇的文件可能仍留在該位置，內容是空的或只有不完整的副本。';
  }

  @override
  String ecuStudioExportDamaged(String name) {
    return '$name 已與匯出時記錄的內容不符，因此沒有交出任何內容。';
  }

  @override
  String ecuStudioExportPairDeleted(String name) {
    return '已從本 App 刪除 $name 及同一匯出的另一個檔案。';
  }

  @override
  String ecuStudioExportDeletePairBody(String name, String partner) {
    return '此匯出的兩個檔案 $name 與 $partner 將從本 App 的儲存空間移除。你另存到其他位置的副本不受影響。此動作無法復原。';
  }

  @override
  String get ecuStudioExportFilesWithheld =>
      '此資料夾中有些項目未列出：它們不屬於本 App 能確認的完整匯出，已原樣保留。';

  @override
  String get ecuStudioExportSaveCopyInDocuments =>
      '這台電腦不提供「儲存副本」：你的匯出檔案已在「文件」資料夾的 ecu_studio 中，請直接從那裡複製。';

  @override
  String get ecuStudioRomSaveFailedWithdrawn => '未保留任何內容：寫入匯出檔案時，ECU 工作室已被關閉。';

  @override
  String get ecuStudioSimJournalFolderMissing => '模擬紀錄資料夾遺失。請還原資料夾，再從紀錄重新啟動。';

  @override
  String get ecuStudioSimJournalFileMissing => '模擬紀錄檔遺失。請先復原紀錄。';

  @override
  String get ecuStudioSimJournalReadFailed => '無法讀取模擬紀錄。請檢查儲存空間，再從紀錄重新啟動。';

  @override
  String get ecuStudioSimCounterScope => '模擬器啟動或重設後的模型計數';

  @override
  String ecuStudioSimBackendAttempts(int count) {
    return '模擬後端嘗試次數：$count';
  }

  @override
  String ecuStudioSimBackendMutatingAttempts(int count) {
    return '模擬後端嘗試變更狀態的次數：$count';
  }

  @override
  String ecuStudioSimSessionMutatingCalls(int count) {
    return '模擬工作階段發出的狀態變更呼叫次數：$count';
  }

  @override
  String get ecuStudioAccessTitle => 'ECU 工作室 (實驗功能)';

  @override
  String get ecuStudioAccessConsent =>
      'ECU 工作室是實驗功能，尚未以實體轉接器或 ECU 驗證。車輛連線僅供讀取，本 App 未提供 ECU 程式寫入功能。';

  @override
  String get ecuStudioAccessEnable => '啟用唯讀存取';

  @override
  String get ecuStudioAccessSaveFailed => '無法儲存設定。重新開啟 App 後請再次確認。';

  @override
  String get ecuStudioAccessOpen => '開啟 ECU 工作室';

  @override
  String get ecuStudioAccessDisabled => 'ECU 工作室已關閉。可在設定的實驗功能中啟用。';

  @override
  String get ecuStudioHubNotice =>
      '請停妥車輛後再操作。本實驗功能僅供讀取車輛資料，無法寫入 ECU。工作室沒有車速讀值，不會依車速鎖定操作。';

  @override
  String get ecuStudioHubAdapter => 'USB 轉接器';

  @override
  String get ecuStudioHubConfig => '僅支援 ISO 15765，11 位元 CAN，500 kbit/s。';

  @override
  String get ecuStudioHubBackground => 'Android 可能會終止背景工作階段。關閉 ECU 工作室即會釋放轉接器。';

  @override
  String get ecuStudioHubIdle => '尚無轉接器工作階段';

  @override
  String get ecuStudioHubListing => '正在尋找 USB 轉接器';

  @override
  String get ecuStudioHubCandidates => '選擇已接上的裝置';

  @override
  String get ecuStudioHubEmpty => '找不到 OpenPort 裝置。請檢查 USB 線。';

  @override
  String get ecuStudioHubRequesting => '等候 USB 存取權限';

  @override
  String get ecuStudioHubOpening => '正在連線並辨識轉接器';

  @override
  String get ecuStudioHubIdentified => '已辨識轉接器';

  @override
  String get ecuStudioHubOpeningChannel => '正在開啟 CAN 通道';

  @override
  String get ecuStudioHubChannelOpen => 'CAN 通道已開啟';

  @override
  String get ecuStudioHubClosed => '轉接器工作階段已關閉';

  @override
  String get ecuStudioHubList => '尋找 USB 裝置';

  @override
  String ecuStudioHubSelect(String device) {
    return '要求存取 $device';
  }

  @override
  String get ecuStudioHubOpenChannel => '開啟 CAN 通道';

  @override
  String get ecuStudioHubClose => '關閉工作階段';

  @override
  String ecuStudioHubFirmware(String version) {
    return '轉接器韌體 $version';
  }

  @override
  String get ecuStudioHubMeasure => '讀取轉接器第 16 腳位';

  @override
  String get ecuStudioHubPinUnknown => '尚無轉接器第 16 腳位讀值。';

  @override
  String get ecuStudioHubNoHost => '無法使用 USB 主機模式。請使用支援此模式的 Android 手機或平板。';

  @override
  String get ecuStudioHubDetached => '轉接器已拔除。請重新接上後再尋找裝置。';

  @override
  String get ecuStudioHubChanged => 'USB 裝置已變更。請重新尋找並選取裝置。';

  @override
  String get ecuStudioHubWrongDevice => '不支援此裝置。請選擇 OpenPort 2.0。';

  @override
  String get ecuStudioHubBootloader => '轉接器處於開機載入模式。請以一般模式重新連接。';

  @override
  String get ecuStudioHubStorage => '轉接器處於儲存模式。請取出 microSD 卡後重新連接。';

  @override
  String get ecuStudioHubInterface => '缺少 USB 資料介面。請選擇一般模式的 OpenPort。';

  @override
  String get ecuStudioHubEndpoints => 'USB 端點不符。請選擇相容的 OpenPort。';

  @override
  String get ecuStudioHubDenied => 'USB 權限未獲准。請重新選取裝置以要求存取。';

  @override
  String get ecuStudioHubRevoked => 'USB 權限已撤銷。請重新要求存取。';

  @override
  String get ecuStudioHubGrant => '尚未取得 USB 權限。請選取裝置以要求存取。';

  @override
  String get ecuStudioHubBusy => '轉接器忙碌中。請等候目前的 USB 操作完成。';

  @override
  String get ecuStudioHubTimeout => 'USB 要求逾時。請檢查轉接器連接狀態。';

  @override
  String get ecuStudioHubIo => 'USB 通訊失敗。請先檢查線材再建立新的工作階段。';

  @override
  String get ecuStudioHubAdapterFault => '轉接器未能完成指令。請檢查連接狀態與模式。';

  @override
  String get ecuStudioHubUnknownWrite => '指令可能已送出。請先檢查轉接器再建立新的工作階段。';

  @override
  String get ecuStudioHubElm => 'ELM 已連線。請先中斷 ELM 連線再使用 OpenPort。';

  @override
  String get ecuStudioHubOwner => '已在本機關閉工作階段。';

  @override
  String get ecuStudioHubIdentity => 'ECU 識別資料';

  @override
  String get ecuStudioHubReadIdentity => '讀取 ECU 識別資料';

  @override
  String get ecuStudioHubNotRead => '尚未讀取識別資料。';

  @override
  String get ecuStudioHubReadingIdentity => '正在讀取 ECU 識別資料';

  @override
  String get ecuStudioHubInterrupted => '識別資料讀取中斷。請檢查轉接器連接狀態。';

  @override
  String get ecuStudioHubProfilesFailed => '無法載入內建設定檔。請重新開啟 ECU 工作室後再檢查。';

  @override
  String ecuStudioHubResponder(String address) {
    return '回應的 ECU 位址 $address';
  }

  @override
  String get ecuStudioHubVin => '車身號碼 (VIN)';

  @override
  String get ecuStudioHubCal => '校正 ID';

  @override
  String get ecuStudioHubCvns => '校正驗證碼 (CVN)';

  @override
  String get ecuStudioHubName => 'ECU 名稱';

  @override
  String get ecuStudioHubShowVin => '顯示完整車身號碼';

  @override
  String get ecuStudioHubHideVin => '隱藏車身號碼';

  @override
  String ecuStudioHubRaw(String field) {
    return '顯示$field的原始位元組';
  }

  @override
  String get ecuStudioHubOk => '已收到數值';

  @override
  String get ecuStudioHubAbsent => '未回報數值';

  @override
  String get ecuStudioHubUnsupported => '此 ECU 不支援';

  @override
  String get ecuStudioHubMalformed => '回應格式異常';

  @override
  String get ecuStudioHubNegative => 'ECU 回覆否定回應';

  @override
  String get ecuStudioHubSingle => '僅回報一組車身號碼';

  @override
  String get ecuStudioHubConflict => '各 ECU 回報的車身號碼不一致';

  @override
  String get ecuStudioHubProfile => 'ECU 設定檔';

  @override
  String get ecuStudioHubProfileUnknown => '設定檔未知';

  @override
  String get ecuStudioHubCandidate => '候選設定檔。下列項目仍待確認：';

  @override
  String get ecuStudioHubAmbiguous => '符合多個設定檔';

  @override
  String get ecuStudioHubExact => '設定檔完全相符';

  @override
  String get ecuStudioHubHardware => '硬體零件編號';

  @override
  String get ecuStudioHubMarket => '車輛銷售市場';

  @override
  String get ecuStudioHubYear => '車輛年式';

  @override
  String get ecuStudioHubTransmission => '變速箱型式';

  @override
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified) {
    return '證據項目：已確認 $confirmed 項，推論 $inferred 項，未驗證 $unverified 項。';
  }

  @override
  String get ecuStudioHubSynthetic => '模擬 ECU 設定檔';

  @override
  String get ecuStudioHubOperations => '操作資格';

  @override
  String get ecuStudioHubAllowed => '設定檔規則允許';

  @override
  String get ecuStudioHubBlocked => '設定檔規則封鎖';

  @override
  String get ecuStudioHubGenericRead => '通用 OBD 讀取';

  @override
  String get ecuStudioHubEnhanced => '進階資料紀錄';

  @override
  String get ecuStudioHubBackup => 'ECU 韌體備份';

  @override
  String get ecuStudioHubEdit => '離線 ROM 編輯';

  @override
  String get ecuStudioHubBench => '測試台 ECU 程式寫入';

  @override
  String get ecuStudioHubLive => '實車 ECU 程式寫入';

  @override
  String get ecuStudioHubNeedIdentity => '需要實車識別資料。';

  @override
  String get ecuStudioHubNotLive => '識別資料並非來自實車。';

  @override
  String get ecuStudioHubNeedProfile => '尚未辨識出 ECU 設定檔。';

  @override
  String get ecuStudioHubNeedExact => '目前僅有候選設定檔。';

  @override
  String get ecuStudioHubRevokedProfile => '此設定檔已撤銷。';

  @override
  String get ecuStudioHubNotGranted => '此設定檔未授權這項操作。';

  @override
  String get ecuStudioHubLowTier => '證據未達所需的驗證等級。';

  @override
  String get ecuStudioHubFixtureOnly => '模擬設定檔無法授權實車操作。';

  @override
  String get ecuStudioHubTools => '工作室工具';

  @override
  String get ecuStudioHubRomTool => '離線 ROM 工作區';

  @override
  String get ecuStudioHubLoggerTool => '診斷紀錄器';

  @override
  String get ecuStudioHubSimTool => '模擬 ECU，不會透過轉接器傳輸';

  @override
  String get ecuStudioHubIdentifyFailed => '無法辨識轉接器。請以一般模式重新連接。';

  @override
  String get ecuStudioHubDemo => '示範識別資料 (模擬)';

  @override
  String get ecuStudioHubReplay => '來自回放的識別資料';

  @override
  String get ecuStudioHubImported => '匯入的識別資料';

  @override
  String get ecuStudioHubOtherIdentity => '此設定檔比對結果屬於另一組識別資料。';

  @override
  String get ecuStudioHubOldProfile => '此設定檔版本已非現行版本。';

  @override
  String get ecuStudioHubMissingCal => '預期的 ECU 未回報相符的校正 ID。';

  @override
  String get ecuStudioHubNone => '沒有已知位址的 ECU 回報有效車身號碼';

  @override
  String ecuStudioHubReading(int mv, String date, String time) {
    return '轉接器第 16 腳位於 $date $time 測得 $mv mV。';
  }

  @override
  String ecuStudioHubObservedAge(int seconds) {
    return '$seconds 秒前測得';
  }

  @override
  String get ecuStudioHubNoRaw => '未保留原始位元組。';

  @override
  String get ecuStudioHubPermissionPrompt => '已有 USB 權限要求。請回應 Android 的權限提示。';

  @override
  String get ecuStudioHubPermissionFailed => 'Android 無法要求 USB 存取權限。請重新選取裝置。';

  @override
  String get ecuStudioHubAlreadyOpen => '轉接器已有連線。請先關閉目前的工作階段。';

  @override
  String get ecuStudioHubReleasing => '上一個工作階段正在釋放 USB 介面。請等候作業完成。';

  @override
  String get ecuStudioHubEvents => '無法接收 USB 事件。請重新開啟 ECU 工作室。';

  @override
  String get ecuStudioHubOpenFailed => '無法開啟 USB 裝置。請重新連接裝置。';

  @override
  String get ecuStudioHubClaimFailed => '無法取得 USB 介面。請關閉正在使用轉接器的 App。';

  @override
  String get ecuStudioHubCancelled => '開啟 USB 裝置的作業已取消。請重新選取裝置。';

  @override
  String get ecuStudioHubPlatform => 'Android USB 服務發生錯誤。請重新啟動 App。';

  @override
  String get ecuStudioHubUsbReply => 'USB 服務傳回無法辨識的回覆。請重新啟動 App。';

  @override
  String get ecuStudioHubNotSent => 'USB 指令未送出。請檢查轉接器連接狀態。';

  @override
  String get ecuStudioHubRejected => '轉接器拒絕指令。請檢查運作模式。';

  @override
  String get ecuStudioHubAdapterReply => '轉接器回覆與預期不符。請檢查運作模式。';

  @override
  String get ecuStudioHubSyncLost => '轉接器資料串流失去同步。請重新連接轉接器。';

  @override
  String get ecuStudioHubStageChanged => '此指令不適用於工作階段目前的階段。請建立新的工作階段。';

  @override
  String get ecuStudioHubProfileNotTrusted => '此設定檔版本尚未獲准用於實車。';

  @override
  String get ecuStudioRomTitle => 'ROM 工作區';

  @override
  String get ecuStudioRomIntro => '此畫面的所有功能都只處理本機上的檔案，不會傳送任何資料到車輛、轉接器或網路。';

  @override
  String get ecuStudioRomFileSection => 'ROM 檔案';

  @override
  String get ecuStudioRomFileEmptyTitle => '尚未開啟 ROM 檔案';

  @override
  String get ecuStudioRomFileEmptyBody =>
      '開啟你自己擁有的 ROM 檔案即可檢視其中的表格。檔案會讀入記憶體，不會上傳。在 Android 上，選擇檔案時會在本 App 的快取中產生一份暫存副本；App 用完該檔案後會立即刪除這份副本。';

  @override
  String get ecuStudioRomOpenFile => '開啟 ROM 檔案';

  @override
  String get ecuStudioRomOpenAnotherFile => '開啟其他 ROM 檔案';

  @override
  String get ecuStudioRomFileNameLabel => '檔案名稱';

  @override
  String get ecuStudioRomFileLengthLabel => '長度（位元組）';

  @override
  String get ecuStudioRomHashLabel => '內容雜湊值（SHA-256）';

  @override
  String get ecuStudioRomCopyHash => '複製完整雜湊值';

  @override
  String get ecuStudioRomHashCopied => '已複製雜湊值。';

  @override
  String get ecuStudioRomProvenanceImported =>
      '匯入的檔案。其中哪些位元組確實是從 ECU 讀出的，目前無從得知。';

  @override
  String ecuStudioRomProvenanceManifest(int read, int total) {
    return '資訊清單記載 $total 個位元組中有 $read 個是從 ECU 讀出的。本 App 無法查證這項記載。';
  }

  @override
  String get ecuStudioRomOriginDesktopImport => '資訊清單記載的來源：由桌面工具匯入。';

  @override
  String get ecuStudioRomOriginEcuReadback => '資訊清單記載的來源：從 ECU 讀回。';

  @override
  String get ecuStudioRomOriginSynthetic => '資訊清單記載的來源：合成的測試資料，並非來自車輛。';

  @override
  String get ecuStudioRomOriginEditedExport => '資訊清單記載的來源：由另一個映像檔編輯後匯出。';

  @override
  String get ecuStudioRomOpenManifest => '開啟備份資訊清單';

  @override
  String get ecuStudioRomRemoveManifest => '移除資訊清單';

  @override
  String get ecuStudioRomManifestFileLabel => '資訊清單檔案';

  @override
  String get ecuStudioRomManifestNone => '尚未為此檔案開啟資訊清單。';

  @override
  String get ecuStudioRomManifestValidated =>
      '資訊清單與此檔案相符：長度相同、雜湊值相同，且其宣告的填充位元組確實存在。';

  @override
  String get ecuStudioRomManifestLengthMismatch => '資訊清單描述的檔案長度與此檔案不同。';

  @override
  String get ecuStudioRomManifestShaMismatch => '資訊清單描述的是不同的內容：其雜湊值與此檔案不同。';

  @override
  String get ecuStudioRomManifestFillMismatch => '資訊清單宣告了一段填充區域，但此檔案中並沒有。';

  @override
  String get ecuStudioRomImageEmpty => '檔案是空的。';

  @override
  String get ecuStudioRomImageOversize => '檔案超過此工作區可接受的 8 MiB。';

  @override
  String get ecuStudioRomImageNonByte => '檔案內容不是位元組序列。';

  @override
  String get ecuStudioRomPickerFailed => '無法開啟檔案選擇視窗。';

  @override
  String get ecuStudioRomReadFailed => '無法讀取檔案。';

  @override
  String get ecuStudioRomDuplicateFileName => '有兩個檔案的名稱相同。請將其中一個改名後再匯入。';

  @override
  String get ecuStudioRomManifestTooLarge => '資訊清單超過本 App 可接受的大小。';

  @override
  String get ecuStudioRomManifestNotJson => '這不是本 App 寫出的資訊清單：檔案不是 JSON 物件。';

  @override
  String get ecuStudioRomManifestUnknownKey => '資訊清單含有本 App 不認得的欄位。';

  @override
  String get ecuStudioRomManifestMissingKey => '資訊清單缺少必要欄位。';

  @override
  String get ecuStudioRomManifestWrongType => '資訊清單的某個欄位型別不正確。';

  @override
  String get ecuStudioRomManifestSchemaVersion => '資訊清單使用本 App 不支援的結構版本。';

  @override
  String get ecuStudioRomManifestUnknownValue => '資訊清單的某個欄位含有本 App 不認得的值。';

  @override
  String get ecuStudioRomManifestInvalidValue => '資訊清單的某個欄位含有無效的值。';

  @override
  String get ecuStudioRomManifestCoverage => '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。';

  @override
  String get ecuStudioRomManifestContradiction => '資訊清單的欄位彼此矛盾。';

  @override
  String ecuStudioRomDetailCode(String code) {
    return '原因代碼：$code';
  }

  @override
  String ecuStudioRomDetailField(String field) {
    return '有問題的欄位：$field';
  }

  @override
  String ecuStudioRomDetailFile(String file) {
    return '有問題的檔案：$file';
  }

  @override
  String ecuStudioRomDetailSubject(String subject) {
    return '此拒絕原因指出的項目：$subject';
  }

  @override
  String get ecuStudioRomProfileSection => 'ECU 設定檔';

  @override
  String get ecuStudioRomProfileIntro =>
      '請選擇此檔案所對應的 ECU。這項選擇是你的聲明；App 不會從檔案或檔名自動判斷。';

  @override
  String get ecuStudioRomChooseProfile => '選擇 ECU 設定檔';

  @override
  String get ecuStudioRomProfilePickerTitle => '此檔案對應哪一個 ECU？';

  @override
  String get ecuStudioRomProfileNoneOption => '不選擇設定檔';

  @override
  String ecuStudioRomProfileStatement(String id, int revision) {
    return '你的聲明：此檔案對應設定檔 $id，修訂版 $revision。';
  }

  @override
  String ecuStudioRomProfileRowDetail(String mcu, int size) {
    return '微控制器 $mcu，ROM 大小 $size 位元組';
  }

  @override
  String get ecuStudioRomProfilesLoading => '正在載入內建的 ECU 設定檔';

  @override
  String get ecuStudioRomProfilesEmpty => '此版本沒有內建任何 ECU 設定檔，因此表格僅供檢視。';

  @override
  String get ecuStudioRomProfilesError => '無法載入內建的 ECU 設定檔，因此無法選擇。';

  @override
  String get ecuStudioRomProfileSynthetic => '測試用的合成設定檔，並未描述任何真實的 ECU。';

  @override
  String ecuStudioRomProfileSizes(int expected, int actual) {
    return '設定檔中的 ROM 大小：$expected 位元組。此檔案長度：$actual 位元組。';
  }

  @override
  String get ecuStudioRomProfileCompatNone => '尚未選擇設定檔，因此表格僅供檢視。';

  @override
  String get ecuStudioRomProfileCompatMatch =>
      '檔案長度與設定檔的 ROM 大小相同。除此之外，並未以設定檔核對檔案的其他內容。';

  @override
  String get ecuStudioRomProfileCompatMismatch =>
      '檔案長度與設定檔的 ROM 大小不同，因此表格僅供檢視。';

  @override
  String get ecuStudioRomTierSynthetic => '此設定檔的依據：合成的測試資料，背後沒有真實的 ECU。';

  @override
  String get ecuStudioRomTierNeedsSource => '此設定檔的依據：尚無經審閱的來源。';

  @override
  String get ecuStudioRomTierNeedsBench => '此設定檔的依據：來源已經審閱，但尚未在測試台上驗證。';

  @override
  String get ecuStudioRomTierBench => '此設定檔的依據：已在測試台上驗證，尚未在車輛上驗證。';

  @override
  String get ecuStudioRomTierVehicle => '此設定檔的依據：已在車輛上驗證。';

  @override
  String get ecuStudioRomEditBlockRevoked => '此設定檔已被撤銷，因此無法編輯。';

  @override
  String get ecuStudioRomEditBlockNotCurrent => '此設定檔不是內建設定檔中的現行版本，因此無法編輯。';

  @override
  String get ecuStudioRomEditBlockNotGranted => '此設定檔未授予離線編輯，因此無法編輯。';

  @override
  String get ecuStudioRomEditBlockOther => '此設定檔的某項規則因本畫面未列出的原因而禁止編輯，因此無法編輯。';

  @override
  String get ecuStudioRomDefinitionSection => '定義檔';

  @override
  String get ecuStudioRomDefinitionIntro =>
      '請匯入此 ROM 的 XML 定義檔（RomRaider 或 EcuFlash 格式）。一份定義可能需要多個檔案。';

  @override
  String get ecuStudioRomImportDefinitions => '匯入定義檔';

  @override
  String get ecuStudioRomClearDefinitions => '移除所有定義檔';

  @override
  String get ecuStudioRomDefinitionNone => '尚未匯入定義檔。';

  @override
  String ecuStudioRomDefinitionIdsFound(int count) {
    return '在檔案中找到的定義數：$count';
  }

  @override
  String get ecuStudioRomDefinitionChoose => '找到多份定義。請選擇適用於此檔案的那一份；App 不會替你選。';

  @override
  String get ecuStudioRomChooseDefinition => '選擇定義';

  @override
  String get ecuStudioRomSearchDefinitions => '依 ID 搜尋定義';

  @override
  String get ecuStudioRomNoDefinitionMatches => '沒有符合搜尋的定義 ID。';

  @override
  String ecuStudioRomDefinitionChosen(String id) {
    return '已選擇的定義：$id';
  }

  @override
  String ecuStudioRomDefinitionChain(String chain) {
    return '繼承順序（由基底開始）：$chain';
  }

  @override
  String get ecuStudioRomWorking => '正在處理檔案';

  @override
  String get ecuStudioRomDefCompatNone => '尚未選擇定義，因此無法列出表格。';

  @override
  String get ecuStudioRomDefCompatMatch => '定義與此檔案相符：大小與內部 ID 都一致。';

  @override
  String get ecuStudioRomDefCompatSize => '大小不符：此定義適用於不同大小的檔案。表格僅供檢視。';

  @override
  String get ecuStudioRomDefCompatId => 'ID 不符：此檔案的內部 ID 與定義不同。表格僅供檢視。';

  @override
  String get ecuStudioRomDefCompatNotCheckable =>
      '無法核對：此定義沒有提供可用來確認它屬於此檔案的資訊。表格僅供檢視。';

  @override
  String get ecuStudioRomDefFailEmptySet => '沒有提供任何定義檔。';

  @override
  String ecuStudioRomDefFailTooManyFiles(int limit) {
    return '檔案過多：一組最多 $limit 個。';
  }

  @override
  String ecuStudioRomDefFailSetTooLarge(int limit) {
    return '所有檔案合計超過 $limit MiB 的上限。';
  }

  @override
  String ecuStudioRomDefFailFileTooLarge(int limit) {
    return '檔案過大：有檔案超過 $limit MiB 的上限。';
  }

  @override
  String get ecuStudioRomDefFailFileEmpty => '有定義檔是空的。';

  @override
  String get ecuStudioRomDefFailFileName => '有檔案名稱不能作為定義名稱使用。';

  @override
  String get ecuStudioRomDefFailEncoding => '無法讀取某個檔案的文字編碼。';

  @override
  String get ecuStudioRomDefFailDoctype =>
      '有檔案含有本 App 不接受的 DOCTYPE 宣告：格式錯誤，或宣告了元素與屬性清單以外的內容。單純的 DOCTYPE 行可以接受。';

  @override
  String get ecuStudioRomDefFailEntity => '有檔案宣告或使用了標準以外的 XML 實體。這類檔案一律拒絕。';

  @override
  String get ecuStudioRomDefFailMalformedXml => '有檔案不是格式正確的 XML。';

  @override
  String get ecuStudioRomDefFailXmlLimit => '有檔案超過 XML 讀取器的限制。';

  @override
  String get ecuStudioRomDefFailUnexpectedRoot =>
      '有檔案既不是 RomRaider 定義，也不是 EcuFlash 定義。';

  @override
  String get ecuStudioRomDefFailMixedFormat =>
      '同一條繼承鏈混用了 RomRaider 與 EcuFlash 定義。';

  @override
  String get ecuStudioRomDefFailMissingId => '有定義缺少 ID。';

  @override
  String get ecuStudioRomDefFailDuplicateId => '有兩份定義使用相同的 ID。';

  @override
  String get ecuStudioRomDefFailBadValue => '有定義含有無法讀取的數值或位元組順序。';

  @override
  String get ecuStudioRomDefFailDuplicateName => '有定義重複指定了相同的換算或相同的基底。';

  @override
  String get ecuStudioRomDefFailPathReference => '有定義以路徑參照其他檔案。只接受單純的名稱。';

  @override
  String get ecuStudioRomDefFailMissingBase =>
      '缺少基底：有定義繼承自不在已匯入檔案中的定義。請匯入包含該定義的檔案。';

  @override
  String get ecuStudioRomDefFailCycle => '繼承循環：這些定義互相繼承，形成循環。';

  @override
  String get ecuStudioRomDefFailTooDeep => '繼承鏈超過 8 層。';

  @override
  String get ecuStudioRomDefFailUnknownDefinition => '所選的定義不在已匯入的檔案中。';

  @override
  String get ecuStudioRomTablesSection => '校正表格';

  @override
  String get ecuStudioRomTablesNeedDefinition => '請先選擇定義，才能列出此檔案的表格。';

  @override
  String ecuStudioRomCountEditable(int count) {
    return '可編輯：$count';
  }

  @override
  String ecuStudioRomCountViewOnly(int count) {
    return '僅供檢視：$count';
  }

  @override
  String ecuStudioRomCountUnavailable(int count) {
    return '無法顯示：$count';
  }

  @override
  String get ecuStudioRomSearchTables => '依名稱搜尋表格';

  @override
  String get ecuStudioRomNoTableMatches => '沒有符合搜尋的表格。';

  @override
  String get ecuStudioRomUncategorized => '未分類';

  @override
  String get ecuStudioRomOpenTable => '開啟表格';

  @override
  String get ecuStudioRomTierEditable => '可編輯';

  @override
  String get ecuStudioRomTierViewOnly => '僅供檢視';

  @override
  String get ecuStudioRomTierUnavailable => '無法顯示';

  @override
  String get ecuStudioRomWhyUnresolved => '定義缺少讀取此表格所需的資訊（位址、儲存型別、大小或位元組順序）。';

  @override
  String get ecuStudioRomWhyUnsupported => '定義在此表格使用了本 App 無法解碼的功能。';

  @override
  String get ecuStudioRomWhyInvalid => '此表格的定義自相矛盾或無法讀取。';

  @override
  String get ecuStudioRomWhyOutsideImage => '此表格或其某個軸位於檔案範圍之外。';

  @override
  String get ecuStudioRomWhyDefSize => '此定義適用於不同大小的檔案。';

  @override
  String get ecuStudioRomWhyDefId => '此檔案的內部 ID 與定義不同。';

  @override
  String get ecuStudioRomWhyDefNotCheckable => '無法確認此定義是否屬於此檔案。';

  @override
  String get ecuStudioRomWhyNoInverse => '定義沒有提供將數值換回儲存資料的公式。';

  @override
  String get ecuStudioRomWhyInverseInvalid => '定義的反向公式無法讀取。';

  @override
  String get ecuStudioRomWhyInverseInconsistent => '定義的反向公式無法還原其正向公式的結果。';

  @override
  String get ecuStudioRomWhyNothingToEdit => '此項目是固定的標籤，而不是儲存在檔案中的數值。';

  @override
  String get ecuStudioRomWhyNoProfile => '尚未選擇 ECU 設定檔。';

  @override
  String get ecuStudioRomWhyProfileGeometry => '檔案長度與所選設定檔的 ROM 大小不同。';

  @override
  String get ecuStudioRomWhyProtected => '此表格碰到設定檔標示為受保護的區域。';

  @override
  String get ecuStudioRomWhyUnreadable => '此表格碰到設定檔標示為無法經由 OBD 讀取的區域。';

  @override
  String get ecuStudioRomWhyChecksumRegion => '此表格碰到設定檔保留給檢查碼表的區域。';

  @override
  String get ecuStudioRomWhyChecksumTable => '此表格與檢查碼表本身重疊。';

  @override
  String get ecuStudioRomWhyInternalId => '此表格涵蓋了定義用來辨識此檔案的位元組。';

  @override
  String get ecuStudioRomWhyManifestMismatch =>
      '已開啟的資訊清單描述的不是此檔案。請開啟正確的資訊清單，或移除目前這份。';

  @override
  String get ecuStudioRomWhyCoverageFill => '資訊清單記載這些位元組是填充資料，而不是從 ECU 讀出的內容。';

  @override
  String get ecuStudioRomWhyCoverageNotRead => '資訊清單記載這些位元組並未從 ECU 讀出。';

  @override
  String ecuStudioRomTableSize(int columns, int rows) {
    return '$columns 欄 × $rows 列';
  }

  @override
  String ecuStudioRomTableUnits(String units) {
    return '數值單位：$units';
  }

  @override
  String get ecuStudioRomUnitNotStated => '未標示單位';

  @override
  String ecuStudioRomAxisColumns(String name, String units) {
    return '欄軸：$name（$units）';
  }

  @override
  String ecuStudioRomAxisRows(String name, String units) {
    return '列軸：$name（$units）';
  }

  @override
  String ecuStudioRomCellLabel(int row, int column) {
    return '第 $row 列，第 $column 欄';
  }

  @override
  String ecuStudioRomCellLabelChanged(int row, int column) {
    return '第 $row 列，第 $column 欄，已變更';
  }

  @override
  String get ecuStudioRomChangedMark => '已改';

  @override
  String get ecuStudioRomNoScaledValue => '無數值';

  @override
  String get ecuStudioRomSelectCellHint => '選取儲存格即可查看其數值。';

  @override
  String ecuStudioRomSelectedCell(int row, int column) {
    return '已選取的儲存格：第 $row 列，第 $column 欄';
  }

  @override
  String ecuStudioRomScaledValue(String value) {
    return '換算後數值：$value';
  }

  @override
  String get ecuStudioRomScaledValueUnavailable => '換算後數值：無法依定義計算';

  @override
  String ecuStudioRomRawValue(String value) {
    return '儲存的原始值：$value';
  }

  @override
  String get ecuStudioRomAdvancedToggle => '顯示位址與原始位元組';

  @override
  String ecuStudioRomCellAddress(String address) {
    return '在檔案中的位移：$address';
  }

  @override
  String ecuStudioRomCellOriginalBytes(String bytes) {
    return '已開啟檔案中的位元組（編輯前）：$bytes';
  }

  @override
  String get ecuStudioRomViewStatusOk => '顯示的是工作副本中的數值，包含你的編輯。';

  @override
  String get ecuStudioRomViewStatusUnknown => '所選的定義中沒有此表格。';

  @override
  String get ecuStudioRomViewStatusUnavailable => '此表格無法顯示，原因如下。';

  @override
  String ecuStudioRomEditFieldLabel(String units) {
    return '新數值（$units）';
  }

  @override
  String get ecuStudioRomEditApply => '寫入工作副本';

  @override
  String get ecuStudioRomEditNotANumber => '請輸入數字。';

  @override
  String ecuStudioRomEditStored(String stored, String requested) {
    return '四捨五入後實際儲存：$stored。你輸入的是 $requested。';
  }

  @override
  String get ecuStudioRomEditRejectNotEditable => '未寫入任何內容：此表格僅供檢視。';

  @override
  String get ecuStudioRomEditRejectCellRange => '未寫入任何內容：該儲存格不在表格範圍內。';

  @override
  String get ecuStudioRomEditRejectNonFinite => '未寫入任何內容：該數值不是有限的數字。';

  @override
  String get ecuStudioRomEditRejectDeclaredRange => '未寫入任何內容：該數值超出定義為此表格宣告的範圍。';

  @override
  String get ecuStudioRomEditRejectStorageRange =>
      '未寫入任何內容：該數值超出此表格儲存型別可容納的範圍。';

  @override
  String get ecuStudioRomEditRejectInverse => '未寫入任何內容：定義的反向公式無法換算此數值。';

  @override
  String get ecuStudioRomEditRejectNoChange => '沒有變更：該儲存格已經儲存這個數值。';

  @override
  String get ecuStudioRomEditRejectInconsistent => '已捨棄這次編輯：它會改動此表格以外的位元組。';

  @override
  String get ecuStudioRomHistoryApplied => '編輯紀錄已移動一步。';

  @override
  String get ecuStudioRomHistoryNothing => '編輯紀錄中沒有可移動的步驟。';

  @override
  String get ecuStudioRomHistoryInconsistent => '已捨棄這個步驟：它會改動所屬表格以外的位元組。';

  @override
  String get ecuStudioRomUndo => '復原上一次編輯';

  @override
  String get ecuStudioRomRedo => '重做已復原的編輯';

  @override
  String get ecuStudioRomChangesSection => '你的編輯';

  @override
  String get ecuStudioRomChangesTitle => '檢視變更';

  @override
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes) {
    return '已變更的儲存格：$cells 個，分布於 $tables 個表格。與已開啟檔案不同的位元組：$bytes 個。';
  }

  @override
  String get ecuStudioRomNoChanges => '沒有變更。工作副本與已開啟的檔案相同。';

  @override
  String get ecuStudioRomReviewChanges => '檢視變更並匯出';

  @override
  String get ecuStudioRomChangedCellsHeading => '已變更的儲存格（變更前與變更後）';

  @override
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  ) {
    return '第 $row 列，第 $column 欄：$before 變為 $after';
  }

  @override
  String get ecuStudioRomChangedRangesHeading => '與已開啟檔案不同的位元組範圍';

  @override
  String ecuStudioRomByteRange(String start, String end, int count) {
    return '從 $start 到 $end（不含）：$count 個位元組';
  }

  @override
  String ecuStudioRomListFirstOf(int shown, int total) {
    return '僅顯示 $total 筆中的前 $shown 筆。';
  }

  @override
  String get ecuStudioRomListCut => '清單已被截短；實際項目比顯示的多。';

  @override
  String get ecuStudioRomChecksumHeading => '檢查碼狀態';

  @override
  String get ecuStudioRomChecksumUnknownLayout =>
      '本 App 不知道此 ROM 的檢查碼表位於何處。檢查碼不會被檢查，也不會被更新。';

  @override
  String get ecuStudioRomChecksumOutOfBounds => '所指定的檢查碼表位置在此檔案範圍之外。';

  @override
  String get ecuStudioRomChecksumReported => '已讀取工作副本的檢查碼表。';

  @override
  String get ecuStudioRomChecksumVerdictOk =>
      '每個啟用中的檢查碼項目都與其涵蓋的位元組相符。這並不代表 ECU 會接受此檔案。';

  @override
  String get ecuStudioRomChecksumVerdictDisabled => '所有檢查碼項目都標示為停用。';

  @override
  String get ecuStudioRomChecksumVerdictMismatch => '至少有一個檢查碼項目與其涵蓋的位元組不符。';

  @override
  String get ecuStudioRomChecksumVerdictUncomputable => '至少有一個檢查碼項目無法計算。';

  @override
  String get ecuStudioRomExport => '匯出為新檔案';

  @override
  String get ecuStudioRomExportTitle => '匯出前請確認';

  @override
  String ecuStudioRomExportChanged(int cells, int bytes) {
    return '變更內容：$cells 個表格儲存格；與已開啟檔案相比有 $bytes 個位元組不同。';
  }

  @override
  String get ecuStudioRomExportChecksumsNotUpdated =>
      '檢查碼未更新：本 App 不知道此 ROM 的檢查碼表位於何處。';

  @override
  String ecuStudioRomExportChecksumsUpdated(int count) {
    return '匯出檔中重新寫入的檢查碼項目數：$count。';
  }

  @override
  String ecuStudioRomExportHashOriginal(String hash) {
    return '已開啟檔案的雜湊值：$hash';
  }

  @override
  String ecuStudioRomExportHashNew(String hash) {
    return '匯出檔的雜湊值：$hash';
  }

  @override
  String get ecuStudioRomReviewNotEligible => '此匯出檔不符合燒錄審查的資格。';

  @override
  String get ecuStudioRomReviewEligible =>
      '本 App 沒有發現會讓此匯出檔被排除在燒錄審查之外的項目。本 App 本身無法燒錄 ECU。';

  @override
  String get ecuStudioRomReviewReasonsHeading => '不符合資格的原因';

  @override
  String get ecuStudioRomBlockerNoProfile => '未選擇 ECU 設定檔。';

  @override
  String get ecuStudioRomBlockerProfileGeometry => '檔案長度與設定檔的 ROM 大小不同。';

  @override
  String get ecuStudioRomBlockerNoDefinition => '未選擇定義。';

  @override
  String get ecuStudioRomBlockerNoManifest =>
      '此檔案沒有附帶備份資訊清單，因此沒有任何資料說明其位元組的來源。';

  @override
  String get ecuStudioRomBlockerManifestNotValidated => '資訊清單描述的不是此檔案。';

  @override
  String get ecuStudioRomBlockerNoChecksumLayout =>
      '本 App 不知道檢查碼表位於何處，因此檢查碼未更新。';

  @override
  String get ecuStudioRomBlockerChecksumEntries => '重新計算後，並非每個檢查碼項目都一致。';

  @override
  String get ecuStudioRomBlockerUnattributed => '部分已變更的位元組不屬於任何表格。';

  @override
  String get ecuStudioRomBlockerChangedNotEditable =>
      '某次編輯同時改動了與其共用位元組、且不可編輯的表格。';

  @override
  String get ecuStudioRomExportNewFileNote =>
      '匯出內容會寫成一個新檔案並附上自己的資訊清單。已開啟的檔案不會被更動。';

  @override
  String get ecuStudioRomExportConfirm => '寫入新檔案';

  @override
  String get ecuStudioRomCancel => '取消';

  @override
  String get ecuStudioRomClose => '關閉';

  @override
  String get ecuStudioRomRefusedUnattributed =>
      '未匯出任何內容：工作副本在所有表格以外的位置與已開啟的檔案不同。';

  @override
  String get ecuStudioRomRefusedChecksumBounds => '未匯出任何內容：檢查碼表的位置在檔案範圍之外。';

  @override
  String get ecuStudioRomRefusedChecksumEntry => '未匯出任何內容：有檢查碼項目無法重新計算。';

  @override
  String get ecuStudioRomRefusedManifest => '未匯出任何內容：無法建立匯出檔的資訊清單。';

  @override
  String get ecuStudioRomRefusedCoverage =>
      '未匯出任何內容：重新計算的檢查碼會被寫入資訊清單宣告為填充的位元組。';

  @override
  String get ecuStudioRomSaving => '正在寫入匯出檔';

  @override
  String ecuStudioRomSaved(String image, String manifest) {
    return '已寫入 App 的文件資料夾：$image 與 $manifest。';
  }

  @override
  String get ecuStudioRomSaveFailedTargetIsSource => '未寫入任何內容：目標位置就是已開啟的檔案本身。';

  @override
  String get ecuStudioRomSaveFailedBusy => '未寫入任何內容：有其他錄製、匯出或分享正在進行。請等它完成後再試。';

  @override
  String get ecuStudioRomSaveFailedStorage => '無法寫入匯出檔，未保留任何內容。';

  @override
  String get ecuStudioRomDiscardTitle => '要捨棄你的編輯嗎？';

  @override
  String get ecuStudioRomDiscardBody => '此步驟會重新開啟工作區。尚未匯出的編輯將會遺失；已匯出的檔案則維持原狀。';

  @override
  String get ecuStudioRomDiscardConfirm => '捨棄編輯';

  @override
  String get ecuStudioRomCompare => '與其他檔案比較';

  @override
  String get ecuStudioRomCompareTitle => '比較 ROM 檔案';

  @override
  String get ecuStudioRomCompareNote => '比較時使用的是檔案開啟當時的內容，不包含你的編輯。';

  @override
  String get ecuStudioRomComparePick => '選擇第二個檔案';

  @override
  String get ecuStudioRomCompareSecondFile => '第二個檔案';

  @override
  String get ecuStudioRomCompareIdentical => '完全相同：兩個檔案的位元組一致。';

  @override
  String get ecuStudioRomCompareDifferent => '不同：兩個檔案的位元組不一致。';

  @override
  String get ecuStudioRomCompareNotComparable => '無法比較：這兩個檔案無法逐位元組比較。';

  @override
  String get ecuStudioRomCompareReasonLength => '兩個檔案的長度不同。';

  @override
  String get ecuStudioRomCompareReasonNothing => '沒有可比較的位元組。';

  @override
  String ecuStudioRomCompareCounts(int differing, int compared) {
    return '不同的位元組：在已比較的 $compared 個中有 $differing 個。';
  }

  @override
  String get ecuStudioRomCompareRangesHeading => '最前面的差異範圍';

  @override
  String ecuStudioRomCompareTables(String tables) {
    return '涉及此範圍的表格：$tables';
  }

  @override
  String get ecuStudioRomCompareNoTable => '所選定義中沒有任何表格涵蓋此範圍。';

  @override
  String get ecuStudioRomCompareNoDefinition => '尚未選擇定義，因此不會將範圍對應到表格。';

  @override
  String get ecuStudioLoggerTitle => 'SSM 紀錄器（唯讀）';

  @override
  String get ecuStudioLoggerNoticeStationary => '僅限車輛靜止時使用。行駛中請勿操作此畫面。';

  @override
  String get ecuStudioLoggerNoticeScreenOnly =>
      '只有此畫面開啟時才會紀錄。離開畫面或 App 進入背景時即停止。';

  @override
  String get ecuStudioLoggerNoLinkTitle => '尚未開啟轉接器工作階段';

  @override
  String get ecuStudioLoggerNoLinkBody => '請先在 ECU 工作室開啟轉接器工作階段。此畫面不提供示範資料。';

  @override
  String get ecuStudioLoggerBackToHub => '返回 ECU 工作室';

  @override
  String get ecuStudioLoggerOriginNotVehicle => '目前的工作階段不是實車。數值來自示範或重播資料。';

  @override
  String get ecuStudioLoggerDefinitionHeading => '紀錄器定義檔';

  @override
  String get ecuStudioLoggerDefinitionEmpty =>
      '尚未匯入紀錄器定義檔。App 未內建任何定義檔：請匯入您自備的 RomRaider 格式 logger.xml。';

  @override
  String get ecuStudioLoggerDefinitionImport => '匯入紀錄器定義檔';

  @override
  String get ecuStudioLoggerDefinitionPickerTitle => '選擇紀錄器定義檔';

  @override
  String get ecuStudioLoggerDefinitionLoading => '正在讀取檔案…';

  @override
  String ecuStudioLoggerDefinitionFile(String name) {
    return '已匯入檔案：$name';
  }

  @override
  String ecuStudioLoggerDefinitionSha(String hash) {
    return 'SHA-256（前 12 碼）：$hash';
  }

  @override
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  ) {
    return '已解析項目。參數：$parameters。開關：$switches。ECU 專屬參數：$extended。';
  }

  @override
  String ecuStudioLoggerDefinitionNotImported(String name, String reason) {
    return '未匯入 $name。$reason';
  }

  @override
  String get ecuStudioLoggerDefinitionPickerFailed => '無法開啟或讀取檔案。未匯入任何內容。';

  @override
  String get ecuStudioLoggerRejectTooLarge => '檔案超過定義檔的大小上限。';

  @override
  String get ecuStudioLoggerRejectEmpty => '檔案是空的。';

  @override
  String get ecuStudioLoggerRejectMalformedEncoding => '檔案內容不符合其宣告的文字編碼。';

  @override
  String get ecuStudioLoggerRejectUnsupportedEncoding => '檔案使用不支援的文字編碼。';

  @override
  String get ecuStudioLoggerRejectDoctype =>
      '檔案含有被拒絕的 DOCTYPE 宣告：格式錯誤，或宣告了元素與屬性清單以外的內容。單純的 DOCTYPE 行可以接受。';

  @override
  String get ecuStudioLoggerRejectEntity => '檔案宣告了 XML 實體，因此被拒絕。';

  @override
  String get ecuStudioLoggerRejectXmlSyntax => '檔案不是格式正確的 XML。';

  @override
  String get ecuStudioLoggerRejectStructureLimit =>
      '檔案超過 XML 讀取器的限制（元素數量、巢狀深度、每個元素的屬性數、屬性長度或文字長度）。';

  @override
  String get ecuStudioLoggerRejectDuplicateAttribute => '檔案中有元素重複了相同的屬性。';

  @override
  String get ecuStudioLoggerRejectWrongRoot =>
      '根元素不是 <logger>，因此不是 RomRaider 格式的紀錄器定義檔。';

  @override
  String get ecuStudioLoggerRejectNoSsm => '檔案中沒有 id 為 SSM 的通訊協定。';

  @override
  String get ecuStudioLoggerRejectDuplicateSsm => '檔案中有多個 id 為 SSM 的通訊協定。';

  @override
  String get ecuStudioLoggerRejectTooManyEntries => '檔案列出的項目超過上限。';

  @override
  String get ecuStudioLoggerRejectInvalidEntryId => '檔案中有項目缺少 id 或 id 過長。';

  @override
  String get ecuStudioLoggerRejectDuplicateEntryId => '檔案中有兩個項目使用相同的 id。';

  @override
  String get ecuStudioLoggerEcuHeading => '紀錄用的 ECU 連線';

  @override
  String ecuStudioLoggerEcuAddress(String request, String response) {
    return '此設定檔假定的引擎 ECU 位址：請求 $request，回應 $response。此處無法變更。';
  }

  @override
  String get ecuStudioLoggerEcuConnect => '連線至 ECU 以進行紀錄';

  @override
  String get ecuStudioLoggerEcuConnectHint =>
      '透過已開啟的轉接器工作階段送出一次 SSM 初始化請求。紀錄器只讀取，不會對 ECU 寫入任何內容。';

  @override
  String get ecuStudioLoggerEcuConnecting => '正在等待 ECU 回應…';

  @override
  String get ecuStudioLoggerEcuNeedsDefinition => '請先匯入紀錄器定義檔。';

  @override
  String ecuStudioLoggerEcuNotConnected(String reason) {
    return '未建立 ECU 連線。$reason';
  }

  @override
  String ecuStudioLoggerEcuId(String id) {
    return 'ECU 回傳的 ID（十六進位）：$id';
  }

  @override
  String get ecuStudioLoggerEcuIdUnknown =>
      'ECU ID：未知。ECU 有回應，但不支援此定義檔中的任何項目；此情況下不會回報 ID。';

  @override
  String ecuStudioLoggerEcuSupported(int supported, int total) {
    return '此 ECU 支援定義檔 $total 個項目中的 $supported 個。';
  }

  @override
  String get ecuStudioLoggerEcuUnavailableHeading => '無法使用的項目（依原因）';

  @override
  String ecuStudioLoggerEcuUnavailableCount(int count) {
    return '此原因的項目數：$count。點一下即可列出。';
  }

  @override
  String get ecuStudioLoggerUnavailableSelectionError =>
      '此項目的請求方式不符合定義檔（未知的 id、重複的 id 或不存在的轉換編號）。';

  @override
  String get ecuStudioLoggerUnavailableDerived => '衍生參數：由其他參數計算而得，此紀錄器不支援。';

  @override
  String get ecuStudioLoggerUnavailableDefinitionDefect =>
      '此項目在定義檔中有缺陷（位址、長度、位元、能力位元設定或標籤）。';

  @override
  String get ecuStudioLoggerUnavailableNoGate =>
      '定義檔未替此項目指定能力位元，因此無法證明 ECU 支援它。';

  @override
  String get ecuStudioLoggerUnavailableGateUnknown =>
      '定義檔指定的能力位元組不在 ECU 的回應範圍內，因此是否支援未知。';

  @override
  String get ecuStudioLoggerUnavailableBitClear => 'ECU 的回應中，此項目的能力位元未設定。';

  @override
  String get ecuStudioLoggerUnavailableEcuIdNotListed => '定義檔未替此項目列出這個 ECU ID。';

  @override
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous =>
      '定義檔替此項目重複列出這個 ECU ID，或其位址被拒絕。';

  @override
  String get ecuStudioLoggerUnavailableNoConversion => '此項目沒有轉換式，無法將位元組換算成數值。';

  @override
  String get ecuStudioLoggerUnavailableConversionUnsupported =>
      '不支援此項目的轉換式（運算式、數字格式、儲存型別或位元組順序）。';

  @override
  String get ecuStudioLoggerUnavailableWidthMismatch => '轉換式的儲存型別與此項目的位元組數不符。';

  @override
  String get ecuStudioLoggerStartAlreadyActive => '已有另一項紀錄器作業正在執行。';

  @override
  String get ecuStudioLoggerStartCapabilityMissing =>
      '已開啟的轉接器工作階段無法指定單一 ECU，而此紀錄器需要這項能力。';

  @override
  String get ecuStudioLoggerStartNoSelection => '尚未選取任何參數。';

  @override
  String get ecuStudioLoggerStartLinkBusy => '轉接器尚未釋放先前的請求。請稍候再試。';

  @override
  String get ecuStudioLoggerStartRetired => 'ECU 回應前，轉接器連線已變更。';

  @override
  String get ecuStudioLoggerStartStopped => 'ECU 回應前已停止。';

  @override
  String get ecuStudioLoggerStartInitNoAnswer => 'ECU 未回應初始化請求。';

  @override
  String get ecuStudioLoggerStartInitMalformed => '無法解讀 ECU 對初始化請求的回應。';

  @override
  String get ecuStudioLoggerStartInitNegative => 'ECU 拒絕了初始化請求。';

  @override
  String get ecuStudioLoggerStartLinkFailure => '轉接器在傳送請求時回報失敗。';

  @override
  String get ecuStudioLoggerStartNothingAvailable => '此 ECU 不支援任何已選取的參數。';

  @override
  String get ecuStudioLoggerStartExceedsCap => '有已選取的參數佔用的位址數超過單一請求的上限。';

  @override
  String get ecuStudioLoggerSelectionHeading => '要紀錄的參數';

  @override
  String ecuStudioLoggerSelectionCount(int count, int cap) {
    return '已選取：$count，上限 $cap';
  }

  @override
  String ecuStudioLoggerSelectionRequests(int count) {
    return '此選取內容每個週期的讀取請求數：$count';
  }

  @override
  String get ecuStudioLoggerSelectionChoose => '選擇參數';

  @override
  String get ecuStudioLoggerSelectionNeedsEcu => '請先連線至 ECU。只能選擇它支援的參數。';

  @override
  String get ecuStudioLoggerSelectionSearch => '依名稱或 id 搜尋';

  @override
  String get ecuStudioLoggerSelectionNoMatch => '沒有符合搜尋條件的支援參數。';

  @override
  String ecuStudioLoggerSelectionCapReached(int cap) {
    return '已達 $cap 個參數的上限。請先移除一個再新增。';
  }

  @override
  String get ecuStudioLoggerSelectionLocked => '紀錄期間無法變更選取內容。請先停止紀錄。';

  @override
  String get ecuStudioLoggerListClose => '關閉清單';

  @override
  String get ecuStudioLoggerRunHeading => '即時紀錄';

  @override
  String get ecuStudioLoggerRunStart => '開始紀錄';

  @override
  String get ecuStudioLoggerRunStop => '停止紀錄';

  @override
  String get ecuStudioLoggerRunStarting => '正在開始：等待 ECU 回應…';

  @override
  String ecuStudioLoggerRunNotStarted(String reason) {
    return '未開始紀錄。$reason';
  }

  @override
  String ecuStudioLoggerRunStopped(String reason) {
    return '紀錄已停止。$reason';
  }

  @override
  String get ecuStudioLoggerRunWaitingFirst => '正在等待第一筆取樣…';

  @override
  String get ecuStudioLoggerRunNoValue => '無數值';

  @override
  String ecuStudioLoggerRunAge(String seconds) {
    return '上次成功讀取：$seconds 秒前';
  }

  @override
  String get ecuStudioLoggerRunAgeNever => '本次紀錄尚未成功讀取';

  @override
  String get ecuStudioLoggerStopRequested => '由您手動停止。';

  @override
  String get ecuStudioLoggerStopAdapterClosed => '轉接器工作階段已關閉，或轉接器已中斷連線。';

  @override
  String get ecuStudioLoggerStopGenerationChanged =>
      '轉接器連線已變更，後端的 ECU 可能不是同一個。';

  @override
  String get ecuStudioLoggerStopTooManyFailures => '連續失敗的讀取請求過多。';

  @override
  String get ecuStudioLoggerStopConsumerFailed => 'App 無法處理某筆取樣。';

  @override
  String get ecuStudioLoggerStopScreenLeft => '已離開此畫面。';

  @override
  String get ecuStudioLoggerStopBackgrounded => 'App 已進入背景。';

  @override
  String get ecuStudioLoggerStopEcuChanged =>
      '回應的 ECU 與選擇參數時的不同。未讀取任何資料。請重新連線至 ECU。';

  @override
  String get ecuStudioLoggerStopGateRefused => '轉接器工作階段未開放此次紀錄所需位址的讀取。未讀取任何資料。';

  @override
  String get ecuStudioLoggerValueOk => '讀取成功';

  @override
  String get ecuStudioLoggerValueStale => '過期：本週期未讀取';

  @override
  String get ecuStudioLoggerValueMalformed => '回應無法使用';

  @override
  String get ecuStudioLoggerValueNoAnswer => 'ECU 無回應';

  @override
  String get ecuStudioLoggerValueNegative => '遭 ECU 拒絕';

  @override
  String get ecuStudioLoggerStatsHeading => '本次工作階段的實測值';

  @override
  String ecuStudioLoggerStatsRate(String value) {
    return '每秒取樣數（實測）：$value';
  }

  @override
  String ecuStudioLoggerStatsLatency(String p50, String p95) {
    return '請求延遲（實測）：p50 $p50 毫秒，p95 $p95 毫秒';
  }

  @override
  String ecuStudioLoggerStatsErrors(int count) {
    return '讀取失敗次數：$count';
  }

  @override
  String ecuStudioLoggerStatsSkipped(int count) {
    return '略過的週期數：$count';
  }

  @override
  String ecuStudioLoggerStatsElapsed(String time) {
    return '經過時間：$time';
  }

  @override
  String get ecuStudioLoggerUnknown => '未知';

  @override
  String get ecuStudioLoggerExportHeading => '匯出本次紀錄';

  @override
  String get ecuStudioLoggerExportNotPersisted =>
      '取樣資料只保留在記憶體中。除非您匯出，否則不會儲存任何內容。';

  @override
  String ecuStudioLoggerExportBuffered(int count) {
    return '記憶體中的取樣筆數：$count';
  }

  @override
  String ecuStudioLoggerExportDropped(int count, int cap) {
    return '已捨棄較舊的取樣：$count 筆。記憶體最多保留 $cap 筆，因此匯出檔不含這些資料。';
  }

  @override
  String get ecuStudioLoggerExportIncludeEcuId => '在檔案中包含 ECU ID';

  @override
  String get ecuStudioLoggerExportButton => '匯出 CSV 檔案';

  @override
  String get ecuStudioLoggerExportWriting => '正在寫入檔案…';

  @override
  String ecuStudioLoggerExportDone(int count, String path) {
    return '已匯出 $count 筆取樣至：$path';
  }

  @override
  String get ecuStudioLoggerExportFailedNoSamples => '沒有可匯出的取樣。';

  @override
  String get ecuStudioLoggerExportFailedBusy => '另一項檔案作業正在進行中。請待其完成後再試。';

  @override
  String get ecuStudioLoggerExportFailedStorage => '無法寫入檔案。未匯出任何內容。';

  @override
  String get ecuStudioSimTitle => '燒錄流程模擬器';

  @override
  String get ecuStudioSimBanner => '模擬。不涉及任何轉接器或車輛。此處的任何操作都不會燒錄真實的 ECU。';

  @override
  String get ecuStudioSimNotAvailable =>
      '本 App 不提供真實 ECU 的燒錄功能。在通過台架驗證與人工核准之前，此功能維持停用。';

  @override
  String get ecuStudioSimLoading => '正在載入模擬 ECU';

  @override
  String get ecuStudioSimLoadFailed => '無法載入合成參考設定檔，因此無法開始模擬。';

  @override
  String get ecuStudioSimSetupHeading => '模擬設定';

  @override
  String get ecuStudioSimInputsHeading => '模擬事前檢查輸入 (開啟即讓該項失敗)';

  @override
  String get ecuStudioSimFaultHeading => '下一次模擬燒錄要注入的故障';

  @override
  String get ecuStudioSimRunHeading => '模擬執行';

  @override
  String get ecuStudioSimChecksHeading => '模擬事前檢查項目';

  @override
  String get ecuStudioSimStepsHeading => '模擬步驟';

  @override
  String get ecuStudioSimResultHeading => '模擬結果';

  @override
  String get ecuStudioSimJournalHeading => '模擬紀錄 (唯讀)';

  @override
  String get ecuStudioSimOracleHeading => '模擬 ECU：模型中實際發生的事';

  @override
  String get ecuStudioSimProfile => '設定檔：合成參考 ECU (模擬，非真實車輛)';

  @override
  String ecuStudioSimImage(String hash) {
    return '要寫入的模擬映像，SHA-256：$hash';
  }

  @override
  String get ecuStudioSimBackupNone => '尚無模擬備份。請先執行模擬備份讀取。';

  @override
  String ecuStudioSimBackupVerified(String hash) {
    return '模擬備份：由模擬讀取兩次，兩次結果一致。SHA-256：$hash';
  }

  @override
  String get ecuStudioSimBackupUnverified => '模擬備份只完整讀取一次；第二次讀取未能確認。';

  @override
  String get ecuStudioSimBackupPartial => '模擬備份不完整：部分位元組從未讀取。';

  @override
  String get ecuStudioSimInputSupplyStale => '供電讀值過舊';

  @override
  String get ecuStudioSimInputSupplyOutOfRange => '供電超出模擬範圍';

  @override
  String get ecuStudioSimInputStorageLow => '手機儲存空間不足';

  @override
  String get ecuStudioSimInputVehicleMoving => '回報車輛移動中';

  @override
  String get ecuStudioSimInputLinkNotOwned => '未獨占連線';

  @override
  String get ecuStudioSimInputAdapterNotAllowed => '轉接器不在允許清單中';

  @override
  String get ecuStudioSimInputBackupMissing => '未提供備份';

  @override
  String get ecuStudioSimInputChecksumMismatch => '映像檢查碼錯誤';

  @override
  String get ecuStudioSimInputImageNotReviewed => '映像與審閱過的不同';

  @override
  String get ecuStudioSimFaultKindLabel => '要注入的故障 (模擬)';

  @override
  String get ecuStudioSimFaultStepLabel => '發生於步驟 (模擬)';

  @override
  String get ecuStudioSimFaultNone => '不注入故障';

  @override
  String get ecuStudioSimFaultLinkLossBeforeBytes => '送出任何位元組前連線中斷';

  @override
  String get ecuStudioSimFaultLinkLossAfterPartialBytes => '送出部分請求後連線中斷';

  @override
  String get ecuStudioSimFaultLinkLossAfterAcceptance => 'ECU 接受後，回覆前連線中斷';

  @override
  String get ecuStudioSimFaultNegativeResponse => '否定回應';

  @override
  String get ecuStudioSimFaultMissingResponse => '無回應 (請求遺失)';

  @override
  String get ecuStudioSimFaultTimeout => '逾時 (ECU 已執行，回覆太晚)';

  @override
  String get ecuStudioSimFaultWatchdogExpiry => '看門狗逾時 (ECU 離開燒錄模式)';

  @override
  String get ecuStudioSimFaultBusError => '匯流排錯誤';

  @override
  String get ecuStudioSimFaultIdentityChanged => '改由另一顆 ECU 回應';

  @override
  String get ecuStudioSimFaultCompetingRequest => '競爭請求使我方請求無法送出';

  @override
  String get ecuStudioSimFaultSupplyDrop => '供電下降';

  @override
  String get ecuStudioSimFaultCorruptedImageBlock => '寫入區塊在傳輸中損壞';

  @override
  String get ecuStudioSimFaultVerificationMismatch => '驗證不符';

  @override
  String get ecuStudioSimFaultCorruptedReadBlock => '讀取區塊在傳輸中損壞';

  @override
  String get ecuStudioSimFaultAcknowledgedWithoutEffect => '已確認但未生效';

  @override
  String get ecuStudioSimFaultJournalStorageFailure => '紀錄儲存失敗';

  @override
  String get ecuStudioSimFaultProcessDeath => 'App 程序被終止';

  @override
  String get ecuStudioSimFaultDuplicateTaps => '重複點按同意與開始';

  @override
  String get ecuStudioSimStepIdentify => '識別 ECU (模擬)';

  @override
  String get ecuStudioSimStepMeasureSupply => '量測供電 (模擬)';

  @override
  String get ecuStudioSimStepEnterProgramming => '進入燒錄模式 (模擬)';

  @override
  String get ecuStudioSimStepRead => '讀取記憶體 (模擬)';

  @override
  String get ecuStudioSimStepErase => '清除 (模擬)';

  @override
  String get ecuStudioSimStepWrite => '寫入 (模擬)';

  @override
  String get ecuStudioSimStepVerify => '驗證 (模擬)';

  @override
  String get ecuStudioSimStepLeaveProgramming => '離開燒錄模式 (模擬)';

  @override
  String get ecuStudioSimStepObserve => '觀察 ECU (模擬)';

  @override
  String ecuStudioSimStepRequests(int count) {
    return '模擬 ECU 收到的請求：$count';
  }

  @override
  String get ecuStudioSimStateUnsupported => '不支援 (模擬)';

  @override
  String get ecuStudioSimStatePreflight => '事前檢查 (模擬)';

  @override
  String get ecuStudioSimStateAwaitingAuthorization => '等待同意 (模擬)';

  @override
  String get ecuStudioSimStatePrepared => '準備開始 (模擬)';

  @override
  String get ecuStudioSimStateBackingUp => '讀取 ECU 中 (模擬)';

  @override
  String get ecuStudioSimStateBackupVerified => '備份已核對 (模擬)';

  @override
  String get ecuStudioSimStateErasing => '清除中 (模擬)';

  @override
  String get ecuStudioSimStateWriting => '寫入中 (模擬)';

  @override
  String get ecuStudioSimStateVerifying => '驗證中 (模擬)';

  @override
  String get ecuStudioSimStateRefused => '已停止，未執行任何破壞性步驟 (模擬)';

  @override
  String get ecuStudioSimStateInterrupted => '已中斷，需要觀察 (模擬)';

  @override
  String get ecuStudioSimStateOutcomeUnknown => '結果未知 (模擬)';

  @override
  String get ecuStudioSimStateRecoveryRequired => '需要復原 (模擬)';

  @override
  String get ecuStudioSimStateVerified => '已在實體裝置上驗證 (模擬中不會出現)';

  @override
  String get ecuStudioSimStateCompletedSimulated => '模擬完成';

  @override
  String get ecuStudioSimNoSession => '尚無模擬工作階段';

  @override
  String get ecuStudioSimCertaintyNotSent => '未送出 (模擬)';

  @override
  String get ecuStudioSimCertaintyAcknowledged => '已送出並獲確認 (模擬)';

  @override
  String get ecuStudioSimCertaintyNoAnswer => '已送出，無回應 (模擬)';

  @override
  String get ecuStudioSimCertaintyPartial => '部分送出或未知 (模擬)';

  @override
  String get ecuStudioSimCertaintyRefused => 'ECU 拒絕 (模擬)';

  @override
  String get ecuStudioSimCertaintyNone => '尚未送出此類請求 (模擬)';

  @override
  String get ecuStudioSimCheckPassed => '通過 (模擬)';

  @override
  String get ecuStudioSimCheckBlocked => '受阻 (模擬)';

  @override
  String get ecuStudioSimCheckNotConfirmed => '未確認 (模擬)';

  @override
  String get ecuStudioSimChecksNote =>
      '只有整個模擬事前檢查都通過時，項目才會顯示為通過。一旦有項目受阻，部分項目就不會再評估。';

  @override
  String get ecuStudioSimBlockerEligibility => '設定檔允許此操作';

  @override
  String get ecuStudioSimBlockerIdentityConnection => '身分是在本次連線讀取';

  @override
  String get ecuStudioSimBlockerOperation => '操作符合此工作';

  @override
  String get ecuStudioSimBlockerRequirementsAbsent => '已宣告燒錄需求';

  @override
  String get ecuStudioSimBlockerRequirementsBinding => '需求屬於此設定檔的確切版本';

  @override
  String get ecuStudioSimBlockerReadableRegions => '已在記憶體範圍內宣告可讀區域';

  @override
  String get ecuStudioSimBlockerProgrammableRegions => '可燒錄區域獲允許且互不重疊';

  @override
  String get ecuStudioSimBlockerRecovery => '此設定檔已示範過復原';

  @override
  String get ecuStudioSimBlockerImageHash => '映像即為已審閱的映像';

  @override
  String get ecuStudioSimBlockerImageLength => '映像長度符合設定檔';

  @override
  String get ecuStudioSimBlockerChecksumLayout => '已宣告檢查碼表';

  @override
  String get ecuStudioSimBlockerChecksum => '映像檢查碼正確';

  @override
  String get ecuStudioSimBlockerEditOutside => '修改僅在允許的區域內';

  @override
  String get ecuStudioSimBlockerBackupAbsent => '已有備份';

  @override
  String get ecuStudioSimBlockerBackupInvalid => '備份完整且屬於此設定檔';

  @override
  String get ecuStudioSimBlockerBackupNotVerified => '備份經兩次讀取且結果一致';

  @override
  String get ecuStudioSimBlockerSupplyRange => '已宣告供電範圍';

  @override
  String get ecuStudioSimBlockerSupplyMeasured => '已量測供電';

  @override
  String get ecuStudioSimBlockerSupplyFresh => '供電讀值夠新';

  @override
  String get ecuStudioSimBlockerSupplyInRange => '供電在宣告範圍內';

  @override
  String get ecuStudioSimBlockerStorage => '可用儲存空間足夠';

  @override
  String get ecuStudioSimBlockerStationary => '已量測車輛靜止';

  @override
  String get ecuStudioSimBlockerLinkOwnership => '已獨占連線';

  @override
  String get ecuStudioSimBlockerCompetingSession => '沒有其他工作階段進行中';

  @override
  String get ecuStudioSimBlockerCompetingActivity => '連線上沒有其他診斷活動';

  @override
  String get ecuStudioSimBlockerAdapter => '轉接器在允許清單中';

  @override
  String get ecuStudioSimBlockerBackendIdentityObserved => 'ECU 已回報身分';

  @override
  String get ecuStudioSimBlockerBackendIdentityMatch => 'ECU 與備份來源相同';

  @override
  String get ecuStudioSimBlockerPriorSession => '沒有尚未觀察的先前工作階段';

  @override
  String get ecuStudioSimBlockerJournal => '紀錄可寫入';

  @override
  String get ecuStudioSimInterruptionNotSent => '中斷類型：請求確定未送出 (模擬)';

  @override
  String get ecuStudioSimInterruptionAccepted => '中斷類型：請求可能已被接受 (模擬)';

  @override
  String get ecuStudioSimInterruptionInProgress => '中斷類型：燒錄進行中 (模擬)';

  @override
  String get ecuStudioSimInterruptionUnknown => '中斷類型：結果未知 (模擬)';

  @override
  String get ecuStudioSimInterruptionNotVerified => '中斷類型：已完成但未驗證 (模擬)';

  @override
  String get ecuStudioSimInterruptionNonresponsive => '中斷類型：已驗證但無回應 (模擬)';

  @override
  String ecuStudioSimGuidanceRecipe(String recipes) {
    return '復原 (模擬)：設定檔宣告了針對此類中斷示範過的程序：$recipes';
  }

  @override
  String get ecuStudioSimGuidanceExternal =>
      '復原 (模擬)：此類中斷沒有示範過的復原方式。請洽合格技師或製造商。';

  @override
  String get ecuStudioSimCancelStopped => '已取消：模擬工作階段已安全停止。';

  @override
  String get ecuStudioSimCancelRequested => '已要求取消：模擬執行會在下一個安全點停止。';

  @override
  String get ecuStudioSimCancelRefusedDestructive => '破壞性階段無法取消 (模擬)。未做任何變更。';

  @override
  String get ecuStudioSimCancelNothing => '沒有可取消的項目 (模擬)。';

  @override
  String get ecuStudioSimReentryNothing => '從紀錄重新啟動 (模擬)：沒有需要復原的項目。';

  @override
  String get ecuStudioSimReentryRebuilt => '從紀錄重新啟動 (模擬)：先前的工作階段已重建，僅供觀察，無法繼續。';

  @override
  String get ecuStudioSimReentryBusy => '從紀錄重新啟動 (模擬)：另一個工作階段占用中。';

  @override
  String get ecuStudioSimReentryOtherBackend => '從紀錄重新啟動 (模擬)：紀錄是由另一種後端寫入。';

  @override
  String get ecuStudioSimPreflightBackup => '事前檢查：模擬備份讀取';

  @override
  String get ecuStudioSimPreflightProgram => '事前檢查：模擬燒錄';

  @override
  String get ecuStudioSimConsent => '同意 (模擬)';

  @override
  String get ecuStudioSimDecline => '不同意';

  @override
  String get ecuStudioSimStart => '開始模擬執行';

  @override
  String get ecuStudioSimCancel => '取消模擬執行';

  @override
  String get ecuStudioSimObserve => '觀察模擬 ECU';

  @override
  String get ecuStudioSimRestart => '模擬程序終止並重新啟動';

  @override
  String get ecuStudioSimReset => '重設模擬';

  @override
  String get ecuStudioSimConsentTitle => '同意此模擬工作階段';

  @override
  String get ecuStudioSimConsentBackup =>
      '模擬會讓模擬 ECU 進入燒錄模式，並讀取全部記憶體兩次。不會清除或寫入任何內容。不涉及任何轉接器或車輛。';

  @override
  String ecuStudioSimConsentProgram(String regions, String hash) {
    return '模擬會先讀取模擬 ECU 並與模擬備份核對，再清除並寫入下列模擬區域：$regions，寫入模擬映像 (SHA-256 $hash)，然後驗證。不涉及任何轉接器或車輛。';
  }

  @override
  String get ecuStudioSimRunning => '模擬執行中';

  @override
  String get ecuStudioSimProcessStopped =>
      '模擬的 App 程序已終止。工作階段物件已不存在。只能從紀錄重新啟動，且重新啟動後只會觀察。';

  @override
  String get ecuStudioSimSecondTapRejected => '第二次同意與第二次開始在第一次進行中送達，已被拒絕 (模擬)。';

  @override
  String get ecuStudioSimJournalEmpty => '尚無模擬紀錄。';

  @override
  String get ecuStudioSimJournalDamaged => '損壞的一行 (無法讀取)';

  @override
  String ecuStudioSimJournalLine(String state, String time, String session) {
    return '$state，時間 $time，工作階段 $session';
  }

  @override
  String get ecuStudioSimJournalSimulatedFlag => '標示為模擬';

  @override
  String ecuStudioSimOracleErases(int count) {
    return '模型實際執行的清除：$count';
  }

  @override
  String ecuStudioSimOracleWrites(int count) {
    return '模型實際執行的寫入：$count';
  }

  @override
  String ecuStudioSimOracleBytesWritten(int count) {
    return '模型寫入的位元組：$count';
  }

  @override
  String ecuStudioSimOracleRefusals(int count) {
    return '模型拒絕的請求：$count';
  }

  @override
  String ecuStudioSimOracleWatchdog(int count) {
    return '模型中的看門狗重置：$count';
  }

  @override
  String ecuStudioSimOracleBelief(int count) {
    return '工作階段認為自己送出的：$count 個變更類請求';
  }

  @override
  String ecuStudioSimOracleReceived(int count) {
    return '模擬 ECU 實際收到的：$count 個變更類請求';
  }

  @override
  String get ecuStudioSimOracleInProgramming => '模型處於燒錄模式';

  @override
  String get ecuStudioSimOracleNotInProgramming => '模型未處於燒錄模式';

  @override
  String get ecuStudioSimOracleMemoryImage => '模型記憶體目前存放的是模擬映像';

  @override
  String get ecuStudioSimOracleMemoryOriginal => '模型記憶體仍是原本的內容';

  @override
  String get ecuStudioSimOracleMemoryNeither => '模型記憶體既不是原本內容也不是模擬映像';

  @override
  String ecuStudioSimOracleMemoryHash(String hash) {
    return '模型記憶體目前的 SHA-256：$hash';
  }

  @override
  String get ecuStudioRomProfileCompatReferenceMatch =>
      '檔案長度與設定檔的 ROM 大小相同，且資訊清單記載的正是此設定檔（ID、版本與雜湊值皆相同）。這只是文件中的記載，無法證明檔案來自哪一顆 ECU。';

  @override
  String get ecuStudioRomProfileCompatReferenceMismatch =>
      '資訊清單記載的設定檔（ID、版本或雜湊值）與所選的不同，因此表格僅供檢視。';

  @override
  String get ecuStudioRomWhyProfileReference =>
      '資訊清單記載的 ECU 設定檔（ID、版本或雜湊值）與所選的不同。';

  @override
  String get ecuStudioRomWhyOfflineEditDenied => '所選設定檔的規則不允許離線編輯。';

  @override
  String get ecuStudioRomEditRejectSharedBytes => '未寫入任何內容：這些位元組也屬於不可編輯的表格或軸。';

  @override
  String get ecuStudioRomChecksumLayoutUnconfirmed =>
      '無法依此檔案、定義與設定檔確認檢查碼表。檢查碼不會被更新，也無法匯出任何內容。';

  @override
  String get ecuStudioRomChecksumDestinationConflict =>
      '檢查碼值會被寫入不得變更的位元組，例如受保護、未讀取或填充的位元組、內部 ID 或其他表格。無法匯出任何內容。';

  @override
  String get ecuStudioRomBlockerReferenceMissing => '資訊清單沒有記載此檔案適用的 ECU 設定檔。';

  @override
  String get ecuStudioRomBlockerSyntheticProfile =>
      '所選設定檔是測試用的合成設定檔，並未描述任何真實的 ECU。';

  @override
  String get ecuStudioRomBlockerAncestry =>
      '此檔案是編輯後的匯出檔，本 App 無法將它追溯到附有相符資訊清單的原始檔案。只有在這次使用期間接續編輯的匯出檔才能追溯，且其原始檔案須與其資訊清單一起開啟。';

  @override
  String get ecuStudioRomBlockerNotReadHere =>
      '本 App 不會從 ECU 讀取 ROM 檔案，因此沒有任何檔案經本 App 驗證為從 ECU 讀出的內容。資訊清單的記載不能代替這一點。';

  @override
  String get ecuStudioRomRefusedLayoutUnconfirmed =>
      '未匯出任何內容：定義與設定檔無法確認檢查碼表的位置、項目數量或計算方式。';

  @override
  String get ecuStudioRomRefusedDestination => '未匯出任何內容：檢查碼值會被寫入不得變更的位元組。';

  @override
  String get ecuStudioRomRefusedIdentification =>
      '未匯出任何內容：編輯後的檔案將不再符合其定義的內部 ID。';

  @override
  String get ecuStudioRomContinueExport => '接續編輯已儲存的匯出檔';

  @override
  String get ecuStudioRomContinuedExport =>
      '接續自這次使用期間儲存的匯出檔。該次編輯的紀錄只會在此畫面開啟期間保留。';

  @override
  String get ecuStudioRomOriginRecordedReadback =>
      '資訊清單記載此檔案是從 ECU 讀回的。本 App 無法確認這一點，因此將此檔案視為匯入的檔案。';
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get adapterErrorActivityAlert => '总线活动警示';

  @override
  String get adapterErrorBufferFull => '适配器缓冲区溢出';

  @override
  String get adapterErrorBus => '总线错误，可能是接线问题';

  @override
  String get adapterErrorBusBusy => '总线忙碌';

  @override
  String get adapterErrorBusInit => '总线初始化失败';

  @override
  String get adapterErrorCan => 'CAN 总线错误';

  @override
  String get adapterErrorData => '收到的数据不正确';

  @override
  String get adapterErrorFeedback => '信号反馈错误';

  @override
  String get adapterErrorInternal => '适配器内部错误';

  @override
  String get adapterErrorLowPowerAlert => '适配器即将进入低功耗模式';

  @override
  String get adapterErrorLowVoltageReset => '电压过低导致适配器重置';

  @override
  String get adapterErrorNoData => '没有收到回应（可能是暂时无回应，或车辆不支持）';

  @override
  String get adapterErrorStopped => '传输被中断';

  @override
  String get adapterErrorUnableToConnect => '无法与 ECU 通信，请确认点火开关已打开';

  @override
  String get adapterErrorUnknownCommand => '适配器不支持此指令';

  @override
  String get appTagline => '车辆实时遥测';

  @override
  String get appTitle => 'Telltale';

  @override
  String get appearanceSectionTitle => '外观';

  @override
  String get connectActivityAbortingPreviousConnection => '正在中止上一个连接，请稍候…';

  @override
  String get connectAnswerBleWithClassic =>
      '选 Bluetooth LE。不需要事先配对，直接在 App 里扫描 —— 就算它出现在系统的蓝牙配对清单里，也不要去配对，那条路走不通。如果扫描不到，那盒子上的 4.0 只是芯片规格，改用 Bluetooth Classic。';

  @override
  String get connectAnswerBleWithoutClassic =>
      '选 Bluetooth LE。不需要事先配对，直接在 App 里扫描 —— 就算它出现在系统的蓝牙配对清单里，也不要去配对，那条路走不通。如果扫描不到，先确认适配器有通电，或改试 Wi‑Fi；此主机未开放 Bluetooth Classic。';

  @override
  String get connectAnswerClassic =>
      '选 Bluetooth Classic。先在系统设置里配对完成，App 不能代替你配对。配对码多半是 1234 或 0000。';

  @override
  String get connectAnswerWifiDesktop => '选 Wi-Fi。先把这台设备连上那个网络，再回来输入地址。';

  @override
  String get connectAnswerWifiPhone => '选 Wi-Fi。先把手机连上那个网络，再回来输入地址。';

  @override
  String get connectBleBody =>
      'BLE 适配器无需事先配对。搜索后选择你的设备即可，常见名称有 OBDII、V-LINK、Vgate 或 IOS-Vlink。';

  @override
  String connectBleEmptyScan(String next) {
    return '搜索结束，没有找到 BLE 适配器。请依次确认：适配器的灯是否亮起 —— 多数 OBD 插座要将点火开关转到 ON 才供电；接着检查距离，先坐进车里再搜索。${next}BLE 适配器不需要、也不应该在系统设置里配对，那条路走不通。';
  }

  @override
  String get connectBleEmptyScanNextClassic =>
      '最后看盒子上的规格，如果写的是 2.0 或 3.0，那是 Bluetooth Classic，不会出现在这份清单里，请改用上面的 Bluetooth Classic。';

  @override
  String get connectBleEmptyScanNextWifi =>
      '最后看盒子上的规格：若写的是 2.0／3.0 或只有 Wi‑Fi，请改试 Wi‑Fi（此主机未开放 Bluetooth Classic）。';

  @override
  String get connectBlePermissionDeniedForever =>
      '蓝牙权限已被永久拒绝。系统不会再弹出授权提示，请到应用设置中打开。';

  @override
  String get connectBlePermissionNeeded => '需要蓝牙权限才能搜索。';

  @override
  String get connectBleScan => '搜索 BLE 设备';

  @override
  String get connectBleScanning => '搜索中…';

  @override
  String get connectBleUnavailableHost => 'Bluetooth LE 在此主机尚不可用';

  @override
  String get connectBluetoothOff => '蓝牙未打开，请先在系统设置打开蓝牙。';

  @override
  String get connectBluetoothPermissionDeniedForever =>
      '蓝牙权限已被永久拒绝，请到系统设置打开后再试。';

  @override
  String get connectBluetoothPermissionNeededForPairedList =>
      '需要蓝牙权限才能列出已配对的适配器。';

  @override
  String get connectBody => '插上 ELM327 适配器并打开点火开关，或使用内置模拟器。';

  @override
  String get connectCancel => '取消';

  @override
  String get connectClassicEmptyLinuxPort =>
      '找不到蓝牙串行端口（/dev/rfcomm*）。请先以 BlueZ 配对 ELM327，再用 rfcomm bind（或等效）创建 RFCOMM TTY 后重试。';

  @override
  String get connectClassicEmptyPaired =>
      '找不到已配对的适配器。请先到系统蓝牙设置完成配对（多数 ELM327 的配对码为 1234 或 0000）。';

  @override
  String get connectClassicEmptyWindowsPort =>
      '找不到蓝牙串行端口（COMx）。请先在 Windows 蓝牙设置中配对 ELM327，确认设备管理器中显示「Standard Serial over Bluetooth link」。';

  @override
  String get connectClassicListLinuxPort =>
      '这里列出 BlueZ 已绑定的蓝牙串口（/dev/rfcomm* 或等效端口）。列表为空表示系统尚未创建 RFCOMM 节点，并非 App 故障。';

  @override
  String get connectClassicListPaired =>
      '这里会列出系统中所有已配对的设备 —— 包括耳机和音箱，看起来像适配器的会排在前面。选错了直接点「取消」，不必等它自己失败，取消后可以立即改选其他设备。';

  @override
  String get connectClassicListWindowsPort =>
      '这里列出与蓝牙关联的 COM 端口（「Standard Serial over Bluetooth link」）。列表为空表示系统尚未创建虚拟串口，并非 App 故障。';

  @override
  String get connectClassicUnavailableHost =>
      'Bluetooth Classic（SPP）目前在 Android、macOS（IOBluetooth RFCOMM）、Windows（COM）与 Linux（/dev/rfcomm*）可用';

  @override
  String get connectClassicUnavailableIos => 'iOS 不开放第三方 App 使用蓝牙 SPP';

  @override
  String get connectConnect => '连接';

  @override
  String get connectDemoBody =>
      '模拟一台 2.0 L 涡轮增压四缸发动机，包含怠速、加速、巡航和减速循环，各信号保持物理关联（换挡时转速下降，但车速继续上升）。故障码、VIN 读取和 fastMode 批量查询均可完整使用。';

  @override
  String get connectDemoStart => '启动模拟器';

  @override
  String get connectHandshakeTitle => 'ELM327 初始化';

  @override
  String get connectHandshakeTitleLastAttempt => 'ELM327 初始化（上次尝试）';

  @override
  String get connectHeadline => '选择连接方式';

  @override
  String get connectIssueAdapterAcceptedThenSilent =>
      '适配器接受了连接，但在时限内没有回应。通常是它还没通电 —— 多数 OBD 插座要将点火开关转到 ON 才供电；也可能是另一个 App 已连接它，请先关闭那个 App 再试。';

  @override
  String connectIssueAdapterSilentOnReset(String command) {
    return '适配器没有回应重置指令（$command）。这个设备可能不是 ELM327 适配器，或是连到了错误的设备。';
  }

  @override
  String get connectIssueAdapterStoppedResponding => '适配器停止回应，连接已中断。';

  @override
  String get connectIssueConnectionSetupFailed =>
      '连接在建立过程中失败了。请确认适配器已通电且就在附近，然后再试一次。完整错误保留在下方的记录中。';

  @override
  String get connectIssueHandshakeIncomplete => '初始化未通过，适配器可能不兼容。';

  @override
  String connectIssueHandshakeStepFailed(String command, String reason) {
    return '初始化在 $command 失败（$reason）。请确认适配器已插好、车辆点火开关已打开。';
  }

  @override
  String get connectIssuePreviousConnectionStillAborting =>
      '上一个连接仍在中止中，适配器还没有释放。请等几秒再试一次。';

  @override
  String get connectLastAdapterConnect => '直接连接';

  @override
  String get connectLastAdapterForget => '忘记';

  @override
  String get connectLastAdapterTitle => '上次用的适配器';

  @override
  String get connectOpenAppSettings => '打开应用设置';

  @override
  String get connectOpenSystemSettings => '打开系统设置';

  @override
  String get connectOpeningConnection => '正在建立连接…';

  @override
  String get connectPairedPill => '已配对';

  @override
  String get connectQuestionBle => '包装盒、商品页面或设备名称上是否标有 BLE、4.0 或 5.0？';

  @override
  String get connectQuestionClassic => '都不是 —— 比较旧、盒子上写 2.0 或 3.0？';

  @override
  String get connectQuestionWifiDesktop =>
      '系统的 Wi-Fi 清单里多出一个网络（像 V-LINK、WiFi_OBDII）？';

  @override
  String get connectQuestionWifiPhone =>
      '手机的 Wi-Fi 清单里多出一个网络（像 V-LINK、WiFi_OBDII）？';

  @override
  String get connectSearchAgain => '重新搜索';

  @override
  String connectSignalStrength(int bars, int total) {
    return '信号强度 $bars/$total';
  }

  @override
  String get connectTranscriptKept => '这次尝试的完整往返记录已保留。把它带回来比一行提示信息更有用。';

  @override
  String get connectTransportBleDescription => 'GATT UART — 较新的低功耗适配器';

  @override
  String get connectTransportBleTitle => 'Bluetooth LE';

  @override
  String get connectTransportClassicDescription =>
      'RFCOMM / SPP — 最常见的平价 ELM327';

  @override
  String get connectTransportClassicTitle => 'Bluetooth Classic';

  @override
  String get connectTransportDemoDescription => '内置模拟 ECU，无需硬件即可完整体验';

  @override
  String get connectTransportDemoTitle => 'Demo 模拟器';

  @override
  String get connectTransportWifiDescription => 'TCP 端口，通常为 192.168.0.10:35000';

  @override
  String get connectTransportWifiTitle => 'Wi-Fi';

  @override
  String get connectWhichIntro => '不用管 SPP、GATT 这些名词。看你的适配器插上去之后怎么运作就好：';

  @override
  String get connectWhichNoteGuessing =>
      '猜错不会怎么样 —— 连不上就退回来换另一个试。真的卡住，先用最下面的「Demo 模拟器」确认 App 本身没问题。';

  @override
  String get connectWhichNoteIos =>
      'iPhone 只能用 Wi-Fi 或 BLE —— 一般的蓝牙 ELM327 在 iOS 上完全不能用，这是系统限制，换 App 也一样。';

  @override
  String get connectWhichTitle => '不确定要选哪一个？';

  @override
  String get connectWifiHostLabel => 'IP 地址';

  @override
  String get connectWifiHostRequired => '请输入适配器的 IP 地址。';

  @override
  String get connectWifiInstructionsDesktop =>
      '请先将这台电脑连上适配器发出的 Wi-Fi 热点，再输入其地址。系统若提示此网络连不上互联网，请选择继续使用。桌面系统一般会把热点当默认路由；不需要 Android 那套 Wi-Fi 路由绑定。';

  @override
  String get connectWifiInstructionsPhone =>
      '请先将手机连上适配器发出的 Wi-Fi 热点，再输入其地址。系统若问「此 Wi-Fi 连不上互联网，是否继续使用」，选继续使用。在 Android 上，Telltale 连接时会尝试把流量固定在 Wi-Fi 路由，避免被移动数据抢走。';

  @override
  String connectWifiPortInvalid(String value, int min, int max) {
    return '「$value」不是有效的端口号，有效范围为 $min–$max。';
  }

  @override
  String get connectWifiPortLabel => '端口';

  @override
  String connectWifiPortRequired(int port) {
    return '请输入端口号（多数适配器为 $port）。';
  }

  @override
  String get dashboardBatchedPolling => '批量读取';

  @override
  String get dashboardBatchingEnabled => '已启用批量';

  @override
  String get dashboardChoosePids => '选择 PID';

  @override
  String get dashboardEmptyBody => '前往 PID 页面选择想要监控的信号，它们会显示在这里。';

  @override
  String get dashboardEmptyTitle => '仪表盘为空';

  @override
  String get dashboardGenericObd => '通用 OBD';

  @override
  String get dashboardLocalRecordings => '本机记录';

  @override
  String get dashboardNotConnected => '未连接';

  @override
  String get dashboardPollingModeHelpAction => '关于读取模式';

  @override
  String get dashboardPollingModeHelpBatching =>
      '「已启用批量」表示 Telltale 可以将多个 PID 请求合并为一次交互，以减少往返次数：允许尝试合并请求，且批量功能没有被关闭。这仍只是许可，而非实测，因为某次交互是否合并请求，还取决于车辆确认支持哪些 PID，以及有多少请求正在等待。';

  @override
  String get dashboardPollingModeHelpObserved =>
      '「批量读取」表示本次连接中有一条 Mode 01 指令实际携带了多个 PID。这是对那次交互的记录，不保证下一次也会合并请求，也不是对吞吐量的主张。';

  @override
  String get dashboardPollingModeHelpRate =>
      'PIDs/s 是过去一秒观测到的速率，不是对延迟、新鲜度或准确度的保证。它会随适配器、总线、ECU、你选的 PID、每次回复的大小以及错误而变动。';

  @override
  String get dashboardPollingModeHelpSingle =>
      '「单次请求模式」表示每个 Mode 01 PID 都单独读取。Telltale 会在以下情况使用该模式：总线完全不接受合并请求（所有非 CAN 车辆都是如此）；尚无支持块回应，因为合并查询车辆尚未确认的 PID 会导致回复过短；或者合并请求的回复无法拆分，可能是回复被截断、适配器报告缓冲区已满而拒绝请求，或根本没有回应。读数仍会继续更新，这本身不代表连接失败。';

  @override
  String get dashboardPollingModeHelpTitle => '读取模式';

  @override
  String get dashboardSingleRequestMode => '单次请求模式';

  @override
  String get dashboardVinRead => '已读 VIN';

  @override
  String get dashboardWorkspaceGauges => '仪表';

  @override
  String get dashboardWorkspaceTrends => '趋势';

  @override
  String get datumBadgeCommunityDecode => '社区解码';

  @override
  String get datumBadgeDemo => '模拟';

  @override
  String get datumBadgeEstimated => '估算';

  @override
  String get datumBadgeExperimental => '实验';

  @override
  String get datumBadgeFieldVerified => '已实车验证';

  @override
  String get datumBadgeInvalid => '无效';

  @override
  String get datumBadgeJustUpdated => '刚更新';

  @override
  String get datumBadgeOutOfReferenceRange => '超出参考范围';

  @override
  String get datumBadgePartial => '部分';

  @override
  String get datumBadgeStale => '过期';

  @override
  String get datumBadgeTentativeDecode => '暂定解码';

  @override
  String get datumBadgeUnverified => '未验证';

  @override
  String get datumBadgeUnverifiedOnThisVehicle => '本车未验证';

  @override
  String get datumBadgeUserSupplied => '用户提供';

  @override
  String get datumGapModelYearUnknown => '车型年份未知';

  @override
  String get datumGapNoCatalogMatch => '目录无匹配';

  @override
  String get datumGapVinNotRead => 'VIN 未读到';

  @override
  String get datumNextStepEstimateOnly => '仅影响此项估算，其他读数仍可正常使用';

  @override
  String get datumNextStepGenericObd => '可继续通用 OBD，或手动选车、补参数';

  @override
  String get datumNextStepOtherReadings => '失败仅影响此项，其他读数仍可正常使用';

  @override
  String get datumNextStepRawOnly => '可查看原始回复和错误，但两者均不可当作正常数值。';

  @override
  String get datumReasonAssumptionsUnconfirmed => '假设尚未确认，仍会显示估算值。';

  @override
  String get datumReasonBusError => '总线错误';

  @override
  String get datumReasonFormulaError => '公式错误';

  @override
  String get datumReasonFuelEstimateMissingInputs => '油耗估算缺少必要输入';

  @override
  String get datumReasonHeaderNotOnThisBus => '标头不符本车总线';

  @override
  String get datumReasonHorsepowerEstimateMissingInputs => '马力估算缺少必要输入';

  @override
  String get datumReasonMalformedPacket => '坏数据包，只可查看原文';

  @override
  String get datumReasonNoAnswer => '无回应，应用将在约一分钟后重试';

  @override
  String get datumReasonNoReadingYet => '尚无读数';

  @override
  String get datumReasonNonFiniteValue => '非有限数值';

  @override
  String get datumReasonOutOfReferenceRangeKept => '超出正常参考范围，保留原始读数';

  @override
  String get datumReasonPidUnsupported => '此车辆不支持这个 PID';

  @override
  String get datumReasonUnsafeService => '此服务不是只读查询';

  @override
  String get datumReasonUnsafeServiceStopped => '此服务不是只读查询，因此未发送。';

  @override
  String get datumStatusAssumptions => '假设';

  @override
  String get datumStatusClose => '关闭';

  @override
  String get datumStatusFollowsData => '状态随数据';

  @override
  String get datumStatusDetailsHint => '点按查看读数状态说明';

  @override
  String get datumStatusUnverifiedExplanation =>
      '未验证表示此处没有该解码器在本车上进行实车比对的记录。这不代表读数错误，也不构成对其准确性的认证。数据新鲜程度和故障状态会分别显示。';

  @override
  String get datumStatusFormula => '公式';

  @override
  String get derivedAirflow => '空气流量';

  @override
  String get derivedEcuFuelTitle => 'ECU 油耗数据';

  @override
  String get derivedEcuReported => 'ECU 回报';

  @override
  String get derivedEngineHorsepower => '发动机功率';

  @override
  String get derivedEstimatedFuelTitle => '估算油耗';

  @override
  String get derivedEstimatesDetailsTitle => '估算公式与假设';

  @override
  String get derivedEstimatesTitle => '推算数值';

  @override
  String get derivedFuelUse => '油耗';

  @override
  String get derivedTorque => '扭矩';

  @override
  String get derivedUnavailableMessage => '等待车速与加速度数据后才能推算马力';

  @override
  String dtcBothSilentDetail(Object mode) {
    return '车辆没有回应 Mode $mode 查询，而 Mode 03 同样没有回应 — 因此不能判断这是车辆不支持，还是这次连接没有读到。';
  }

  @override
  String dtcCategoryFault(Object category) {
    return '$category相关故障';
  }

  @override
  String get dtcClear => '清除';

  @override
  String get dtcClearCancel => '取消';

  @override
  String get dtcClearConfirm => '确定清除';

  @override
  String get dtcClearDialogBody =>
      '这会清除已存储与待确认的故障码并熄灭故障灯，同时重置排放就绪状态 —— 车辆需要重新完成一轮自诊断才能通过验车。永久故障码（Mode 0A）无法清除。';

  @override
  String get dtcClearDialogFrameUnread =>
      '这次没有读到冻结帧，但不代表车上没有。先重新扫描一次，再决定要不要清除。';

  @override
  String dtcClearDialogFrames(Object codes) {
    return '连同 $codes 的冻结帧 —— 故障发生当下的转速、水温、负荷那一整份记录 —— 也会一起消失，而且故障再次发生前读不回来。';
  }

  @override
  String get dtcClearDialogTitle => '清除故障码？';

  @override
  String dtcClearDialogUnanswered(int count, Object categories) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这次扫描有 $count 个类别没有得到完整回应（$categories），可能还有你没看到的故障码。清除后就再也读不到了。',
    );
    return '$_temp0';
  }

  @override
  String get dtcClearCancelledBeforeSend => '清除已取消，指令尚未从应用发出。请重新扫描，如果仍想清除再试一次。';

  @override
  String get dtcClearConfirmed => '已送出清除指令。';

  @override
  String get dtcClearFailureDoNotRepeat =>
      '清除指令可能已经到达车辆。请勿再次发送清除指令 —— 第二次全车清除可能会重置可能已清除故障码的控制器的排放就绪状态。请重新扫描，查看还剩哪些故障码。';

  @override
  String get dtcClearFailureGeneric => '清除没有完成。请先重新扫描，看目前的故障码，再决定要不要再试。';

  @override
  String get dtcClearNotAccepted => '清除失败，没有控制器接受指令。可以再试一次。';

  @override
  String get dtcClearPartiallyConfirmed =>
      '已有控制器回报清除完成，但其余控制器未能确认。不要再送一次清除 —— 重复清除会让已完成的控制器再一次重置排放就绪状态。请重新扫描确认结果。';

  @override
  String get dtcClearPreviousConnectionUnconfirmed =>
      '上一次连接送出过清除指令，结果没有确认。请先重新扫描，确认哪些故障码还在，再决定要不要清除。';

  @override
  String get dtcClearRescanSettled => '上一次清除的结果未能完全确认，以下是重新扫描后的实际状况。';

  @override
  String get dtcClearSentUnconfirmed =>
      '清除指令已发送，但响应在传输过程中损坏，无法确定车辆是否已清除故障码。请重新扫描确认；不要再发送清除指令 —— 如果已经成功，重复清除会重置排放就绪状态。';

  @override
  String get dtcClearTimeout => '清除指令送出后没有回应，未能确认是否已清除。请重新扫描确认。不要直接再清除一次。';

  @override
  String get dtcClearUnexpected => '清除失败，未能确认车辆是否已清除，请重新扫描确认。不要直接再清除一次。';

  @override
  String get dtcClearing => '清除中…';

  @override
  String get dtcScanDisconnectedMidScan => '连接在扫描途中中断，这次扫描没有完成。';

  @override
  String get dtcScanInterrupted =>
      '扫描在中途被中断（可能是切换到其他 App 或连接变更），没有得到完整结果。请重新扫描。';

  @override
  String get dtcCompleteCleanBody => '这代表每个回复的控制器都回报无故障码，不代表车上每个模块都已被问到。';

  @override
  String get dtcCompleteCleanTitle => '已回应的控制器均未报告故障码。';

  @override
  String dtcControllerLabel(Object controller) {
    return '控制器 $controller';
  }

  @override
  String get dtcDismiss => '关闭';

  @override
  String dtcFreezeFrameBody(Object code) {
    return '$code 被确认的那一刻，这个控制器记下的数值。清除故障码会一并销毁这份记录。';
  }

  @override
  String get dtcFreezeFrameContentsUnknown =>
      '这个控制器有冻结帧，但没有回应询问其中有哪些项目的查询，因此无法读取内容。重新扫描可能有效。';

  @override
  String get dtcFreezeFrameNothingDecodable => '这个控制器有冻结帧，但其中没有本 App 能解读的项目。';

  @override
  String get dtcFreezeFrameTitle => '故障发生当下的车况';

  @override
  String dtcFreezeFrameUndecodable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 个项目在这份冻结帧里，本 App 没有对应的换算公式，所以没有列出。',
    );
    return '$_temp0';
  }

  @override
  String dtcFreezeFrameUnreadItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个项目这次没有读回来（可能是时间不够或控制器没回应）。重新扫描可能会读到。',
    );
    return '$_temp0';
  }

  @override
  String get dtcFreezeFrameUnreadPanel =>
      '这次没有读到冻结帧 —— 不代表车上没有。请先重新扫描再决定要不要清除故障码，因为清除会永久销毁故障当下的记录。如果每次扫描都一样，可能是这台车不提供。';

  @override
  String dtcGroupHeader(Object label, Object mode, int count) {
    return '$label（Mode $mode）· $count';
  }

  @override
  String get dtcHeadline => '故障码';

  @override
  String get dtcListSeparator => '、';

  @override
  String get dtcManufacturerSpecific => '原厂自定义码 — 需查阅该车系维修手册';

  @override
  String get dtcMilOff => '故障灯没有亮';

  @override
  String get dtcMilOn => '故障灯亮着';

  @override
  String get dtcMonitorBoostPressure => '增压压力';

  @override
  String get dtcMonitorCatalyst => '催化转化器';

  @override
  String get dtcMonitorComponents => '综合组件监控';

  @override
  String get dtcMonitorEgr => 'EGR / VVT 系统';

  @override
  String get dtcMonitorEvaporative => '蒸发排放系统';

  @override
  String get dtcMonitorExhaustSensor => '排气传感器';

  @override
  String get dtcMonitorFuelSystem => '燃油系统监控';

  @override
  String get dtcMonitorGasolineParticulateFilter => '汽油微粒滤清器（GPF）';

  @override
  String get dtcMonitorHeatedCatalyst => '加热型催化转化器';

  @override
  String get dtcMonitorMisfire => '失火监控';

  @override
  String get dtcMonitorNmhcCatalyst => 'NMHC 催化转化器';

  @override
  String get dtcMonitorNoxAftertreatment => 'NOx / SCR 后处理';

  @override
  String get dtcMonitorOxygenSensor => '氧传感器';

  @override
  String get dtcMonitorOxygenSensorHeater => '氧传感器加热';

  @override
  String get dtcMonitorParticulateFilter => '微粒滤清器';

  @override
  String get dtcMonitorSecondaryAir => '二次空气喷射';

  @override
  String dtcNoDescriptionForSubsystem(Object subsystem) {
    return '$subsystem — 本 App 没有这一码的详细说明';
  }

  @override
  String get dtcNotConnectedBody => '需要连上 ELM327 适配器或启动模拟器才能读取故障码。';

  @override
  String get dtcNotConnectedTitle => '尚未连接';

  @override
  String get dtcNotScanned => '尚未扫描';

  @override
  String dtcPartialCleanOptionalGaps(int count, Object controllers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '三个类别的查询均已完成。有 $count 个控制器（$controllers）既未实现待确认故障码，也未实现永久故障码 —— 这在许多车辆上属于正常情况，但也因此无法断言这辆车没有故障。',
    );
    return '$_temp0';
  }

  @override
  String get dtcPartialCleanTitle => '已回应的类别均未报告故障码。';

  @override
  String dtcPartialCleanUnanswered(Object categories) {
    return '$categories 没有回应，状态未能确认 — 这不等于车辆没有问题。';
  }

  @override
  String dtcPartialCodesRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这个类别中止前已读到 $count 个故障码，但覆盖范围不完整：',
    );
    return '$_temp0';
  }

  @override
  String dtcPartiallyAnsweredDetail(Object message) {
    return '这个类别只有部分控制器回应，其余没有回复，因此不能当作全车的结果。$message';
  }

  @override
  String get dtcReadFailed => '读取失败';

  @override
  String dtcReadFailureDetail(Object label, Object mode, Object message) {
    return '$label（Mode $mode）：$message';
  }

  @override
  String get dtcReadinessAllComplete => '这个控制器负责的监控项目都已完成。';

  @override
  String dtcReadinessIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 项没有完成，现在去验车可能不会过。',
    );
    return '$_temp0';
  }

  @override
  String get dtcReadinessSaysNothing =>
      '这个控制器没有回报任何监控项目 —— 它可能不负责排放监控，这不代表已经就绪。';

  @override
  String get dtcReadinessTitle => '排放就绪状态';

  @override
  String get dtcRescanFirst => '请先重新扫描';

  @override
  String get dtcRetry => '重试';

  @override
  String get dtcScanBody => '读取 Mode 03 已存储、Mode 07 待确认与 Mode 0A 永久故障码。';

  @override
  String get dtcScanTitle => '扫描车辆故障码';

  @override
  String get dtcScanning => '扫描中…';

  @override
  String dtcSelfReportedCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这个控制器自报有 $count 个已确认的故障码。',
    );
    return '$_temp0';
  }

  @override
  String get dtcSelfReportedNoCodes => '这个控制器自报没有已确认的故障码。';

  @override
  String get dtcSilentCategoryHeadline => '这个类别没有回应';

  @override
  String get dtcSilentPendingDetail =>
      '待确认故障码（Mode 07）没有回应。可能是该 ECU 未实现这项服务，也可能是这次没有读到 —— 没有回应无法区分这两种情况，也不能当作「没有待确认故障」。已存储故障码的结果不受影响。';

  @override
  String get dtcSilentPermanentDetail =>
      '永久故障码（Mode 0A）没有回应。这个类别在 2010 年前后才随新一代 OBD-II 引入，较旧的车辆不一定支持 —— 但没有回应也可能只是这次没读到，两者无法区分。已存储故障码的结果不受影响。';

  @override
  String get dtcStartScan => '开始扫描';

  @override
  String dtcStoredSilentDetail(Object mode) {
    return '车辆没有回应 Mode $mode 查询，因此未能确认是否有已存储的故障码。这与「没有故障码」不是同一件事。';
  }

  @override
  String dtcTotalCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '共 $count 个故障码',
    );
    return '$_temp0';
  }

  @override
  String get dtcUnconfirmed => '未能确认';

  @override
  String get dtcUnknownError => '未知错误';

  @override
  String get dtcUnknownMonitor => '未知监控项目';

  @override
  String get dtcVerdictCompleteClean => '已回应的控制器没有故障码';

  @override
  String get dtcVerdictPartialClean => '部分未确认';

  @override
  String get fieldEventBody =>
      '只在车辆完全停妥时，由乘客或停车中的操作人员按下。事件会与 OBD 原始数据使用同一条时间轴并尝试立即保存。';

  @override
  String get fieldEventEngineStarted => '发动机启动';

  @override
  String get fieldEventHeading => '实车事件标记';

  @override
  String get fieldEventIgnitionOn => '点火开关 ON';

  @override
  String get fieldEventMemoryOnly => '已记录在本次会话中，但自动保存失败 —— 请立即导出通信记录。';

  @override
  String fieldEventRecorded(String marker) {
    return '已记录并保存：$marker';
  }

  @override
  String get fieldEventRoadTestStarted => '道路测试开始';

  @override
  String get fieldEventThrottleBlip => '轻踩油门';

  @override
  String get fieldEventUnavailable => '目前没有可记录的实车连接。';

  @override
  String get gaugeNoData => '无数据';

  @override
  String gaugeNoDataBecause(String reason) {
    return '无数据 — $reason';
  }

  @override
  String gaugeReadingStale(String reading) {
    return '$reading（数据已过期）';
  }

  @override
  String get gaugeUnsupportedByVehicle => '此车辆不支持';

  @override
  String get handshakeNoteAborted => '前面的步骤失败后已停止';

  @override
  String get handshakeNoteEcuRefusedSupportQuery => 'ECU 拒绝了支持情况查询（否定响应）';

  @override
  String get handshakeNoteEcuSilent => 'ECU 没有回应';

  @override
  String get handshakeNoteNotAcknowledged => '适配器未确认此指令';

  @override
  String get handshakeNoteNotModeOnePositiveReply => '回应不是 Mode 01 的正向回复';

  @override
  String get handshakeNotePidEchoMismatch => '回复中回显的 PID 与请求的不符';

  @override
  String get handshakeNoteSupportMaskTooShort => '支持情况响应过短（需要 41 00 外加四个字节）';

  @override
  String get handshakeNoteTimedOut => '超时';

  @override
  String get handshakeStepAdapterVersion => '读取适配器版本';

  @override
  String get handshakeStepAdaptiveTiming => '启用自适应计时，采用数据手册推荐的设置';

  @override
  String get handshakeStepBatteryVoltage => '读取电瓶电压';

  @override
  String get handshakeStepDeviceIdentity => '读取设备识别字符串';

  @override
  String get handshakeStepEchoOff => '关闭指令回显';

  @override
  String get handshakeStepLinefeedsOff => '关闭换行字符';

  @override
  String get handshakeStepMemoryOff => '关闭内存写入';

  @override
  String get handshakeStepNoReason => '无回应';

  @override
  String get handshakeStepProtocolAuto => '自动检测总线协议';

  @override
  String get handshakeStepProtocolDescription => '读取协议描述';

  @override
  String get handshakeStepProtocolNumber => '读取协议编号';

  @override
  String get handshakeStepReset => '软件重置适配器';

  @override
  String get handshakeStepResponseTimeout => '设置回应超时 ~408ms';

  @override
  String get handshakeStepSpacesOff => '关闭空格，减少三分之一的传输量';

  @override
  String get handshakeStepSupportProbe => '查询 ECU 支持的 PID（确认车辆已回应）';

  @override
  String get languageSaveFailed => '未能保存语言设置，请再试一次。';

  @override
  String get languageSectionTitle => 'Language / 语言';

  @override
  String get navDashboard => '仪表盘';

  @override
  String get navDtc => '故障码';

  @override
  String get navPerformance => '计时';

  @override
  String get navPid => 'PID';

  @override
  String get navSettings => '设置';

  @override
  String get performanceArm => '准备计时';

  @override
  String get performanceDisclaimer =>
      '成绩以 OBD 车速信号为准。多数车辆的车速表本身有 1–3 km/h 的正偏差，且信号更新率约每秒 10–20 次，因此结果仅供参考，不等同于专业测试设备。';

  @override
  String get performanceHeadline => '加速测试';

  @override
  String get performanceNoSpeedSignal => '目前没有有效的车速信号（PID 010D）。加速测试需要它才能计时。';

  @override
  String get performanceNotConnectedBody => '加速测试需要实时车速数据，请先连接或启动模拟器。';

  @override
  String get performanceNotConnectedTitle => '尚未连接';

  @override
  String get performancePeakSpeed => '最高车速';

  @override
  String get performanceReset => '重置';

  @override
  String get performanceSecondsUnit => '秒';

  @override
  String get performanceSpeedGaugeLabel => '车速';

  @override
  String get performanceSpeedTraceHeading => '速度轨迹';

  @override
  String get performanceSplitsHeading => '分段成绩';

  @override
  String get performanceStateAborted => '这次计时未完成，以下为中止前的记录';

  @override
  String get performanceStateAwaitingSpeedSignal => '等待车速信号';

  @override
  String performanceStateAwaitingStandstill(String speed) {
    return '请先完全停车 — 目前 $speed km/h';
  }

  @override
  String performanceStateFinished(int target) {
    return '完成 0 → $target km/h';
  }

  @override
  String get performanceStateIdle => '选择目标车速后开始';

  @override
  String get performanceStateRunning => '计时中';

  @override
  String get performanceStateStaged => '已就绪 — 起步即开始计时';

  @override
  String get performanceSubhead => '由静止起步计时至目标车速';

  @override
  String get performanceTargetSpeedHeading => '目标车速';

  @override
  String get pidActionCancel => '取消';

  @override
  String get pidActionDelete => '删除';

  @override
  String get pidArrangeBody => '拖动调整顺序。仪表盘从左到右、从上到下排列，排在前面的会最先看到。';

  @override
  String get pidArrangeEmptyMessage => '请先在列表中启用几项，再回来排列顺序。';

  @override
  String get pidArrangeEmptyTitle => '还没有启用任何 PID';

  @override
  String pidBulkActionAddConfirmed(int count) {
    return '加入已确认的 $count 项';
  }

  @override
  String get pidBulkActionAllActive => '已全部启用';

  @override
  String get pidBulkActionIncomplete => '扫描数据不完整';

  @override
  String get pidBulkActionLocked => '录制中不能变更';

  @override
  String get pidBulkActionPending => '等待扫描结果';

  @override
  String get pidBulkActionZero => '没有已确认支持的 PID';

  @override
  String pidBulkAddCount(int count) {
    return '加入 $count 项';
  }

  @override
  String pidBulkAddDialogTitle(int count) {
    return '加入 $count 项已确认支持 PID？';
  }

  @override
  String pidBulkAdded(int count) {
    return '已加入 $count 项已确认支持 PID。';
  }

  @override
  String pidBulkUnconfirmedBlocks(int count) {
    return '仍有 $count 个支持区块未确认，这次只加入已有正面证据的项目。';
  }

  @override
  String pidBulkWillAdd(int count) {
    return '将加入 $count 项。启用的 PID 越多，单项数据的更新频率可能降低。';
  }

  @override
  String pidCapabilityConfirmedCount(int confirmed) {
    return '确认 $confirmed 项';
  }

  @override
  String get pidCapabilityCoverageNone => '尚未确定连续覆盖范围';

  @override
  String pidCapabilityCoverageThroughEnd(String through) {
    return '连续覆盖 01–$through（已到末尾）';
  }

  @override
  String pidCapabilityCoverageThroughUnknown(String through) {
    return '连续覆盖 01–$through（后续未知）';
  }

  @override
  String get pidCapabilityPhaseAttemptFinished => '本次支持扫描已完成';

  @override
  String get pidCapabilityPhaseInterrupted => '支持扫描已中断';

  @override
  String get pidCapabilityPhaseNotStarted => '尚未开始扫描';

  @override
  String get pidCapabilityPhaseRunning => '正在确认车辆支持项目';

  @override
  String pidCapabilitySemantics(String phase, int confirmed, int unknown) {
    return '车辆支持 PID。$phase。确认 $confirmed 项。未知区块 $unknown 个。';
  }

  @override
  String get pidCapabilityTitle => '车辆支持 PID';

  @override
  String pidCapabilityUnknownBlocks(int unknown) {
    return '未知区块 $unknown';
  }

  @override
  String pidEditorCollision(String name) {
    return '已经有一个自定义 PID 使用这组设置（$name）。请改用不同的模式 + PID、标头或名称后缀。';
  }

  @override
  String pidEditorDeleteBody(String name) {
    return '「$name」的定义将被删除，仪表盘上的对应仪表也会消失，此操作无法撤销。';
  }

  @override
  String get pidEditorDeleteTitle => '删除这个 PID？';

  @override
  String get pidEditorDiscard => '放弃';

  @override
  String get pidEditorDiscardBody => '这个 PID 的修改还没有保存，离开后会遗失。';

  @override
  String get pidEditorDiscardTitle => '放弃未保存的变更？';

  @override
  String pidEditorEquationHelper(String valSyntax) {
    return 'A..N 对应回应字节；可用 SIGNED()、ABS()、LOG10()、$valSyntax、BARO';
  }

  @override
  String get pidEditorFieldEquation => '表达式';

  @override
  String get pidEditorFieldHeader => 'CAN 标头';

  @override
  String get pidEditorFieldMax => '最大值';

  @override
  String get pidEditorFieldMin => '最小值';

  @override
  String get pidEditorFieldModeAndPid => '模式 + PID';

  @override
  String get pidEditorFieldName => '名称';

  @override
  String get pidEditorFieldSample => '测试用回应字节';

  @override
  String get pidEditorFieldShortName => '简称（显示在仪表上）';

  @override
  String get pidEditorFieldUnits => '单位';

  @override
  String get pidEditorHeaderHelper => '7E0 = 发动机';

  @override
  String get pidEditorKeepEditing => '继续编辑';

  @override
  String get pidEditorModeAndPidHelper => '例如 010C 或 221101';

  @override
  String get pidEditorSampleHelper => '输入十六进制，实时预览计算结果';

  @override
  String get pidEditorSave => '保存';

  @override
  String get pidEditorSectionFormula => '公式';

  @override
  String get pidEditorSectionIdentity => '识别';

  @override
  String get pidEditorSectionQuery => '查询';

  @override
  String get pidEditorSectionRangeAndPriority => '仪表量程与优先级';

  @override
  String get pidEditorTitleEdit => '编辑 PID';

  @override
  String get pidEditorTitleNew => '添加自定义 PID';

  @override
  String pidExportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get pidExportNoCustomPids => '目前没有自定义 PID 可导出。';

  @override
  String get pidImportNothingToImport => '没有可导入的定义。';

  @override
  String pidImportLandedClean(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 项自定义 PID。',
    );
    return '$_temp0';
  }

  @override
  String pidImportLandedWithNotes(int count, String notes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '导入 $count 项，$notes。',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteSkippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行有问题已略过',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDefaultedRanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行应用了默认量程',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项覆盖了现有定义',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDuplicatesInFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行与文件内其他行重复已略过',
    );
    return '$_temp0';
  }

  @override
  String get pidImportPickerFailed => '未能打开文件选择器。';

  @override
  String get pidImportReadFailed => '读取文件失败。';

  @override
  String get pidListSeparator => '、';

  @override
  String get pidManagerActiveOnly => '只显示已启用';

  @override
  String get pidManagerAdd => '添加';

  @override
  String get pidManagerArrangeDashboard => '排列仪表盘';

  @override
  String pidManagerCounts(int active, int total) {
    return '已启用 $active 项 · 共 $total 项可用';
  }

  @override
  String get pidManagerExportCsv => '导出自定义 PID';

  @override
  String get pidManagerExportTorqueCsv => '导出 Torque 兼容 CSV';

  @override
  String get pidManagerExportHumanReport => '导出人类可读 PID 报表';

  @override
  String get pidManagerHeadline => 'PID 管理';

  @override
  String get pidManagerImportCsv => '导入 CSV';

  @override
  String get pidManagerMoreActions => '更多';

  @override
  String get pidManagerNoMatchMessage => '换个关键字，或创建一个自定义 PID。';

  @override
  String get pidManagerNoMatchTitle => '没有符合的 PID';

  @override
  String get pidManagerPowertrainBatteryCatalog => '大电池目录';

  @override
  String get pidManagerSearchHint => '搜索名称或 PID 代码…';

  @override
  String get pidPickCsvDialogTitle => '选择 PID 定义 CSV';

  @override
  String get pidPillCustom => '自定义';

  @override
  String get pidPillUnsupported => '不支持';

  @override
  String get pidPreviewCannotEvaluate => '不能计算';

  @override
  String get pidPreviewResultLabel => '计算结果';

  @override
  String pidPreviewSubstituted(double value, String dependencies) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '预览时以 $valueString 代入 $dependencies；实际数值会在连接后由该 PID 提供。';
  }

  @override
  String get pidPreviewTitle => '实时预览';

  @override
  String get pidPriorityHigh => '高';

  @override
  String get pidPriorityLow => '低';

  @override
  String get pidPriorityMedium => '中';

  @override
  String get pidPriorityVeryLow => '极低';

  @override
  String get pidRowEdit => '编辑';

  @override
  String pidRowShowOnDashboard(String name) {
    return '在仪表盘显示 $name';
  }

  @override
  String pidRowStaleUnits(String units) {
    return '$units · 已过期';
  }

  @override
  String powertrainAuthorizationGranted(String profile) {
    return '已启用 $profile 的电池信号（本次连接）';
  }

  @override
  String powertrainAuthorizationRefused(String reason) {
    return '无法启用：$reason';
  }

  @override
  String get powertrainCancel => '取消';

  @override
  String powertrainCatalogCounts(int profiles, int probeable) {
    return '$profiles 个车型 · $probeable 个可单次读取';
  }

  @override
  String get powertrainCatalogLoadFailedBody => '完整性验证没有通过，因此没有显示或安装任何车型数据。';

  @override
  String get powertrainCatalogLoadFailedTitle => '离线目录未能加载';

  @override
  String get powertrainCatalogNotVerified => '目录尚未通过验证，不能安装。';

  @override
  String get powertrainCatalogRevalidate => '重新验证';

  @override
  String get powertrainCatalogScopeNote =>
      '目录很广，但「找到数据」不等于「支持你的车」。仅供研究的条目永远没有指令。Mode 22 实验条目可安装并轮询，但每个数值都标为未验证；Mode 21 实验条目每次确认后只读一次。';

  @override
  String get powertrainCatalogSearchHint => '搜索品牌、车型、版本或市场…';

  @override
  String get powertrainCatalogTitle => '大电池车型目录';

  @override
  String get powertrainChooseCommandNote => '每次只送一条，不扫描、不批量、不自动重试。';

  @override
  String get powertrainChooseCommandTitle => '选择一条固定只读查询';

  @override
  String get powertrainClose => '关闭';

  @override
  String get powertrainConfirmAccept => '就是这台车';

  @override
  String get powertrainConfirmBody =>
      '已安装的车型信号要先确认这台车就是该车型，本次连接才会开始读取。确认只对这次连接有效。';

  @override
  String get powertrainConfirmButton => '确认车辆';

  @override
  String get powertrainConfirmDialogBody =>
      '确认后，这个车型配置的只读电池查询会在本次连接内定期轮询。车型配置不符可能得到看似合理但错误的数字——不确定就取消。';

  @override
  String get powertrainConfirmDialogTitle => '确认连接中的车辆';

  @override
  String get powertrainConfirmTitle => '车辆电池信号待确认';

  @override
  String get powertrainConnectFirst => '请先连接；实验授权不会跨连接保留。';

  @override
  String get powertrainConnectionChanged => '连接已改变，请对新的连接重新确认车辆。';

  @override
  String get powertrainEnableLabInSettings => '请先到设置打开「大电池证据实验室」（实验功能）。';

  @override
  String get powertrainEvidencePhysicalVehicle => '项目实车';

  @override
  String get powertrainEvidenceSourceBacked => '来源数据';

  @override
  String get powertrainEvidenceSyntheticRig => '合成测试台';

  @override
  String get powertrainExperimentalDataDisclosure =>
      '这是来源作者标示的候选读取，不是原厂或跨车款安全保证；ELM327 只负责转送命令。原始指令与回复会留在本机诊断记录，不会由此功能自动上传；解码值不会安装成 PID 或加入仪表。取消不影响一般 OBD 功能。';

  @override
  String get powertrainExperimentalDialogTitle => '单次实验只读确认';

  @override
  String get powertrainExperimentalIdentityAck =>
      '我已核对来源已知的市场、车型与车型年份，并接受未证实字段';

  @override
  String get powertrainExperimentalParkedAck => '车辆已安全停妥；我知道这只读一次，数字仍可能不适用';

  @override
  String powertrainExperimentalWireLine(String responder, int bytes) {
    return '只接受 RX $responder，有效载荷长度 $bytes 字节';
  }

  @override
  String get powertrainFieldListSeparator => '、';

  @override
  String get powertrainFieldMarket => '市场';

  @override
  String get powertrainFieldModel => '车型';

  @override
  String get powertrainFieldModelYear => '车型年份';

  @override
  String get powertrainFieldVariant => '版本';

  @override
  String get powertrainFilterAll => '全部';

  @override
  String get powertrainIdentityEvidenceExact => '直接证据';

  @override
  String get powertrainIdentityEvidenceNone => '无';

  @override
  String get powertrainIdentityEvidenceSourcePartial => '部分证据';

  @override
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed) {
    return '来源身份证据：$fields\n未证实字段：$unconfirmed';
  }

  @override
  String get powertrainIdentityEvidenceUnknown => '未知';

  @override
  String get powertrainInstallButton => '安装电池信号';

  @override
  String get powertrainInstallConfirm => '安装';

  @override
  String get powertrainInstallDialogTitle => '安装车型电池信号';

  @override
  String get powertrainInstallDisclosureCommunity =>
      '安装只是把只读电池 PID 加进 PID 管理。开始读取前，每次连接都要在仪表盘确认「这台车就是这个车型」。数据来自社区来源并经独立比对，仍非原厂保证。';

  @override
  String get powertrainInstallDisclosureExperimental =>
      '安装只是把只读电池 PID 加进 PID 管理。开始读取前，每次连接都要在仪表盘确认「这台车就是这个车型」。这是实验解码，没有独立佐证要求，本车未验证，仍非原厂保证。';

  @override
  String get powertrainInstallDisclosureReady =>
      '安装只是把只读电池 PID 加进 PID 管理。开始读取前，每次连接都要在仪表盘确认「这台车就是这个车型」。来源数据较完整，仍非原厂保证。';

  @override
  String get powertrainInstallDisclosureResearchOnly =>
      '安装只是把只读电池 PID 加进 PID 管理。开始读取前，每次连接都要在仪表盘确认「这台车就是这个车型」。此条目仅供研究，不应安装。';

  @override
  String get powertrainInstallCatalogShaMissing =>
      '不能安装：这份目录快照没有已验证的 SHA-256，因此其中任何内容都不能信任。';

  @override
  String get powertrainInstallPersistFailed =>
      '无法安装：无法保存已安装车型配置列表。请再试一次；PID 管理没有添加任何项目。';

  @override
  String get powertrainInstallProfileNotInCatalog => '无法安装：此车型配置不在已验证的目录中。';

  @override
  String get powertrainInstallProfileNotInstallable =>
      '无法安装：此车型配置的状态不允许将其转为实时 PID。';

  @override
  String get powertrainInstallYearOutOfRange => '无法安装：该车型年份不在此车型配置记载的年份范围内。';

  @override
  String get powertrainInstallIdentityAck => '我的车辆符合上述市场、车型与车型年份';

  @override
  String get powertrainInstalledRemoveButton => '已安装 · 移除信号';

  @override
  String powertrainInstalledSignalsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已安装 $count 个信号。到 PID 页面加入仪表盘；每次连接需确认车辆。',
    );
    return '$_temp0';
  }

  @override
  String get powertrainNoMatchBody => '改用品牌、车型名称，或切换其他动力型式。';

  @override
  String get powertrainNoMatchTitle => '没有符合的车型';

  @override
  String get powertrainNotInstallableInThisRelease => '此版本不可安装';

  @override
  String powertrainPrimarySource(String name, String license) {
    return '主要来源：$name（$license）';
  }

  @override
  String get powertrainProbeChecksPassed => '已通过响应方、回显、精确长度、公式与范围检查。';

  @override
  String get powertrainProbeConnectForOneShot => '连接后单次只读';

  @override
  String get powertrainProbeConnectToTryOnce => '连接后可先单次试读';

  @override
  String get powertrainProbeDidNotFinish => '单次查询没有完成；没有发布或保留数值。';

  @override
  String get powertrainProbeEnableLabFirst => '先在设置打开实验室';

  @override
  String get powertrainProbeInProgress => '单次查询中…';

  @override
  String get powertrainProbeNoValuePublished => '没有发布数值；结构或解码错误会隔离到重新连接。';

  @override
  String get powertrainProbeOnceButton => '只读这一次';

  @override
  String get powertrainProbePassedTitle => '单次查询通过';

  @override
  String get powertrainProbePickOneRead => '选一条，只读一次';

  @override
  String get powertrainProbeReconnectFirst => '重新连接后再试';

  @override
  String get powertrainProbeRefusedTitle => '单次查询已拒绝';

  @override
  String get powertrainProbeTryOnceFirst => '先试读一次';

  @override
  String get powertrainProfileNotVerified => '车型配置不在已验证目录中';

  @override
  String get powertrainQuarantinedPill => '本次隔离 · 请重连';

  @override
  String get powertrainRefusedCatalogHashInvalid =>
      '未授权：目录的完整性哈希无效，因此其中任何内容都不能读取。';

  @override
  String get powertrainRefusedCommandNotInProfile => '未授权：该指令不属于此已验证车型配置自带的指令。';

  @override
  String get powertrainRefusedLabClosed => '在这次读取取得授权之前，大电池证据实验室已被关闭。';

  @override
  String get powertrainRefusedProfileFailedValidation =>
      '未授权：此车型配置未通过所选车型年份的目录验证。';

  @override
  String get powertrainRefusedProfileNotInCatalog => '未授权：此车型配置不在已验证的目录中。';

  @override
  String get powertrainRefusedProfileNotProbeable => '未授权：此车型配置不允许进行单次实验读取。';

  @override
  String get powertrainRefusedQuarantinedAfterRejectedRead =>
      '本次连接已隔离：先前一次单次读取没有通过结构检查。请重新连接后再试。';

  @override
  String get powertrainRefusedNotConnectedOrNotInForeground =>
      '这次单次读取没有开始：目前没有连接，或 App 不在前台。';

  @override
  String get powertrainRefusedNoLiveAuthorization =>
      '这次单次读取没有开始：目前没有持有单次授权。授权不存在、已过期、冷却中或已被隔离。';

  @override
  String get powertrainRefusedDiscardedAtLifecycleBoundary =>
      '单次读取进行期间，连接或前台状态发生了变化，因此结果已丢弃而未显示。没有任何失败，也没有保留任何结果。';

  @override
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap) {
    return '本次连接已隔离：同一个指令已经尝试 $attemptCap 次。请重新连接后再试。';
  }

  @override
  String get powertrainResearchOnlyNeverQueries => '仅供研究，不会查询';

  @override
  String get powertrainRestoreStorageErrorRetry =>
      '恢复先前的安装项时发生存储错误，已重新安排重试，请再试一次。';

  @override
  String powertrainSecondarySource(String name, String license) {
    return '独立佐证：$name（$license）';
  }

  @override
  String powertrainSignalCount(int count) {
    return '$count 个信号';
  }

  @override
  String powertrainSourceSha256(String hash) {
    return '源文件 SHA-256：$hash…';
  }

  @override
  String get powertrainStatusCommunity => '社区数据 · 未验证';

  @override
  String get powertrainStatusExperimental => '实验 · 未验证';

  @override
  String get powertrainStatusExperimentalProbeOnly => '实验单次只读';

  @override
  String get powertrainStatusReady => '来源较完整';

  @override
  String get powertrainStatusResearchOnly => '仅研究';

  @override
  String powertrainUninstalledSignalsSnack(String name) {
    return '已移除 $name 的已安装信号。';
  }

  @override
  String powertrainVehicleYearFixed(int year) {
    return '车型年份：$year';
  }

  @override
  String get powertrainVehicleYearLabel => '车型年份';

  @override
  String get recommendedPurchaseDisclosure =>
      '这是维护者的推广分成链接；符合条件的购买可能为维护者带来佣金。这不是适配器认证或购买保证。商品页面内容与硬件版本可能变更，购买前请核对完整型号与 NCC 号码。你也可以自行寻找其他卖家。';

  @override
  String get recommendedPurchaseHeading => '推荐适配器';

  @override
  String recommendedPurchaseModelLine(String model, String approval) {
    return '型号 $model · NCC $approval';
  }

  @override
  String recommendedPurchaseNoAdapterYet(String store) {
    return '还没有适配器？在$store看推荐款';
  }

  @override
  String recommendedPurchaseOpenFailed(String store) {
    return '未能打开$store链接';
  }

  @override
  String get recommendedPurchaseShortDisclosureAction => '完整说明在设置';

  @override
  String get recommendedPurchaseShortDisclosureLead => '这是推广分成链接，不是适配器认证。';

  @override
  String get recommendedPurchaseStoreShopee => 'Shopee';

  @override
  String recommendedPurchaseViewOnStore(String store) {
    return '在$store查看';
  }

  @override
  String get semanticsFieldSeparator => '，';

  @override
  String get settingsAdapterConcernsFooter =>
      '这些是适配器自述中不一致之处，并非它读错车辆数据的证据。要确认数值，唯一方法是进行第二次独立测量（见实车指南）。';

  @override
  String get settingsAdapterNoContradictions =>
      '没有发现自述矛盾。这只表示它对自己的描述前后一致 —— 既不代表它是原厂芯片，也不代表它回报的数值正确。版本号在仿制品上就是一段可以任意填的文本。';

  @override
  String get settingsAdapterNoVersion => '（未回报版本）';

  @override
  String get settingsAdapterSelfReportTitle => '适配器自述';

  @override
  String get settingsBatteryLabDialogBody =>
      '这些是逆向工程来源的候选数据，不是原厂文档，也不代表 Telltale 支持你的车辆。即使是只读查询也可能唤醒控制器；解码后的数字可能看似合理，但仍可能不适用。';

  @override
  String get settingsBatteryLabDialogTitle => '打开大电池证据实验室';

  @override
  String get settingsBatteryLabDisableNotSaved =>
      '本次运行已关闭大电池实验功能，但未能保存设置；下次启动可能再显示实验入口，每条查询仍需单独确认。';

  @override
  String get settingsBatteryLabEnableNotSaved => '未能保存大电池实验功能设置，功能维持关闭。';

  @override
  String get settingsBatteryLabEvidenceAck => '我知道来源数据与合成测试不能证明我的实车适用';

  @override
  String get settingsBatteryLabSwitchSubtitle =>
      '只显示来源完整、受哈希约束的单次只读查询。不会安装 PID、轮询、加入仪表或把研究数据当成支持。';

  @override
  String get settingsBatteryLabSwitchTitle => '大电池证据实验室（实验）';

  @override
  String get settingsBatteryLabUnlockReadOnly => '只解锁单次只读查询';

  @override
  String get settingsBatteryLabWireAck =>
      '我知道只会解锁目录内固定 Mode 21/22 地址的单次查询；不会解锁扫描、诊断会话、安全访问、写入或控制';

  @override
  String get settingsCancel => '取消';

  @override
  String get settingsCatalogChoose => '从官方目录选择';

  @override
  String get settingsCatalogCorrupt => '官方离线目录损坏或未能加载，没有应用任何数据。';

  @override
  String get settingsCatalogNothingApplicable =>
      '这笔官方配置没有可安全应用到目前公式的字段，原设置保持不变。';

  @override
  String get settingsCatalogScope =>
      '官方目录：美国 EPA、台湾经济部能源署、加拿大 NRCan。各快照只代表该市场，不是全球所有品牌或车型年份。';

  @override
  String get settingsCatalogVerifying => '验证离线目录中…';

  @override
  String get settingsCatalogChooseMarket => '选择要浏览的官方目录';

  @override
  String get settingsCatalogMarketTw => '台湾（经济部能源署）';

  @override
  String get settingsCatalogMarketUs => '美国（EPA）';

  @override
  String get settingsTwCertificationYear => '核发年份';

  @override
  String get settingsTwMake => '台湾品牌';

  @override
  String settingsTwPickerScope(int firstYear, int lastYear) {
    return '仅含 $firstYear–$lastYear 年的台湾市场认证条目。年份是能源署认证的公历年份，不是美国车型年份。品牌和车型名称相同也不等于 EPA 配置。';
  }

  @override
  String get settingsTwPickerTitle => '台湾官方车辆目录';

  @override
  String get settingsTwReferenceMassNotCurb => '参考车重不是 curb mass，不会应用。';

  @override
  String settingsTwWillApplyOnly(String fields) {
    return '只会应用：$fields。参考车重、VE、Cd、正面面积、Crr 与传动效率仍保持未解析。';
  }

  @override
  String get settingsClose => '关闭';

  @override
  String get settingsConnectionSection => '连接';

  @override
  String get settingsDiagnosticsSection => '诊断记录';

  @override
  String get settingsDisconnect => '断开连接';

  @override
  String settingsDrivetrainEfficiency(int percent) {
    return '传动效率 $percent %';
  }

  @override
  String settingsEpaApplyFields(int count) {
    return '应用 $count 个官方字段';
  }

  @override
  String get settingsEpaChooseExact => '选择一个精确配置';

  @override
  String get settingsEpaCloseNoFields => '关闭（没有可应用字段）';

  @override
  String settingsEpaConfiguration(int epaId) {
    return 'EPA 配置 $epaId';
  }

  @override
  String settingsEpaCylinders(int count) {
    return '$count 缸';
  }

  @override
  String get settingsEpaDriveUnknown => '驱动未知';

  @override
  String get settingsEpaFuelUnknown => '燃料未知';

  @override
  String get settingsEpaMake => 'EPA make（制造商部门）';

  @override
  String get settingsEpaModel => '车型';

  @override
  String get settingsEpaNoConfigurations => '这个车型没有可用配置';

  @override
  String get settingsEpaNoSafeFields => '此配置没有能安全应用到目前公式的字段；不会猜测。';

  @override
  String get settingsEpaPickInOrder => '依次选择车型年份、品牌与车型';

  @override
  String settingsEpaPickerScope(int firstYear, int lastYear) {
    return '仅限美国市场 $firstYear–$lastYear 的快照配置。同名车型仍需通过车型年份、变速箱、燃料与 EPA ID 加以区分。';
  }

  @override
  String get settingsEpaPickerTitle => '美国 EPA 官方车型目录';

  @override
  String settingsEpaWillApplyOnly(String fields) {
    return '只会应用：$fields。车重、VE、Cd、正面面积、Crr 与传动效率仍保持未解析。';
  }

  @override
  String get settingsEpaYear => '车型年份';

  @override
  String get settingsExperimentalSection => '实验功能';

  @override
  String get settingsFieldDisplacement => '排气量';

  @override
  String get settingsFieldDragCoefficient => '风阻系数 Cd';

  @override
  String get settingsFieldDrivetrain => '驱动方式';

  @override
  String get settingsFieldFrontalArea => '正面投影面积';

  @override
  String get settingsFieldFuel => '燃料';

  @override
  String get settingsFieldMass => '车重';

  @override
  String get settingsFieldMassWithDriver => '车重（含驾驶）';

  @override
  String get settingsFieldRollingResistance => '滚动阻力系数 Crr';

  @override
  String get settingsFieldVolumetricEfficiency => '容积效率 VE';

  @override
  String settingsFuelAfrAndDensity(double afr, int density) {
    return '空燃比 $afr · 密度 $density g/L';
  }

  @override
  String get settingsFuelAndDrivetrainSection => '燃料与驱动';

  @override
  String get settingsFuelTypeLabel => '燃料种类';

  @override
  String get settingsGaugeSkinBody =>
      '不只是换颜色 —— 每一种的刻度盘形状、指针、动态都不一样。深色与浅色底下都可以用。';

  @override
  String get settingsGaugeSkinTitle => '仪表样式';

  @override
  String get settingsGoToConnect => '前往连接';

  @override
  String get settingsHeadline => '设置';

  @override
  String get settingsLicenseLegalese => '大电池数据的来源、转换方式与重用条款都随本 App 一并附上。';

  @override
  String get settingsListSeparator => '、';

  @override
  String get settingsManualCommandBody =>
      '直接送一条指令给适配器，例如 ATI、ATDPN、0100。会排在一般轮询的同一条队列上，不会插队。';

  @override
  String get settingsManualCommandFieldLabel => '指令';

  @override
  String get settingsManualCommandNoContent => '（没有回应内容）';

  @override
  String get settingsManualCommandSend => '发送';

  @override
  String get settingsManualCommandTitle => '手动指令';

  @override
  String get settingsNotConnected => '未连接';

  @override
  String get settingsOpenSourceLicenses => '开源软件和数据许可';

  @override
  String get settingsProfileConfirmAfterConnect => '连接后确认此车数据';

  @override
  String get settingsProfileConfirmButton => '确认本次连接车辆数据';

  @override
  String get settingsProfileConfirmedButton => '本次连接数据已确认';

  @override
  String get settingsProfileConfirmedDetail => '已确认本次连接的设置。修改任一项或重新连接后都要再确认。';

  @override
  String get settingsProfileEstimatesIntro =>
      '马力、扭矩与油耗都是由这些参数推算出来的，填得越接近实车，推算值才越有意义。';

  @override
  String get settingsProfileNameProvesNothing =>
      '品牌名称或 VIN 本身都不能证明重量、风阻、VE 与传动效率。';

  @override
  String get settingsProfileUnconfirmedConnectedDetail =>
      '本次连接尚未确认。仍会显示 OBD 实测数据，但不显示根据车重、VE 与风阻推算的数值。';

  @override
  String get settingsProfileUnconfirmedDisconnectedDetail =>
      '请先连接此车辆再确认。每次重新连接都会使确认失效，因此上一辆车的配置绝不会应用于下一辆车。';

  @override
  String get settingsProvenanceNoneExact => '目前没有字段精确解析到当前车辆；通用值、手动值或旧来源值仍须确认。';

  @override
  String settingsProvenanceOnlyExact(String fields) {
    return '目前只有$fields有官方精确来源；其他字段仍须逐项确认。';
  }

  @override
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  ) {
    return '来源：官方／原厂 $official / $total 项 · 用户输入 $user / $total 项 · 通用默认值 $generic / $total 项 · 科学模型 $scientific / $total 项';
  }

  @override
  String settingsProvenancePublishers(String publishers) {
    return '来源：$publishers';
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
    return '解析：官方精确 $exact / $total 项 · 本次确认 $sessionConfirmed / $total 项 · 未解析 $unresolved / $total 项 · 歧义 $ambiguous / $total 项 · 冲突 $conflict / $total 项';
  }

  @override
  String get settingsStandardsFooter =>
      '本 App 的 OBD2 实现依据 SAE J1979 与 ELM327 数据手册等公开标准；每一条影响硬件行为的公式与 AT 指令都经过交叉验证，结果记录于 docs/protocol-deviations.zh-TW.md。本 App 与 Torque / Torque Pro 无关联。';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsVehicleProfileSection => '车辆配置';

  @override
  String get settingsVinConflict => 'VIN 冲突';

  @override
  String get settingsVinConflictDetail => '不同控制器回报不同 VIN，未能确认车辆身份；所有候选都已丢弃。';

  @override
  String get settingsVinNotRead => 'VIN 尚未读取';

  @override
  String get settingsVinNotReadConnectedDetail =>
      '可向目前车辆读取 Mode 09 VIN；身份状态只保留在这次连接中。原始诊断记录仍可能包含 VIN。';

  @override
  String get settingsVinNotReadDisconnectedDetail =>
      '连接后可读取目前车辆自报的 VIN；身份状态不会带到下一次连接。原始诊断记录仍可能包含 VIN。';

  @override
  String get settingsVinRead => '读取 VIN';

  @override
  String get settingsVinReading => '读取中…';

  @override
  String get settingsVinReportedDetail =>
      'VIN 是车辆自报身份，不代表车型规格已验证。身份状态不跨连接；诊断记录仍可能包含 VIN。';

  @override
  String get settingsVinSimulatorReported => '模拟器回报 VIN';

  @override
  String get settingsVinUnavailable => '无法获取 VIN';

  @override
  String get settingsVinUnavailableDetail => '可能是车辆未提供、回复不完整或这次连接没有读到；不会猜测或补字。';

  @override
  String get settingsVinVehicleReported => '车辆回报 VIN';

  @override
  String get startupCannotComplete => '目前未能完成启动检查';

  @override
  String get startupChecking => '正在检查本地分享缓存与遥测记录';

  @override
  String get startupRestartHint =>
      '本地分享缓存或遥测记录的状态无法确认。为避免覆盖、删除或分享错误文件，请完全退出后重新打开 Telltale。';

  @override
  String get startupRestartRequired => '需要重新启动才能安全继续';

  @override
  String get startupRetry => '重试';

  @override
  String get startupRetryHint =>
      '请让 Telltale 保持在前台，并在其他文件操作完成后重试。启动完成前不会开放记录、回放、导出或删除。';

  @override
  String get telemetryArtifactRestartRequired =>
      '本机文件操作状态未能确认；请完全关闭并重新打开 Telltale 后再操作';

  @override
  String get telemetryBlockedByRecorder => '请先停止并保存';

  @override
  String get telemetryCancel => '取消';

  @override
  String get telemetryDamagedCollision => '同一标识符对应已完成和未完成的文件，未选择任何一份';

  @override
  String get telemetryDamagedCorrupt => '记录损坏，无法安全读取';

  @override
  String telemetryDamagedFileTime(String time) {
    return '文件时间 $time';
  }

  @override
  String get telemetryDelete => '删除';

  @override
  String telemetryDeleteDamagedBody(String id, String time) {
    return '将删除 $id（文件时间 $time）。删除后无法恢复。';
  }

  @override
  String get telemetryDeleteDamagedTitle => '删除损坏记录？';

  @override
  String get telemetryDeleteDamagedTooltip => '删除损坏记录';

  @override
  String telemetryDeleteFailed(String reason) {
    return '删除未完成：$reason';
  }

  @override
  String get telemetryDeleteNeedsConfirmation => '请先确认这个删除操作';

  @override
  String telemetryDeleteSessionBody(String time) {
    return '将删除 $time 的记录。此操作无法撤销。';
  }

  @override
  String get telemetryDeleteSessionTitle => '删除本机记录？';

  @override
  String get telemetryDemoData => '内置模拟数据';

  @override
  String get telemetryDismissNotice => '关闭提示';

  @override
  String get telemetryEndedByBackground => 'Telltale 进入后台后已停止';

  @override
  String get telemetryEndedByConfigurationChanged => 'PID 设置已变更';

  @override
  String get telemetryEndedByDisconnect => '连接中断后已停止';

  @override
  String telemetryEndedByDurationLimit(int minutes) {
    return '已达 $minutes 分钟上限';
  }

  @override
  String get telemetryEndedByLibrarySizeLimit => '本机记录空间已满';

  @override
  String get telemetryEndedByRecoveredAfterInterruption => '已从上次中断中恢复';

  @override
  String get telemetryEndedBySessionReplacement => '连接会话已更换';

  @override
  String get telemetryEndedBySessionSizeLimit => '已达单笔记录容量上限';

  @override
  String get telemetryEndedByStorageBackpressure => '保存速度不足';

  @override
  String get telemetryEndedByStorageFailure => '保存失败';

  @override
  String get telemetryEndedByUser => '已手动停止';

  @override
  String get telemetryExport => '导出';

  @override
  String get telemetryExportCsv => '导出 CSV';

  @override
  String telemetryExportFailed(String reason) {
    return '导出未完成：$reason';
  }

  @override
  String get telemetryExportJson => '导出 JSON';

  @override
  String get telemetryExportSheetTitle => '导出本机记录';

  @override
  String telemetryGapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个缺口',
    );
    return '$_temp0';
  }

  @override
  String telemetryHistoryEntrySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已保存 $count 组，可离线回放与导出',
    );
    return '$_temp0';
  }

  @override
  String telemetryLibraryBytes(String used, int limit) {
    return '$used/$limit MiB';
  }

  @override
  String telemetryLibraryGroupCount(int groups, int limit) {
    return '$groups/$limit 组';
  }

  @override
  String telemetryLibraryOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 组未显示',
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
    return '本机保存 $groups / $groupLimit 组，$used / $byteLimit MiB';
  }

  @override
  String get telemetryNotConnected => '目前未连接';

  @override
  String get telemetryOfflineSampledReplay => '离线抽样回放';

  @override
  String get telemetryOpenHistory => '查看本机记录';

  @override
  String get telemetryPause => '暂停';

  @override
  String get telemetryPendingOwnerRecovery =>
      '作业仍由目前进程持有；若持续停在此状态，请完全关闭并重新打开 Telltale';

  @override
  String telemetryPhraseJoin(String first, String second) {
    return '$first，$second';
  }

  @override
  String get telemetryPlay => '播放';

  @override
  String telemetryRecorderDisclosure(int laneLimit, int activeCount) {
    return '只记录已启用的 OBD 信号，不含位置、VIN 或账号数据。趋势图最多显示 $laneLimit 项信号；录制会保留全部 $activeCount 项已启用信号，并加入依赖车辆假设的估算马力与估算油耗。';
  }

  @override
  String get telemetryRecorderPhaseAwaitingValues => '录制中，尚无数值';

  @override
  String get telemetryRecorderPhaseCompleted => '记录已保存';

  @override
  String get telemetryRecorderPhaseFailed => '记录保存失败';

  @override
  String get telemetryRecorderPhaseFinalizing => '正在保存记录';

  @override
  String get telemetryRecorderPhaseIdle => '前台本机记录';

  @override
  String get telemetryRecorderPhasePreparing => '正在准备录制';

  @override
  String get telemetryRecorderPhaseRecording => '记录中';

  @override
  String telemetryRecorderStripRecording(String duration) {
    return '录制中 $duration';
  }

  @override
  String telemetryRecoveryCleaned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个没有有效值的未完成文件已清理',
    );
    return '$_temp0';
  }

  @override
  String telemetryRecoveryDamaged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个损坏或冲突文件保持原样',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryDamagedNote => '损坏内容不会用于回放或导出，只能在安全状态下手动删除。';

  @override
  String telemetryRecoveryInstalled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 组中断记录已完成安全封存',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryTitle => '启动记录检查已完成';

  @override
  String get telemetryReload => '重新加载';

  @override
  String telemetryReplayBreakCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个中断',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayLoadFailed => '未能加载记录';

  @override
  String telemetryReplayPositionSemantics(int percent) {
    return '回放位置 $percent%';
  }

  @override
  String telemetryReplaySampleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个抽样节点',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayTitle => '记录回放';

  @override
  String get telemetryReplayUnreadable => '记录损坏或未能读取';

  @override
  String get telemetryRestartToRepairSave => '保存作业未完成；请重新启动 Telltale 以修复记录';

  @override
  String get telemetryRestartToRepairStartup => '启动清理未完成；请重新启动 Telltale 以修复记录';

  @override
  String get telemetryReturnToTrends => '返回趋势';

  @override
  String get telemetryRigData => '测试台架数据';

  @override
  String telemetrySentenceJoin(String first, String second) {
    return '$first。$second';
  }

  @override
  String get telemetrySessionsDamaged => '损坏的记录文件';

  @override
  String get telemetrySessionsEmpty => '还没有本机记录\n连接后开始录制';

  @override
  String get telemetrySessionsLoadFailed => '未能加载，请重试';

  @override
  String get telemetrySessionsReplayable => '可回放的记录';

  @override
  String get telemetrySessionsTitle => '本机记录';

  @override
  String telemetrySignalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项信号',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStartBusy => '另一项记录或文件操作尚未完成';

  @override
  String get telemetryStartCannotCreateFile => '无法创建记录文件';

  @override
  String get telemetryStartInvalidConfiguration => '所选 PID 无法安全记录，请检查定义';

  @override
  String get telemetryStartInvalidatedBackground => 'Telltale 已进入后台，未开始记录';

  @override
  String get telemetryStartInvalidatedDisconnect => '连接已中断，未开始记录';

  @override
  String get telemetryStartInvalidatedSessionReplacement => '连接会话已更换，未开始记录';

  @override
  String get telemetryStartLibraryByteLimit => '本机记录空间不足，请先导出或删除';

  @override
  String telemetryStartLibraryGroupLimit(int limit) {
    return '本机记录已达 $limit 组上限，请先导出或删除';
  }

  @override
  String get telemetryStartMoving => '请停车后操作';

  @override
  String get telemetryStartNeedsActivePid => '请先启用至少一项 PID';

  @override
  String get telemetryStartNeedsConnection => '请先连接再开始记录';

  @override
  String get telemetryStartNeedsForeground => '请将 Telltale 切回前台再开始记录';

  @override
  String get telemetryStartRecording => '已开始记录';

  @override
  String get telemetryStartRecordingButton => '开始记录';

  @override
  String get telemetryStartSpeedUnknown => '无法确认车辆已停止；请先断开连接';

  @override
  String get telemetryStartTooManyPids => '录制会保留估算功率与估算油耗字段，请先停用部分 PID';

  @override
  String get telemetryStarting => '正在开始';

  @override
  String get telemetryStatusBusError => '总线错误';

  @override
  String telemetryStatusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个状态',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStatusFormulaError => '公式错误';

  @override
  String get telemetryStatusHeaderMismatch => '标头不符目前总线';

  @override
  String get telemetryStatusNoAnswer => '无回应，稍后重试';

  @override
  String get telemetryStatusStale => '数据已过期';

  @override
  String get telemetryStatusUnsafeServiceRefusal => '不是只读查询，未发送任何内容';

  @override
  String get telemetryStatusUnsupported => '控制器回复不支持此项';

  @override
  String get telemetryStopAndSave => '停止并保存';

  @override
  String telemetryValueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔有效值',
    );
    return '$_temp0';
  }

  @override
  String get transcriptDelete => '删除';

  @override
  String get transcriptDeleteBusy => '另一项文件操作尚未完成。';

  @override
  String get transcriptDeleteFailed => '未能删除上一次连接的记录。';

  @override
  String get transcriptDeleteRefusedBySafety => '目前车速或连接状态不允许删除记录。';

  @override
  String get transcriptExport => '导出';

  @override
  String get transcriptExportButton => '导出记录';

  @override
  String get transcriptExportExplanation =>
      '这次连接会保留开头握手与最新的原始往返数据；长时间连接若省略中段，文件中会明确标出。在车上遇到读不到的情况时，把记录导出带回来，比屏幕上的一行提示信息有用得多。';

  @override
  String transcriptExportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get transcriptExportWithHex => '含十六进制';

  @override
  String get transcriptNothingToExport => '没有可导出的记录。';

  @override
  String transcriptRecoveredBody(String timestamp, String size) {
    return '$timestamp 留下的，$size。系统关掉 Telltale 或手机没电时，记录还是留下来了。';
  }

  @override
  String get transcriptRecoveredChanged => '上一次连接的记录已更新，请再确认。';

  @override
  String get transcriptRecoveredTitle => '上一次连接的记录';

  @override
  String transcriptSizeBytes(int bytes) {
    String _temp0 = intl.Intl.pluralLogic(
      bytes,
      locale: localeName,
      other: '$bytes 字节',
    );
    return '$_temp0';
  }

  @override
  String get trendAxisNow => '现在';

  @override
  String get trendChooseSignals => '选择信号';

  @override
  String get trendLiveData => '实时数据';

  @override
  String get trendNoSignalsBody => '请先到 PID 页面启用想要监控的信号。';

  @override
  String get trendNoSignalsTitle => '没有可用的趋势信号';

  @override
  String get trendNoUnits => '无单位';

  @override
  String trendPickSignalsBody(int limit) {
    return '最多可以比较 $limit 项信号，不会改变哪些 PID 被轮询。';
  }

  @override
  String get trendPickSignalsTitle => '选择趋势信号';

  @override
  String trendRemoveSignal(String name) {
    return '移除 $name';
  }

  @override
  String get trendSelectionSaveFailed => '未能保存趋势显示选择';

  @override
  String trendSheetBody(int limit) {
    return '最多选择 $limit 项。这只会改变图表，不会改变 PID 轮询或正在进行的记录。';
  }

  @override
  String trendSheetDone(int selected, int limit) {
    return '完成 · $selected/$limit';
  }

  @override
  String get trendSignalNoLongerActive => '其中一项信号已不在 PID 监控列表中';

  @override
  String get trendSignalsHeading => '趋势信号';

  @override
  String trendTooManySelected(int limit) {
    return '最多选择 $limit 项';
  }

  @override
  String trendWindowSemantics(int seconds) {
    return '显示最近 $seconds 秒趋势';
  }

  @override
  String get wearBack => '返回';

  @override
  String get wearBatteryVoltageLabel => '电瓶';

  @override
  String get wearBleAdapters => 'BLE 适配器';

  @override
  String get wearCancel => '取消';

  @override
  String get wearConfirmVehicle => '确认车辆';

  @override
  String get wearConfirmVehicleAccept => '就是这台车';

  @override
  String get wearConfirmVehicleBody =>
      '确认后，这个车型的只读电池查询会在本次连接内定期轮询。车型不符可能得到看似合理但错误的数字——不确定就取消。';

  @override
  String wearConnectFailed(String adapter) {
    return '连接失败：$adapter';
  }

  @override
  String get wearConnecting => '连接中…';

  @override
  String get wearDemoSimulator => 'Demo 模拟器';

  @override
  String get wearDisconnect => '断开';

  @override
  String get wearDisconnectQuestion => '断开连接？';

  @override
  String get wearNoDevicesFound => '没有找到设备';

  @override
  String get wearPermissionBluetooth => '蓝牙';

  @override
  String get wearPermissionLocation => '位置';

  @override
  String get wearScanAgain => '重新扫描';

  @override
  String get wearScanFailed => '扫描失败，请再试一次';

  @override
  String wearScanPermissionNeeded(String permission) {
    return '需要$permission权限才能扫描';
  }

  @override
  String wearScanPermissionPermanentlyDenied(String permission) {
    return '$permission权限已被永久拒绝，请到系统设置打开后再试';
  }

  @override
  String get wearScanning => '扫描中…';

  @override
  String get telemetryRecorderNotRecording => '未录制';

  @override
  String get dtcKindStored => '已存储';

  @override
  String get dtcKindPending => '待确认';

  @override
  String get dtcKindPermanent => '永久';

  @override
  String get dtcKindStoredExplanation => '已确认的故障，仪表盘故障灯一般亮起';

  @override
  String get dtcKindPendingExplanation => '检测到一次，尚未达到确认门槛';

  @override
  String get dtcKindPermanentExplanation => '无法用诊断仪清除。只有 ECU 确认修复后，才会自行清除此故障码。';

  @override
  String get dtcSystemPowertrain => '动力系统';

  @override
  String get dtcSystemChassis => '底盘';

  @override
  String get dtcSystemBody => '车身';

  @override
  String get dtcSystemNetwork => '网络';

  @override
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions =>
      '燃油与空气计量、辅助排放控制';

  @override
  String get dtcSubsystemFuelAirMetering => '燃油与空气计量';

  @override
  String get dtcSubsystemFuelAirMeteringInjectorCircuit => '燃油与空气计量（喷油嘴回路）';

  @override
  String get dtcSubsystemIgnitionOrMisfire => '点火系统或失火';

  @override
  String get dtcSubsystemAuxiliaryEmissionControls => '辅助排放控制';

  @override
  String get dtcSubsystemSpeedAndIdleControl => '车速控制与怠速系统';

  @override
  String get dtcSubsystemComputerOutputCircuit => '电脑输出回路';

  @override
  String get dtcSubsystemTransmission => '变速箱';

  @override
  String get dtcSubsystemControlModuleSignals => '控制模块输入／输出信号';

  @override
  String get dtcDescriptionB0001 => '驾驶员安全气囊展开控制故障';

  @override
  String get dtcDescriptionP0011 => '凸轮轴位置 A — 正时过度提前或系统性能问题（第 1 缸组）';

  @override
  String get dtcDescriptionP0014 => '凸轮轴位置 B — 正时过度提前或系统性能问题（第 1 缸组）';

  @override
  String get dtcDescriptionP0016 => '曲轴位置与凸轮轴位置相关性（第 1 缸组传感器 A）';

  @override
  String get dtcDescriptionP0087 => '燃油轨／系统压力过低';

  @override
  String get dtcDescriptionP0088 => '燃油轨／系统压力过高';

  @override
  String get dtcDescriptionP0100 => '空气流量传感器 (MAF) 电路故障';

  @override
  String get dtcDescriptionP0101 => '空气流量传感器范围/性能问题';

  @override
  String get dtcDescriptionP0102 => '空气流量传感器电路输入过低';

  @override
  String get dtcDescriptionP0103 => '空气流量传感器电路输入过高';

  @override
  String get dtcDescriptionP0105 => '进气歧管绝对压力／大气压力传感器电路故障';

  @override
  String get dtcDescriptionP0106 => '进气歧管绝对压力传感器范围/性能问题';

  @override
  String get dtcDescriptionP0107 => '进气歧管绝对压力传感器电路输入过低';

  @override
  String get dtcDescriptionP0108 => '进气歧管绝对压力传感器电路输入过高';

  @override
  String get dtcDescriptionP0110 => '进气温度传感器电路故障';

  @override
  String get dtcDescriptionP0111 => '进气温度传感器范围/性能问题';

  @override
  String get dtcDescriptionP0112 => '进气温度传感器电路输入过低';

  @override
  String get dtcDescriptionP0113 => '进气温度传感器电路输入过高';

  @override
  String get dtcDescriptionP0115 => '冷却液温度传感器电路故障';

  @override
  String get dtcDescriptionP0116 => '冷却液温度传感器范围/性能问题';

  @override
  String get dtcDescriptionP0117 => '冷却液温度传感器电路输入过低';

  @override
  String get dtcDescriptionP0118 => '冷却液温度传感器电路输入过高';

  @override
  String get dtcDescriptionP0120 => '节气门位置传感器电路故障';

  @override
  String get dtcDescriptionP0121 => '节气门位置传感器范围/性能问题';

  @override
  String get dtcDescriptionP0122 => '节气门位置传感器电路输入过低';

  @override
  String get dtcDescriptionP0123 => '节气门位置传感器电路输入过高';

  @override
  String get dtcDescriptionP0125 => '冷却液温度不足以进行闭环燃油控制';

  @override
  String get dtcDescriptionP0128 => '冷却液温度低于节温器调节温度';

  @override
  String get dtcDescriptionP0130 => '氧传感器电路故障 (第 1 缸组 传感器 1)';

  @override
  String get dtcDescriptionP0131 => '氧传感器电路电压过低 (第 1 缸组 传感器 1)';

  @override
  String get dtcDescriptionP0132 => '氧传感器电路电压过高 (第 1 缸组 传感器 1)';

  @override
  String get dtcDescriptionP0133 => '氧传感器电路响应过慢（第 1 缸组，传感器 1）';

  @override
  String get dtcDescriptionP0134 => '氧传感器电路未检测到活动（第 1 缸组，传感器 1）';

  @override
  String get dtcDescriptionP0135 => '氧传感器加热器电路故障 (第 1 缸组 传感器 1)';

  @override
  String get dtcDescriptionP0136 => '氧传感器电路故障 (第 1 缸组 传感器 2)';

  @override
  String get dtcDescriptionP0137 => '氧传感器电路电压过低 (第 1 缸组 传感器 2)';

  @override
  String get dtcDescriptionP0138 => '氧传感器电路电压过高 (第 1 缸组 传感器 2)';

  @override
  String get dtcDescriptionP0140 => '氧传感器电路未检测到活动（第 1 缸组，传感器 2）';

  @override
  String get dtcDescriptionP0141 => '氧传感器加热器电路故障 (第 1 缸组 传感器 2)';

  @override
  String get dtcDescriptionP0150 => '氧传感器电路故障 (第 2 缸组 传感器 1)';

  @override
  String get dtcDescriptionP0155 => '氧传感器加热器电路故障 (第 2 缸组 传感器 1)';

  @override
  String get dtcDescriptionP0156 => '氧传感器电路故障 (第 2 缸组 传感器 2)';

  @override
  String get dtcDescriptionP0161 => '氧传感器加热器电路故障 (第 2 缸组 传感器 2)';

  @override
  String get dtcDescriptionP0170 => '燃油修正故障 (第 1 缸组)';

  @override
  String get dtcDescriptionP0171 => '混合比过稀 (第 1 缸组)';

  @override
  String get dtcDescriptionP0172 => '混合比过浓 (第 1 缸组)';

  @override
  String get dtcDescriptionP0173 => '燃油修正故障 (第 2 缸组)';

  @override
  String get dtcDescriptionP0174 => '混合比过稀 (第 2 缸组)';

  @override
  String get dtcDescriptionP0175 => '混合比过浓 (第 2 缸组)';

  @override
  String get dtcDescriptionP0190 => '燃油轨压力传感器电路故障';

  @override
  String get dtcDescriptionP0201 => '喷油嘴电路故障／开路 — 第 1 缸';

  @override
  String get dtcDescriptionP0202 => '喷油嘴电路故障／开路 — 第 2 缸';

  @override
  String get dtcDescriptionP0203 => '喷油嘴电路故障／开路 — 第 3 缸';

  @override
  String get dtcDescriptionP0204 => '喷油嘴电路故障／开路 — 第 4 缸';

  @override
  String get dtcDescriptionP0217 => '发动机过热';

  @override
  String get dtcDescriptionP0221 => '节气门／油门踏板位置传感器 B 范围或性能问题';

  @override
  String get dtcDescriptionP0222 => '节气门／油门踏板位置传感器 B 电路输入过低';

  @override
  String get dtcDescriptionP0223 => '节气门／油门踏板位置传感器 B 电路输入过高';

  @override
  String get dtcDescriptionP0234 => '涡轮／机械增压过压';

  @override
  String get dtcDescriptionP0299 => '涡轮／机械增压「A」增压不足';

  @override
  String get dtcDescriptionP0300 => '检测到随机/多缸失火';

  @override
  String get dtcDescriptionP0301 => '第 1 缸失火';

  @override
  String get dtcDescriptionP0302 => '第 2 缸失火';

  @override
  String get dtcDescriptionP0303 => '第 3 缸失火';

  @override
  String get dtcDescriptionP0304 => '第 4 缸失火';

  @override
  String get dtcDescriptionP0305 => '第 5 缸失火';

  @override
  String get dtcDescriptionP0306 => '第 6 缸失火';

  @override
  String get dtcDescriptionP0307 => '第 7 缸失火';

  @override
  String get dtcDescriptionP0308 => '第 8 缸失火';

  @override
  String get dtcDescriptionP0316 => '起动后随即检测到失火';

  @override
  String get dtcDescriptionP0325 => '爆震传感器电路故障 (第 1 缸组)';

  @override
  String get dtcDescriptionP0326 => '爆震传感器范围/性能问题 (第 1 缸组)';

  @override
  String get dtcDescriptionP0327 => '爆震传感器电路输入过低 (第 1 缸组)';

  @override
  String get dtcDescriptionP0328 => '爆震传感器电路输入过高 (第 1 缸组)';

  @override
  String get dtcDescriptionP0330 => '爆震传感器电路故障 (第 2 缸组)';

  @override
  String get dtcDescriptionP0335 => '曲轴位置传感器电路故障';

  @override
  String get dtcDescriptionP0336 => '曲轴位置传感器范围/性能问题';

  @override
  String get dtcDescriptionP0340 => '凸轮轴位置传感器电路故障';

  @override
  String get dtcDescriptionP0341 => '凸轮轴位置传感器范围/性能问题';

  @override
  String get dtcDescriptionP0351 => '点火线圈 A 一次/二次电路故障';

  @override
  String get dtcDescriptionP0352 => '点火线圈 B 一次/二次电路故障';

  @override
  String get dtcDescriptionP0353 => '点火线圈 C 一次/二次电路故障';

  @override
  String get dtcDescriptionP0354 => '点火线圈 D 一次/二次电路故障';

  @override
  String get dtcDescriptionP0355 => '点火线圈 E 一次/二次电路故障';

  @override
  String get dtcDescriptionP0356 => '点火线圈 F 一次/二次电路故障';

  @override
  String get dtcDescriptionP0400 => '废气再循环 (EGR) 流量故障';

  @override
  String get dtcDescriptionP0401 => '废气再循环 (EGR) 流量不足';

  @override
  String get dtcDescriptionP0402 => '废气再循环 (EGR) 流量过大';

  @override
  String get dtcDescriptionP0403 => '废气再循环 (EGR) 控制电路故障';

  @override
  String get dtcDescriptionP0404 => '废气再循环 (EGR) 控制电路范围/性能问题';

  @override
  String get dtcDescriptionP0410 => '二次空气喷射系统故障';

  @override
  String get dtcDescriptionP0411 => '二次空气喷射系统流量不正确';

  @override
  String get dtcDescriptionP0412 => '二次空气喷射切换阀 A 电路故障';

  @override
  String get dtcDescriptionP0420 => '催化器系统效率低于阈值（第 1 缸组）';

  @override
  String get dtcDescriptionP0430 => '催化器系统效率低于阈值（第 2 缸组）';

  @override
  String get dtcDescriptionP0440 => '蒸发排放控制系统故障';

  @override
  String get dtcDescriptionP0441 => '蒸发排放系统吹扫流量不正确';

  @override
  String get dtcDescriptionP0442 => '蒸发排放系统检测到小漏气';

  @override
  String get dtcDescriptionP0443 => '蒸发排放系统吹扫控制阀电路故障';

  @override
  String get dtcDescriptionP0446 => '蒸发排放通风控制电路故障';

  @override
  String get dtcDescriptionP0447 => '蒸发排放通风控制电路开路';

  @override
  String get dtcDescriptionP0449 => '蒸发排放通风阀/电磁阀电路故障';

  @override
  String get dtcDescriptionP0451 => '蒸发排放压力传感器范围/性能问题';

  @override
  String get dtcDescriptionP0452 => '蒸发排放压力传感器电路输入过低';

  @override
  String get dtcDescriptionP0453 => '蒸发排放压力传感器电路输入过高';

  @override
  String get dtcDescriptionP0455 => '蒸发排放系统检测到大漏气';

  @override
  String get dtcDescriptionP0456 => '蒸发排放系统检测到极小漏气';

  @override
  String get dtcDescriptionP0480 => '冷却风扇 1 控制电路故障';

  @override
  String get dtcDescriptionP0500 => '车速传感器故障';

  @override
  String get dtcDescriptionP0505 => '怠速控制系统故障';

  @override
  String get dtcDescriptionP0506 => '怠速转速低于预期';

  @override
  String get dtcDescriptionP0507 => '怠速转速高于预期';

  @override
  String get dtcDescriptionP0508 => '怠速控制系统电路电压过低';

  @override
  String get dtcDescriptionP0509 => '怠速控制系统电路电压过高';

  @override
  String get dtcDescriptionP0560 => '系统电压故障';

  @override
  String get dtcDescriptionP0562 => '系统电压过低';

  @override
  String get dtcDescriptionP0563 => '系统电压过高';

  @override
  String get dtcDescriptionP0603 => '内部控制模块可保持存储器（KAM）错误';

  @override
  String get dtcDescriptionP0605 => '控制模块内部只读存储器（ROM）错误';

  @override
  String get dtcDescriptionP0606 => 'ECM/PCM 处理器故障';

  @override
  String get dtcDescriptionP0700 => '变速箱控制模块要求点亮故障灯 —— 故障码在变速箱模块里，请另外读取';

  @override
  String get dtcDescriptionP0701 => '变速箱控制系统范围/性能问题';

  @override
  String get dtcDescriptionP0702 => '变速箱控制系统电气故障';

  @override
  String get dtcDescriptionP0705 => '变速器挡位传感器电路故障';

  @override
  String get dtcDescriptionP0715 => '输入轴／涡轮转速传感器电路故障';

  @override
  String get dtcDescriptionP0720 => '输出轴转速传感器电路故障';

  @override
  String get dtcDescriptionP0730 => '传动比不正确';

  @override
  String get dtcDescriptionP0740 => '变矩器离合器电路故障';

  @override
  String get dtcDescriptionP0741 => '变矩器离合器卡在未锁定状态';

  @override
  String get dtcDescriptionP0750 => '换挡电磁阀 A 故障';

  @override
  String get dtcDescriptionP0755 => '换挡电磁阀 B 故障';

  @override
  String get dtcDescriptionP2135 => '节气门位置传感器 A/B 电压相关性';

  @override
  String get dtcDescriptionU0100 => '与 ECM/PCM 失去通信';

  @override
  String get dtcDescriptionU0101 => '与变速箱控制模块失去通信';

  @override
  String get dtcDescriptionU0121 => '与 ABS 控制模块失去通信';

  @override
  String get dtcDescriptionU0140 => '与车身控制模块失去通信';

  @override
  String get dtcDescriptionU0155 => '与仪表板控制模块失去通信';

  @override
  String get gaugeSkinCluster => '组合仪表';

  @override
  String get gaugeSkinClusterDescription => '原厂组合仪表的样式。指针、270 度刻度盘、内凹表盘。';

  @override
  String get gaugeSkinMinimal => '极简';

  @override
  String get gaugeSkinMinimalDescription => '半圆弧、没有指针、没有刻度。要看的是数字，不是动作。';

  @override
  String get gaugeSkinTrack => '赛道';

  @override
  String get gaugeSkinTrackDescription => '分段灯条、无平滑动画。数值到哪就是哪，不做过渡。';

  @override
  String get gaugeSkinClassic => '经典';

  @override
  String get gaugeSkinClassicDescription => '印刷式表盘、整圈数字刻度，指针像机械表一样缓慢稳定下来。';

  @override
  String get gaugeSkinNight => '夜视';

  @override
  String get gaugeSkinNightDescription => '夜间驾驶用。低亮度、浅弧、不做动画，尽量不抢走注意力。';

  @override
  String get derivedAirflowSourceMaf => 'MAF 传感器';

  @override
  String get derivedAirflowSourceSpeedDensity => '速度密度法推算';

  @override
  String get derivedAirflowSourceUnavailable => '无法获取进气量';

  @override
  String get derivedFuelSourceStoichiometric => '化学计量比推算';

  @override
  String get derivedFuelSourceUnavailable => '无法获取油耗';

  @override
  String get telemetrySourceDemo => '内置模拟';

  @override
  String get telemetrySourceRig => '测试台架';

  @override
  String get telemetrySourceFieldApp => '一般 field App 连接';

  @override
  String get fuelTypeGasoline => '汽油';

  @override
  String get fuelTypeDiesel => '柴油';

  @override
  String get fuelTypeLpg => '液化石油气 (LPG)';

  @override
  String get fuelTypeEthanolE85 => 'E85 酒精汽油';

  @override
  String get drivetrainFwd => '前轮驱动';

  @override
  String get drivetrainRwd => '后轮驱动';

  @override
  String get drivetrainAwd => '四轮驱动';

  @override
  String get assumptionFieldMass => '车重';

  @override
  String get assumptionFieldDragCoefficient => 'Cd';

  @override
  String get assumptionFieldFrontalArea => '迎风面积';

  @override
  String get assumptionFieldRollingResistance => '滚动阻力';

  @override
  String get assumptionFieldDrivetrainEfficiency => '传动效率';

  @override
  String get assumptionFieldFuelType => '燃料';

  @override
  String get assumptionFieldStoichAfr => 'AFR';

  @override
  String get assumptionFieldFuelDensity => '密度';

  @override
  String get assumptionFieldDisplacement => '排气量';

  @override
  String get assumptionFieldVolumetricEfficiency => 'VE';

  @override
  String get vehicleFieldOriginGenericDefault => '通用默认';

  @override
  String get vehicleFieldOriginUserEntered => '手动输入';

  @override
  String get vehicleFieldOriginOfficialRegistry => '官方登记目录';

  @override
  String get vehicleFieldOriginManufacturerPublication => '原厂数据';

  @override
  String get vehicleFieldOriginScientificModel => '模型系数';

  @override
  String assumptionWithOrigin(String field, String value, String origin) {
    return '$field $value（$origin）';
  }

  @override
  String assumptionWithoutOrigin(String field, String value) {
    return '$field $value';
  }

  @override
  String get assumptionSeparator => '；';

  @override
  String get datumFormulaHorsepower =>
      'wheelWatts = (m·a + ½ρ·Cd·A·v² + Crr·m·g)·v; engineHp = wheelHp / drivetrainEfficiency';

  @override
  String get datumFormulaFuelRate =>
      'L/h = (MAF g/s) / (AFR × 燃油密度 g/L) × 3600; MAF 可为 PID 0110 或 速度密度法推算（RPM×MAP×排气量×VE / T_K）; L/100km = (L/h) / speed_kmh × 100';

  @override
  String get datumAssumptionsFromRecording => '估算使用记录当下的车辆设置';

  @override
  String adapterConcernFirmwareNeverReleasedSummary(String version) {
    return '回报的固件版本 v$version 官方从未发行';
  }

  @override
  String get adapterConcernFirmwareNeverReleasedDetail =>
      'ELM327 的原厂 Elm Electronics 没有出过这个版本 —— 这台适配器上的固件不是它自称的那一份。很多这种适配器仍然可用，但它对自己的描述已经不可靠，遇到读不到的状况时值得先怀疑它。';

  @override
  String adapterConcernPpsRefusedSummary(String version) {
    return '自称 v$version，却不认得 v1.1 就有的 ATPPS 指令';
  }

  @override
  String get adapterConcernPpsRefusedDetail =>
      '可编程参数摘要（ATPPS）从 ELM327 v1.1 起就存在，连 OBDLink 这类高端适配器也支持。自称的版本与实际实现的指令对不起来。';

  @override
  String get adapterConcernNoIdentitySummary => '不回应 AT@1（第一版就有的设备识别指令）';

  @override
  String get adapterConcernNoIdentityDetail =>
      '这条指令从 ELM327 v1.0 就存在。不回应代表这颗芯片的指令集比任何一版官方固件都少。';

  @override
  String get telemetryReplaySampled => '预览已抽样；导出保留完整已记录事件';

  @override
  String get telemetryExportDisclosure =>
      '导出内容包含信号名称、数值、观测与来源时间、传输类型、通信协议、冻结的 PID 标签／单位／公式，以及估算假设（车重、空气阻力、排气量、燃料等参数）。JSON 可能包含用户自定义标签、单位、公式与完整冻结定义。导出内容不含 VIN、GPS、账号、适配器地址、完整车辆配置或原始诊断流量。';

  @override
  String get connectTransportCancelled => '连接尝试在完成前被停止了。';

  @override
  String get connectTransportWifiRouteNoNetwork =>
      '手机没有连上任何 Wi-Fi 网络，没有通往适配器的路由。请先连上适配器的 Wi-Fi 热点再试一次。';

  @override
  String get connectTransportWifiRouteAmbiguous =>
      '手机同时连着多个 Wi-Fi，不能判断哪一个通往适配器，所以没有选任何一个。请先关闭不是适配器的那些连接再试一次。';

  @override
  String get connectTransportWifiRouteRefused =>
      '系统拒绝让这个连接走 Wi-Fi。手机是连着 Wi-Fi 的，只是不被允许用于这个连接。';

  @override
  String get connectTransportWifiRouteTimeout =>
      '系统没有回应「让这个连接走 Wi-Fi」的请求。请等几秒再试一次。';

  @override
  String get connectTransportWifiRouteUnclassified =>
      '这个连接未能走 Wi-Fi，而系统没有说明原因。完整的错误留在下方的记录里。';

  @override
  String get connectTransportWifiHostUnreachable =>
      '那个地址没有回应。请确认手机已连上适配器的 Wi-Fi 热点 —— 若系统问过「连不上互联网，是否继续使用」，要选继续使用。关闭移动数据也可能有帮助。';

  @override
  String get connectTransportWifiConnectTimeout => '那个地址在时限内没有任何回应。';

  @override
  String get connectTransportWifiRouteRestoreFailed =>
      '连接本身成功了，但手机的网络路由未能恢复，所以连接被中断，而不是把它改过的状态留着。请重新打开 App 再试一次。';

  @override
  String get connectTransportBleLinkFailed => '未能连接到适配器。请确认它已通电且在范围内。';

  @override
  String get connectTransportBleNoSerialCharacteristic =>
      '设备连上了，但在它身上没有找到串行端口，可能不是 ELM327 适配器。';

  @override
  String get connectTransportClassicAllTiersRefused =>
      '未能连接到适配器。请先在系统蓝牙设置完成配对，并确认它已插上 OBD 端口且点火开关已打开。';

  @override
  String get connectTransportClassicConnectTimeout =>
      '连接到适配器超时。它可能仍在回应中 —— 请等几秒再试，不要立刻重试。';

  @override
  String get connectTransportSerialPortOpenFailed =>
      '未能打开串行端口。请确认系统已为这个适配器创建串行端口（Windows COMx / Linux /dev/rfcomm*），且点火开关已打开。';

  @override
  String get connectTransportSerialDroppedOnOpen => '串行端口打开后立刻又关闭了。';

  @override
  String get settingsManualCommandNotConnected => '目前没有连接，这条指令没有送出。';

  @override
  String get settingsManualCommandLinkDropped =>
      '这条指令还在等待回应时，与适配器的连接中断了，所以没有任何回应。适配器是否收到这条指令并不确定。';

  @override
  String get settingsManualCommandDisconnectedByApp =>
      '这条指令还在等待回应时，App 主动关闭了连接，所以没有任何回应。适配器与车辆都没有问题。';

  @override
  String get settingsManualCommandAdapterSilentOnResync =>
      '适配器的回应已经和送出的指令对不上，而它也没有回应用来重新对齐的检查，所以连接已中断。请重新连接后再试一次。';

  @override
  String get settingsManualCommandLinkStoppedResponding =>
      '适配器安静得够久，连接已被中断。它可能仍有电；能确定的只有这段沉默。';

  @override
  String get settingsManualCommandWriteFailed =>
      '这条指令未能交给适配器的连接。有多少内容送达适配器并不确定。';

  @override
  String get settingsManualCommandTimedOut =>
      '在时限内没有收到回应。请确认适配器已连接，且车辆点火开关已打开。';

  @override
  String get settingsManualCommandOperationRetired => '本次会话已经结束或进入后台，因此未发送指令。';

  @override
  String get settingsManualCommandRequestUnaddressable =>
      '该请求在这辆车使用的总线上无法寻址，因此未发送。再试一次也不会改变。';

  @override
  String get commandFailureBusJ1939 =>
      '这条总线是 SAE J1939（重型商用车与机械），不是本 App 读取的 OBD2 诊断协议，因此未能读取这次查询。';

  @override
  String commandFailureUserCanFramingUnknown(
    String protocol,
    String parameter,
  ) {
    return '适配器设成自定义 CAN 协议 $protocol，其帧格式由 $parameter 决定。适配器没有回报该设置，因此未能确认总线格式，也不能安全解码这次查询。';
  }

  @override
  String get commandFailureBusUndetermined => '车辆总线协议尚未确定，因此不能安全解码这次查询。请重新连接。';

  @override
  String get settingsManualCommandCustomFlowControlRejected =>
      '适配器拒绝了自定义 Flow Control 指令，因此未应用所要求的模式，也没有产生任何测量值。';

  @override
  String get settingsManualCommandFlowControlRestoreFailed =>
      '适配器拒绝还原默认 Flow Control（ATFCSM0），因此轮询已停止，重新连接前不会恢复。';

  @override
  String get settingsManualCommandExtendedAddressingUnavailable =>
      '此 ELM327 路径不提供延伸寻址。';

  @override
  String get settingsManualCommandRawIsoTpModeUnavailable =>
      '此 ELM327 路径不提供主机可见的 ISO-TP 重组。';

  @override
  String get settingsManualCommandCanPriorityUnavailable =>
      '此 ELM327 路径不提供 CAN 优先级编程。';

  @override
  String get settingsManualCommandCanReceiveFilterUnavailable =>
      '此 ELM327 路径不提供 CAN 接收过滤。';

  @override
  String get settingsManualCommandHeaderRestoreFailed =>
      '适配器拒绝恢复标头（ATSH），因此轮询已停止，直到重新连接。';

  @override
  String get manualCommandRefusedEmpty => '没有输入任何内容，因此没有发送任何指令。';

  @override
  String get manualCommandRefusedMoreThanOneCommand =>
      '指令里有换行或控制字符，这样会一次送出多个指令。适配器以换行分隔指令，所以第二个指令不会经过这里的任何检查 —— 包括禁止清除故障码的那一项。请一次只输入一个指令。';

  @override
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  ) {
    return '手动指令只接受查询，不接受会改变适配器设置的指令。「$command」会改动适配器状态，而 App 对适配器的认知不会跟着更新 —— 接下来的读数可能来自另一个控制器，而画面上看不出来。\n可用的查询：$allowed。';
  }

  @override
  String get manualCommandRefusedClearHasItsOwnButton =>
      '清除故障码请用故障码界面的「清除」按钮。从这里发送会跳过确认、覆盖范围检查与响应验证，而且只会发送到目前选中的那一个控制器。';

  @override
  String manualCommandRefusedCharactersNoObdCommandHas(Object command) {
    return '指令「$command」含有 OBD 指令不会出现的字符。这里只接受十六进制的服务码与参数（例如 0100、03、2211A6），或 AT 开头的适配器查询。';
  }

  @override
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed) {
    return '不认得的指令「$command」。这里只接受只读查询（Mode $allowed）与适配器查询指令。';
  }

  @override
  String commandFailureQueryHeaderRefused(Object header) {
    return '适配器拒绝将该请求指向控制器 $header，因此未发送。如果继续使用适配器当前持有的地址，返回的响应就会来自并未被询问的控制器。';
  }

  @override
  String commandFailureWholeVehicleHeaderRefused(Object address) {
    return '适配器拒绝切换到地址 $address，而向全车发送的查询必须使用该地址。没有它，返回的响应就无法对应到各自的控制器，因此未发送该请求。';
  }

  @override
  String commandFailureLegacyScanWouldBePartial(Object installed) {
    return '这辆车使用的旧式总线没有能触及每个控制器的标准地址，而适配器目前指定在控制器 $installed。扫描只会涵盖那一个控制器，却会被当成全车结果呈现，因此没有送出。请重新连接后再扫描一次。';
  }

  @override
  String get pidFormulaEmpty => '公式是空的。';

  @override
  String get pidFormulaEmptySubExpression => '公式有一段是空的 —— 操作符后面没有东西，或括号里没有内容。';

  @override
  String get pidFormulaUnbalancedParentheses => '括号没有配对：每一个 ( 都需要一个对应的 )。';

  @override
  String pidFormulaUnparsableTerm(String term) {
    return '「$term」不是数值、操作符，也不是这个编辑器认得的名称。';
  }

  @override
  String get pidFormulaFunctionNestingTooDeep =>
      'ABS()、LOG10()、LOG() 与 SQRT() 嵌套太深，不能求值。请简化公式。';

  @override
  String get pidFormulaParenthesisNestingTooDeep => '括号嵌套太深，不能求值。请简化公式。';

  @override
  String get pidFormulaDivisionByZero => '公式除以零。';

  @override
  String get pidFormulaModuloByZero => '公式对零取余数。';

  @override
  String pidFormulaLog10NonPositiveArgument(double argument) {
    return 'LOG10 的参数必须大于 0，这里算出来的是 $argument。';
  }

  @override
  String pidFormulaLogNonPositiveArgument(double argument) {
    return 'LOG 的参数必须大于 0，这里算出来的是 $argument。';
  }

  @override
  String pidFormulaSqrtNegativeArgument(double argument) {
    return 'SQRT 的参数必须大于或等于 0，这里算出来的是 $argument。';
  }

  @override
  String get pidFormulaResultNotFinite => '这串运算没有得出可用的数值，因此没有读数可显示。';

  @override
  String pidFormulaByteBeyondResponse(String letter, int count) {
    return '公式参照字节 $letter，但回应只有 $count 个字节。';
  }

  @override
  String get pidFormulaBaroControllerUnknown =>
      '这里不能使用 BARO，因为不能判断指的是哪一个控制器的大气压力。';

  @override
  String get pidFormulaBaroTwoDefinitions =>
      '有两个定义同时提供大气压力，数值可能是其中任何一个，因此不能采用。请移除其中一个测量大气压力的表。';

  @override
  String get pidFormulaBaroNotYetMeasured => '尚未取得大气压力测量值，不能计算。';

  @override
  String get pidFormulaBaroMeasurementStale => '大气压力测量值已过期，不能计算。';

  @override
  String get pidFormulaBaroParenFormUnsupported =>
      'BARO() 是 Android 气压计／ECU 大气压（psi），这个方言没有实现。要用缓存的大气压力请写不带括号的 BARO。';

  @override
  String get pidFormulaInt16Unclaimed =>
      '此方言尚未定义 INT16 的含义：wiki 说它可替代 (A*255)+B，但这并不等于 (A*256)+B。请在公式中明确写出其中一个等式。';

  @override
  String pidFormulaTimeWindowUnsupported(String term) {
    return '$term 是这个方言尚未实现的延迟、平均或 totalizer Torque 函数，因此不能在这里求值。它不是 0，也不是 MIN 或 MAX。';
  }

  @override
  String pidFormulaDependencyControllerUnknown(String reference) {
    return '这里未能解析 $reference，因为不能判断那个 PID 属于哪一个控制器。';
  }

  @override
  String pidFormulaDependencyTwoDefinitions(String key) {
    return '有两个定义同时解读 $key，数值可能是其中任何一个，因此不能采用。请让其中一个改用不同的模式+PID。注意：推算数值需要的 PID（010B、010C、010D）本 App 一定会读取，把面板上的表移掉不会停止读取它们。';
  }

  @override
  String pidFormulaDependencyNotYetMeasured(String key) {
    return '尚未读取到 $key 的有效数值。';
  }

  @override
  String get pidFormulaUnidentified => '这个公式不能求值，而编辑器没有更具体的原因可显示。';

  @override
  String get pidRejectionMalformedModeAndPid =>
      '不是有效的模式+PID（只接受十六进制字符，每两个字符组成一个完整字节）。';

  @override
  String pidRejectionServiceNotReadOnly(String service, String services) {
    return '服务 $service 不是只读查询，不得反复发送到车上。只允许 $services（现值、冻结帧、车辆信息、ReadDataByIdentifier）。';
  }

  @override
  String get pidRejectionFreezeFrameNeedsFrame =>
      '冻结帧查询需要 PID 与帧编号两个字节，例如 020500（PID 05、第 0 帧）。';

  @override
  String get pidRejectionIdentifierNeedsTwoBytes =>
      'ReadDataByIdentifier 需要两个字节的识别码，例如 221101。';

  @override
  String pidRejectionIdentifierWrongLength(String service, int bytes) {
    return '服务 $service 的查询需要 $bytes 个字节的识别码。';
  }

  @override
  String get pidRejectionNameRequired => '请输入名称。';

  @override
  String pidRejectionInvalidHeader(String text) {
    return '「$text」不是有效的标头（11-bit CAN 为 3 码、旧协议为 6 码、29-bit CAN 为 8 码）。';
  }

  @override
  String get pidRejectionBoundsRequired => '请填写量程的上下限。';

  @override
  String pidRejectionMinNotANumber(String text) {
    return '量程下限「$text」不是有效的数值。';
  }

  @override
  String pidRejectionMaxNotANumber(String text) {
    return '量程上限「$text」不是有效的数值。';
  }

  @override
  String get pidRejectionMinNotFinite => '量程下限必须是有限的数值。';

  @override
  String get pidRejectionMaxNotFinite => '量程上限必须是有限的数值。';

  @override
  String pidRejectionRedlineNotANumber(String text) {
    return '红线起点「$text」不是有效的数值。';
  }

  @override
  String get pidRejectionRedlineNotFinite => '红线起点必须是有限的数值。';

  @override
  String get pidRejectionMaxNotAboveMin => '量程上限必须大于下限。';

  @override
  String pidImportMalformedCsv(String detail) {
    return '这个文件未能以 CSV 读取：$detail';
  }

  @override
  String get pidImportNoRows => '文件没有任何数据行。';

  @override
  String pidImportDuplicateHeaderColumns(String columns) {
    return '表头行有重复的列名：$columns。无法判断应使用哪一列，请先修正文件。';
  }

  @override
  String pidImportMissingRequiredColumns(String columns, String required) {
    return '表头行缺少必需的列：$columns。$required 都是必需的。';
  }

  @override
  String pidImportRowTooFewColumns(int line) {
    return '第 $line 行：字段不足，至少需要名称、简称、PID、公式。';
  }

  @override
  String pidImportRowInvalidModeAndPid(int line, String text) {
    return '第 $line 行：「$text」不是有效的模式+PID（只接受十六进制字符，每两个字符组成一个完整字节）。';
  }

  @override
  String pidImportRowEmptyEquation(int line) {
    return '第 $line 行：公式为空。';
  }

  @override
  String pidImportRowRejected(int line, String reason) {
    return '第 $line 行：$reason';
  }

  @override
  String pidImportRowRangeDefaulted(int line, double min, double max) {
    return '第 $line 行：量程留空，已应用默认 $min–$max。请确认这个刻度适合这个传感器。';
  }

  @override
  String get pidImportNothingImportable => '文件里有数据行，但没有任何一行是 PID 定义。';

  @override
  String get dtcCategoryNoAnswer => '这个类别没有回应。请重新扫描。';

  @override
  String get dtcCategoryError => '这个类别读取失败。完整错误保留在记录里。';

  @override
  String get dtcCategoryDisconnected => '读取这个类别时连接中断。';

  @override
  String get dtcCategoryPending => '控制器已收到请求、仍在处理中。请稍候再扫描一次——这不是拒绝。';

  @override
  String get dtcCategoryUnattributed =>
      '有读到故障码，但响应标头已关闭，因此无法确定哪些控制器作出了响应。请将此视为部分结果，而不是无故障的完整结果。';

  @override
  String dtcCategorySilentControllers(int count, String controllers) {
    return '有 $count 个控制器没有回应这次查询（$controllers）。已回应的部分仍然有效，但不能当作全车结果。';
  }

  @override
  String dtcCategoryUnresolvedSources(int count, String addresses) {
    return '有 $count 条响应无法判断是由哪个控制器发出的（$addresses）。已读到的故障码仍然有效，但不能当作全车结果。请重新扫描。';
  }

  @override
  String dtcCategoryPendingControllers(int count, int answered) {
    return '有 $count 个控制器还在处理这次查询，$answered 个已回应。结果尚不完整，请稍候再扫描一次。';
  }

  @override
  String dtcCategoryRefusedControllers(int refused, int answered) {
    return '有 $refused 个控制器拒绝回答（$answered 个已回应）。这次扫描未能涵盖全车，结果并不完整。';
  }

  @override
  String dtcCategoryUnrecognisedResponses(int count, int answered) {
    return '有 $count 条响应无法识别（$answered 个已回应）。其余结果仍然有效，但这次扫描并不完整。';
  }

  @override
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  ) {
    return '$controller 报告有 $claimed 笔已确认故障码，但这次扫描只读到 $observed 笔。请以仪表盘上的故障灯为准，并前往维修厂检查。';
  }

  @override
  String dtcCategoryMilLitNoCodes(String controller) {
    return '$controller 报告故障灯亮着，但没有读到它所属的故障码。请以仪表盘上的故障灯为准，并前往维修厂检查。';
  }

  @override
  String dtcCategoryMilDisagreement(String controllers) {
    return '车辆自身状态与读到的故障码不符（$controllers）。请以仪表盘上的故障灯为准，并前往维修厂检查。';
  }

  @override
  String get connectPairedListFailed => '未能读取已配对的蓝牙清单。请确认蓝牙已打开后再试。';

  @override
  String get connectBleScanUnavailable => '蓝牙目前不能使用。请稍后再搜索。';

  @override
  String get connectBleScanBluez =>
      '找不到可用的 BlueZ／D-Bus 蓝牙服务。请确认系统已安装并启动 bluetooth 服务后再试。';

  @override
  String get connectBleScanUnclassified => 'BLE 搜索失败。';

  @override
  String dtcClearNrcConditions(String controller) {
    return '$controller 拒绝清除，因为车辆当前状态不允许。多数控制器不会在发动机运转时清除故障码。请关闭发动机，将点火开关转至 ON，然后重试。';
  }

  @override
  String dtcClearNrcUnsupported(String controller) {
    return '$controller 不支持 Mode 04 清除。可能需要制造商或经销商的设备。';
  }

  @override
  String dtcClearNrcBusy(String controller) {
    return '$controller 目前忙碌中。请稍候再试一次。';
  }

  @override
  String dtcClearNrcSecurity(String controller) {
    return '$controller 要求先获得安全访问权限才允许清除。这需要制造商或经销商的设备。';
  }

  @override
  String dtcClearNrcOther(String controller, String code) {
    return '$controller 拒绝清除（原因码 $code）。请稍候再试一次。';
  }

  @override
  String dtcClearSilentControllers(int count, String controllers) {
    return '有 $count 个控制器没有回应清除指令（$controllers）。已回应的控制器已清除，其余可能仍有故障码。请重新扫描，不要再送一次清除。';
  }

  @override
  String dtcClearUnresolvedSources(int count, String addresses) {
    return '扫描时有 $count 个响应无法归属于具体控制器（$addresses），因此无法确认清除指令会送达哪些控制器。请重新扫描；如果该地址没有再次出现，请重新连接后再试。';
  }

  @override
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses) {
    return '清除指令的响应中有 $count 条无法判断来源的数据（$addresses）。请勿再次发送清除指令。请重新扫描以确认还剩哪些故障码。';
  }

  @override
  String dtcClearNrcConditionsDoNotRepeat(String controller) {
    return '$controller 拒绝清除，因为车辆当前状态不允许。多数控制器不会在发动机运转时清除故障码。请关闭发动机并将点火开关转至 ON，然后重新扫描以确认还剩哪些故障码。请勿再次发送全车清除指令 —— 第二次清除可能会使可能已清除故障码的控制器再次重置排放就绪状态。';
  }

  @override
  String dtcClearNrcUnsupportedDoNotRepeat(String controller) {
    return '$controller 不支持清除服务（Mode 04），可能需要制造商或经销商的设备。请勿再次发送全车清除指令 —— 重复清除可能会使可能已清除故障码的控制器再次重置排放就绪状态。请重新扫描以确认还剩哪些故障码。';
  }

  @override
  String dtcClearNrcBusyDoNotRepeat(String controller) {
    return '$controller 当前正忙。请勿再次发送全车清除指令 —— 重复清除可能会使可能已清除故障码的控制器再次重置排放就绪状态。请重新扫描以确认还剩哪些故障码。';
  }

  @override
  String dtcClearNrcSecurityDoNotRepeat(String controller) {
    return '$controller 要求先获得安全访问权限才允许清除，这需要制造商或经销商的设备。请勿再次发送全车清除指令 —— 重复清除可能会使可能已清除故障码的控制器再次重置排放就绪状态。';
  }

  @override
  String dtcClearNrcOtherDoNotRepeat(String controller, String code) {
    return '$controller 拒绝清除（原因码 $code）。请勿再次发送全车清除指令 —— 重复清除可能会使可能已清除故障码的控制器再次重置排放就绪状态。请重新扫描以确认还剩哪些故障码。';
  }

  @override
  String get sharePolicyDenied => '目前的连接或行车状态不允许导出。';

  @override
  String get shareSafetyChanged => '准备导出期间状态已改变，未打开分享。';

  @override
  String get shareSizeLimit => '导出文件超过 32 MiB 上限。';

  @override
  String get shareStagingBusy => '先前的分享文件仍在保留期内，请稍后再试。';

  @override
  String get shareCleanupRequired => '分享暂存区需要在重新启动后检查。';

  @override
  String get shareSpaceUnknown => '无法确认分享文件所需的可用空间。';

  @override
  String get shareNoSpace => '存储空间不足，无法准备分享文件。';

  @override
  String get shareHandoffFailed => '文件已准备好，但无法打开系统分享面板。';

  @override
  String get shareStorageFailure => '准备或记录分享结果时发生保存错误。';

  @override
  String shareTelemetrySubject(String sessionId) {
    return '本机 OBD 记录 $sessionId';
  }

  @override
  String shareRawTranscriptSubject(String stamp) {
    return 'Telltale 传输记录 $stamp';
  }

  @override
  String get shareRecoveredTranscriptSubject => 'Telltale 传输记录（上一次连接）';

  @override
  String get sharePidCsvSubject => 'Telltale 自定义 PID 定义';

  @override
  String get shareTorqueSubsetCsvSubject => 'Torque 兼容 PID 定义';

  @override
  String get shareHumanReportCsvSubject => 'Telltale 人类可读 PID 报表';

  @override
  String get transcriptExportUnidentified => '导出失败。';

  @override
  String get handshakeNoteUnexpected => '此步骤发生未预期的错误。完整错误保留在记录里。';

  @override
  String pidFormulaUnsupportedConstruct(String term) {
    return '$term 是这个方言尚未实现的 Torque 函数，因此不能在这里求值。';
  }

  @override
  String pidImportRowFormulaRejected(int line, String reason) {
    return '第 $line 行：$reason';
  }

  @override
  String get telemetryHistoryNeedsForeground => '请先回到 Telltale 再继续。';

  @override
  String get telemetrySessionPolicyChanged => '操作期间行车或连接状态已改变';

  @override
  String get telemetrySessionInvalidId => '记录识别码无效';

  @override
  String get telemetrySessionNotFound => '找不到这条本机记录';

  @override
  String get telemetrySessionStorageFailed => '本机存储操作失败';

  @override
  String get telemetrySessionShareFailed => '未能准备或打开分享';

  @override
  String get pidMutationPersistFailed => '未能保存自定义 PID 列表，未做任何更改。';

  @override
  String get powertrainAuthorizeYearOutOfRange => '该车型年份不在此车型配置记载的年份范围内。';

  @override
  String get connectionLayerTransport => '连接方式';

  @override
  String get connectionLayerProtocol => '协议';

  @override
  String get connectionLayerEcu => 'ECU 回复';

  @override
  String get connectionLayerEvidence => '证据';

  @override
  String get connectionLayerUnknown => '未知';

  @override
  String get connectionLayerNotObserved => '未观察到';

  @override
  String get connectionLayerObserved => '已观察';

  @override
  String get connectionLayerAnswered => '有回应';

  @override
  String get connectionLayerSoftware => '软件';

  @override
  String get connectionLayerDemo => '内置模拟器';

  @override
  String get connectionLayerBle => 'Bluetooth LE';

  @override
  String get connectionLayerClassic => '蓝牙 Classic';

  @override
  String get connectionLayerWifi => '无线网络';

  @override
  String connectionLayerRequestedObserved(String requested, String observed) {
    return '要求 $requested，实际 $observed';
  }

  @override
  String get connectionLayerKwpSubtypeUnknown => 'KWP，5-baud 与 fast 无法区分';

  @override
  String get connectionFailureOpenSettings => '打开系统设置。';

  @override
  String get connectionFailureTurnRadioOn => '请打开蓝牙。';

  @override
  String get connectionFailureCheckDistanceOrPower =>
      '适配器可能太远或没有供电。那是可能的原因，不是已确认的发现。';

  @override
  String get connectionFailureCheckIgnitionProtocolAdapter =>
      '请检查点火开关、协议或适配器的能力。没有响应并不能证明车辆没有 OBD。';

  @override
  String get connectionFailureRetryOrAuto => '请重试，或把协议设成 Auto。';

  @override
  String get connectionFailureKeepInvalidAndExport =>
      '该响应无效。请保留其无效状态并导出受限诊断记录；它不是读数。';

  @override
  String get settingsCatalogMarketCa => '加拿大（NRCan）';

  @override
  String get settingsCaPickerTitle => '加拿大官方车辆目录';

  @override
  String settingsCaPickerScope(int firstYear, int lastYear) {
    return '仅包含 $firstYear–$lastYear 年加拿大市场的燃油消耗评级数据行。内燃机车、纯电动车和插电式混合动力车仍为独立类别。品牌／车型名称相同不代表是 EPA 或台湾配置。';
  }

  @override
  String get settingsCaMotorNotPower => '电机功率（kW）不是轮马力，不会应用。';

  @override
  String get settingsCaClassIce => '内燃机';

  @override
  String get settingsCaClassBev => 'BEV';

  @override
  String get settingsCaClassPhev => 'PHEV';

  @override
  String settingsCaWillApplyOnly(String fields) {
    return '只会应用 $fields。电机功率（kW）、油耗、续航里程、CO2、VE、Cd、迎风面积、Crr 和传动效率仍未确定。';
  }

  @override
  String get serviceRecipesTitle => '诊断配方与主动测试';

  @override
  String get serviceRecipesSubtitle => '标准规范服务配方与非致动能力探索';

  @override
  String get serviceRecipesSafetyBannerTitle => '零实车候选（Zero Live Candidates）';

  @override
  String get serviceRecipesSafetyBannerBody =>
      '严禁对实车进行物理致动（符合条件的车辆数：0）。可用配方仅为模拟测试用例。';

  @override
  String get serviceRecipesDiscoverySection => 'Mode 08 非致动能力探索';

  @override
  String get serviceRecipesDiscoveryDescription =>
      '仅通过 CAN 查询标准基础测试 ID（\$00、\$20 等），不致动任何部件。';

  @override
  String get serviceRecipesDiscoveryButton => '查询 Mode 08 支持的 TID';

  @override
  String get serviceRecipesDiscovering => '正在查询支持的 TID…';

  @override
  String serviceRecipesDiscoverySuccess(String tids) {
    return 'ECU 支持 Mode 08。支持 TID：$tids';
  }

  @override
  String get serviceRecipesDiscoveryUnsupported => '此 ECU 不支持 Mode 08';

  @override
  String serviceRecipesDiscoveryUnknown(String reason) {
    return 'Mode 08 支持状态未知：$reason';
  }

  @override
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks) {
    return '探索未完全完成（$reason）。未完成区块：$blocks。未查到不代表不支持。';
  }

  @override
  String get serviceRecipesCatalogSection => '可用服务配方清单';

  @override
  String get serviceRecipesSimulationBadge => '模拟可用';

  @override
  String get serviceRecipesLiveBlockedBadge => '禁止实车（0 实车候选）';

  @override
  String serviceRecipesStandard(String standard) {
    return '标准规范：$standard';
  }

  @override
  String serviceRecipesEcuHeader(String header) {
    return 'ECU 标头：$header';
  }

  @override
  String serviceRecipesHash(String hash) {
    return '规范化哈希：$hash';
  }

  @override
  String get serviceRecipesDetailTitle => '服务配方详细信息';

  @override
  String get serviceRecipesPreconditions => '安全前置条件';

  @override
  String get serviceRecipesRecovery => '恢复指令';

  @override
  String get serviceRecipesClose => '关闭';

  @override
  String get serviceRecipesDiscoveryRequiresCan => '需要有效的 OBD-II CAN 总线连接。';

  @override
  String serviceRecipesLoadError(String error) {
    return '加载服务配方时发生错误：$error';
  }

  @override
  String get serviceRecipesNoPreconditions => '无';

  @override
  String get settingsServiceRecipesEntry => '诊断配方与主动测试';

  @override
  String get settingsServiceRecipesDesc => '查看维修服务配方并查询支持的 Mode 08 测试';

  @override
  String get mode08ReasonUnheaderedLimitation =>
      '来源归属和覆盖范围尚未确认：无标头的响应无法确定跨区块的 ECU 身份';

  @override
  String mode08ReasonNoResponseWithEcu(
    String block,
    String ecu,
    String marker,
  ) {
    return '$ecu 在区块 $block 上没有响应：$marker';
  }

  @override
  String mode08ReasonNoResponse(String block, String marker) {
    return '区块 $block 无回应：$marker';
  }

  @override
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc) {
    return '$ecu 在区块 $block 上返回否定响应（NRC $nrc）';
  }

  @override
  String mode08ReasonNegative(String block, String nrc) {
    return '区块 $block 负回应 (NRC $nrc)';
  }

  @override
  String mode08ReasonMalformedWithEcu(
    String block,
    String ecu,
    String details,
  ) {
    return '$ecu 在区块 $block 上返回格式错误的响应：$details';
  }

  @override
  String mode08ReasonMalformed(String block, String details) {
    return '区块 $block 的响应格式错误：$details';
  }

  @override
  String mode08ReasonTimeout(String block) {
    return '区块 $block 查询超时';
  }

  @override
  String get mode08ReasonBudgetExceeded => '尚未查询所有区块，已达到探索预算上限';

  @override
  String get mode08ReasonSessionDisconnected => '探索期间连接中断或被取代';

  @override
  String mode08ReasonUnqueriedAnnounced(String blocks) {
    return 'ECU 声明但未查询的区块：$blocks';
  }

  @override
  String get mode08ReasonRequiresCanBus => 'Mode 08 能力查询需要已确定的 OBD-II CAN 总线';

  @override
  String get mode08ReasonUnexpectedExecution => '查询支持的 TID 时收到非预期的执行响应';

  @override
  String get pidDetailEmptyTitle => '选择 PID';

  @override
  String get pidDetailEmptyBody => '从列表中选择一个 PID，即可查看其定义与实时状态。';

  @override
  String get pidDetailRangeLabel => '范围';

  @override
  String get pidDetailPriorityLabel => '优先级';

  @override
  String pidDetailHeaderDefault(String header) {
    return '默认 ($header)';
  }

  @override
  String get dtcSystemOverview => '系统总览';

  @override
  String get dtcPartialObservationBadge => '部分扫描';

  @override
  String get dtcPartialObservationBody => '此故障码已读取，但该类别在所有控制器间的扫描未完整完成。';

  @override
  String get dtcLinkedFreezeFrameTitle => '关联冻结帧';

  @override
  String get dtcNoLinkedFreezeFrame => '这次扫描没有可安全归属于此故障码与控制器的冻结帧。';

  @override
  String get performanceGuideTitle => '起步加速测试指南';

  @override
  String get performanceGuideStep1 => '1. 选择目标车速，然后准备计时';

  @override
  String get performanceGuideStep2 => '2. 将车辆完全停妥，等待画面显示已就绪';

  @override
  String get performanceGuideStep3 => '3. 开始加速；检测到起步后会自动开始计时';

  @override
  String get performanceGuideStep4 => '4. 到达目标车速后即完成本次计时';

  @override
  String get performanceRecordingTrace => '加速中... 正在记录速度点位';

  @override
  String get performanceNoAnalysisTitle => '没有分析数据';

  @override
  String get performanceNoAnalysisBody => '本次计时在取得足够的车速样本前已中止，因此未能产生速度轨迹或分段成绩。';

  @override
  String get connectActivityReconnectingAutomatically => '适配器停止回应，正在自动重新连接…';

  @override
  String get connectActivityWaitingForAdapter => '蓝牙连接中断，正在等待适配器恢复…';

  @override
  String backgroundMonitoringTitle(String duration) {
    return '后台监测 $duration';
  }

  @override
  String backgroundMonitoringReadings(int readings, String seconds) {
    return '读到 $readings 条 · 最长间隔 $seconds 秒';
  }

  @override
  String backgroundMonitoringLinks(int drops, int returns) {
    return '蓝牙断开 $drops 次 · 重新连上 $returns 次';
  }

  @override
  String backgroundMonitoringNoVehicleData(int minutes) {
    return '车辆连续 $minutes 分钟没有返回数据，已停止读取。';
  }

  @override
  String get backgroundMonitoringNotRestored => '连接已结束，未能重新连上。';

  @override
  String get ecuStudioRomExportFilesHeading => '本应用中的导出文件';

  @override
  String get ecuStudioRomExportFilesNotice =>
      '导出文件会一直保留在本应用的私有存储空间中，直到你将其删除。「保存副本」会把一个文件交给你在系统对话框中选择的位置。编辑后的 ROM 镜像是你的私人数据：如果保存到云端文件夹，该副本就会离开这部手机。';

  @override
  String get ecuStudioLoggerExportFilesHeading => '本应用中的导出记录';

  @override
  String get ecuStudioLoggerExportFilesNotice =>
      '导出的记录会一直保留在本应用的私有存储空间中，直到你将其删除。「保存副本」会把一个 CSV 文件交给你在系统对话框中选择的位置，内容是记录的数值，以及你选择加入时的 ECU ID。如果保存到云端文件夹，该副本就会离开这部手机。';

  @override
  String get ecuStudioExportFilesLoading => '正在读取导出文件列表。';

  @override
  String get ecuStudioExportFilesListFailed => '无法读取导出文件列表。';

  @override
  String get ecuStudioExportFilesEmpty => '本应用中没有保存任何导出文件。';

  @override
  String ecuStudioExportFilesMore(int shown, int total) {
    return '显示最新的 $shown 个文件，共 $total 个。';
  }

  @override
  String ecuStudioExportFileSize(int count) {
    return '大小（字节）：$count';
  }

  @override
  String get ecuStudioExportFileSaveCopy => '保存副本';

  @override
  String ecuStudioExportFileSaveCopyOf(String name) {
    return '保存 $name 的副本';
  }

  @override
  String get ecuStudioExportFileDelete => '删除';

  @override
  String ecuStudioExportFileDeleteOf(String name) {
    return '从本应用删除 $name';
  }

  @override
  String get ecuStudioExportDeleteTitle => '要从本应用删除吗？';

  @override
  String ecuStudioExportDeleteBody(String name) {
    return '$name 将从本应用的存储空间中移除。你另存到其他位置的副本不受影响。此操作无法撤销。';
  }

  @override
  String get ecuStudioExportDeleteCancel => '取消';

  @override
  String get ecuStudioExportDeleteConfirm => '删除';

  @override
  String ecuStudioExportCopySaved(String name) {
    return '已将 $name 的副本保存到你选择的位置。';
  }

  @override
  String ecuStudioExportCopyCancelled(String name) {
    return '未保存 $name 的副本：对话框在选择位置前就已关闭。';
  }

  @override
  String ecuStudioExportCopyFailed(String name) {
    return '无法保存 $name 的副本。如果对话框已创建文件，该文件可能为空或不完整。';
  }

  @override
  String ecuStudioExportUnreadable(String name) {
    return '无法读取 $name，因此没有交出任何内容。';
  }

  @override
  String ecuStudioExportDeleted(String name) {
    return '已从本应用删除 $name。';
  }

  @override
  String ecuStudioExportDeleteFailed(String name) {
    return '无法删除 $name，它仍在本应用的存储空间中。';
  }

  @override
  String get ecuStudioExportBusy => '未执行任何操作：有其他录制、导出或分享正在进行。请等它完成后再试。';

  @override
  String ecuStudioExportMissing(String name) {
    return '$name 已不在本应用的存储空间中。';
  }

  @override
  String get ecuStudioRigAdapter => '模拟适配器 (测试版)';

  @override
  String get ecuStudioRigCandidate => '模拟 OpenPort (网络)';

  @override
  String get ecuStudioOfflineToolsNotice =>
      '连接适配器需要支持 USB 主机模式的 Android 手机。您可以离线使用 ROM 工作区和模拟器。';

  @override
  String get ecuStudioReadCurrentIdentity => '请在 ECU 工作室读取当前连接的 ECU 标识信息。';

  @override
  String get ecuStudioSimApplyRecipe => '应用模拟恢复程序';

  @override
  String get ecuStudioSimRecipeApplied => '模拟恢复程序已还原模型的原始内容，并恢复正常模式。';

  @override
  String get ecuStudioSimModelUnavailable => '无法读取中断时保存的模型状态，结果仍未知。';

  @override
  String get ecuStudioSimRecipeFailed => '模拟恢复程序未能完成，仍需恢复。';

  @override
  String get ecuStudioLoggerRigFiles =>
      '文件名以 ssm-log-simulated-rig-network- 开头的文件，包含测试版本中网络模拟器的数据。';

  @override
  String get ecuStudioSimOperationBackup => '模拟备份';

  @override
  String get ecuStudioSimOperationProgram => '模拟写入';

  @override
  String get ecuStudioSimRequirementsTrusted => '要求与已审核的摘要一致';

  @override
  String get ecuStudioSimStableContext => '预检期间连接和应用均保持活动状态';

  @override
  String get ecuStudioSimRecoverJournal => '恢复丢失的模拟日志';

  @override
  String get ecuStudioSimRecoveryResolved => '已记录模拟恢复结果';

  @override
  String get ecuStudioHubTemporarilyRefused =>
      '标识信息读取暂时被拒绝，因为先前请求的响应可能仍会到达。请稍候再试。';

  @override
  String get ecuStudioLoggerStopEcuChangedDuringRun =>
      '记录期间，ECU 在确认时回报了不同的 ECU ID 或不同的支持参数。记录已停止，之后未再读取任何数据。请重新连接到 ECU。';

  @override
  String get ecuStudioHubSupportUnknown => '车辆没有回报它支持哪些标识字段，因此这份标识信息不完整。';

  @override
  String get ecuStudioHubFieldNotRequested => '未请求';

  @override
  String get ecuStudioHubFieldNotRead => '未读取：读取在此字段之前已停止';

  @override
  String get ecuStudioHubUncertainReply =>
      '读取标识信息时，有些回复无法对应到触发它的请求，因此这份标识信息不完整，也无法确认 VIN。请等几秒再重新读取。';

  @override
  String get ecuStudioSimStopReasonPreflightBlocked => '模拟预检有项目未通过，因此无法开始。';

  @override
  String get ecuStudioSimStopReasonConsentDenied => '用户未同意运行本次模拟。';

  @override
  String get ecuStudioSimStopReasonCancelledByOperator => '本次模拟已取消。';

  @override
  String get ecuStudioSimStopReasonAuthorizationInvalid => '本次模拟的操作授权已失效。';

  @override
  String get ecuStudioSimStopReasonConnectionGenerationChanged =>
      '模拟连接在预检后已更改。';

  @override
  String get ecuStudioSimStopReasonLifecycleEpochChanged => '模拟预检后，应用的运行状态已更改。';

  @override
  String get ecuStudioSimStopReasonLinkOwnershipLost => '模拟器已无法独占连接。';

  @override
  String get ecuStudioSimStopReasonSupplyStale => '模拟供电电压读数的时间不在有效范围内。';

  @override
  String get ecuStudioSimStopReasonSupplyOutOfRange => '模拟供电电压读数超出允许范围。';

  @override
  String get ecuStudioSimStopReasonSupplyNotMeasured => '模拟器没有可用的供电电压测量值。';

  @override
  String get ecuStudioSimStopReasonStationaryObservationStale =>
      '目前无法确认模拟车辆是否静止。';

  @override
  String get ecuStudioSimStopReasonIdentityChanged => '模拟 ECU 的标识信息与预检时不符。';

  @override
  String get ecuStudioSimStopReasonIdentityNotObserved => '无法读取模拟 ECU 的标识信息。';

  @override
  String get ecuStudioSimStopReasonReadFailed => '模拟器无法读取指定的内存块。';

  @override
  String get ecuStudioSimStopReasonBackupMismatch => '模拟内存的读取结果与备份不符。';

  @override
  String get ecuStudioSimStopReasonBackupNotRepeatable => '模拟器无法确认两次备份读取的内容一致。';

  @override
  String get ecuStudioSimStopReasonBackupIncomplete => '模拟器未能完整读取核对备份所需的数据。';

  @override
  String get ecuStudioSimStopReasonDispatchNotSent => '模拟器未发送最后一个请求。';

  @override
  String get ecuStudioSimStopReasonDispatchUncertain => '模拟器无法确认最后一个请求是否生效。';

  @override
  String get ecuStudioSimStopReasonDispatchRefusedByEcu => '模拟 ECU 拒绝了最后一个请求。';

  @override
  String get ecuStudioSimStopReasonVerifyMismatch => '验证结果显示数据与模拟映像不符。';

  @override
  String get ecuStudioSimStopReasonVerifyNotObserved => '模拟器未取得可用的验证结果。';

  @override
  String get ecuStudioSimStopReasonPostObservationFailed => '无法确认模拟 ECU 的最终状态。';

  @override
  String get ecuStudioSimStopReasonPostIdentityMismatch =>
      '最终检查未能确认模拟 ECU 的身份、模式和标定数据均符合预期。';

  @override
  String get ecuStudioSimStopReasonJournalFailure => '模拟器无法保存会话记录。';

  @override
  String get ecuStudioSimStopReasonRestoredFromJournal => '重启后，模拟会话仅供观察。';

  @override
  String get ecuStudioSimStopReasonObservedAfterInterruption =>
      '模拟器已在中断后尝试观察模型状态。';

  @override
  String ecuStudioSimStopNextPreflight(String reason) {
    return '$reason请重新运行预检。';
  }

  @override
  String ecuStudioSimStopNextObserve(String reason) {
    return '$reason请观察模拟 ECU，查看当前状态。';
  }

  @override
  String ecuStudioSimStopNextReview(String reason) {
    return '$reason请查看模拟结果与日志，了解恢复详情。';
  }

  @override
  String get ecuStudioSimVehicleStationarityUnconfirmed => '目前无法确认模拟车辆是否静止。';

  @override
  String get ecuStudioSimArchiveHistory => '归档模拟记录并重新开始';

  @override
  String get ecuStudioSimArchiveConfirmation =>
      '要结束这个结果尚未确定的模拟工作阶段吗？模拟器会将记录和已有的检查点归档到此设备上以日期命名的文件夹中，然后创建新的记录。';

  @override
  String get ecuStudioSimArchiveFailed => '无法确认归档是否完成。请从记录重新启动模拟器，检查已保存的记录。';

  @override
  String get ecuStudioRomHashCopyFailed => '无法复制哈希值。';

  @override
  String ecuStudioExportCopyRefused(String name) {
    return '未保存 $name 的副本：你选择的位置不接受这个文件。';
  }

  @override
  String ecuStudioExportCopyExists(String name) {
    return '未保存 $name 的副本：你选择的文档已有内容，本应用不会覆盖任何文档。请重新保存并使用新的名称。';
  }

  @override
  String get ecuStudioExportSaveCopyUnavailable =>
      '此版本在这台电脑上无法把副本保存到应用之外。文件会保留在应用的存储空间中，直到你将其删除。';

  @override
  String get ecuStudioRomPickIncomplete => '系统无法交出所有选择的文件，因此没有使用其中任何一个。';

  @override
  String get ecuStudioRomLengthMismatch => '读到的字节数与系统报告的文件大小不符，因此没有使用这个文件。';

  @override
  String get ecuStudioRomSaveFailedStale =>
      '未写入任何内容：显示摘要后编辑内容已有变动。请查看更改后再导出一次。';

  @override
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes) {
    return '已更改的单元格：至少 $cells 个（列表只列到这里），分布于 $tables 个表格。与已打开文件不同的字节：$bytes 个。';
  }

  @override
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes) {
    return '更改内容：至少 $cells 个表格单元格（列表只列到这里）；与已打开文件相比有 $bytes 个字节不同。';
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
    return '第 $rowFirst 至 $rowLast 行（共 $rows 行），第 $columnFirst 至 $columnLast 列（共 $columns 列）。';
  }

  @override
  String get ecuStudioRomGridPreviousRows => '前面的行';

  @override
  String get ecuStudioRomGridNextRows => '后面的行';

  @override
  String get ecuStudioRomGridPreviousColumns => '前面的列';

  @override
  String get ecuStudioRomGridNextColumns => '后面的列';

  @override
  String ecuStudioExportCopyHandedOver(String name) {
    return '已将 $name 交给你选择的位置。本应用无法在那里读回确认；如果是云端文件夹，可能仍在上传中。';
  }

  @override
  String ecuStudioExportCopyReadBack(String name) {
    return '已将 $name 写入你选择的位置，并读回确认内容相同。如果是云端文件夹，可能仍在上传中。';
  }

  @override
  String ecuStudioExportCopyLeftBehind(String name) {
    return '未保存 $name 的副本。你选择的文档可能仍留在该位置，内容是空的或只有不完整的副本。';
  }

  @override
  String ecuStudioExportDamaged(String name) {
    return '$name 已与导出时记录的内容不符，因此没有交出任何内容。';
  }

  @override
  String ecuStudioExportPairDeleted(String name) {
    return '已从本应用删除 $name 及同一导出的另一个文件。';
  }

  @override
  String ecuStudioExportDeletePairBody(String name, String partner) {
    return '此导出的两个文件 $name 与 $partner 将从本应用的存储空间中移除。你另存到其他位置的副本不受影响。此操作无法撤销。';
  }

  @override
  String get ecuStudioExportFilesWithheld =>
      '此文件夹中有些项目未列出：它们不属于本应用能确认的完整导出，已原样保留。';

  @override
  String get ecuStudioExportSaveCopyInDocuments =>
      '这台电脑不提供「保存副本」：你的导出文件已在「文档」文件夹的 ecu_studio 中，请直接从那里复制。';

  @override
  String get ecuStudioRomSaveFailedWithdrawn => '未保留任何内容：写入导出文件时，ECU 工作室已被关闭。';

  @override
  String get ecuStudioSimJournalFolderMissing => '模拟日志文件夹丢失。请还原文件夹，再从日志重新启动。';

  @override
  String get ecuStudioSimJournalFileMissing => '模拟日志文件丢失。请先恢复日志。';

  @override
  String get ecuStudioSimJournalReadFailed => '无法读取模拟日志。请检查存储空间，再从日志重新启动。';

  @override
  String get ecuStudioSimCounterScope => '模拟器启动或重置后的模型计数';

  @override
  String ecuStudioSimBackendAttempts(int count) {
    return '模拟后端尝试次数：$count';
  }

  @override
  String ecuStudioSimBackendMutatingAttempts(int count) {
    return '模拟后端尝试更改状态的次数：$count';
  }

  @override
  String ecuStudioSimSessionMutatingCalls(int count) {
    return '模拟会话发出的状态更改调用次数：$count';
  }

  @override
  String get ecuStudioAccessTitle => 'ECU 工作室 (实验功能)';

  @override
  String get ecuStudioAccessConsent =>
      'ECU 工作室是实验功能，尚未使用实体适配器或 ECU 验证。车辆连接仅供读取，本应用不提供 ECU 编程。';

  @override
  String get ecuStudioAccessEnable => '启用只读访问';

  @override
  String get ecuStudioAccessSaveFailed => '无法保存设置。请在重启应用后再次确认。';

  @override
  String get ecuStudioAccessOpen => '打开 ECU 工作室';

  @override
  String get ecuStudioAccessDisabled => 'ECU 工作室已关闭。可在设置的实验功能中启用。';

  @override
  String get ecuStudioHubNotice =>
      '请停车后再操作。本实验功能仅用于读取车辆数据，不支持 ECU 编程。工作室没有车速读数，不会按车速锁定操作。';

  @override
  String get ecuStudioHubAdapter => 'USB 适配器';

  @override
  String get ecuStudioHubConfig => '仅支持 ISO 15765，11 位 CAN，500 kbit/s。';

  @override
  String get ecuStudioHubBackground => 'Android 可能结束后台会话。关闭 ECU 工作室会释放适配器。';

  @override
  String get ecuStudioHubIdle => '尚无适配器会话';

  @override
  String get ecuStudioHubListing => '正在查找 USB 适配器';

  @override
  String get ecuStudioHubCandidates => '选择已接入的设备';

  @override
  String get ecuStudioHubEmpty => '未找到 OpenPort 设备。请检查 USB 线缆。';

  @override
  String get ecuStudioHubRequesting => '正在等待 USB 授权';

  @override
  String get ecuStudioHubOpening => '正在连接并识别适配器';

  @override
  String get ecuStudioHubIdentified => '已识别适配器';

  @override
  String get ecuStudioHubOpeningChannel => '正在打开 CAN 通道';

  @override
  String get ecuStudioHubChannelOpen => 'CAN 通道已打开';

  @override
  String get ecuStudioHubClosed => '适配器会话已关闭';

  @override
  String get ecuStudioHubList => '查找 USB 设备';

  @override
  String ecuStudioHubSelect(String device) {
    return '请求访问 $device';
  }

  @override
  String get ecuStudioHubOpenChannel => '打开 CAN 通道';

  @override
  String get ecuStudioHubClose => '关闭会话';

  @override
  String ecuStudioHubFirmware(String version) {
    return '适配器固件 $version';
  }

  @override
  String get ecuStudioHubMeasure => '读取适配器 16 号引脚';

  @override
  String get ecuStudioHubPinUnknown => '暂无适配器 16 号引脚读数。';

  @override
  String get ecuStudioHubNoHost => 'USB 主机模式不可用。请使用支持此模式的安卓手机或平板。';

  @override
  String get ecuStudioHubDetached => '适配器已断开。请重新插入后再次查找设备。';

  @override
  String get ecuStudioHubChanged => 'USB 设备已变更。请重新查找并选择设备。';

  @override
  String get ecuStudioHubWrongDevice => '不支持此设备。请选择 OpenPort 2.0。';

  @override
  String get ecuStudioHubBootloader => '适配器处于引导加载模式。请在正常模式下重新连接。';

  @override
  String get ecuStudioHubStorage => '适配器处于存储模式。请取出 microSD 卡后重新连接。';

  @override
  String get ecuStudioHubInterface => '缺少 USB 数据接口。请选择正常模式的 OpenPort。';

  @override
  String get ecuStudioHubEndpoints => 'USB 端点不符。请选择兼容的 OpenPort。';

  @override
  String get ecuStudioHubDenied => 'USB 权限被拒绝。请重新选择设备以请求授权。';

  @override
  String get ecuStudioHubRevoked => 'USB 权限已撤销。请重新申请授权。';

  @override
  String get ecuStudioHubGrant => '尚未取得 USB 授权。请选择设备以申请权限。';

  @override
  String get ecuStudioHubBusy => '适配器正忙。请等待当前 USB 操作完成。';

  @override
  String get ecuStudioHubTimeout => 'USB 请求超时。请检查适配器连接。';

  @override
  String get ecuStudioHubIo => 'USB 通信失败。请先检查线缆再建立新会话。';

  @override
  String get ecuStudioHubAdapterFault => '适配器未能完成命令。请检查连接和工作模式。';

  @override
  String get ecuStudioHubUnknownWrite => '命令可能已发出。请先检查适配器再建立新会话。';

  @override
  String get ecuStudioHubElm => 'ELM 已连接。请先断开 ELM 连接再使用 OpenPort。';

  @override
  String get ecuStudioHubOwner => '会话已在本机关闭。';

  @override
  String get ecuStudioHubIdentity => 'ECU 标识信息';

  @override
  String get ecuStudioHubReadIdentity => '读取 ECU 标识信息';

  @override
  String get ecuStudioHubNotRead => '尚未读取标识信息。';

  @override
  String get ecuStudioHubReadingIdentity => '正在读取 ECU 标识信息';

  @override
  String get ecuStudioHubInterrupted => '标识信息读取中断。请检查适配器连接。';

  @override
  String get ecuStudioHubProfilesFailed => '无法加载内置配置文件。请重新打开 ECU 工作室后再次检查。';

  @override
  String ecuStudioHubResponder(String address) {
    return '响应 ECU 地址 $address';
  }

  @override
  String get ecuStudioHubVin => '车辆识别代号 (VIN)';

  @override
  String get ecuStudioHubCal => '标定 ID';

  @override
  String get ecuStudioHubCvns => '标定验证码 (CVN)';

  @override
  String get ecuStudioHubName => 'ECU 名称';

  @override
  String get ecuStudioHubShowVin => '显示完整车辆识别代号';

  @override
  String get ecuStudioHubHideVin => '隐藏车辆识别代号';

  @override
  String ecuStudioHubRaw(String field) {
    return '显示$field的原始字节';
  }

  @override
  String get ecuStudioHubOk => '已收到数据';

  @override
  String get ecuStudioHubAbsent => '未返回数据';

  @override
  String get ecuStudioHubUnsupported => '此 ECU 不支持';

  @override
  String get ecuStudioHubMalformed => '响应格式错误';

  @override
  String get ecuStudioHubNegative => 'ECU 返回否定响应';

  @override
  String get ecuStudioHubSingle => '仅报告一个车辆识别代号';

  @override
  String get ecuStudioHubConflict => '各 ECU 返回的车辆识别代号不一致';

  @override
  String get ecuStudioHubProfile => 'ECU 配置文件';

  @override
  String get ecuStudioHubProfileUnknown => '配置文件未知';

  @override
  String get ecuStudioHubCandidate => '候选配置文件。以下信息仍待确认：';

  @override
  String get ecuStudioHubAmbiguous => '匹配多个配置文件';

  @override
  String get ecuStudioHubExact => '配置文件完全匹配';

  @override
  String get ecuStudioHubHardware => '硬件零件号';

  @override
  String get ecuStudioHubMarket => '车辆销售市场';

  @override
  String get ecuStudioHubYear => '车辆年款';

  @override
  String get ecuStudioHubTransmission => '变速箱类型';

  @override
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified) {
    return '证据条目：已确认 $confirmed 项，推断 $inferred 项，未验证 $unverified 项。';
  }

  @override
  String get ecuStudioHubSynthetic => '模拟 ECU 配置文件';

  @override
  String get ecuStudioHubOperations => '操作资格';

  @override
  String get ecuStudioHubAllowed => '配置规则允许';

  @override
  String get ecuStudioHubBlocked => '配置规则禁止';

  @override
  String get ecuStudioHubGenericRead => '通用 OBD 读取';

  @override
  String get ecuStudioHubEnhanced => '增强数据记录';

  @override
  String get ecuStudioHubBackup => 'ECU 闪存备份';

  @override
  String get ecuStudioHubEdit => '离线 ROM 编辑';

  @override
  String get ecuStudioHubBench => '台架 ECU 编程';

  @override
  String get ecuStudioHubLive => '实车 ECU 编程';

  @override
  String get ecuStudioHubNeedIdentity => '需要实车标识信息。';

  @override
  String get ecuStudioHubNotLive => '标识信息不是来自实车。';

  @override
  String get ecuStudioHubNeedProfile => '尚未识别出 ECU 配置文件。';

  @override
  String get ecuStudioHubNeedExact => '目前仅有候选配置文件。';

  @override
  String get ecuStudioHubRevokedProfile => '此配置文件已撤销。';

  @override
  String get ecuStudioHubNotGranted => '此配置文件未授权这项操作。';

  @override
  String get ecuStudioHubLowTier => '证据未达到所需的验证级别。';

  @override
  String get ecuStudioHubFixtureOnly => '模拟配置文件不能授权实车操作。';

  @override
  String get ecuStudioHubTools => '工作室工具';

  @override
  String get ecuStudioHubRomTool => '离线 ROM 工作区';

  @override
  String get ecuStudioHubLoggerTool => '诊断记录器';

  @override
  String get ecuStudioHubSimTool => '模拟 ECU，不通过适配器通信';

  @override
  String get ecuStudioHubIdentifyFailed => '无法识别适配器。请在正常模式下重新连接。';

  @override
  String get ecuStudioHubDemo => '演示标识信息 (模拟)';

  @override
  String get ecuStudioHubReplay => '来自回放的标识信息';

  @override
  String get ecuStudioHubImported => '导入的标识信息';

  @override
  String get ecuStudioHubOtherIdentity => '此配置匹配结果属于其他标识信息。';

  @override
  String get ecuStudioHubOldProfile => '此配置文件版本已不是当前版本。';

  @override
  String get ecuStudioHubMissingCal => '预期的 ECU 未返回匹配的标定 ID。';

  @override
  String get ecuStudioHubNone => '没有已知地址的 ECU 返回有效车辆识别代号';

  @override
  String ecuStudioHubReading(int mv, String date, String time) {
    return '适配器 16 号引脚在 $date $time 测得 $mv mV。';
  }

  @override
  String ecuStudioHubObservedAge(int seconds) {
    return '$seconds 秒前测得';
  }

  @override
  String get ecuStudioHubNoRaw => '未保留原始字节。';

  @override
  String get ecuStudioHubPermissionPrompt => '已有 USB 授权请求。请处理安卓的权限提示。';

  @override
  String get ecuStudioHubPermissionFailed => '安卓无法申请 USB 访问权限。请重新选择设备。';

  @override
  String get ecuStudioHubAlreadyOpen => '适配器已有连接。请先关闭当前会话。';

  @override
  String get ecuStudioHubReleasing => '上一会话正在释放 USB 接口。请等待操作完成。';

  @override
  String get ecuStudioHubEvents => '无法接收 USB 事件。请重新打开 ECU 工作室。';

  @override
  String get ecuStudioHubOpenFailed => '无法打开 USB 设备。请重新连接设备。';

  @override
  String get ecuStudioHubClaimFailed => '无法占用 USB 接口。请关闭正在使用适配器的应用。';

  @override
  String get ecuStudioHubCancelled => '打开 USB 设备的操作已取消。请重新选择设备。';

  @override
  String get ecuStudioHubPlatform => '安卓 USB 服务出错。请重启应用。';

  @override
  String get ecuStudioHubUsbReply => 'USB 服务返回了无法识别的响应。请重启应用。';

  @override
  String get ecuStudioHubNotSent => 'USB 命令未发出。请检查适配器连接。';

  @override
  String get ecuStudioHubRejected => '适配器拒绝了命令。请检查工作模式。';

  @override
  String get ecuStudioHubAdapterReply => '适配器响应与预期不符。请检查工作模式。';

  @override
  String get ecuStudioHubSyncLost => '适配器数据流失去同步。请重新连接适配器。';

  @override
  String get ecuStudioHubStageChanged => '当前会话阶段无法使用此命令。请建立新会话。';

  @override
  String get ecuStudioHubProfileNotTrusted => '此配置文件版本尚未获准用于实车。';

  @override
  String get ecuStudioRomTitle => 'ROM 工作区';

  @override
  String get ecuStudioRomIntro => '此页面的所有功能都只处理本机上的文件，不会向车辆、适配器或网络发送任何数据。';

  @override
  String get ecuStudioRomFileSection => 'ROM 文件';

  @override
  String get ecuStudioRomFileEmptyTitle => '尚未打开 ROM 文件';

  @override
  String get ecuStudioRomFileEmptyBody =>
      '打开你自己拥有的 ROM 文件即可查看其中的表格。文件会读入内存，不会上传。在 Android 上，选择文件时会在本应用的缓存中生成一份临时副本；应用用完该文件后会立即删除这份副本。';

  @override
  String get ecuStudioRomOpenFile => '打开 ROM 文件';

  @override
  String get ecuStudioRomOpenAnotherFile => '打开其他 ROM 文件';

  @override
  String get ecuStudioRomFileNameLabel => '文件名';

  @override
  String get ecuStudioRomFileLengthLabel => '长度（字节）';

  @override
  String get ecuStudioRomHashLabel => '内容哈希值（SHA-256）';

  @override
  String get ecuStudioRomCopyHash => '复制完整哈希值';

  @override
  String get ecuStudioRomHashCopied => '已复制哈希值。';

  @override
  String get ecuStudioRomProvenanceImported =>
      '导入的文件。其中哪些字节确实是从 ECU 读出的，目前无从得知。';

  @override
  String ecuStudioRomProvenanceManifest(int read, int total) {
    return '清单记载 $total 个字节中有 $read 个是从 ECU 读出的。本应用无法核实这项记载。';
  }

  @override
  String get ecuStudioRomOriginDesktopImport => '清单记载的来源：由桌面工具导入。';

  @override
  String get ecuStudioRomOriginEcuReadback => '清单记载的来源：从 ECU 读回。';

  @override
  String get ecuStudioRomOriginSynthetic => '清单记载的来源：合成的测试数据，并非来自车辆。';

  @override
  String get ecuStudioRomOriginEditedExport => '清单记载的来源：由另一个镜像编辑后导出。';

  @override
  String get ecuStudioRomOpenManifest => '打开备份清单';

  @override
  String get ecuStudioRomRemoveManifest => '移除清单';

  @override
  String get ecuStudioRomManifestFileLabel => '清单文件';

  @override
  String get ecuStudioRomManifestNone => '尚未为此文件打开清单。';

  @override
  String get ecuStudioRomManifestValidated =>
      '清单与此文件相符：长度相同、哈希值相同，且其声明的填充字节确实存在。';

  @override
  String get ecuStudioRomManifestLengthMismatch => '清单描述的文件长度与此文件不同。';

  @override
  String get ecuStudioRomManifestShaMismatch => '清单描述的是不同的内容：其哈希值与此文件不同。';

  @override
  String get ecuStudioRomManifestFillMismatch => '清单声明了一段填充区域，但此文件中并没有。';

  @override
  String get ecuStudioRomImageEmpty => '文件是空的。';

  @override
  String get ecuStudioRomImageOversize => '文件超过此工作区可接受的 8 MiB。';

  @override
  String get ecuStudioRomImageNonByte => '文件内容不是字节序列。';

  @override
  String get ecuStudioRomPickerFailed => '无法打开文件选择窗口。';

  @override
  String get ecuStudioRomReadFailed => '无法读取文件。';

  @override
  String get ecuStudioRomDuplicateFileName => '有两个文件的名称相同。请将其中一个改名后再导入。';

  @override
  String get ecuStudioRomManifestTooLarge => '清单超过本应用可接受的大小。';

  @override
  String get ecuStudioRomManifestNotJson => '这不是本应用写出的清单：文件不是 JSON 对象。';

  @override
  String get ecuStudioRomManifestUnknownKey => '清单含有本应用不认识的字段。';

  @override
  String get ecuStudioRomManifestMissingKey => '清单缺少必要字段。';

  @override
  String get ecuStudioRomManifestWrongType => '清单的某个字段类型不正确。';

  @override
  String get ecuStudioRomManifestSchemaVersion => '清单使用了本应用不支持的结构版本。';

  @override
  String get ecuStudioRomManifestUnknownValue => '清单的某个字段含有本应用不认识的值。';

  @override
  String get ecuStudioRomManifestInvalidValue => '清单的某个字段含有无效的值。';

  @override
  String get ecuStudioRomManifestCoverage => '清单的覆盖范围列表没有把文件的每个字节恰好描述一次。';

  @override
  String get ecuStudioRomManifestContradiction => '清单的字段彼此矛盾。';

  @override
  String ecuStudioRomDetailCode(String code) {
    return '原因代码：$code';
  }

  @override
  String ecuStudioRomDetailField(String field) {
    return '有问题的字段：$field';
  }

  @override
  String ecuStudioRomDetailFile(String file) {
    return '有问题的文件：$file';
  }

  @override
  String ecuStudioRomDetailSubject(String subject) {
    return '此拒绝原因指出的项目：$subject';
  }

  @override
  String get ecuStudioRomProfileSection => 'ECU 配置文件';

  @override
  String get ecuStudioRomProfileIntro =>
      '请选择此文件所对应的 ECU。这项选择是你的声明；应用不会根据文件或文件名自动判断。';

  @override
  String get ecuStudioRomChooseProfile => '选择 ECU 配置文件';

  @override
  String get ecuStudioRomProfilePickerTitle => '此文件对应哪一个 ECU？';

  @override
  String get ecuStudioRomProfileNoneOption => '不选择配置文件';

  @override
  String ecuStudioRomProfileStatement(String id, int revision) {
    return '你的声明：此文件对应配置文件 $id，修订版 $revision。';
  }

  @override
  String ecuStudioRomProfileRowDetail(String mcu, int size) {
    return '微控制器 $mcu，ROM 大小 $size 字节';
  }

  @override
  String get ecuStudioRomProfilesLoading => '正在加载内置的 ECU 配置文件';

  @override
  String get ecuStudioRomProfilesEmpty => '此版本没有内置任何 ECU 配置文件，因此表格仅可查看。';

  @override
  String get ecuStudioRomProfilesError => '无法加载内置的 ECU 配置文件，因此无法选择。';

  @override
  String get ecuStudioRomProfileSynthetic => '测试用的合成配置文件，并未描述任何真实的 ECU。';

  @override
  String ecuStudioRomProfileSizes(int expected, int actual) {
    return '配置文件中的 ROM 大小：$expected 字节。此文件长度：$actual 字节。';
  }

  @override
  String get ecuStudioRomProfileCompatNone => '尚未选择配置文件，因此表格仅可查看。';

  @override
  String get ecuStudioRomProfileCompatMatch =>
      '文件长度与配置文件的 ROM 大小相同。除此之外，并未用配置文件核对文件的其他内容。';

  @override
  String get ecuStudioRomProfileCompatMismatch =>
      '文件长度与配置文件的 ROM 大小不同，因此表格仅可查看。';

  @override
  String get ecuStudioRomTierSynthetic => '此配置文件的依据：合成的测试数据，背后没有真实的 ECU。';

  @override
  String get ecuStudioRomTierNeedsSource => '此配置文件的依据：尚无经过审阅的来源。';

  @override
  String get ecuStudioRomTierNeedsBench => '此配置文件的依据：来源已经审阅，但尚未在测试台上验证。';

  @override
  String get ecuStudioRomTierBench => '此配置文件的依据：已在测试台上验证，尚未在车辆上验证。';

  @override
  String get ecuStudioRomTierVehicle => '此配置文件的依据：已在车辆上验证。';

  @override
  String get ecuStudioRomEditBlockRevoked => '此配置文件已被撤销，因此无法编辑。';

  @override
  String get ecuStudioRomEditBlockNotCurrent => '此配置文件不是内置配置文件中的当前版本，因此无法编辑。';

  @override
  String get ecuStudioRomEditBlockNotGranted => '此配置文件未授予离线编辑，因此无法编辑。';

  @override
  String get ecuStudioRomEditBlockOther => '此配置文件的某项规则因本页面未列出的原因而禁止编辑，因此无法编辑。';

  @override
  String get ecuStudioRomDefinitionSection => '定义文件';

  @override
  String get ecuStudioRomDefinitionIntro =>
      '请导入此 ROM 的 XML 定义文件（RomRaider 或 EcuFlash 格式）。一份定义可能需要多个文件。';

  @override
  String get ecuStudioRomImportDefinitions => '导入定义文件';

  @override
  String get ecuStudioRomClearDefinitions => '移除所有定义文件';

  @override
  String get ecuStudioRomDefinitionNone => '尚未导入定义文件。';

  @override
  String ecuStudioRomDefinitionIdsFound(int count) {
    return '在文件中找到的定义数：$count';
  }

  @override
  String get ecuStudioRomDefinitionChoose => '找到多份定义。请选择适用于此文件的那一份；应用不会替你选。';

  @override
  String get ecuStudioRomChooseDefinition => '选择定义';

  @override
  String get ecuStudioRomSearchDefinitions => '按 ID 搜索定义';

  @override
  String get ecuStudioRomNoDefinitionMatches => '没有符合搜索的定义 ID。';

  @override
  String ecuStudioRomDefinitionChosen(String id) {
    return '已选择的定义：$id';
  }

  @override
  String ecuStudioRomDefinitionChain(String chain) {
    return '继承顺序（由基础开始）：$chain';
  }

  @override
  String get ecuStudioRomWorking => '正在处理文件';

  @override
  String get ecuStudioRomDefCompatNone => '尚未选择定义，因此无法列出表格。';

  @override
  String get ecuStudioRomDefCompatMatch => '定义与此文件相符：大小与内部 ID 都一致。';

  @override
  String get ecuStudioRomDefCompatSize => '大小不符：此定义适用于不同大小的文件。表格仅可查看。';

  @override
  String get ecuStudioRomDefCompatId => 'ID 不符：此文件的内部 ID 与定义不同。表格仅可查看。';

  @override
  String get ecuStudioRomDefCompatNotCheckable =>
      '无法核对：此定义没有提供可用来确认它属于此文件的信息。表格仅可查看。';

  @override
  String get ecuStudioRomDefFailEmptySet => '没有提供任何定义文件。';

  @override
  String ecuStudioRomDefFailTooManyFiles(int limit) {
    return '文件过多：一组最多 $limit 个。';
  }

  @override
  String ecuStudioRomDefFailSetTooLarge(int limit) {
    return '所有文件合计超过 $limit MiB 的上限。';
  }

  @override
  String ecuStudioRomDefFailFileTooLarge(int limit) {
    return '文件过大：有文件超过 $limit MiB 的上限。';
  }

  @override
  String get ecuStudioRomDefFailFileEmpty => '有定义文件是空的。';

  @override
  String get ecuStudioRomDefFailFileName => '有文件名不能作为定义名称使用。';

  @override
  String get ecuStudioRomDefFailEncoding => '无法读取某个文件的文本编码。';

  @override
  String get ecuStudioRomDefFailDoctype =>
      '有文件含有本应用不接受的 DOCTYPE 声明：格式错误，或声明了元素和属性列表以外的内容。单纯的 DOCTYPE 行可以接受。';

  @override
  String get ecuStudioRomDefFailEntity => '有文件声明或使用了标准以外的 XML 实体。这类文件一律拒绝。';

  @override
  String get ecuStudioRomDefFailMalformedXml => '有文件不是格式正确的 XML。';

  @override
  String get ecuStudioRomDefFailXmlLimit => '有文件超过 XML 读取器的限制。';

  @override
  String get ecuStudioRomDefFailUnexpectedRoot =>
      '有文件既不是 RomRaider 定义，也不是 EcuFlash 定义。';

  @override
  String get ecuStudioRomDefFailMixedFormat =>
      '同一条继承链混用了 RomRaider 与 EcuFlash 定义。';

  @override
  String get ecuStudioRomDefFailMissingId => '有定义缺少 ID。';

  @override
  String get ecuStudioRomDefFailDuplicateId => '有两份定义使用相同的 ID。';

  @override
  String get ecuStudioRomDefFailBadValue => '有定义含有无法读取的数值或字节顺序。';

  @override
  String get ecuStudioRomDefFailDuplicateName => '有定义重复指定了相同的换算或相同的基础定义。';

  @override
  String get ecuStudioRomDefFailPathReference => '有定义以路径引用其他文件。只接受单纯的名称。';

  @override
  String get ecuStudioRomDefFailMissingBase =>
      '缺少基础定义：有定义继承自不在已导入文件中的定义。请导入包含该定义的文件。';

  @override
  String get ecuStudioRomDefFailCycle => '继承循环：这些定义互相继承，形成循环。';

  @override
  String get ecuStudioRomDefFailTooDeep => '继承链超过 8 层。';

  @override
  String get ecuStudioRomDefFailUnknownDefinition => '所选的定义不在已导入的文件中。';

  @override
  String get ecuStudioRomTablesSection => '标定表格';

  @override
  String get ecuStudioRomTablesNeedDefinition => '请先选择定义，才能列出此文件的表格。';

  @override
  String ecuStudioRomCountEditable(int count) {
    return '可编辑：$count';
  }

  @override
  String ecuStudioRomCountViewOnly(int count) {
    return '仅可查看：$count';
  }

  @override
  String ecuStudioRomCountUnavailable(int count) {
    return '无法显示：$count';
  }

  @override
  String get ecuStudioRomSearchTables => '按名称搜索表格';

  @override
  String get ecuStudioRomNoTableMatches => '没有符合搜索的表格。';

  @override
  String get ecuStudioRomUncategorized => '未分类';

  @override
  String get ecuStudioRomOpenTable => '打开表格';

  @override
  String get ecuStudioRomTierEditable => '可编辑';

  @override
  String get ecuStudioRomTierViewOnly => '仅可查看';

  @override
  String get ecuStudioRomTierUnavailable => '无法显示';

  @override
  String get ecuStudioRomWhyUnresolved => '定义缺少读取此表格所需的信息（地址、存储类型、大小或字节顺序）。';

  @override
  String get ecuStudioRomWhyUnsupported => '定义在此表格使用了本应用无法解码的功能。';

  @override
  String get ecuStudioRomWhyInvalid => '此表格的定义自相矛盾或无法读取。';

  @override
  String get ecuStudioRomWhyOutsideImage => '此表格或其某个轴位于文件范围之外。';

  @override
  String get ecuStudioRomWhyDefSize => '此定义适用于不同大小的文件。';

  @override
  String get ecuStudioRomWhyDefId => '此文件的内部 ID 与定义不同。';

  @override
  String get ecuStudioRomWhyDefNotCheckable => '无法确认此定义是否属于此文件。';

  @override
  String get ecuStudioRomWhyNoInverse => '定义没有提供将数值换回存储数据的公式。';

  @override
  String get ecuStudioRomWhyInverseInvalid => '定义的反向公式无法读取。';

  @override
  String get ecuStudioRomWhyInverseInconsistent => '定义的反向公式无法还原其正向公式的结果。';

  @override
  String get ecuStudioRomWhyNothingToEdit => '此项目是固定的标签，而不是存储在文件中的数值。';

  @override
  String get ecuStudioRomWhyNoProfile => '尚未选择 ECU 配置文件。';

  @override
  String get ecuStudioRomWhyProfileGeometry => '文件长度与所选配置文件的 ROM 大小不同。';

  @override
  String get ecuStudioRomWhyProtected => '此表格触及配置文件标记为受保护的区域。';

  @override
  String get ecuStudioRomWhyUnreadable => '此表格触及配置文件标记为无法通过 OBD 读取的区域。';

  @override
  String get ecuStudioRomWhyChecksumRegion => '此表格触及配置文件保留给校验和表的区域。';

  @override
  String get ecuStudioRomWhyChecksumTable => '此表格与校验和表本身重叠。';

  @override
  String get ecuStudioRomWhyInternalId => '此表格覆盖了定义用来识别此文件的字节。';

  @override
  String get ecuStudioRomWhyManifestMismatch =>
      '已打开的清单描述的不是此文件。请打开正确的清单，或移除当前这份。';

  @override
  String get ecuStudioRomWhyCoverageFill => '清单记载这些字节是填充数据，而不是从 ECU 读出的内容。';

  @override
  String get ecuStudioRomWhyCoverageNotRead => '清单记载这些字节并未从 ECU 读出。';

  @override
  String ecuStudioRomTableSize(int columns, int rows) {
    return '$columns 列 × $rows 行';
  }

  @override
  String ecuStudioRomTableUnits(String units) {
    return '数值单位：$units';
  }

  @override
  String get ecuStudioRomUnitNotStated => '未标明单位';

  @override
  String ecuStudioRomAxisColumns(String name, String units) {
    return '列轴：$name（$units）';
  }

  @override
  String ecuStudioRomAxisRows(String name, String units) {
    return '行轴：$name（$units）';
  }

  @override
  String ecuStudioRomCellLabel(int row, int column) {
    return '第 $row 行，第 $column 列';
  }

  @override
  String ecuStudioRomCellLabelChanged(int row, int column) {
    return '第 $row 行，第 $column 列，已更改';
  }

  @override
  String get ecuStudioRomChangedMark => '已改';

  @override
  String get ecuStudioRomNoScaledValue => '无数值';

  @override
  String get ecuStudioRomSelectCellHint => '选择单元格即可查看其数值。';

  @override
  String ecuStudioRomSelectedCell(int row, int column) {
    return '已选择的单元格：第 $row 行，第 $column 列';
  }

  @override
  String ecuStudioRomScaledValue(String value) {
    return '换算后数值：$value';
  }

  @override
  String get ecuStudioRomScaledValueUnavailable => '换算后数值：无法依定义计算';

  @override
  String ecuStudioRomRawValue(String value) {
    return '存储的原始值：$value';
  }

  @override
  String get ecuStudioRomAdvancedToggle => '显示地址与原始字节';

  @override
  String ecuStudioRomCellAddress(String address) {
    return '在文件中的偏移：$address';
  }

  @override
  String ecuStudioRomCellOriginalBytes(String bytes) {
    return '已打开文件中的字节（编辑前）：$bytes';
  }

  @override
  String get ecuStudioRomViewStatusOk => '显示的是工作副本中的数值，包含你的编辑。';

  @override
  String get ecuStudioRomViewStatusUnknown => '所选的定义中没有此表格。';

  @override
  String get ecuStudioRomViewStatusUnavailable => '此表格无法显示，原因如下。';

  @override
  String ecuStudioRomEditFieldLabel(String units) {
    return '新数值（$units）';
  }

  @override
  String get ecuStudioRomEditApply => '写入工作副本';

  @override
  String get ecuStudioRomEditNotANumber => '请输入数字。';

  @override
  String ecuStudioRomEditStored(String stored, String requested) {
    return '舍入后实际存储：$stored。你输入的是 $requested。';
  }

  @override
  String get ecuStudioRomEditRejectNotEditable => '未写入任何内容：此表格仅可查看。';

  @override
  String get ecuStudioRomEditRejectCellRange => '未写入任何内容：该单元格不在表格范围内。';

  @override
  String get ecuStudioRomEditRejectNonFinite => '未写入任何内容：该数值不是有限的数字。';

  @override
  String get ecuStudioRomEditRejectDeclaredRange => '未写入任何内容：该数值超出定义为此表格声明的范围。';

  @override
  String get ecuStudioRomEditRejectStorageRange =>
      '未写入任何内容：该数值超出此表格存储类型可容纳的范围。';

  @override
  String get ecuStudioRomEditRejectInverse => '未写入任何内容：定义的反向公式无法换算此数值。';

  @override
  String get ecuStudioRomEditRejectNoChange => '没有变更：该单元格已经存储这个数值。';

  @override
  String get ecuStudioRomEditRejectInconsistent => '已丢弃这次编辑：它会改动此表格以外的字节。';

  @override
  String get ecuStudioRomHistoryApplied => '编辑记录已移动一步。';

  @override
  String get ecuStudioRomHistoryNothing => '编辑记录中没有可移动的步骤。';

  @override
  String get ecuStudioRomHistoryInconsistent => '已丢弃这个步骤：它会改动所属表格以外的字节。';

  @override
  String get ecuStudioRomUndo => '撤销上一次编辑';

  @override
  String get ecuStudioRomRedo => '重做已撤销的编辑';

  @override
  String get ecuStudioRomChangesSection => '你的编辑';

  @override
  String get ecuStudioRomChangesTitle => '查看更改';

  @override
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes) {
    return '已更改的单元格：$cells 个，分布于 $tables 个表格。与已打开文件不同的字节：$bytes 个。';
  }

  @override
  String get ecuStudioRomNoChanges => '没有更改。工作副本与已打开的文件相同。';

  @override
  String get ecuStudioRomReviewChanges => '查看更改并导出';

  @override
  String get ecuStudioRomChangedCellsHeading => '已更改的单元格（更改前与更改后）';

  @override
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  ) {
    return '第 $row 行，第 $column 列：$before 变为 $after';
  }

  @override
  String get ecuStudioRomChangedRangesHeading => '与已打开文件不同的字节范围';

  @override
  String ecuStudioRomByteRange(String start, String end, int count) {
    return '从 $start 到 $end（不含）：$count 个字节';
  }

  @override
  String ecuStudioRomListFirstOf(int shown, int total) {
    return '仅显示 $total 条中的前 $shown 条。';
  }

  @override
  String get ecuStudioRomListCut => '列表已被截短；实际条目比显示的多。';

  @override
  String get ecuStudioRomChecksumHeading => '校验和状态';

  @override
  String get ecuStudioRomChecksumUnknownLayout =>
      '本应用不知道此 ROM 的校验和表位于何处。校验和不会被检查，也不会被更新。';

  @override
  String get ecuStudioRomChecksumOutOfBounds => '所指定的校验和表位置在此文件范围之外。';

  @override
  String get ecuStudioRomChecksumReported => '已读取工作副本的校验和表。';

  @override
  String get ecuStudioRomChecksumVerdictOk =>
      '每个启用中的校验和条目都与其覆盖的字节相符。这并不代表 ECU 会接受此文件。';

  @override
  String get ecuStudioRomChecksumVerdictDisabled => '所有校验和条目都标记为停用。';

  @override
  String get ecuStudioRomChecksumVerdictMismatch => '至少有一个校验和条目与其覆盖的字节不符。';

  @override
  String get ecuStudioRomChecksumVerdictUncomputable => '至少有一个校验和条目无法计算。';

  @override
  String get ecuStudioRomExport => '导出为新文件';

  @override
  String get ecuStudioRomExportTitle => '导出前请确认';

  @override
  String ecuStudioRomExportChanged(int cells, int bytes) {
    return '更改内容：$cells 个表格单元格；与已打开文件相比有 $bytes 个字节不同。';
  }

  @override
  String get ecuStudioRomExportChecksumsNotUpdated =>
      '校验和未更新：本应用不知道此 ROM 的校验和表位于何处。';

  @override
  String ecuStudioRomExportChecksumsUpdated(int count) {
    return '导出文件中重新写入的校验和条目数：$count。';
  }

  @override
  String ecuStudioRomExportHashOriginal(String hash) {
    return '已打开文件的哈希值：$hash';
  }

  @override
  String ecuStudioRomExportHashNew(String hash) {
    return '导出文件的哈希值：$hash';
  }

  @override
  String get ecuStudioRomReviewNotEligible => '此导出文件不符合刷写审查的资格。';

  @override
  String get ecuStudioRomReviewEligible =>
      '本应用没有发现会让此导出文件被排除在刷写审查之外的项目。本应用本身无法刷写 ECU。';

  @override
  String get ecuStudioRomReviewReasonsHeading => '不符合资格的原因';

  @override
  String get ecuStudioRomBlockerNoProfile => '未选择 ECU 配置文件。';

  @override
  String get ecuStudioRomBlockerProfileGeometry => '文件长度与配置文件的 ROM 大小不同。';

  @override
  String get ecuStudioRomBlockerNoDefinition => '未选择定义。';

  @override
  String get ecuStudioRomBlockerNoManifest => '此文件没有附带备份清单，因此没有任何资料说明其字节的来源。';

  @override
  String get ecuStudioRomBlockerManifestNotValidated => '清单描述的不是此文件。';

  @override
  String get ecuStudioRomBlockerNoChecksumLayout => '本应用不知道校验和表位于何处，因此校验和未更新。';

  @override
  String get ecuStudioRomBlockerChecksumEntries => '重新计算后，并非每个校验和条目都一致。';

  @override
  String get ecuStudioRomBlockerUnattributed => '部分已更改的字节不属于任何表格。';

  @override
  String get ecuStudioRomBlockerChangedNotEditable =>
      '某次编辑同时改动了与其共用字节、且不可编辑的表格。';

  @override
  String get ecuStudioRomExportNewFileNote =>
      '导出内容会写成一个新文件并附上自己的清单。已打开的文件不会被改动。';

  @override
  String get ecuStudioRomExportConfirm => '写入新文件';

  @override
  String get ecuStudioRomCancel => '取消';

  @override
  String get ecuStudioRomClose => '关闭';

  @override
  String get ecuStudioRomRefusedUnattributed =>
      '未导出任何内容：工作副本在所有表格以外的位置与已打开的文件不同。';

  @override
  String get ecuStudioRomRefusedChecksumBounds => '未导出任何内容：校验和表的位置在文件范围之外。';

  @override
  String get ecuStudioRomRefusedChecksumEntry => '未导出任何内容：有校验和条目无法重新计算。';

  @override
  String get ecuStudioRomRefusedManifest => '未导出任何内容：无法建立导出文件的清单。';

  @override
  String get ecuStudioRomRefusedCoverage => '未导出任何内容：重新计算的校验和会被写入清单声明为填充的字节。';

  @override
  String get ecuStudioRomSaving => '正在写入导出文件';

  @override
  String ecuStudioRomSaved(String image, String manifest) {
    return '已写入应用的文档文件夹：$image 与 $manifest。';
  }

  @override
  String get ecuStudioRomSaveFailedTargetIsSource => '未写入任何内容：目标位置就是已打开的文件本身。';

  @override
  String get ecuStudioRomSaveFailedBusy => '未写入任何内容：有其他录制、导出或分享正在进行。请等它完成后再试。';

  @override
  String get ecuStudioRomSaveFailedStorage => '无法写入导出文件，未保留任何内容。';

  @override
  String get ecuStudioRomDiscardTitle => '要丢弃你的编辑吗？';

  @override
  String get ecuStudioRomDiscardBody => '此步骤会重新打开工作区。尚未导出的编辑将会丢失；已导出的文件则保持原状。';

  @override
  String get ecuStudioRomDiscardConfirm => '丢弃编辑';

  @override
  String get ecuStudioRomCompare => '与其他文件比较';

  @override
  String get ecuStudioRomCompareTitle => '比较 ROM 文件';

  @override
  String get ecuStudioRomCompareNote => '比较时使用的是文件打开当时的内容，不包含你的编辑。';

  @override
  String get ecuStudioRomComparePick => '选择第二个文件';

  @override
  String get ecuStudioRomCompareSecondFile => '第二个文件';

  @override
  String get ecuStudioRomCompareIdentical => '完全相同：两个文件的字节一致。';

  @override
  String get ecuStudioRomCompareDifferent => '不同：两个文件的字节不一致。';

  @override
  String get ecuStudioRomCompareNotComparable => '无法比较：这两个文件无法逐字节比较。';

  @override
  String get ecuStudioRomCompareReasonLength => '两个文件的长度不同。';

  @override
  String get ecuStudioRomCompareReasonNothing => '没有可比较的字节。';

  @override
  String ecuStudioRomCompareCounts(int differing, int compared) {
    return '不同的字节：在已比较的 $compared 个中有 $differing 个。';
  }

  @override
  String get ecuStudioRomCompareRangesHeading => '最前面的差异范围';

  @override
  String ecuStudioRomCompareTables(String tables) {
    return '涉及此范围的表格：$tables';
  }

  @override
  String get ecuStudioRomCompareNoTable => '所选定义中没有任何表格覆盖此范围。';

  @override
  String get ecuStudioRomCompareNoDefinition => '尚未选择定义，因此不会将范围对应到表格。';

  @override
  String get ecuStudioLoggerTitle => 'SSM 记录器（只读）';

  @override
  String get ecuStudioLoggerNoticeStationary => '仅限车辆静止时使用。行驶中请勿操作此界面。';

  @override
  String get ecuStudioLoggerNoticeScreenOnly => '只有此界面打开时才会记录。离开界面或应用进入后台时即停止。';

  @override
  String get ecuStudioLoggerNoLinkTitle => '尚未打开适配器会话';

  @override
  String get ecuStudioLoggerNoLinkBody => '请先在 ECU 工作室打开适配器会话。此界面不提供演示数据。';

  @override
  String get ecuStudioLoggerBackToHub => '返回 ECU 工作室';

  @override
  String get ecuStudioLoggerOriginNotVehicle => '当前会话不是实车。数值来自演示或回放数据。';

  @override
  String get ecuStudioLoggerDefinitionHeading => '记录器定义文件';

  @override
  String get ecuStudioLoggerDefinitionEmpty =>
      '尚未导入记录器定义文件。应用未内置任何定义文件：请导入您自备的 RomRaider 格式 logger.xml。';

  @override
  String get ecuStudioLoggerDefinitionImport => '导入记录器定义文件';

  @override
  String get ecuStudioLoggerDefinitionPickerTitle => '选择记录器定义文件';

  @override
  String get ecuStudioLoggerDefinitionLoading => '正在读取文件…';

  @override
  String ecuStudioLoggerDefinitionFile(String name) {
    return '已导入文件：$name';
  }

  @override
  String ecuStudioLoggerDefinitionSha(String hash) {
    return 'SHA-256（前 12 位）：$hash';
  }

  @override
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  ) {
    return '已解析条目。参数：$parameters。开关：$switches。ECU 专属参数：$extended。';
  }

  @override
  String ecuStudioLoggerDefinitionNotImported(String name, String reason) {
    return '未导入 $name。$reason';
  }

  @override
  String get ecuStudioLoggerDefinitionPickerFailed => '无法打开或读取文件。未导入任何内容。';

  @override
  String get ecuStudioLoggerRejectTooLarge => '文件超过定义文件的大小上限。';

  @override
  String get ecuStudioLoggerRejectEmpty => '文件为空。';

  @override
  String get ecuStudioLoggerRejectMalformedEncoding => '文件内容不符合其声明的文本编码。';

  @override
  String get ecuStudioLoggerRejectUnsupportedEncoding => '文件使用了不支持的文本编码。';

  @override
  String get ecuStudioLoggerRejectDoctype =>
      '文件含有被拒绝的 DOCTYPE 声明：格式错误，或声明了元素和属性列表以外的内容。单纯的 DOCTYPE 行可以接受。';

  @override
  String get ecuStudioLoggerRejectEntity => '文件声明了 XML 实体，因此被拒绝。';

  @override
  String get ecuStudioLoggerRejectXmlSyntax => '文件不是格式正确的 XML。';

  @override
  String get ecuStudioLoggerRejectStructureLimit =>
      '文件超过 XML 读取器的限制（元素数量、嵌套深度、每个元素的属性数、属性长度或文本长度）。';

  @override
  String get ecuStudioLoggerRejectDuplicateAttribute => '文件中有元素重复了相同的属性。';

  @override
  String get ecuStudioLoggerRejectWrongRoot =>
      '根元素不是 <logger>，因此不是 RomRaider 格式的记录器定义文件。';

  @override
  String get ecuStudioLoggerRejectNoSsm => '文件中没有 id 为 SSM 的协议。';

  @override
  String get ecuStudioLoggerRejectDuplicateSsm => '文件中有多个 id 为 SSM 的协议。';

  @override
  String get ecuStudioLoggerRejectTooManyEntries => '文件列出的条目超过上限。';

  @override
  String get ecuStudioLoggerRejectInvalidEntryId => '文件中有条目缺少 id 或 id 过长。';

  @override
  String get ecuStudioLoggerRejectDuplicateEntryId => '文件中有两个条目使用相同的 id。';

  @override
  String get ecuStudioLoggerEcuHeading => '记录用的 ECU 连接';

  @override
  String ecuStudioLoggerEcuAddress(String request, String response) {
    return '此配置假定的发动机 ECU 地址：请求 $request，响应 $response。此处无法更改。';
  }

  @override
  String get ecuStudioLoggerEcuConnect => '连接到 ECU 以进行记录';

  @override
  String get ecuStudioLoggerEcuConnectHint =>
      '通过已打开的适配器会话发送一次 SSM 初始化请求。记录器只读取，不会向 ECU 写入任何内容。';

  @override
  String get ecuStudioLoggerEcuConnecting => '正在等待 ECU 响应…';

  @override
  String get ecuStudioLoggerEcuNeedsDefinition => '请先导入记录器定义文件。';

  @override
  String ecuStudioLoggerEcuNotConnected(String reason) {
    return '未建立 ECU 连接。$reason';
  }

  @override
  String ecuStudioLoggerEcuId(String id) {
    return 'ECU 返回的 ID（十六进制）：$id';
  }

  @override
  String get ecuStudioLoggerEcuIdUnknown =>
      'ECU ID：未知。ECU 有响应，但不支持此定义文件中的任何条目；这种情况下不会报告 ID。';

  @override
  String ecuStudioLoggerEcuSupported(int supported, int total) {
    return '此 ECU 支持定义文件 $total 个条目中的 $supported 个。';
  }

  @override
  String get ecuStudioLoggerEcuUnavailableHeading => '不可用的条目（按原因）';

  @override
  String ecuStudioLoggerEcuUnavailableCount(int count) {
    return '此原因的条目数：$count。点按即可列出。';
  }

  @override
  String get ecuStudioLoggerUnavailableSelectionError =>
      '此条目的请求方式不符合定义文件（未知的 id、重复的 id 或不存在的转换编号）。';

  @override
  String get ecuStudioLoggerUnavailableDerived => '派生参数：由其他参数计算得出，此记录器不支持。';

  @override
  String get ecuStudioLoggerUnavailableDefinitionDefect =>
      '此条目在定义文件中有缺陷（地址、长度、位、能力位设置或标签）。';

  @override
  String get ecuStudioLoggerUnavailableNoGate =>
      '定义文件未为此条目指定能力位，因此无法证明 ECU 支持它。';

  @override
  String get ecuStudioLoggerUnavailableGateUnknown =>
      '定义文件指定的能力字节不在 ECU 的响应范围内，因此是否支持未知。';

  @override
  String get ecuStudioLoggerUnavailableBitClear => 'ECU 的响应中，此条目的能力位未置位。';

  @override
  String get ecuStudioLoggerUnavailableEcuIdNotListed =>
      '定义文件未为此条目列出这个 ECU ID。';

  @override
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous =>
      '定义文件为此条目重复列出这个 ECU ID，或其地址被拒绝。';

  @override
  String get ecuStudioLoggerUnavailableNoConversion => '此条目没有转换式，无法将字节换算成数值。';

  @override
  String get ecuStudioLoggerUnavailableConversionUnsupported =>
      '不支持此条目的转换式（表达式、数字格式、存储类型或字节顺序）。';

  @override
  String get ecuStudioLoggerUnavailableWidthMismatch => '转换式的存储类型与此条目的字节数不符。';

  @override
  String get ecuStudioLoggerStartAlreadyActive => '已有另一项记录器操作正在执行。';

  @override
  String get ecuStudioLoggerStartCapabilityMissing =>
      '已打开的适配器会话无法指定单个 ECU，而此记录器需要这项能力。';

  @override
  String get ecuStudioLoggerStartNoSelection => '尚未选择任何参数。';

  @override
  String get ecuStudioLoggerStartLinkBusy => '适配器尚未释放先前的请求。请稍候再试。';

  @override
  String get ecuStudioLoggerStartRetired => 'ECU 响应前，适配器连接已更改。';

  @override
  String get ecuStudioLoggerStartStopped => 'ECU 响应前已停止。';

  @override
  String get ecuStudioLoggerStartInitNoAnswer => 'ECU 未响应初始化请求。';

  @override
  String get ecuStudioLoggerStartInitMalformed => '无法解读 ECU 对初始化请求的响应。';

  @override
  String get ecuStudioLoggerStartInitNegative => 'ECU 拒绝了初始化请求。';

  @override
  String get ecuStudioLoggerStartLinkFailure => '适配器在发送请求时报告失败。';

  @override
  String get ecuStudioLoggerStartNothingAvailable => '此 ECU 不支持任何已选择的参数。';

  @override
  String get ecuStudioLoggerStartExceedsCap => '有已选择的参数占用的地址数超过单个请求的上限。';

  @override
  String get ecuStudioLoggerSelectionHeading => '要记录的参数';

  @override
  String ecuStudioLoggerSelectionCount(int count, int cap) {
    return '已选择：$count，上限 $cap';
  }

  @override
  String ecuStudioLoggerSelectionRequests(int count) {
    return '此选择每个周期的读取请求数：$count';
  }

  @override
  String get ecuStudioLoggerSelectionChoose => '选择参数';

  @override
  String get ecuStudioLoggerSelectionNeedsEcu => '请先连接到 ECU。只能选择它支持的参数。';

  @override
  String get ecuStudioLoggerSelectionSearch => '按名称或 id 搜索';

  @override
  String get ecuStudioLoggerSelectionNoMatch => '没有符合搜索条件的受支持参数。';

  @override
  String ecuStudioLoggerSelectionCapReached(int cap) {
    return '已达 $cap 个参数的上限。请先移除一个再添加。';
  }

  @override
  String get ecuStudioLoggerSelectionLocked => '记录期间无法更改选择。请先停止记录。';

  @override
  String get ecuStudioLoggerListClose => '关闭列表';

  @override
  String get ecuStudioLoggerRunHeading => '实时记录';

  @override
  String get ecuStudioLoggerRunStart => '开始记录';

  @override
  String get ecuStudioLoggerRunStop => '停止记录';

  @override
  String get ecuStudioLoggerRunStarting => '正在开始：等待 ECU 响应…';

  @override
  String ecuStudioLoggerRunNotStarted(String reason) {
    return '未开始记录。$reason';
  }

  @override
  String ecuStudioLoggerRunStopped(String reason) {
    return '记录已停止。$reason';
  }

  @override
  String get ecuStudioLoggerRunWaitingFirst => '正在等待第一个采样…';

  @override
  String get ecuStudioLoggerRunNoValue => '无数值';

  @override
  String ecuStudioLoggerRunAge(String seconds) {
    return '上次成功读取：$seconds 秒前';
  }

  @override
  String get ecuStudioLoggerRunAgeNever => '本次记录尚未成功读取';

  @override
  String get ecuStudioLoggerStopRequested => '由您手动停止。';

  @override
  String get ecuStudioLoggerStopAdapterClosed => '适配器会话已关闭，或适配器已断开连接。';

  @override
  String get ecuStudioLoggerStopGenerationChanged =>
      '适配器连接已更改，后端的 ECU 可能不是同一个。';

  @override
  String get ecuStudioLoggerStopTooManyFailures => '连续失败的读取请求过多。';

  @override
  String get ecuStudioLoggerStopConsumerFailed => '应用无法处理某个采样。';

  @override
  String get ecuStudioLoggerStopScreenLeft => '已离开此界面。';

  @override
  String get ecuStudioLoggerStopBackgrounded => '应用已进入后台。';

  @override
  String get ecuStudioLoggerStopEcuChanged =>
      '响应的 ECU 与选择参数时的不同。未读取任何数据。请重新连接到 ECU。';

  @override
  String get ecuStudioLoggerStopGateRefused => '适配器会话未开放本次记录所需地址的读取。未读取任何数据。';

  @override
  String get ecuStudioLoggerValueOk => '读取成功';

  @override
  String get ecuStudioLoggerValueStale => '过期：本周期未读取';

  @override
  String get ecuStudioLoggerValueMalformed => '响应无法使用';

  @override
  String get ecuStudioLoggerValueNoAnswer => 'ECU 无响应';

  @override
  String get ecuStudioLoggerValueNegative => '被 ECU 拒绝';

  @override
  String get ecuStudioLoggerStatsHeading => '本次会话的实测值';

  @override
  String ecuStudioLoggerStatsRate(String value) {
    return '每秒采样数（实测）：$value';
  }

  @override
  String ecuStudioLoggerStatsLatency(String p50, String p95) {
    return '请求延迟（实测）：p50 $p50 毫秒，p95 $p95 毫秒';
  }

  @override
  String ecuStudioLoggerStatsErrors(int count) {
    return '读取失败次数：$count';
  }

  @override
  String ecuStudioLoggerStatsSkipped(int count) {
    return '跳过的周期数：$count';
  }

  @override
  String ecuStudioLoggerStatsElapsed(String time) {
    return '已用时间：$time';
  }

  @override
  String get ecuStudioLoggerUnknown => '未知';

  @override
  String get ecuStudioLoggerExportHeading => '导出本次记录';

  @override
  String get ecuStudioLoggerExportNotPersisted =>
      '采样数据只保留在内存中。除非您导出，否则不会保存任何内容。';

  @override
  String ecuStudioLoggerExportBuffered(int count) {
    return '内存中的采样数：$count';
  }

  @override
  String ecuStudioLoggerExportDropped(int count, int cap) {
    return '已丢弃较早的采样：$count 个。内存最多保留 $cap 个，因此导出文件不含这些数据。';
  }

  @override
  String get ecuStudioLoggerExportIncludeEcuId => '在文件中包含 ECU ID';

  @override
  String get ecuStudioLoggerExportButton => '导出 CSV 文件';

  @override
  String get ecuStudioLoggerExportWriting => '正在写入文件…';

  @override
  String ecuStudioLoggerExportDone(int count, String path) {
    return '已导出 $count 个采样至：$path';
  }

  @override
  String get ecuStudioLoggerExportFailedNoSamples => '没有可导出的采样。';

  @override
  String get ecuStudioLoggerExportFailedBusy => '另一项文件操作正在进行。请待其完成后再试。';

  @override
  String get ecuStudioLoggerExportFailedStorage => '无法写入文件。未导出任何内容。';

  @override
  String get ecuStudioSimTitle => '编程流程模拟器';

  @override
  String get ecuStudioSimBanner => '模拟。不涉及任何适配器或车辆。此处的任何操作都不会对真实 ECU 编程。';

  @override
  String get ecuStudioSimNotAvailable =>
      '本应用不提供真实 ECU 的编程功能。在通过台架验证和人工批准之前，该功能保持禁用。';

  @override
  String get ecuStudioSimLoading => '正在加载模拟 ECU';

  @override
  String get ecuStudioSimLoadFailed => '无法加载合成参考配置文件，因此无法开始模拟。';

  @override
  String get ecuStudioSimSetupHeading => '模拟设置';

  @override
  String get ecuStudioSimInputsHeading => '模拟预检输入 (开启即让该项失败)';

  @override
  String get ecuStudioSimFaultHeading => '下一次模拟编程要注入的故障';

  @override
  String get ecuStudioSimRunHeading => '模拟运行';

  @override
  String get ecuStudioSimChecksHeading => '模拟预检项目';

  @override
  String get ecuStudioSimStepsHeading => '模拟步骤';

  @override
  String get ecuStudioSimResultHeading => '模拟结果';

  @override
  String get ecuStudioSimJournalHeading => '模拟日志 (只读)';

  @override
  String get ecuStudioSimOracleHeading => '模拟 ECU：模型中实际发生的事';

  @override
  String get ecuStudioSimProfile => '配置文件：合成参考 ECU (模拟，非真实车辆)';

  @override
  String ecuStudioSimImage(String hash) {
    return '要写入的模拟映像，SHA-256：$hash';
  }

  @override
  String get ecuStudioSimBackupNone => '尚无模拟备份。请先执行模拟备份读取。';

  @override
  String ecuStudioSimBackupVerified(String hash) {
    return '模拟备份：由模拟读取两次，两次结果一致。SHA-256：$hash';
  }

  @override
  String get ecuStudioSimBackupUnverified => '模拟备份只完整读取一次；第二次读取未能确认。';

  @override
  String get ecuStudioSimBackupPartial => '模拟备份不完整：部分字节从未读取。';

  @override
  String get ecuStudioSimInputSupplyStale => '供电读数过旧';

  @override
  String get ecuStudioSimInputSupplyOutOfRange => '供电超出模拟范围';

  @override
  String get ecuStudioSimInputStorageLow => '手机存储空间不足';

  @override
  String get ecuStudioSimInputVehicleMoving => '报告车辆正在移动';

  @override
  String get ecuStudioSimInputLinkNotOwned => '未独占连接';

  @override
  String get ecuStudioSimInputAdapterNotAllowed => '适配器不在允许列表中';

  @override
  String get ecuStudioSimInputBackupMissing => '未提供备份';

  @override
  String get ecuStudioSimInputChecksumMismatch => '映像校验和错误';

  @override
  String get ecuStudioSimInputImageNotReviewed => '映像与审阅过的不同';

  @override
  String get ecuStudioSimFaultKindLabel => '要注入的故障 (模拟)';

  @override
  String get ecuStudioSimFaultStepLabel => '发生于步骤 (模拟)';

  @override
  String get ecuStudioSimFaultNone => '不注入故障';

  @override
  String get ecuStudioSimFaultLinkLossBeforeBytes => '发送任何字节前连接中断';

  @override
  String get ecuStudioSimFaultLinkLossAfterPartialBytes => '发送部分请求后连接中断';

  @override
  String get ecuStudioSimFaultLinkLossAfterAcceptance => 'ECU 接受后，回复前连接中断';

  @override
  String get ecuStudioSimFaultNegativeResponse => '否定响应';

  @override
  String get ecuStudioSimFaultMissingResponse => '无响应 (请求丢失)';

  @override
  String get ecuStudioSimFaultTimeout => '超时 (ECU 已执行，回复太晚)';

  @override
  String get ecuStudioSimFaultWatchdogExpiry => '看门狗超时 (ECU 退出编程模式)';

  @override
  String get ecuStudioSimFaultBusError => '总线错误';

  @override
  String get ecuStudioSimFaultIdentityChanged => '改由另一个 ECU 响应';

  @override
  String get ecuStudioSimFaultCompetingRequest => '竞争请求使我方请求无法发送';

  @override
  String get ecuStudioSimFaultSupplyDrop => '供电下降';

  @override
  String get ecuStudioSimFaultCorruptedImageBlock => '写入块在传输中损坏';

  @override
  String get ecuStudioSimFaultVerificationMismatch => '验证不符';

  @override
  String get ecuStudioSimFaultCorruptedReadBlock => '读取块在传输中损坏';

  @override
  String get ecuStudioSimFaultAcknowledgedWithoutEffect => '已确认但未生效';

  @override
  String get ecuStudioSimFaultJournalStorageFailure => '日志存储失败';

  @override
  String get ecuStudioSimFaultProcessDeath => '应用进程被终止';

  @override
  String get ecuStudioSimFaultDuplicateTaps => '重复点按同意与开始';

  @override
  String get ecuStudioSimStepIdentify => '识别 ECU (模拟)';

  @override
  String get ecuStudioSimStepMeasureSupply => '测量供电 (模拟)';

  @override
  String get ecuStudioSimStepEnterProgramming => '进入编程模式 (模拟)';

  @override
  String get ecuStudioSimStepRead => '读取存储器 (模拟)';

  @override
  String get ecuStudioSimStepErase => '擦除 (模拟)';

  @override
  String get ecuStudioSimStepWrite => '写入 (模拟)';

  @override
  String get ecuStudioSimStepVerify => '验证 (模拟)';

  @override
  String get ecuStudioSimStepLeaveProgramming => '退出编程模式 (模拟)';

  @override
  String get ecuStudioSimStepObserve => '观察 ECU (模拟)';

  @override
  String ecuStudioSimStepRequests(int count) {
    return '模拟 ECU 收到的请求：$count';
  }

  @override
  String get ecuStudioSimStateUnsupported => '不支持 (模拟)';

  @override
  String get ecuStudioSimStatePreflight => '预检 (模拟)';

  @override
  String get ecuStudioSimStateAwaitingAuthorization => '等待同意 (模拟)';

  @override
  String get ecuStudioSimStatePrepared => '准备开始 (模拟)';

  @override
  String get ecuStudioSimStateBackingUp => '读取 ECU 中 (模拟)';

  @override
  String get ecuStudioSimStateBackupVerified => '备份已核对 (模拟)';

  @override
  String get ecuStudioSimStateErasing => '擦除中 (模拟)';

  @override
  String get ecuStudioSimStateWriting => '写入中 (模拟)';

  @override
  String get ecuStudioSimStateVerifying => '验证中 (模拟)';

  @override
  String get ecuStudioSimStateRefused => '已停止，未执行任何破坏性步骤 (模拟)';

  @override
  String get ecuStudioSimStateInterrupted => '已中断，需要观察 (模拟)';

  @override
  String get ecuStudioSimStateOutcomeUnknown => '结果未知 (模拟)';

  @override
  String get ecuStudioSimStateRecoveryRequired => '需要恢复 (模拟)';

  @override
  String get ecuStudioSimStateVerified => '已在实体设备上验证 (模拟中不会出现)';

  @override
  String get ecuStudioSimStateCompletedSimulated => '模拟完成';

  @override
  String get ecuStudioSimNoSession => '尚无模拟会话';

  @override
  String get ecuStudioSimCertaintyNotSent => '未发送 (模拟)';

  @override
  String get ecuStudioSimCertaintyAcknowledged => '已发送并获确认 (模拟)';

  @override
  String get ecuStudioSimCertaintyNoAnswer => '已发送，无响应 (模拟)';

  @override
  String get ecuStudioSimCertaintyPartial => '部分发送或未知 (模拟)';

  @override
  String get ecuStudioSimCertaintyRefused => 'ECU 拒绝 (模拟)';

  @override
  String get ecuStudioSimCertaintyNone => '尚未发送此类请求 (模拟)';

  @override
  String get ecuStudioSimCheckPassed => '通过 (模拟)';

  @override
  String get ecuStudioSimCheckBlocked => '受阻 (模拟)';

  @override
  String get ecuStudioSimCheckNotConfirmed => '未确认 (模拟)';

  @override
  String get ecuStudioSimChecksNote =>
      '只有整个模拟预检都通过时，项目才会显示为通过。一旦有项目受阻，部分项目就不会再评估。';

  @override
  String get ecuStudioSimBlockerEligibility => '配置文件允许此操作';

  @override
  String get ecuStudioSimBlockerIdentityConnection => '身份是在本次连接中读取';

  @override
  String get ecuStudioSimBlockerOperation => '操作符合此任务';

  @override
  String get ecuStudioSimBlockerRequirementsAbsent => '已声明编程要求';

  @override
  String get ecuStudioSimBlockerRequirementsBinding => '要求属于此配置文件的确切版本';

  @override
  String get ecuStudioSimBlockerReadableRegions => '已在存储器范围内声明可读区域';

  @override
  String get ecuStudioSimBlockerProgrammableRegions => '可编程区域获允许且互不重叠';

  @override
  String get ecuStudioSimBlockerRecovery => '此配置文件已演示过恢复';

  @override
  String get ecuStudioSimBlockerImageHash => '映像即为已审阅的映像';

  @override
  String get ecuStudioSimBlockerImageLength => '映像长度符合配置文件';

  @override
  String get ecuStudioSimBlockerChecksumLayout => '已声明校验和表';

  @override
  String get ecuStudioSimBlockerChecksum => '映像校验和正确';

  @override
  String get ecuStudioSimBlockerEditOutside => '修改仅在允许的区域内';

  @override
  String get ecuStudioSimBlockerBackupAbsent => '已有备份';

  @override
  String get ecuStudioSimBlockerBackupInvalid => '备份完整且属于此配置文件';

  @override
  String get ecuStudioSimBlockerBackupNotVerified => '备份经两次读取且结果一致';

  @override
  String get ecuStudioSimBlockerSupplyRange => '已声明供电范围';

  @override
  String get ecuStudioSimBlockerSupplyMeasured => '已测量供电';

  @override
  String get ecuStudioSimBlockerSupplyFresh => '供电读数足够新';

  @override
  String get ecuStudioSimBlockerSupplyInRange => '供电在声明范围内';

  @override
  String get ecuStudioSimBlockerStorage => '可用存储空间足够';

  @override
  String get ecuStudioSimBlockerStationary => '已测量车辆静止';

  @override
  String get ecuStudioSimBlockerLinkOwnership => '已独占连接';

  @override
  String get ecuStudioSimBlockerCompetingSession => '没有其他会话在进行';

  @override
  String get ecuStudioSimBlockerCompetingActivity => '连接上没有其他诊断活动';

  @override
  String get ecuStudioSimBlockerAdapter => '适配器在允许列表中';

  @override
  String get ecuStudioSimBlockerBackendIdentityObserved => 'ECU 已报告身份';

  @override
  String get ecuStudioSimBlockerBackendIdentityMatch => 'ECU 与备份来源相同';

  @override
  String get ecuStudioSimBlockerPriorSession => '没有尚未观察的先前会话';

  @override
  String get ecuStudioSimBlockerJournal => '日志可写入';

  @override
  String get ecuStudioSimInterruptionNotSent => '中断类型：请求确定未发送 (模拟)';

  @override
  String get ecuStudioSimInterruptionAccepted => '中断类型：请求可能已被接受 (模拟)';

  @override
  String get ecuStudioSimInterruptionInProgress => '中断类型：编程进行中 (模拟)';

  @override
  String get ecuStudioSimInterruptionUnknown => '中断类型：结果未知 (模拟)';

  @override
  String get ecuStudioSimInterruptionNotVerified => '中断类型：已完成但未验证 (模拟)';

  @override
  String get ecuStudioSimInterruptionNonresponsive => '中断类型：已验证但无响应 (模拟)';

  @override
  String ecuStudioSimGuidanceRecipe(String recipes) {
    return '恢复 (模拟)：配置文件声明了针对此类中断演示过的流程：$recipes';
  }

  @override
  String get ecuStudioSimGuidanceExternal =>
      '恢复 (模拟)：此类中断没有演示过的恢复方式。请联系合格技师或制造商。';

  @override
  String get ecuStudioSimCancelStopped => '已取消：模拟会话已安全停止。';

  @override
  String get ecuStudioSimCancelRequested => '已请求取消：模拟运行会在下一个安全点停止。';

  @override
  String get ecuStudioSimCancelRefusedDestructive => '破坏性阶段无法取消 (模拟)。未做任何更改。';

  @override
  String get ecuStudioSimCancelNothing => '没有可取消的项目 (模拟)。';

  @override
  String get ecuStudioSimReentryNothing => '从日志重新启动 (模拟)：没有需要恢复的项目。';

  @override
  String get ecuStudioSimReentryRebuilt => '从日志重新启动 (模拟)：先前的会话已重建，仅供观察，无法继续。';

  @override
  String get ecuStudioSimReentryBusy => '从日志重新启动 (模拟)：另一个会话正在占用。';

  @override
  String get ecuStudioSimReentryOtherBackend => '从日志重新启动 (模拟)：日志是由另一种后端写入的。';

  @override
  String get ecuStudioSimPreflightBackup => '预检：模拟备份读取';

  @override
  String get ecuStudioSimPreflightProgram => '预检：模拟编程';

  @override
  String get ecuStudioSimConsent => '同意 (模拟)';

  @override
  String get ecuStudioSimDecline => '不同意';

  @override
  String get ecuStudioSimStart => '开始模拟运行';

  @override
  String get ecuStudioSimCancel => '取消模拟运行';

  @override
  String get ecuStudioSimObserve => '观察模拟 ECU';

  @override
  String get ecuStudioSimRestart => '模拟进程终止并重新启动';

  @override
  String get ecuStudioSimReset => '重置模拟';

  @override
  String get ecuStudioSimConsentTitle => '同意此模拟会话';

  @override
  String get ecuStudioSimConsentBackup =>
      '模拟会让模拟 ECU 进入编程模式，并读取全部存储器两次。不会擦除或写入任何内容。不涉及任何适配器或车辆。';

  @override
  String ecuStudioSimConsentProgram(String regions, String hash) {
    return '模拟会先读取模拟 ECU 并与模拟备份核对，再擦除并写入下列模拟区域：$regions，写入模拟映像 (SHA-256 $hash)，然后验证。不涉及任何适配器或车辆。';
  }

  @override
  String get ecuStudioSimRunning => '模拟运行中';

  @override
  String get ecuStudioSimProcessStopped =>
      '模拟的应用进程已终止。会话对象已不存在。只能从日志重新启动，且重新启动后只会观察。';

  @override
  String get ecuStudioSimSecondTapRejected => '第二次同意和第二次开始在第一次进行中到达，已被拒绝 (模拟)。';

  @override
  String get ecuStudioSimJournalEmpty => '尚无模拟日志。';

  @override
  String get ecuStudioSimJournalDamaged => '损坏的一行 (无法读取)';

  @override
  String ecuStudioSimJournalLine(String state, String time, String session) {
    return '$state，时间 $time，会话 $session';
  }

  @override
  String get ecuStudioSimJournalSimulatedFlag => '标记为模拟';

  @override
  String ecuStudioSimOracleErases(int count) {
    return '模型实际执行的擦除：$count';
  }

  @override
  String ecuStudioSimOracleWrites(int count) {
    return '模型实际执行的写入：$count';
  }

  @override
  String ecuStudioSimOracleBytesWritten(int count) {
    return '模型写入的字节：$count';
  }

  @override
  String ecuStudioSimOracleRefusals(int count) {
    return '模型拒绝的请求：$count';
  }

  @override
  String ecuStudioSimOracleWatchdog(int count) {
    return '模型中的看门狗复位：$count';
  }

  @override
  String ecuStudioSimOracleBelief(int count) {
    return '会话认为自己发送的：$count 个更改类请求';
  }

  @override
  String ecuStudioSimOracleReceived(int count) {
    return '模拟 ECU 实际收到的：$count 个更改类请求';
  }

  @override
  String get ecuStudioSimOracleInProgramming => '模型处于编程模式';

  @override
  String get ecuStudioSimOracleNotInProgramming => '模型未处于编程模式';

  @override
  String get ecuStudioSimOracleMemoryImage => '模型存储器目前存放的是模拟映像';

  @override
  String get ecuStudioSimOracleMemoryOriginal => '模型存储器仍是原来的内容';

  @override
  String get ecuStudioSimOracleMemoryNeither => '模型存储器既不是原来内容也不是模拟映像';

  @override
  String ecuStudioSimOracleMemoryHash(String hash) {
    return '模型存储器当前的 SHA-256：$hash';
  }

  @override
  String get ecuStudioRomProfileCompatReferenceMatch =>
      '文件长度与配置文件的 ROM 大小相同，且清单记载的正是此配置文件（ID、版本和哈希值均相同）。这只是文件中的记载，无法证明文件来自哪个 ECU。';

  @override
  String get ecuStudioRomProfileCompatReferenceMismatch =>
      '清单记载的配置文件（ID、版本或哈希值）与所选的不同，因此表格仅可查看。';

  @override
  String get ecuStudioRomWhyProfileReference =>
      '清单记载的 ECU 配置文件（ID、版本或哈希值）与所选的不同。';

  @override
  String get ecuStudioRomWhyOfflineEditDenied => '所选配置文件的规则不允许离线编辑。';

  @override
  String get ecuStudioRomEditRejectSharedBytes => '未写入任何内容：这些字节也属于不可编辑的表格或轴。';

  @override
  String get ecuStudioRomChecksumLayoutUnconfirmed =>
      '无法根据此文件、定义和配置文件确认校验和表。校验和不会被更新，也无法导出任何内容。';

  @override
  String get ecuStudioRomChecksumDestinationConflict =>
      '校验和值会被写入不得更改的字节，例如受保护、未读取或填充的字节、内部 ID 或其他表格。无法导出任何内容。';

  @override
  String get ecuStudioRomBlockerReferenceMissing => '清单没有记载此文件适用的 ECU 配置文件。';

  @override
  String get ecuStudioRomBlockerSyntheticProfile =>
      '所选配置文件是测试用的合成配置文件，并未描述任何真实的 ECU。';

  @override
  String get ecuStudioRomBlockerAncestry =>
      '此文件是编辑后的导出文件，本应用无法将它追溯到附有相符清单的原始文件。只有在本次使用期间继续编辑的导出文件才能追溯，且其原始文件须与其清单一起打开。';

  @override
  String get ecuStudioRomBlockerNotReadHere =>
      '本应用不会从 ECU 读取 ROM 文件，因此没有任何文件经本应用验证为从 ECU 读出的内容。清单的记载不能代替这一点。';

  @override
  String get ecuStudioRomRefusedLayoutUnconfirmed =>
      '未导出任何内容：定义和配置文件无法确认校验和表的位置、条目数量或计算方式。';

  @override
  String get ecuStudioRomRefusedDestination => '未导出任何内容：校验和值会被写入不得更改的字节。';

  @override
  String get ecuStudioRomRefusedIdentification =>
      '未导出任何内容：编辑后的文件将不再符合其定义的内部 ID。';

  @override
  String get ecuStudioRomContinueExport => '继续编辑已保存的导出文件';

  @override
  String get ecuStudioRomContinuedExport =>
      '继续自本次使用期间保存的导出文件。该次编辑的记录只会在此页面打开期间保留。';

  @override
  String get ecuStudioRomOriginRecordedReadback =>
      '清单记载此文件是从 ECU 读回的。本应用无法确认这一点，因此将此文件视为导入的文件。';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get adapterErrorActivityAlert => '匯流排活動警示';

  @override
  String get adapterErrorBufferFull => '轉接器緩衝區溢位';

  @override
  String get adapterErrorBus => '匯流排錯誤，可能是接線問題';

  @override
  String get adapterErrorBusBusy => '匯流排忙碌';

  @override
  String get adapterErrorBusInit => '匯流排初始化失敗';

  @override
  String get adapterErrorCan => 'CAN 匯流排錯誤';

  @override
  String get adapterErrorData => '收到的資料不正確';

  @override
  String get adapterErrorFeedback => '訊號回授錯誤';

  @override
  String get adapterErrorInternal => '轉接器內部錯誤';

  @override
  String get adapterErrorLowPowerAlert => '轉接器即將進入低功耗模式';

  @override
  String get adapterErrorLowVoltageReset => '電壓過低導致轉接器重置';

  @override
  String get adapterErrorNoData => '沒有收到回應（可能是暫時無回應，或車輛不支援）';

  @override
  String get adapterErrorStopped => '傳輸被中斷';

  @override
  String get adapterErrorUnableToConnect => '無法與 ECU 通訊，請確認電門已開啟';

  @override
  String get adapterErrorUnknownCommand => '轉接器不支援此指令';

  @override
  String get appTagline => '車輛即時遙測';

  @override
  String get appTitle => 'Telltale';

  @override
  String get appearanceSectionTitle => '外觀';

  @override
  String get connectActivityAbortingPreviousConnection => '正在中止上一個連線，請稍候…';

  @override
  String get connectAnswerBleWithClassic =>
      '選 Bluetooth LE。不需要事先配對，直接在 App 裡掃描 —— 就算它出現在系統的藍牙配對清單裡，也不要去配對，那條路走不通。如果掃描不到，那盒子上的 4.0 只是晶片規格，改用 Bluetooth Classic。';

  @override
  String get connectAnswerBleWithoutClassic =>
      '選 Bluetooth LE。不需要事先配對，直接在 App 裡掃描 —— 就算它出現在系統的藍牙配對清單裡，也不要去配對，那條路走不通。如果掃描不到，先確認轉接器有通電，或改試 Wi‑Fi；此主機未開放 Bluetooth Classic。';

  @override
  String get connectAnswerClassic =>
      '選 Bluetooth Classic。先在系統設定裡配對完成，App 不能代替你配對。配對碼多半是 1234 或 0000。';

  @override
  String get connectAnswerWifiDesktop => '選 Wi-Fi。先把這台裝置連上那個網路，再回來輸入位址。';

  @override
  String get connectAnswerWifiPhone => '選 Wi-Fi。先把手機連上那個網路，再回來輸入位址。';

  @override
  String get connectBleBody =>
      'BLE 轉接器不需事先配對。搜尋後選擇你的裝置即可，常見名稱為 OBDII、V-LINK、Vgate 或 IOS-Vlink。';

  @override
  String connectBleEmptyScan(String next) {
    return '搜尋結束，沒有找到 BLE 轉接器。依序確認：轉接器的燈有沒有亮 —— 多數 OBD 插座要電門轉到 ON 才供電；再來是距離，先坐進車裡再搜尋；${next}BLE 轉接器不需要、也不應該在系統設定裡配對，那條路走不通。';
  }

  @override
  String get connectBleEmptyScanNextClassic =>
      '最後看盒子上的規格，如果寫的是 2.0 或 3.0，那是 Bluetooth Classic，不會出現在這份清單裡，請改用上面的 Bluetooth Classic。';

  @override
  String get connectBleEmptyScanNextWifi =>
      '最後看盒子上的規格：若寫的是 2.0／3.0 或只有 Wi‑Fi，請改試 Wi‑Fi（此主機未開放 Bluetooth Classic）。';

  @override
  String get connectBlePermissionDeniedForever =>
      '藍牙權限已被永久拒絕。系統不會再顯示授權對話框，請到應用程式設定開啟。';

  @override
  String get connectBlePermissionNeeded => '需要藍牙權限才能搜尋。';

  @override
  String get connectBleScan => '搜尋 BLE 裝置';

  @override
  String get connectBleScanning => '搜尋中…';

  @override
  String get connectBleUnavailableHost => 'Bluetooth LE 在此主機尚不可用';

  @override
  String get connectBluetoothOff => '藍牙未開啟，請先在系統設定開啟藍牙。';

  @override
  String get connectBluetoothPermissionDeniedForever =>
      '藍牙權限已被永久拒絕，請到系統設定開啟後再試。';

  @override
  String get connectBluetoothPermissionNeededForPairedList =>
      '需要藍牙權限才能列出已配對的轉接器。';

  @override
  String get connectBody => '插上 ELM327 轉接器並開啟電門，或直接使用內建模擬器體驗完整功能。';

  @override
  String get connectCancel => '取消';

  @override
  String get connectClassicEmptyLinuxPort =>
      '找不到藍牙序列埠（/dev/rfcomm*）。請先以 BlueZ 配對 ELM327，再用 rfcomm bind（或等效）建立 RFCOMM TTY 後重試。';

  @override
  String get connectClassicEmptyPaired =>
      '找不到已配對的轉接器。請先到系統藍牙設定完成配對（多數 ELM327 的配對碼為 1234 或 0000）。';

  @override
  String get connectClassicEmptyWindowsPort =>
      '找不到藍牙序列埠（COMx）。請先在 Windows 藍牙設定配對 ELM327，確認裝置管理員出現「Standard Serial over Bluetooth link」。';

  @override
  String get connectClassicListLinuxPort =>
      '這裡列出 BlueZ 已綁定的藍牙序列埠（/dev/rfcomm* 或等效）。空清單代表系統尚未建立 RFCOMM 節點，不是 App 壞掉。';

  @override
  String get connectClassicListPaired =>
      '這裡列出系統上所有已配對的裝置 — 耳機、喇叭也會在內，看起來像轉接器的排在前面。選錯了就按「取消」，不必等它自己失敗，取消後可以馬上改選別的。';

  @override
  String get connectClassicListWindowsPort =>
      '這裡列出與藍牙關聯的 COM 埠（「Standard Serial over Bluetooth link」）。空清單代表系統尚未建立虛擬序列埠，不是 App 壞掉。';

  @override
  String get connectClassicUnavailableHost =>
      'Bluetooth Classic（SPP）目前在 Android、macOS（IOBluetooth RFCOMM）、Windows（COM）與 Linux（/dev/rfcomm*）可用';

  @override
  String get connectClassicUnavailableIos => 'iOS 不開放第三方 App 使用藍牙 SPP';

  @override
  String get connectConnect => '連線';

  @override
  String get connectDemoBody =>
      '模擬一具 2.0L 渦輪四缸引擎，含怠速、加速、巡航與減速循環，訊號彼此物理相關（換檔時轉速下降但車速續增）。故障碼、VIN 讀取與 fastMode 批次查詢皆可完整操作。';

  @override
  String get connectDemoStart => '啟動模擬器';

  @override
  String get connectHandshakeTitle => 'ELM327 初始化';

  @override
  String get connectHandshakeTitleLastAttempt => 'ELM327 初始化（上次嘗試）';

  @override
  String get connectHeadline => '選擇連線方式';

  @override
  String get connectIssueAdapterAcceptedThenSilent =>
      '轉接器接受了連線，但在時限內沒有回應。通常是它還沒通電 —— 多數 OBD 插座要電門轉到 ON 才供電；也可能是它正被另一個 App 連著，先關掉那個再試。';

  @override
  String connectIssueAdapterSilentOnReset(String command) {
    return '轉接器沒有回應重置指令（$command）。這個裝置可能不是 ELM327 轉接器，或是連到了錯誤的裝置。';
  }

  @override
  String get connectIssueAdapterStoppedResponding => '轉接器停止回應，連線已中斷。';

  @override
  String get connectIssueConnectionSetupFailed =>
      '連線在建立過程中失敗了。請確認轉接器已通電、就在附近，然後再試一次。完整的錯誤留在下方的紀錄裡。';

  @override
  String get connectIssueHandshakeIncomplete => '初始化未通過，轉接器可能不相容。';

  @override
  String connectIssueHandshakeStepFailed(String command, String reason) {
    return '初始化在 $command 失敗（$reason）。請確認轉接器已插好、車輛電門已開啟。';
  }

  @override
  String get connectIssuePreviousConnectionStillAborting =>
      '上一個連線仍在中止中，轉接器還沒有釋放。請等幾秒再試一次。';

  @override
  String get connectLastAdapterConnect => '直接連線';

  @override
  String get connectLastAdapterForget => '忘記';

  @override
  String get connectLastAdapterTitle => '上次用的轉接器';

  @override
  String get connectOpenAppSettings => '開啟應用程式設定';

  @override
  String get connectOpenSystemSettings => '開啟系統設定';

  @override
  String get connectOpeningConnection => '建立連線中…';

  @override
  String get connectPairedPill => '已配對';

  @override
  String get connectQuestionBle => '盒子、賣場標題或裝置名稱上有 BLE、4.0、5.0 這些字？';

  @override
  String get connectQuestionClassic => '都不是 —— 比較舊、盒子上寫 2.0 或 3.0？';

  @override
  String get connectQuestionWifiDesktop =>
      '系統的 Wi-Fi 清單裡多出一個網路（像 V-LINK、WiFi_OBDII）？';

  @override
  String get connectQuestionWifiPhone =>
      '手機的 Wi-Fi 清單裡多出一個網路（像 V-LINK、WiFi_OBDII）？';

  @override
  String get connectSearchAgain => '重新搜尋';

  @override
  String connectSignalStrength(int bars, int total) {
    return '訊號強度 $bars/$total';
  }

  @override
  String get connectTranscriptKept => '這次嘗試的完整往返紀錄留著了。帶回來比一句訊息有用。';

  @override
  String get connectTransportBleDescription => 'GATT UART — 較新的低功耗轉接器';

  @override
  String get connectTransportBleTitle => 'Bluetooth LE';

  @override
  String get connectTransportClassicDescription =>
      'RFCOMM / SPP — 最常見的平價 ELM327';

  @override
  String get connectTransportClassicTitle => 'Bluetooth Classic';

  @override
  String get connectTransportDemoDescription => '內建模擬 ECU，無需硬體即可完整體驗';

  @override
  String get connectTransportDemoTitle => 'Demo 模擬器';

  @override
  String get connectTransportWifiDescription => 'TCP 通訊埠，多為 192.168.0.10:35000';

  @override
  String get connectTransportWifiTitle => 'Wi-Fi';

  @override
  String get connectWhichIntro => '不用管 SPP、GATT 這些名詞。看你的轉接器插上去之後怎麼運作就好：';

  @override
  String get connectWhichNoteGuessing =>
      '猜錯不會怎麼樣 —— 連不上就退回來換另一個試。真的卡住，先用最下面的「Demo 模擬器」確認 App 本身正常。';

  @override
  String get connectWhichNoteIos =>
      'iPhone 只能用 Wi-Fi 或 BLE —— 一般的藍牙 ELM327 在 iOS 上完全不能用，這是系統限制，換 App 也一樣。';

  @override
  String get connectWhichTitle => '不確定要選哪一個？';

  @override
  String get connectWifiHostLabel => 'IP 位址';

  @override
  String get connectWifiHostRequired => '請輸入轉接器的 IP 位址。';

  @override
  String get connectWifiInstructionsDesktop =>
      '請先將這台電腦連上轉接器發出的 Wi-Fi 熱點，再輸入其位址。系統若提示此網路無法連上網際網路，請選擇繼續使用。桌面系統通常會把熱點當預設路由；不需要 Android 那套 Wi-Fi 路由綁定。';

  @override
  String get connectWifiInstructionsPhone =>
      '請先將手機連上轉接器發出的 Wi-Fi 熱點，再輸入其位址。系統若問「此 Wi-Fi 無法連上網際網路，是否繼續使用」，選繼續使用。在 Android 上，App 連線時會嘗試把流量固定在 Wi-Fi 路由，避免被行動數據搶走。';

  @override
  String connectWifiPortInvalid(String value, int min, int max) {
    return '「$value」不是有效的通訊埠，範圍是 $min–$max。';
  }

  @override
  String get connectWifiPortLabel => '埠';

  @override
  String connectWifiPortRequired(int port) {
    return '請輸入通訊埠（多數轉接器為 $port）。';
  }

  @override
  String get dashboardBatchedPolling => '批次讀取';

  @override
  String get dashboardBatchingEnabled => '已啟用批次';

  @override
  String get dashboardChoosePids => '選擇 PID';

  @override
  String get dashboardEmptyBody => '到 PID 頁面挑選想要監看的訊號，它們會出現在這裡。';

  @override
  String get dashboardEmptyTitle => '儀表板是空的';

  @override
  String get dashboardGenericObd => '通用 OBD';

  @override
  String get dashboardLocalRecordings => '本機紀錄';

  @override
  String get dashboardNotConnected => '未連線';

  @override
  String get dashboardPollingModeHelpAction => '關於讀取模式';

  @override
  String get dashboardPollingModeHelpBatching =>
      '「已啟用批次」代表 Telltale 可以把多個 PID 請求併成一次交握，以減少來回次數：這條匯流排允許嘗試併批，而且併批沒有被關掉。它仍然是授權而不是量測，因為某一次交握到底有沒有併起來，還要看這輛車確認支援哪些 PID，以及當下排了幾筆。';

  @override
  String get dashboardPollingModeHelpObserved =>
      '「批次讀取」代表這次連線裡，有一筆 Mode 01 指令在線路上一次帶了超過一個 PID。那是對那一次交握的紀錄，不是下一筆也會併批的保證，也不是對吞吐量的主張。';

  @override
  String get dashboardPollingModeHelpRate =>
      'PIDs/s 是過去一秒觀測到的速率，不是對延遲、新鮮度或準確度的保證。它會隨轉接器、匯流排、ECU、你選的 PID、每次回覆的大小以及錯誤而變動。';

  @override
  String get dashboardPollingModeHelpSingle =>
      '「單筆模式」代表每個 Mode 01 PID 各自讀取。三種情況會用到它：匯流排根本不接受併批請求（所有非 CAN 車輛都是如此）；還沒有任何支援區塊回應過，因為把車輛尚未確認的 PID 併起來問，正是回覆會過短的原因；以及併批的請求沒有回來成一份能拆回各 PID 的答覆（被截斷、轉接器回報緩衝區已滿，或根本沒有回應）。讀數仍會持續更新，這本身不等於連線失敗。';

  @override
  String get dashboardPollingModeHelpTitle => '讀取模式';

  @override
  String get dashboardSingleRequestMode => '單筆模式';

  @override
  String get dashboardVinRead => '已讀 VIN';

  @override
  String get dashboardWorkspaceGauges => '儀表';

  @override
  String get dashboardWorkspaceTrends => '趨勢';

  @override
  String get datumBadgeCommunityDecode => '社群解碼';

  @override
  String get datumBadgeDemo => '示範';

  @override
  String get datumBadgeEstimated => '估算';

  @override
  String get datumBadgeExperimental => '實驗';

  @override
  String get datumBadgeFieldVerified => '已驗證';

  @override
  String get datumBadgeInvalid => '無效';

  @override
  String get datumBadgeJustUpdated => '剛更新';

  @override
  String get datumBadgeOutOfReferenceRange => '異常';

  @override
  String get datumBadgePartial => '部分';

  @override
  String get datumBadgeStale => '過期';

  @override
  String get datumBadgeTentativeDecode => '暫定解碼';

  @override
  String get datumBadgeUnverified => '未驗證';

  @override
  String get datumBadgeUnverifiedOnThisVehicle => '本車未驗證';

  @override
  String get datumBadgeUserSupplied => '使用者提供';

  @override
  String get datumGapModelYearUnknown => '年式未知';

  @override
  String get datumGapNoCatalogMatch => '型錄無匹配';

  @override
  String get datumGapVinNotRead => 'VIN 未讀到';

  @override
  String get datumNextStepEstimateOnly => '只影響此估算，其他讀值照用';

  @override
  String get datumNextStepGenericObd => '可繼續通用 OBD，或手動選車、補參數';

  @override
  String get datumNextStepOtherReadings => '失敗只影響此項，其他讀值照用';

  @override
  String get datumNextStepRawOnly => '可看 raw / error，不可當成正常數值';

  @override
  String get datumReasonAssumptionsUnconfirmed => '假設尚未確認，仍可估算';

  @override
  String get datumReasonBusError => '匯流排錯誤';

  @override
  String get datumReasonFormulaError => '公式錯誤';

  @override
  String get datumReasonFuelEstimateMissingInputs => '油耗缺少必要輸入';

  @override
  String get datumReasonHeaderNotOnThisBus => '標頭不符本車匯流排';

  @override
  String get datumReasonHorsepowerEstimateMissingInputs => '馬力缺少必要輸入';

  @override
  String get datumReasonMalformedPacket => '壞封包，只可查看原文';

  @override
  String get datumReasonNoAnswer => '無回應，稍後重試';

  @override
  String get datumReasonNoReadingYet => '尚無讀值';

  @override
  String get datumReasonNonFiniteValue => '非有限數值';

  @override
  String get datumReasonOutOfReferenceRangeKept => '超出一般參考範圍，已保留';

  @override
  String get datumReasonPidUnsupported => '此車輛不支援這個 PID';

  @override
  String get datumReasonUnsafeService => '此服務不是唯讀查詢';

  @override
  String get datumReasonUnsafeServiceStopped => '此服務不是唯讀查詢，已停止發送';

  @override
  String get datumStatusAssumptions => '假設';

  @override
  String get datumStatusClose => '關閉';

  @override
  String get datumStatusFollowsData => '狀態隨資料';

  @override
  String get datumStatusDetailsHint => '點按查看讀值狀態說明';

  @override
  String get datumStatusUnverifiedExplanation =>
      '未驗證表示此處沒有這個解碼與本車實際比對的驗證紀錄，不代表讀值錯誤，也不保證讀值準確。更新狀態與異常會另外標示。';

  @override
  String get datumStatusFormula => '公式';

  @override
  String get derivedAirflow => '空氣流量';

  @override
  String get derivedEcuFuelTitle => 'ECU 油耗資料';

  @override
  String get derivedEcuReported => 'ECU 回報';

  @override
  String get derivedEngineHorsepower => '引擎馬力';

  @override
  String get derivedEstimatedFuelTitle => '估算油耗';

  @override
  String get derivedEstimatesDetailsTitle => '估算公式與假設';

  @override
  String get derivedEstimatesTitle => '推算數值';

  @override
  String get derivedFuelUse => '油耗';

  @override
  String get derivedTorque => '扭力';

  @override
  String get derivedUnavailableMessage => '等待車速與加速度資料後才能推算馬力';

  @override
  String dtcBothSilentDetail(Object mode) {
    return '車輛沒有回應 Mode $mode 查詢，而 Mode 03 同樣沒有回應 — 因此無法判斷這是車輛不支援，還是這次連線沒有讀到。';
  }

  @override
  String dtcCategoryFault(Object category) {
    return '$category相關故障';
  }

  @override
  String get dtcClear => '清除';

  @override
  String get dtcClearCancel => '取消';

  @override
  String get dtcClearConfirm => '確定清除';

  @override
  String get dtcClearDialogBody =>
      '這會清掉已儲存與待確認的故障碼並熄滅故障燈，同時重置排放就緒狀態 — 車輛需要重新完成一輪自我診斷才能通過驗車。永久故障碼（Mode 0A）無法清除。';

  @override
  String get dtcClearDialogFrameUnread =>
      '這次沒有讀到凍結幀，但不代表車上沒有。先重新掃描一次，再決定要不要清除。';

  @override
  String dtcClearDialogFrames(Object codes) {
    return '連同 $codes 的凍結幀 —— 故障發生當下的轉速、水溫、負荷那一整份紀錄 —— 也會一起消失，而且故障再次發生前讀不回來。';
  }

  @override
  String get dtcClearDialogTitle => '清除故障碼？';

  @override
  String dtcClearDialogUnanswered(int count, Object categories) {
    return '這次掃描有 $count 個類別沒有得到完整回應（$categories），可能還有你沒看到的故障碼。清除後就再也讀不到了。';
  }

  @override
  String get dtcClearCancelledBeforeSend => '清除已取消，指令還沒送出到車上。可以重新掃描後再試一次。';

  @override
  String get dtcClearConfirmed => '已送出清除指令。';

  @override
  String get dtcClearFailureDoNotRepeat =>
      '清除指令可能已經送到車上。不要再送一次 —— 第二次全車清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認還剩下什麼。';

  @override
  String get dtcClearFailureGeneric => '清除沒有完成。請先重新掃描，看目前的故障碼，再決定要不要再試。';

  @override
  String get dtcClearNotAccepted => '清除失敗，沒有控制器接受指令。可以再試一次。';

  @override
  String get dtcClearPartiallyConfirmed =>
      '已有控制器回報清除完成，但其餘控制器無法確認。不要再送一次清除 —— 重複清除會讓已完成的控制器再一次重置排放就緒狀態。請重新掃描確認結果。';

  @override
  String get dtcClearPreviousConnectionUnconfirmed =>
      '上一次連線送出過清除指令，結果沒有確認。請先重新掃描，確認哪些故障碼還在，再決定要不要清除。';

  @override
  String get dtcClearRescanSettled => '上一次清除的結果無法完全確認，以下是重新掃描後的實際狀況。';

  @override
  String get dtcClearSentUnconfirmed =>
      '清除指令已送出，但回應在傳輸過程中損毀，無法確認車輛是否已清除。請重新掃描確認結果，不要直接再清除一次 —— 如果其實已經清除成功，再清一次會重置排放就緒狀態。';

  @override
  String get dtcClearTimeout => '清除指令送出後沒有回應，無法確認是否已清除。請重新掃描確認。不要直接再清除一次。';

  @override
  String get dtcClearUnexpected => '清除失敗，無法確認車輛是否已清除，請重新掃描確認。不要直接再清除一次。';

  @override
  String get dtcClearing => '清除中…';

  @override
  String get dtcScanDisconnectedMidScan => '連線在掃描途中中斷，這次掃描沒有完成。';

  @override
  String get dtcScanInterrupted =>
      '掃描在中途被中斷（可能是切換到其他 App 或連線變更），沒有得到完整結果。請重新掃描。';

  @override
  String get dtcCompleteCleanBody => '這代表每個回覆的控制器都回報無故障碼，不代表車上每個模組都已被問到。';

  @override
  String get dtcCompleteCleanTitle => '已回應的控制器都沒有故障碼。';

  @override
  String dtcControllerLabel(Object controller) {
    return '控制器 $controller';
  }

  @override
  String get dtcDismiss => '關閉';

  @override
  String dtcFreezeFrameBody(Object code) {
    return '$code 被確認的那一刻，這個控制器記下的數值。清除故障碼會一併銷毀這份紀錄。';
  }

  @override
  String get dtcFreezeFrameContentsUnknown =>
      '這個控制器有凍結幀，但沒有回應「裡面有哪些項目」的查詢，所以讀不到內容。可以重新掃描再試一次。';

  @override
  String get dtcFreezeFrameNothingDecodable => '這個控制器有凍結幀，但其中沒有本 App 能解讀的項目。';

  @override
  String get dtcFreezeFrameTitle => '故障發生當下的車況';

  @override
  String dtcFreezeFrameUndecodable(int count) {
    return '另有 $count 個項目在這份凍結幀裡，本 App 沒有對應的換算公式，所以沒有列出。';
  }

  @override
  String dtcFreezeFrameUnreadItems(int count) {
    return '有 $count 個項目這次沒有讀回來（可能是時間不夠或控制器沒回應）。重新掃描可能會讀到。';
  }

  @override
  String get dtcFreezeFrameUnreadPanel =>
      '這次沒有讀到凍結幀 —— 不代表車上沒有。請先重新掃描再決定要不要清除故障碼，因為清除會永久銷毀故障當下的紀錄。如果每次掃描都一樣，可能是這台車不提供。';

  @override
  String dtcGroupHeader(Object label, Object mode, int count) {
    return '$label（Mode $mode）· $count';
  }

  @override
  String get dtcHeadline => '故障碼';

  @override
  String get dtcListSeparator => '、';

  @override
  String get dtcManufacturerSpecific => '原廠自訂碼 — 需查閱該車系維修手冊';

  @override
  String get dtcMilOff => '故障燈沒有亮';

  @override
  String get dtcMilOn => '故障燈亮著';

  @override
  String get dtcMonitorBoostPressure => '增壓壓力';

  @override
  String get dtcMonitorCatalyst => '觸媒轉換器';

  @override
  String get dtcMonitorComponents => '綜合元件監控';

  @override
  String get dtcMonitorEgr => 'EGR / VVT 系統';

  @override
  String get dtcMonitorEvaporative => '蒸發排放系統';

  @override
  String get dtcMonitorExhaustSensor => '排氣感知器';

  @override
  String get dtcMonitorFuelSystem => '燃油系統監控';

  @override
  String get dtcMonitorGasolineParticulateFilter => '汽油微粒濾清器（GPF）';

  @override
  String get dtcMonitorHeatedCatalyst => '觸媒加熱';

  @override
  String get dtcMonitorMisfire => '失火監控';

  @override
  String get dtcMonitorNmhcCatalyst => 'NMHC 觸媒';

  @override
  String get dtcMonitorNoxAftertreatment => 'NOx / SCR 後處理';

  @override
  String get dtcMonitorOxygenSensor => '含氧感知器';

  @override
  String get dtcMonitorOxygenSensorHeater => '含氧感知器加熱';

  @override
  String get dtcMonitorParticulateFilter => '微粒濾清器';

  @override
  String get dtcMonitorSecondaryAir => '二次空氣噴射';

  @override
  String dtcNoDescriptionForSubsystem(Object subsystem) {
    return '$subsystem — 本 App 沒有這一碼的詳細說明';
  }

  @override
  String get dtcNotConnectedBody => '需要連上 ELM327 轉接器或啟動模擬器才能讀取故障碼。';

  @override
  String get dtcNotConnectedTitle => '尚未連線';

  @override
  String get dtcNotScanned => '尚未掃描';

  @override
  String dtcPartialCleanOptionalGaps(int count, Object controllers) {
    return '三個類別都查詢完成了。有 $count 個控制器（$controllers）沒有實作待確認或永久故障碼 —— 這在很多車上是正常的，但也因此不能宣告全車都沒有故障碼。';
  }

  @override
  String get dtcPartialCleanTitle => '已回應的項目沒有故障碼。';

  @override
  String dtcPartialCleanUnanswered(Object categories) {
    return '$categories 沒有回應，狀態無法確認 — 這不等於車輛沒有問題。';
  }

  @override
  String dtcPartialCodesRead(int count) {
    return '這個類別中止前已讀到 $count 筆故障碼，但涵蓋範圍不完整：';
  }

  @override
  String dtcPartiallyAnsweredDetail(Object message) {
    return '這個類別只有部分控制器回應，其餘沒有回覆，因此不能當作全車的結果。$message';
  }

  @override
  String get dtcReadFailed => '讀取失敗';

  @override
  String dtcReadFailureDetail(Object label, Object mode, Object message) {
    return '$label（Mode $mode）：$message';
  }

  @override
  String get dtcReadinessAllComplete => '這個控制器負責的監控項目都已完成。';

  @override
  String dtcReadinessIncomplete(int count) {
    return '還有 $count 項沒有完成，現在去驗車可能不會過。';
  }

  @override
  String get dtcReadinessSaysNothing =>
      '這個控制器沒有回報任何監控項目 —— 它可能不負責排放監控，這不代表已經就緒。';

  @override
  String get dtcReadinessTitle => '排放就緒狀態';

  @override
  String get dtcRescanFirst => '請先重新掃描';

  @override
  String get dtcRetry => '重試';

  @override
  String get dtcScanBody => '讀取 Mode 03 已儲存、Mode 07 待確認與 Mode 0A 永久故障碼。';

  @override
  String get dtcScanTitle => '掃描車輛故障碼';

  @override
  String get dtcScanning => '掃描中…';

  @override
  String dtcSelfReportedCodes(int count) {
    return '這個控制器自報有 $count 個已確認的故障碼。';
  }

  @override
  String get dtcSelfReportedNoCodes => '這個控制器自報沒有已確認的故障碼。';

  @override
  String get dtcSilentCategoryHeadline => '這個類別沒有回應';

  @override
  String get dtcSilentPendingDetail =>
      '待確認故障碼（Mode 07）沒有回應。可能是這具 ECU 未實作這個服務，也可能是這次沒有讀到 —— 沒有回應無法分辨兩者，也不能當作「沒有待確認故障」。已儲存故障碼的結果不受影響。';

  @override
  String get dtcSilentPermanentDetail =>
      '永久故障碼（Mode 0A）沒有回應。這個類別在 2010 年前後才隨新一代 OBD-II 導入，較舊的車輛不一定支援 —— 但沒有回應也可能只是這次沒讀到，兩者無法分辨。已儲存故障碼的結果不受影響。';

  @override
  String get dtcStartScan => '開始掃描';

  @override
  String dtcStoredSilentDetail(Object mode) {
    return '車輛沒有回應 Mode $mode 查詢，因此無法確認是否有已儲存的故障碼。這與「沒有故障碼」不是同一件事。';
  }

  @override
  String dtcTotalCodes(int count) {
    return '共 $count 筆';
  }

  @override
  String get dtcUnconfirmed => '無法確認';

  @override
  String get dtcUnknownError => '未知錯誤';

  @override
  String get dtcUnknownMonitor => '未知監控項目';

  @override
  String get dtcVerdictCompleteClean => '已回應的控制器沒有故障碼';

  @override
  String get dtcVerdictPartialClean => '部分未確認';

  @override
  String get fieldEventBody =>
      '只在車輛完全停妥時，由乘客或停車中的操作人員按下。事件會與 OBD 原始資料使用同一條時間軸並嘗試立即保存。';

  @override
  String get fieldEventEngineStarted => '引擎發動';

  @override
  String get fieldEventHeading => '實車事件標記';

  @override
  String get fieldEventIgnitionOn => '電門 ON';

  @override
  String get fieldEventMemoryOnly => '已記在目前工作階段，但自動保存失敗；請立刻匯出紀錄。';

  @override
  String fieldEventRecorded(String marker) {
    return '已記錄並保存：$marker';
  }

  @override
  String get fieldEventRoadTestStarted => '道路測試開始';

  @override
  String get fieldEventThrottleBlip => '輕踩油門';

  @override
  String get fieldEventUnavailable => '目前沒有可記錄的實車連線。';

  @override
  String get gaugeNoData => '無資料';

  @override
  String gaugeNoDataBecause(String reason) {
    return '無資料 — $reason';
  }

  @override
  String gaugeReadingStale(String reading) {
    return '$reading（資料已過期）';
  }

  @override
  String get gaugeUnsupportedByVehicle => '此車輛不支援';

  @override
  String get handshakeNoteAborted => '已中止';

  @override
  String get handshakeNoteEcuRefusedSupportQuery =>
      'ECU 拒絕了支援度查詢（negative response）';

  @override
  String get handshakeNoteEcuSilent => 'ECU 沒有回應';

  @override
  String get handshakeNoteNotAcknowledged => '轉接器未確認此指令';

  @override
  String get handshakeNoteNotModeOnePositiveReply => '回應不是 Mode 01 的正向回覆';

  @override
  String get handshakeNotePidEchoMismatch => '回應的 PID 與查詢不符';

  @override
  String get handshakeNoteSupportMaskTooShort => '支援度回應過短（需要 41 00 加四個位元組）';

  @override
  String get handshakeNoteTimedOut => '逾時';

  @override
  String get handshakeStepAdapterVersion => '讀取轉接器版本';

  @override
  String get handshakeStepAdaptiveTiming => '啟用自適應計時（datasheet 建議值）';

  @override
  String get handshakeStepBatteryVoltage => '讀取電瓶電壓';

  @override
  String get handshakeStepDeviceIdentity => '讀取裝置識別字串';

  @override
  String get handshakeStepEchoOff => '關閉指令回音';

  @override
  String get handshakeStepLinefeedsOff => '關閉換行字元';

  @override
  String get handshakeStepMemoryOff => '關閉記憶體寫入';

  @override
  String get handshakeStepNoReason => '無回應';

  @override
  String get handshakeStepProtocolAuto => '自動偵測匯流排協定';

  @override
  String get handshakeStepProtocolDescription => '讀取協定描述';

  @override
  String get handshakeStepProtocolNumber => '讀取協定編號';

  @override
  String get handshakeStepReset => '軟體重置轉接器';

  @override
  String get handshakeStepResponseTimeout => '設定回應逾時 ~408ms';

  @override
  String get handshakeStepSpacesOff => '關閉空白字元，減少 33% 傳輸量';

  @override
  String get handshakeStepSupportProbe => '查詢 ECU 支援的 PID（確認車輛已回應）';

  @override
  String get languageSaveFailed => '無法儲存語言設定，請再試一次。';

  @override
  String get languageSectionTitle => 'Language / 語言';

  @override
  String get navDashboard => '儀表板';

  @override
  String get navDtc => '故障碼';

  @override
  String get navPerformance => '性能';

  @override
  String get navPid => 'PID';

  @override
  String get navSettings => '設定';

  @override
  String get performanceArm => '準備計時';

  @override
  String get performanceDisclaimer =>
      '成績以 OBD 車速訊號為準。多數車輛的車速表本身有 1–3 km/h 的正偏差，且訊號更新率約每秒 10–20 次，因此結果僅供參考，不等同於專業測試設備。';

  @override
  String get performanceHeadline => '加速測試';

  @override
  String get performanceNoSpeedSignal => '目前沒有有效的車速訊號（PID 010D）。加速測試需要它才能計時。';

  @override
  String get performanceNotConnectedBody => '加速測試需要即時車速資料，請先連線或啟動模擬器。';

  @override
  String get performanceNotConnectedTitle => '尚未連線';

  @override
  String get performancePeakSpeed => '最高車速';

  @override
  String get performanceReset => '重置';

  @override
  String get performanceSecondsUnit => '秒';

  @override
  String get performanceSpeedGaugeLabel => '車速';

  @override
  String get performanceSpeedTraceHeading => '速度軌跡';

  @override
  String get performanceSplitsHeading => '分段成績';

  @override
  String get performanceStateAborted => '這次計時未完成，以下為中止前的紀錄';

  @override
  String get performanceStateAwaitingSpeedSignal => '等待車速訊號';

  @override
  String performanceStateAwaitingStandstill(String speed) {
    return '請先完全停車 — 目前 $speed km/h';
  }

  @override
  String performanceStateFinished(int target) {
    return '完成 0 → $target km/h';
  }

  @override
  String get performanceStateIdle => '選擇目標車速後開始';

  @override
  String get performanceStateRunning => '計時中';

  @override
  String get performanceStateStaged => '已就緒 — 起步即開始計時';

  @override
  String get performanceSubhead => '由靜止起步計時至目標車速';

  @override
  String get performanceTargetSpeedHeading => '目標車速';

  @override
  String get pidActionCancel => '取消';

  @override
  String get pidActionDelete => '刪除';

  @override
  String get pidArrangeBody => '拖曳調整順序。儀表板由左至右、由上而下填滿，排在前面的最先看到。';

  @override
  String get pidArrangeEmptyMessage => '先在清單中啟用幾項，再回來排列順序。';

  @override
  String get pidArrangeEmptyTitle => '還沒有啟用任何 PID';

  @override
  String pidBulkActionAddConfirmed(int count) {
    return '加入已確認的 $count 項';
  }

  @override
  String get pidBulkActionAllActive => '已全部啟用';

  @override
  String get pidBulkActionIncomplete => '掃描資料不完整';

  @override
  String get pidBulkActionLocked => '錄製中無法變更';

  @override
  String get pidBulkActionPending => '等待掃描結果';

  @override
  String get pidBulkActionZero => '沒有確認支援項目';

  @override
  String pidBulkAddCount(int count) {
    return '加入 $count 項';
  }

  @override
  String pidBulkAddDialogTitle(int count) {
    return '加入 $count 項已確認支援 PID？';
  }

  @override
  String pidBulkAdded(int count) {
    return '已加入 $count 項已確認支援 PID。';
  }

  @override
  String pidBulkUnconfirmedBlocks(int count) {
    return '仍有 $count 個支援區塊未確認，這次只加入已有正面證據的項目。';
  }

  @override
  String pidBulkWillAdd(int count) {
    return '將加入 $count 項。啟用越多 PID，單項資料的更新頻率可能降低。';
  }

  @override
  String pidCapabilityConfirmedCount(int confirmed) {
    return '確認 $confirmed 項';
  }

  @override
  String get pidCapabilityCoverageNone => '連續涵蓋尚未建立';

  @override
  String pidCapabilityCoverageThroughEnd(String through) {
    return '連續涵蓋 01–$through（已到終點）';
  }

  @override
  String pidCapabilityCoverageThroughUnknown(String through) {
    return '連續涵蓋 01–$through（後續未知）';
  }

  @override
  String get pidCapabilityPhaseAttemptFinished => '本次支援掃描已完成';

  @override
  String get pidCapabilityPhaseInterrupted => '支援掃描已中斷';

  @override
  String get pidCapabilityPhaseNotStarted => '尚未開始掃描';

  @override
  String get pidCapabilityPhaseRunning => '正在確認車輛支援項目';

  @override
  String pidCapabilitySemantics(String phase, int confirmed, int unknown) {
    return '車輛支援 PID。$phase。確認 $confirmed 項。未知區塊 $unknown 個。';
  }

  @override
  String get pidCapabilityTitle => '車輛支援 PID';

  @override
  String pidCapabilityUnknownBlocks(int unknown) {
    return '未知區塊 $unknown';
  }

  @override
  String pidEditorCollision(String name) {
    return '已經有一個自訂 PID 使用這組設定（$name）。請改用不同的模式 + PID、標頭或名稱後綴。';
  }

  @override
  String pidEditorDeleteBody(String name) {
    return '「$name」的定義會被移除，儀表板上的這個錶也會一起消失，而且無法復原。';
  }

  @override
  String get pidEditorDeleteTitle => '刪除這個 PID？';

  @override
  String get pidEditorDiscard => '放棄';

  @override
  String get pidEditorDiscardBody => '這個 PID 的修改還沒有儲存，離開後會遺失。';

  @override
  String get pidEditorDiscardTitle => '放棄未儲存的變更？';

  @override
  String pidEditorEquationHelper(String valSyntax) {
    return 'A..N 對應回應位元組；可用 SIGNED()、ABS()、LOG10()、$valSyntax、BARO';
  }

  @override
  String get pidEditorFieldEquation => '運算式';

  @override
  String get pidEditorFieldHeader => 'CAN 標頭';

  @override
  String get pidEditorFieldMax => '最大值';

  @override
  String get pidEditorFieldMin => '最小值';

  @override
  String get pidEditorFieldModeAndPid => '模式 + PID';

  @override
  String get pidEditorFieldName => '名稱';

  @override
  String get pidEditorFieldSample => '測試用回應位元組';

  @override
  String get pidEditorFieldShortName => '簡稱（顯示於錶面）';

  @override
  String get pidEditorFieldUnits => '單位';

  @override
  String get pidEditorHeaderHelper => '7E0 = 引擎';

  @override
  String get pidEditorKeepEditing => '繼續編輯';

  @override
  String get pidEditorModeAndPidHelper => '例如 010C 或 221101';

  @override
  String get pidEditorSampleHelper => '輸入十六進位，即時預覽計算結果';

  @override
  String get pidEditorSave => '儲存';

  @override
  String get pidEditorSectionFormula => '公式';

  @override
  String get pidEditorSectionIdentity => '識別';

  @override
  String get pidEditorSectionQuery => '查詢';

  @override
  String get pidEditorSectionRangeAndPriority => '錶面範圍與優先權';

  @override
  String get pidEditorTitleEdit => '編輯 PID';

  @override
  String get pidEditorTitleNew => '新增自訂 PID';

  @override
  String pidExportFailed(String error) {
    return '匯出失敗：$error';
  }

  @override
  String get pidExportNoCustomPids => '目前沒有自訂 PID 可匯出。';

  @override
  String get pidImportNothingToImport => '沒有可匯入的定義。';

  @override
  String pidImportLandedClean(int count) {
    return '已匯入 $count 項自訂 PID。';
  }

  @override
  String pidImportLandedWithNotes(int count, String notes) {
    return '匯入 $count 項，$notes。';
  }

  @override
  String pidImportNoteSkippedRows(int count) {
    return '$count 行有問題已略過';
  }

  @override
  String pidImportNoteDefaultedRanges(int count) {
    return '$count 行套用了預設量程';
  }

  @override
  String pidImportNoteReplaced(int count) {
    return '$count 項覆蓋了現有定義';
  }

  @override
  String pidImportNoteDuplicatesInFile(int count) {
    return '$count 行與檔案內其他行重複已略過';
  }

  @override
  String get pidImportPickerFailed => '無法開啟檔案選擇器。';

  @override
  String get pidImportReadFailed => '讀取檔案失敗。';

  @override
  String get pidListSeparator => '、';

  @override
  String get pidManagerActiveOnly => '只顯示已啟用';

  @override
  String get pidManagerAdd => '新增';

  @override
  String get pidManagerArrangeDashboard => '排列儀表板';

  @override
  String pidManagerCounts(int active, int total) {
    return '已啟用 $active 項 · 共 $total 項可用';
  }

  @override
  String get pidManagerExportCsv => '匯出自訂 PID';

  @override
  String get pidManagerExportTorqueCsv => '匯出 Torque 相容 CSV';

  @override
  String get pidManagerExportHumanReport => '匯出人類可讀 PID 報表';

  @override
  String get pidManagerHeadline => 'PID 管理';

  @override
  String get pidManagerImportCsv => '匯入 CSV';

  @override
  String get pidManagerMoreActions => '更多';

  @override
  String get pidManagerNoMatchMessage => '換個關鍵字，或建立一個自訂 PID。';

  @override
  String get pidManagerNoMatchTitle => '沒有符合的 PID';

  @override
  String get pidManagerPowertrainBatteryCatalog => '大電池目錄';

  @override
  String get pidManagerSearchHint => '搜尋名稱或 PID 代碼…';

  @override
  String get pidPickCsvDialogTitle => '選擇 PID 定義 CSV';

  @override
  String get pidPillCustom => '自訂';

  @override
  String get pidPillUnsupported => '不支援';

  @override
  String get pidPreviewCannotEvaluate => '無法計算';

  @override
  String get pidPreviewResultLabel => '計算結果';

  @override
  String pidPreviewSubstituted(double value, String dependencies) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '預覽時以 $valueString 代入 $dependencies；實際數值會在連線後由該 PID 提供。';
  }

  @override
  String get pidPreviewTitle => '即時預覽';

  @override
  String get pidPriorityHigh => '高';

  @override
  String get pidPriorityLow => '低';

  @override
  String get pidPriorityMedium => '中';

  @override
  String get pidPriorityVeryLow => '極低';

  @override
  String get pidRowEdit => '編輯';

  @override
  String pidRowShowOnDashboard(String name) {
    return '在儀表板顯示 $name';
  }

  @override
  String pidRowStaleUnits(String units) {
    return '$units · 已過期';
  }

  @override
  String powertrainAuthorizationGranted(String profile) {
    return '已啟用 $profile 的電池訊號（本次連線）';
  }

  @override
  String powertrainAuthorizationRefused(String reason) {
    return '無法啟用：$reason';
  }

  @override
  String get powertrainCancel => '取消';

  @override
  String powertrainCatalogCounts(int profiles, int probeable) {
    return '$profiles 個車型 · $probeable 個可單次讀取';
  }

  @override
  String get powertrainCatalogLoadFailedBody => '完整性驗證沒有通過，因此沒有顯示或安裝任何車型資料。';

  @override
  String get powertrainCatalogLoadFailedTitle => '離線目錄無法載入';

  @override
  String get powertrainCatalogNotVerified => '目錄尚未通過驗證，無法安裝。';

  @override
  String get powertrainCatalogRevalidate => '重新驗證';

  @override
  String get powertrainCatalogScopeNote =>
      '目錄很廣，但「找到資料」不等於「已支援」。僅研究項目永遠沒有指令。Mode 22 實驗項目可安裝並輪詢，但每個數值都標為未驗證；Mode 21 實驗項目每次確認後只讀一次。';

  @override
  String get powertrainCatalogSearchHint => '搜尋品牌、車型、版本或市場…';

  @override
  String get powertrainCatalogTitle => '大電池車型目錄';

  @override
  String get powertrainChooseCommandNote => '每次只送一條，不掃描、不批次、不自動重試。';

  @override
  String get powertrainChooseCommandTitle => '選擇一條固定唯讀查詢';

  @override
  String get powertrainClose => '關閉';

  @override
  String get powertrainConfirmAccept => '就是這台車';

  @override
  String get powertrainConfirmBody =>
      '已安裝的車型訊號要先確認這台車就是該車型，本次連線才會開始讀取。確認只對這次連線有效。';

  @override
  String get powertrainConfirmButton => '確認車輛';

  @override
  String get powertrainConfirmDialogBody =>
      '確認後，這個車型的唯讀電池查詢會在本次連線內定期輪詢。接錯車型可能得到看似合理但錯誤的數字——不確定就取消。';

  @override
  String get powertrainConfirmDialogTitle => '確認連線中的車輛';

  @override
  String get powertrainConfirmTitle => '車輛電池訊號待確認';

  @override
  String get powertrainConnectFirst => '請先連線；實驗授權不會跨連線保留。';

  @override
  String get powertrainConnectionChanged => '連線已改變，請對新的連線重新確認車輛。';

  @override
  String get powertrainEnableLabInSettings => '請先到設定開啟「大電池證據實驗室」。';

  @override
  String get powertrainEvidencePhysicalVehicle => '專案實車';

  @override
  String get powertrainEvidenceSourceBacked => '來源資料';

  @override
  String get powertrainEvidenceSyntheticRig => '合成測試台';

  @override
  String get powertrainExperimentalDataDisclosure =>
      '這是來源作者標示的候選讀取，不是原廠或跨車款安全保證；ELM327 只負責轉送命令。原始指令與回覆會留在本機診斷紀錄，不會由此功能自動上傳；解碼值不會安裝成 PID 或加入儀表。取消不影響一般 OBD 功能。';

  @override
  String get powertrainExperimentalDialogTitle => '單次實驗唯讀確認';

  @override
  String get powertrainExperimentalIdentityAck => '我已核對來源已知的市場、車型與年式，並接受未證實欄位';

  @override
  String get powertrainExperimentalParkedAck => '車輛已安全停妥；我知道這只讀一次，數字仍可能不適用';

  @override
  String powertrainExperimentalWireLine(String responder, int bytes) {
    return '只接受 RX $responder，資料長度 $bytes bytes';
  }

  @override
  String get powertrainFieldListSeparator => '、';

  @override
  String get powertrainFieldMarket => '市場';

  @override
  String get powertrainFieldModel => '車型';

  @override
  String get powertrainFieldModelYear => '年式';

  @override
  String get powertrainFieldVariant => '版本';

  @override
  String get powertrainFilterAll => '全部';

  @override
  String get powertrainIdentityEvidenceExact => '直接證據';

  @override
  String get powertrainIdentityEvidenceNone => '無';

  @override
  String get powertrainIdentityEvidenceSourcePartial => '部分證據';

  @override
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed) {
    return '來源身分證據：$fields\n未證實欄位：$unconfirmed';
  }

  @override
  String get powertrainIdentityEvidenceUnknown => '未知';

  @override
  String get powertrainInstallButton => '安裝電池訊號';

  @override
  String get powertrainInstallConfirm => '安裝';

  @override
  String get powertrainInstallDialogTitle => '安裝車型電池訊號';

  @override
  String get powertrainInstallDisclosureCommunity =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。資料來自社群來源並經獨立比對，仍非原廠保證。';

  @override
  String get powertrainInstallDisclosureExperimental =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。這是實驗解碼，沒有獨立佐證要求，本車未驗證，仍非原廠保證。';

  @override
  String get powertrainInstallDisclosureReady =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。來源資料較完整，仍非原廠保證。';

  @override
  String get powertrainInstallDisclosureResearchOnly =>
      '安裝只是把唯讀電池 PID 加進 PID 管理。開始讀取前，每次連線都要在儀表板確認「這台車就是這個車型」。此列僅供研究，不應安裝。';

  @override
  String get powertrainInstallCatalogShaMissing =>
      '無法安裝：這份目錄快照沒有已驗證的 SHA-256，因此其中任何內容都不能信任。';

  @override
  String get powertrainInstallPersistFailed =>
      '無法安裝：已安裝設定檔清單無法寫入。請再試一次；PID 管理沒有新增任何項目。';

  @override
  String get powertrainInstallProfileNotInCatalog => '無法安裝：這個設定檔不在已驗證的目錄中。';

  @override
  String get powertrainInstallProfileNotInstallable =>
      '無法安裝：這個設定檔目前不能變成實際的 PID。';

  @override
  String get powertrainInstallYearOutOfRange => '無法安裝：該年式不在這個設定檔記載的年份範圍內。';

  @override
  String get powertrainInstallIdentityAck => '我的車輛符合上述市場、車型與年式';

  @override
  String get powertrainInstalledRemoveButton => '已安裝 · 移除訊號';

  @override
  String powertrainInstalledSignalsSnack(int count) {
    return '已安裝 $count 個訊號。到 PID 頁面加入儀表板；每次連線需確認車輛。';
  }

  @override
  String get powertrainNoMatchBody => '改用品牌、車型名稱，或切換其他動力型式。';

  @override
  String get powertrainNoMatchTitle => '沒有符合的車型';

  @override
  String get powertrainNotInstallableInThisRelease => '此版本不可安裝';

  @override
  String powertrainPrimarySource(String name, String license) {
    return '主要來源：$name（$license）';
  }

  @override
  String get powertrainProbeChecksPassed =>
      '已通過 responder、echo、exact length、公式與範圍檢查。';

  @override
  String get powertrainProbeConnectForOneShot => '連線後單次唯讀';

  @override
  String get powertrainProbeConnectToTryOnce => '連線後可先單次試讀';

  @override
  String get powertrainProbeDidNotFinish => '單次查詢沒有完成；沒有發布或保留數值。';

  @override
  String get powertrainProbeEnableLabFirst => '先在設定開啟實驗室';

  @override
  String get powertrainProbeInProgress => '單次查詢中…';

  @override
  String get powertrainProbeNoValuePublished => '沒有發布數值；結構或解碼錯誤會隔離到重新連線。';

  @override
  String get powertrainProbeOnceButton => '只讀這一次';

  @override
  String get powertrainProbePassedTitle => '單次查詢通過';

  @override
  String get powertrainProbePickOneRead => '選一條，唯讀一次';

  @override
  String get powertrainProbeReconnectFirst => '重新連線後再試';

  @override
  String get powertrainProbeRefusedTitle => '單次查詢已拒絕';

  @override
  String get powertrainProbeTryOnceFirst => '先試讀一次';

  @override
  String get powertrainProfileNotVerified => '設定檔不在已驗證目錄中';

  @override
  String get powertrainQuarantinedPill => '本次連線已隔離';

  @override
  String get powertrainRefusedCatalogHashInvalid =>
      '未授權：目錄的完整性雜湊無效，因此其中任何內容都不能讀取。';

  @override
  String get powertrainRefusedCommandNotInProfile =>
      '未授權：這個指令不屬於這份已驗證設定檔本身的指令。';

  @override
  String get powertrainRefusedLabClosed => '在這次讀取取得授權之前，大電池證據實驗室已被關閉。';

  @override
  String get powertrainRefusedProfileFailedValidation =>
      '未授權：這個設定檔沒有通過你所選車輛年份的目錄驗證。';

  @override
  String get powertrainRefusedProfileNotInCatalog => '未授權：這個設定檔不在已驗證的目錄中。';

  @override
  String get powertrainRefusedProfileNotProbeable => '未授權：這個設定檔不是可以單次實驗讀取的設定檔。';

  @override
  String get powertrainRefusedQuarantinedAfterRejectedRead =>
      '本次連線已隔離：先前一次單次讀取沒有通過結構檢查。請重新連線後再試。';

  @override
  String get powertrainRefusedNotConnectedOrNotInForeground =>
      '這次單次讀取沒有開始：目前沒有連線，或 App 不在前景。';

  @override
  String get powertrainRefusedNoLiveAuthorization =>
      '這次單次讀取沒有開始：目前沒有持有單次授權。授權不存在、已過期、冷卻中或已被隔離。';

  @override
  String get powertrainRefusedDiscardedAtLifecycleBoundary =>
      '單次讀取進行中，連線或前景狀態改變了，因此它的結果被丟棄而沒有顯示。沒有任何失敗，也沒有保留任何結果。';

  @override
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap) {
    return '本次連線已隔離：同一個指令已經嘗試 $attemptCap 次。請重新連線後再試。';
  }

  @override
  String get powertrainResearchOnlyNeverQueries => '僅研究，不會查詢';

  @override
  String get powertrainRestoreStorageErrorRetry => '還原先前安裝時發生儲存錯誤，已重新排程，請再試一次。';

  @override
  String powertrainSecondarySource(String name, String license) {
    return '獨立佐證：$name（$license）';
  }

  @override
  String powertrainSignalCount(int count) {
    return '$count 個訊號';
  }

  @override
  String powertrainSourceSha256(String hash) {
    return '來源檔 SHA-256：$hash…';
  }

  @override
  String get powertrainStatusCommunity => '社群資料 · 未驗證';

  @override
  String get powertrainStatusExperimental => '實驗 · 未驗證';

  @override
  String get powertrainStatusExperimentalProbeOnly => '實驗單次唯讀';

  @override
  String get powertrainStatusReady => '來源較完整';

  @override
  String get powertrainStatusResearchOnly => '僅研究';

  @override
  String powertrainUninstalledSignalsSnack(String name) {
    return '已移除 $name 的已安裝訊號。';
  }

  @override
  String powertrainVehicleYearFixed(int year) {
    return '車輛年式：$year';
  }

  @override
  String get powertrainVehicleYearLabel => '車輛年式';

  @override
  String get recommendedPurchaseDisclosure =>
      '這是維護者的推廣分潤連結；符合條件的購買可能產生佣金。不是轉接器認證或購買保證。賣場內容與硬體版本可能變更，購買前請核對完整型號與 NCC 號碼。你也可以自行搜尋其他通路。';

  @override
  String get recommendedPurchaseHeading => '推薦轉接器';

  @override
  String recommendedPurchaseModelLine(String model, String approval) {
    return '型號 $model · NCC $approval';
  }

  @override
  String recommendedPurchaseNoAdapterYet(String store) {
    return '還沒有轉接器？在$store看推薦款';
  }

  @override
  String recommendedPurchaseOpenFailed(String store) {
    return '無法開啟$store連結';
  }

  @override
  String get recommendedPurchaseShortDisclosureAction => '完整說明在設定';

  @override
  String get recommendedPurchaseShortDisclosureLead => '這是推廣分潤連結，不是轉接器認證。';

  @override
  String get recommendedPurchaseStoreShopee => '蝦皮';

  @override
  String recommendedPurchaseViewOnStore(String store) {
    return '在$store查看';
  }

  @override
  String get semanticsFieldSeparator => '，';

  @override
  String get settingsAdapterConcernsFooter =>
      '這些是轉接器對自己的描述對不起來，不是它讀錯了車。要確認數值，只能拿第二個獨立量測去對（見速查表）。';

  @override
  String get settingsAdapterNoContradictions =>
      '沒有發現自述矛盾。這只表示它對自己的描述前後一致 —— 既不代表它是原廠晶片，也不代表它回報的數值正確。版本號在仿製品上就是一段可以任意填的文字。';

  @override
  String get settingsAdapterNoVersion => '（未回報版本）';

  @override
  String get settingsAdapterSelfReportTitle => '轉接器自述';

  @override
  String get settingsBatteryLabDialogBody =>
      '這些是逆向工程來源的候選資料，不是原廠文件，也不是 Telltale 實車支援。即使是唯讀查詢也可能喚醒控制器；解碼後的數字可能看似合理但其實不適用。';

  @override
  String get settingsBatteryLabDialogTitle => '開啟大電池證據實驗室';

  @override
  String get settingsBatteryLabDisableNotSaved =>
      '本次執行已關閉大電池實驗功能，但無法儲存設定；下次啟動可能再顯示實驗入口，每條查詢仍需重新確認。';

  @override
  String get settingsBatteryLabEnableNotSaved => '無法儲存大電池實驗功能設定，功能維持關閉。';

  @override
  String get settingsBatteryLabEvidenceAck => '我知道來源資料與合成測試不能證明我的實車適用';

  @override
  String get settingsBatteryLabSwitchSubtitle =>
      '只顯示來源完整、受雜湊約束的單次唯讀查詢。不會自動安裝 PID、輪詢、加入儀表或把研究資料當成支援。';

  @override
  String get settingsBatteryLabSwitchTitle => '大電池證據實驗室（實驗）';

  @override
  String get settingsBatteryLabUnlockReadOnly => '只解鎖單次唯讀查詢';

  @override
  String get settingsBatteryLabWireAck =>
      '我知道只會解鎖目錄內固定 Mode 21/22 的單次查詢；不會解鎖掃描、診斷 session、安全存取、寫入或控制';

  @override
  String get settingsCancel => '取消';

  @override
  String get settingsCatalogChoose => '從官方目錄選擇';

  @override
  String get settingsCatalogCorrupt => '官方離線目錄損壞或無法載入，沒有套用任何資料。';

  @override
  String get settingsCatalogNothingApplicable =>
      '這筆官方配置沒有可安全套用到目前公式的欄位，原設定保持不變。';

  @override
  String get settingsCatalogScope =>
      '官方目錄：美國 EPA、臺灣經濟部能源署、加拿大 NRCan。各快照只代表該市場，不是全球所有品牌或年式。';

  @override
  String get settingsCatalogVerifying => '驗證離線目錄中…';

  @override
  String get settingsCatalogChooseMarket => '選擇要瀏覽的官方目錄';

  @override
  String get settingsCatalogMarketTw => '臺灣（經濟部能源署）';

  @override
  String get settingsCatalogMarketUs => '美國（EPA）';

  @override
  String get settingsTwCertificationYear => '核發年份';

  @override
  String get settingsTwMake => '臺灣廠牌';

  @override
  String settingsTwPickerScope(int firstYear, int lastYear) {
    return '僅含 $firstYear–$lastYear 的臺灣核發列。這個年份是能源署核發西元年，不是美國 model year。名稱相同也不等於 EPA 配置。';
  }

  @override
  String get settingsTwPickerTitle => '臺灣官方車輛目錄';

  @override
  String get settingsTwReferenceMassNotCurb => '參考車重不是 curb mass，不會套用。';

  @override
  String settingsTwWillApplyOnly(String fields) {
    return '只會套用：$fields。參考車重、VE、Cd、正面面積、Crr 與傳動效率仍保持未解析。';
  }

  @override
  String get settingsClose => '關閉';

  @override
  String get settingsConnectionSection => '連線';

  @override
  String get settingsDiagnosticsSection => '診斷紀錄';

  @override
  String get settingsDisconnect => '中斷連線';

  @override
  String settingsDrivetrainEfficiency(int percent) {
    return '傳動效率 $percent %';
  }

  @override
  String settingsEpaApplyFields(int count) {
    return '套用 $count 個官方欄位';
  }

  @override
  String get settingsEpaChooseExact => '選擇一個精確配置';

  @override
  String get settingsEpaCloseNoFields => '關閉（沒有可套用欄位）';

  @override
  String settingsEpaConfiguration(int epaId) {
    return 'EPA 配置 $epaId';
  }

  @override
  String settingsEpaCylinders(int count) {
    return '$count 缸';
  }

  @override
  String get settingsEpaDriveUnknown => '驅動未知';

  @override
  String get settingsEpaFuelUnknown => '燃料未知';

  @override
  String get settingsEpaMake => '廠牌（EPA make）';

  @override
  String get settingsEpaModel => '車型';

  @override
  String get settingsEpaNoConfigurations => '這個車型沒有可用配置';

  @override
  String get settingsEpaNoSafeFields => '此配置沒有能安全套用到目前公式的欄位；不會猜測。';

  @override
  String get settingsEpaPickInOrder => '依序選擇年式、品牌與車型';

  @override
  String settingsEpaPickerScope(int firstYear, int lastYear) {
    return '僅限美國市場 $firstYear–$lastYear 的快照配置。選到同名車系仍要以年式、變速箱、燃料與 EPA ID 消歧。';
  }

  @override
  String get settingsEpaPickerTitle => '美國 EPA 官方車型目錄';

  @override
  String settingsEpaWillApplyOnly(String fields) {
    return '只會套用：$fields。車重、VE、Cd、正面面積、Crr 與傳動效率仍保持未解析。';
  }

  @override
  String get settingsEpaYear => '年式';

  @override
  String get settingsExperimentalSection => '實驗功能';

  @override
  String get settingsFieldDisplacement => '排氣量';

  @override
  String get settingsFieldDragCoefficient => '風阻係數 Cd';

  @override
  String get settingsFieldDrivetrain => '驅動方式';

  @override
  String get settingsFieldFrontalArea => '正面投影面積';

  @override
  String get settingsFieldFuel => '燃料';

  @override
  String get settingsFieldMass => '車重';

  @override
  String get settingsFieldMassWithDriver => '車重（含駕駛）';

  @override
  String get settingsFieldRollingResistance => '滾動阻力係數 Crr';

  @override
  String get settingsFieldVolumetricEfficiency => '容積效率 VE';

  @override
  String settingsFuelAfrAndDensity(double afr, int density) {
    return '空燃比 $afr · 密度 $density g/L';
  }

  @override
  String get settingsFuelAndDrivetrainSection => '燃料與驅動';

  @override
  String get settingsFuelTypeLabel => '燃料種類';

  @override
  String get settingsGaugeSkinBody =>
      '不只是換顏色 —— 每一種的刻度盤形狀、指針、動態都不一樣。深色與淺色底下都可以用。';

  @override
  String get settingsGaugeSkinTitle => '儀表樣式';

  @override
  String get settingsGoToConnect => '前往連線';

  @override
  String get settingsHeadline => '設定';

  @override
  String get settingsLicenseLegalese => '大電池資料的來源、轉換方式與重用條款都隨本 App 一併附上。';

  @override
  String get settingsListSeparator => '、';

  @override
  String get settingsManualCommandBody =>
      '直接送一條指令給轉接器，例如 ATI、ATDPN、0100。會排在一般輪詢的同一條佇列上，不會插隊。';

  @override
  String get settingsManualCommandFieldLabel => '指令';

  @override
  String get settingsManualCommandNoContent => '（沒有回應內容）';

  @override
  String get settingsManualCommandSend => '送出';

  @override
  String get settingsManualCommandTitle => '手動指令';

  @override
  String get settingsNotConnected => '未連線';

  @override
  String get settingsOpenSourceLicenses => '開放原始碼與資料授權';

  @override
  String get settingsProfileConfirmAfterConnect => '連線後確認此車資料';

  @override
  String get settingsProfileConfirmButton => '確認本次連線車輛資料';

  @override
  String get settingsProfileConfirmedButton => '本次連線資料已確認';

  @override
  String get settingsProfileConfirmedDetail => '已確認本次連線的設定。修改任一項或重新連線後都要再確認。';

  @override
  String get settingsProfileEstimatesIntro =>
      '馬力、扭力與油耗都是由這些參數推算出來的，填得越接近實車，推算值才越有意義。';

  @override
  String get settingsProfileNameProvesNothing =>
      '品牌名稱或 VIN 本身都不能證明重量、風阻、VE 與傳動效率。';

  @override
  String get settingsProfileUnconfirmedConnectedDetail =>
      '本次連線尚未確認。仍可讀取 OBD 實測資料，但不顯示依車重、VE 與風阻推算的數值。';

  @override
  String get settingsProfileUnconfirmedDisconnectedDetail =>
      '先連上目前這台車再確認。每次重新連線都會自動失效，避免把上一台車的設定套到下一台。';

  @override
  String get settingsProvenanceNoneExact =>
      '目前沒有欄位已精確解析到這次車輛；通用值、手動值或舊來源值仍須確認。';

  @override
  String settingsProvenanceOnlyExact(String fields) {
    return '目前只有$fields有官方精確來源；其他欄位仍須逐項確認。';
  }

  @override
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  ) {
    return '來源：官方／原廠 $official / $total 欄 · 手動 $user / $total 欄 · 通用 $generic / $total 欄 · 科學模型 $scientific / $total 欄';
  }

  @override
  String settingsProvenancePublishers(String publishers) {
    return '來源：$publishers';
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
    return '解析：官方精確 $exact / $total 欄 · 本次確認 $sessionConfirmed / $total 欄 · 未解析 $unresolved / $total 欄 · 歧義 $ambiguous / $total 欄 · 衝突 $conflict / $total 欄';
  }

  @override
  String get settingsStandardsFooter =>
      '本 App 的 OBD2 實作依據 SAE J1979 與 ELM327 datasheet 等公開標準；每一條影響硬體行為的公式與 AT 指令都經過交叉驗證，結果記錄於 docs/protocol-deviations.zh-TW.md。本 App 與 Torque / Torque Pro 無關聯。';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '淺色';

  @override
  String get settingsThemeSystem => '跟隨系統';

  @override
  String get settingsVehicleProfileSection => '車輛設定檔';

  @override
  String get settingsVinConflict => 'VIN 衝突';

  @override
  String get settingsVinConflictDetail => '不同控制器回報不同 VIN，無法確認車輛身分；所有候選都已丟棄。';

  @override
  String get settingsVinNotRead => 'VIN 尚未讀取';

  @override
  String get settingsVinNotReadConnectedDetail =>
      '可向目前車輛讀取 Mode 09 VIN；身分狀態只保留在這次連線中。原始診斷紀錄仍可能包含 VIN。';

  @override
  String get settingsVinNotReadDisconnectedDetail =>
      '連線後可讀取目前車輛自報的 VIN；身分狀態不會帶到下一次連線。原始診斷紀錄仍可能包含 VIN。';

  @override
  String get settingsVinRead => '讀取 VIN';

  @override
  String get settingsVinReading => '讀取中…';

  @override
  String get settingsVinReportedDetail =>
      'VIN 是車輛自報身分，不代表車型規格已驗證。身分狀態不跨連線；診斷紀錄仍可能包含 VIN。';

  @override
  String get settingsVinSimulatorReported => '模擬器回報 VIN';

  @override
  String get settingsVinUnavailable => 'VIN 無法取得';

  @override
  String get settingsVinUnavailableDetail => '可能是車輛未提供、回覆不完整或這次連線沒有讀到；不會猜測或補字。';

  @override
  String get settingsVinVehicleReported => '車輛回報 VIN';

  @override
  String get startupCannotComplete => '目前無法完成啟動檢查';

  @override
  String get startupChecking => '正在檢查本機分享暫存與遙測紀錄';

  @override
  String get startupRestartHint =>
      '本機分享暫存或遙測紀錄的狀態無法確認。為避免覆寫、刪除或分享錯誤檔案，請完全關閉後重新開啟 Telltale。';

  @override
  String get startupRestartRequired => '需要重新啟動才能安全繼續';

  @override
  String get startupRetry => '重試';

  @override
  String get startupRetryHint =>
      '請讓 Telltale 保持在前景，並在其他檔案作業完成後重試。啟動完成前不會開放紀錄、回放、匯出或刪除。';

  @override
  String get telemetryArtifactRestartRequired =>
      '本機檔案作業狀態無法確認；請完全關閉並重新啟動 App 後再操作';

  @override
  String get telemetryBlockedByRecorder => '請先停止並儲存';

  @override
  String get telemetryCancel => '取消';

  @override
  String get telemetryDamagedCollision => '同一識別碼同時存在完成與未完成檔，未選擇任何一份';

  @override
  String get telemetryDamagedCorrupt => '紀錄損壞，無法安全讀取';

  @override
  String telemetryDamagedFileTime(String time) {
    return '檔案時間 $time';
  }

  @override
  String get telemetryDelete => '刪除';

  @override
  String telemetryDeleteDamagedBody(String id, String time) {
    return '將刪除 $id（檔案時間 $time）。刪除後無法復原。';
  }

  @override
  String get telemetryDeleteDamagedTitle => '刪除損壞紀錄？';

  @override
  String get telemetryDeleteDamagedTooltip => '刪除損壞紀錄';

  @override
  String telemetryDeleteFailed(String reason) {
    return '刪除未完成：$reason';
  }

  @override
  String get telemetryDeleteNeedsConfirmation => '請先確認這個刪除操作';

  @override
  String telemetryDeleteSessionBody(String time) {
    return '將刪除 $time 的紀錄。此操作無法復原。';
  }

  @override
  String get telemetryDeleteSessionTitle => '刪除本機紀錄？';

  @override
  String get telemetryDemoData => '內建模擬資料';

  @override
  String get telemetryDismissNotice => '關閉提示';

  @override
  String get telemetryEndedByBackground => 'App 進入背景後已停止';

  @override
  String get telemetryEndedByConfigurationChanged => 'PID 設定已變更';

  @override
  String get telemetryEndedByDisconnect => '連線中斷後已停止';

  @override
  String telemetryEndedByDurationLimit(int minutes) {
    return '已達 $minutes 分鐘上限';
  }

  @override
  String get telemetryEndedByLibrarySizeLimit => '本機紀錄空間已滿';

  @override
  String get telemetryEndedByRecoveredAfterInterruption => '上次中斷後已復原';

  @override
  String get telemetryEndedBySessionReplacement => '連線工作階段已更換';

  @override
  String get telemetryEndedBySessionSizeLimit => '已達單筆紀錄容量上限';

  @override
  String get telemetryEndedByStorageBackpressure => '儲存速度不足';

  @override
  String get telemetryEndedByStorageFailure => '儲存失敗';

  @override
  String get telemetryEndedByUser => '已手動停止';

  @override
  String get telemetryExport => '匯出';

  @override
  String get telemetryExportCsv => '匯出 CSV';

  @override
  String telemetryExportFailed(String reason) {
    return '匯出未完成：$reason';
  }

  @override
  String get telemetryExportJson => '匯出 JSON';

  @override
  String get telemetryExportSheetTitle => '匯出本機紀錄';

  @override
  String telemetryGapCount(int count) {
    return '$count 個缺口';
  }

  @override
  String telemetryHistoryEntrySubtitle(int count) {
    return '已儲存 $count 組，可離線回放與匯出';
  }

  @override
  String telemetryLibraryBytes(String used, int limit) {
    return '$used/$limit MiB';
  }

  @override
  String telemetryLibraryGroupCount(int groups, int limit) {
    return '$groups/$limit 組';
  }

  @override
  String telemetryLibraryOmitted(int count) {
    return '另有 $count 組未顯示';
  }

  @override
  String telemetryLibraryQuotaSemantics(
    int groups,
    int groupLimit,
    String used,
    int byteLimit,
  ) {
    return '本機儲存 $groups / $groupLimit 組，$used / $byteLimit MiB';
  }

  @override
  String get telemetryNotConnected => '目前未連線';

  @override
  String get telemetryOfflineSampledReplay => '離線抽樣回放';

  @override
  String get telemetryOpenHistory => '查看本機紀錄';

  @override
  String get telemetryPause => '暫停';

  @override
  String get telemetryPendingOwnerRecovery =>
      '作業仍由目前程序持有；若持續停在此狀態，請完全關閉並重新啟動 App';

  @override
  String telemetryPhraseJoin(String first, String second) {
    return '$first，$second';
  }

  @override
  String get telemetryPlay => '播放';

  @override
  String telemetryRecorderDisclosure(int laneLimit, int activeCount) {
    return '只紀錄已啟用的 OBD 訊號，不含位置、VIN 或帳號資料。趨勢圖最多顯示 $laneLimit 項，錄製會保留全部 $activeCount 項已啟用訊號，並自動加上估算馬力與估算油耗（含車輛假設）。';
  }

  @override
  String get telemetryRecorderPhaseAwaitingValues => '準備錄製';

  @override
  String get telemetryRecorderPhaseCompleted => '紀錄已儲存';

  @override
  String get telemetryRecorderPhaseFailed => '紀錄儲存失敗';

  @override
  String get telemetryRecorderPhaseFinalizing => '正在儲存紀錄';

  @override
  String get telemetryRecorderPhaseIdle => '前景本機紀錄';

  @override
  String get telemetryRecorderPhasePreparing => '正在準備錄製';

  @override
  String get telemetryRecorderPhaseRecording => '紀錄中';

  @override
  String telemetryRecorderStripRecording(String duration) {
    return '錄製中 $duration';
  }

  @override
  String telemetryRecoveryCleaned(int count) {
    return '$count 組沒有有效值的未完成檔已清理';
  }

  @override
  String telemetryRecoveryDamaged(int count) {
    return '$count 組損壞或衝突檔未自動修改';
  }

  @override
  String get telemetryRecoveryDamagedNote => '損壞內容不會用於回放或匯出，只能在安全狀態下手動刪除。';

  @override
  String telemetryRecoveryInstalled(int count) {
    return '$count 組中斷紀錄已完成安全封存';
  }

  @override
  String get telemetryRecoveryTitle => '啟動紀錄檢查已完成';

  @override
  String get telemetryReload => '重新載入';

  @override
  String telemetryReplayBreakCount(int count) {
    return '$count 個中斷';
  }

  @override
  String get telemetryReplayLoadFailed => '無法載入紀錄';

  @override
  String telemetryReplayPositionSemantics(int percent) {
    return '回放位置 $percent%';
  }

  @override
  String telemetryReplaySampleCount(int count) {
    return '$count 個抽樣節點';
  }

  @override
  String get telemetryReplayTitle => '紀錄回放';

  @override
  String get telemetryReplayUnreadable => '紀錄損壞或無法讀取';

  @override
  String get telemetryRestartToRepairSave => '儲存作業未完成；請重新啟動 App 以修復紀錄';

  @override
  String get telemetryRestartToRepairStartup => '啟動清理未完成；請重新啟動 App 以修復紀錄';

  @override
  String get telemetryReturnToTrends => '返回趨勢';

  @override
  String get telemetryRigData => '測試馬具資料';

  @override
  String telemetrySentenceJoin(String first, String second) {
    return '$first。$second';
  }

  @override
  String get telemetrySessionsDamaged => '損壞的紀錄檔';

  @override
  String get telemetrySessionsEmpty => '還沒有本機紀錄\n連線後開始錄製';

  @override
  String get telemetrySessionsLoadFailed => '無法載入，請重試';

  @override
  String get telemetrySessionsReplayable => '可回放的紀錄';

  @override
  String get telemetrySessionsTitle => '本機紀錄';

  @override
  String telemetrySignalCount(int count) {
    return '$count 項訊號';
  }

  @override
  String get telemetryStartBusy => '另一個紀錄或檔案作業尚未完成';

  @override
  String get telemetryStartCannotCreateFile => '無法建立紀錄檔';

  @override
  String get telemetryStartInvalidConfiguration => 'PID 設定無法安全紀錄，請檢查定義';

  @override
  String get telemetryStartInvalidatedBackground => 'App 已進入背景，未開始紀錄';

  @override
  String get telemetryStartInvalidatedDisconnect => '連線已中斷，未開始紀錄';

  @override
  String get telemetryStartInvalidatedSessionReplacement => '連線工作階段已更換，未開始紀錄';

  @override
  String get telemetryStartLibraryByteLimit => '本機紀錄空間不足，請先匯出或刪除';

  @override
  String telemetryStartLibraryGroupLimit(int limit) {
    return '本機紀錄已達 $limit 組上限，請先匯出或刪除';
  }

  @override
  String get telemetryStartMoving => '請停車後操作';

  @override
  String get telemetryStartNeedsActivePid => '請先啟用至少一項 PID';

  @override
  String get telemetryStartNeedsConnection => '請先連線再開始紀錄';

  @override
  String get telemetryStartNeedsForeground => '請回到 App 前景再開始紀錄';

  @override
  String get telemetryStartRecording => '已開始紀錄';

  @override
  String get telemetryStartRecordingButton => '開始紀錄';

  @override
  String get telemetryStartSpeedUnknown => '無法確認車輛已停止；請先中斷連線';

  @override
  String get telemetryStartTooManyPids => '錄製需保留估算馬力與估算油耗欄位，請先停用 PID';

  @override
  String get telemetryStarting => '正在開始';

  @override
  String get telemetryStatusBusError => '匯流排錯誤';

  @override
  String telemetryStatusCount(int count) {
    return '$count 個狀態';
  }

  @override
  String get telemetryStatusFormulaError => '公式錯誤';

  @override
  String get telemetryStatusHeaderMismatch => '標頭不符目前匯流排';

  @override
  String get telemetryStatusNoAnswer => '無回應，稍後重試';

  @override
  String get telemetryStatusStale => '資料已過期';

  @override
  String get telemetryStatusUnsafeServiceRefusal => '此服務不是唯讀查詢，已停止發送';

  @override
  String get telemetryStatusUnsupported => '目前引擎控制器已確認不支援';

  @override
  String get telemetryStopAndSave => '停止並儲存';

  @override
  String telemetryValueCount(int count) {
    return '$count 筆有效值';
  }

  @override
  String get transcriptDelete => '刪除';

  @override
  String get transcriptDeleteBusy => '另一個檔案作業尚未完成。';

  @override
  String get transcriptDeleteFailed => '無法刪除上一次連線的紀錄。';

  @override
  String get transcriptDeleteRefusedBySafety => '目前車速或連線狀態不允許刪除紀錄。';

  @override
  String get transcriptExport => '匯出';

  @override
  String get transcriptExportButton => '匯出紀錄';

  @override
  String get transcriptExportExplanation =>
      '這次連線會保留開頭握手與最新的原始往返資料；長時間連線若省略中段，檔案會明確標出。在車上遇到讀不到、判斷不出來的情況時，把紀錄匯出帶回來，比畫面上的一句訊息有用得多。';

  @override
  String transcriptExportFailed(String error) {
    return '匯出失敗：$error';
  }

  @override
  String get transcriptExportWithHex => '含十六進位';

  @override
  String get transcriptNothingToExport => '沒有可匯出的紀錄。';

  @override
  String transcriptRecoveredBody(String timestamp, String size) {
    return '$timestamp 留下的，$size。App 被系統關掉或手機沒電時，紀錄還是留下來了。';
  }

  @override
  String get transcriptRecoveredChanged => '上一次連線的紀錄已更新，請再確認。';

  @override
  String get transcriptRecoveredTitle => '上一次連線的紀錄';

  @override
  String transcriptSizeBytes(int bytes) {
    return '$bytes 位元組';
  }

  @override
  String get trendAxisNow => '現在';

  @override
  String get trendChooseSignals => '選擇訊號';

  @override
  String get trendLiveData => '即時資料';

  @override
  String get trendNoSignalsBody => '先到 PID 頁面啟用想要監看的訊號。';

  @override
  String get trendNoSignalsTitle => '沒有可用的趨勢訊號';

  @override
  String get trendNoUnits => '無單位';

  @override
  String trendPickSignalsBody(int limit) {
    return '最多可以比較 $limit 項訊號，不會改變已啟用的 PID 輪詢。';
  }

  @override
  String get trendPickSignalsTitle => '選擇趨勢訊號';

  @override
  String trendRemoveSignal(String name) {
    return '移除 $name';
  }

  @override
  String get trendSelectionSaveFailed => '無法儲存趨勢顯示選擇';

  @override
  String trendSheetBody(int limit) {
    return '最多選擇 $limit 項。這只會改變圖表，不會改變 PID 輪詢或正在進行的紀錄。';
  }

  @override
  String trendSheetDone(int selected, int limit) {
    return '完成 · $selected/$limit';
  }

  @override
  String get trendSignalNoLongerActive => '其中一項訊號已不在 PID 監看清單';

  @override
  String get trendSignalsHeading => '趨勢訊號';

  @override
  String trendTooManySelected(int limit) {
    return '最多選擇 $limit 項';
  }

  @override
  String trendWindowSemantics(int seconds) {
    return '顯示最近 $seconds 秒趨勢';
  }

  @override
  String get wearBack => '返回';

  @override
  String get wearBatteryVoltageLabel => '電瓶';

  @override
  String get wearBleAdapters => 'BLE 轉接器';

  @override
  String get wearCancel => '取消';

  @override
  String get wearConfirmVehicle => '確認車輛';

  @override
  String get wearConfirmVehicleAccept => '就是這台車';

  @override
  String get wearConfirmVehicleBody =>
      '確認後，這個車型的唯讀電池查詢會在本次連線內定期輪詢。接錯車型可能得到看似合理但錯誤的數字——不確定就取消。';

  @override
  String wearConnectFailed(String adapter) {
    return '連線失敗：$adapter';
  }

  @override
  String get wearConnecting => '連線中…';

  @override
  String get wearDemoSimulator => 'Demo 模擬器';

  @override
  String get wearDisconnect => '中斷';

  @override
  String get wearDisconnectQuestion => '中斷連線？';

  @override
  String get wearNoDevicesFound => '沒有找到裝置';

  @override
  String get wearPermissionBluetooth => '藍牙';

  @override
  String get wearPermissionLocation => '位置';

  @override
  String get wearScanAgain => '重新掃描';

  @override
  String get wearScanFailed => '掃描失敗，請再試一次';

  @override
  String wearScanPermissionNeeded(String permission) {
    return '需要$permission權限才能掃描';
  }

  @override
  String wearScanPermissionPermanentlyDenied(String permission) {
    return '$permission權限已被永久拒絕，請到系統設定開啟後再試';
  }

  @override
  String get wearScanning => '掃描中…';

  @override
  String get telemetryRecorderNotRecording => '未錄製';

  @override
  String get dtcKindStored => '已儲存';

  @override
  String get dtcKindPending => '待確認';

  @override
  String get dtcKindPermanent => '永久';

  @override
  String get dtcKindStoredExplanation => '已確認的故障，儀表板故障燈通常亮起';

  @override
  String get dtcKindPendingExplanation => '偵測到一次，尚未達到確認門檻';

  @override
  String get dtcKindPermanentExplanation => '無法用診斷儀清除，需修復後由 ECU 自行確認';

  @override
  String get dtcSystemPowertrain => '動力系統';

  @override
  String get dtcSystemChassis => '底盤';

  @override
  String get dtcSystemBody => '車身';

  @override
  String get dtcSystemNetwork => '網路';

  @override
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions =>
      '燃油與空氣計量、輔助排放控制';

  @override
  String get dtcSubsystemFuelAirMetering => '燃油與空氣計量';

  @override
  String get dtcSubsystemFuelAirMeteringInjectorCircuit => '燃油與空氣計量（噴油嘴迴路）';

  @override
  String get dtcSubsystemIgnitionOrMisfire => '點火系統或失火';

  @override
  String get dtcSubsystemAuxiliaryEmissionControls => '輔助排放控制';

  @override
  String get dtcSubsystemSpeedAndIdleControl => '車速控制與怠速系統';

  @override
  String get dtcSubsystemComputerOutputCircuit => '電腦輸出迴路';

  @override
  String get dtcSubsystemTransmission => '變速箱';

  @override
  String get dtcSubsystemControlModuleSignals => '控制模組輸入／輸出訊號';

  @override
  String get dtcDescriptionB0001 => '駕駛座安全氣囊裝置故障';

  @override
  String get dtcDescriptionP0011 => '「A」凸輪軸正時過前或系統效能異常（Bank 1）';

  @override
  String get dtcDescriptionP0014 => '「B」凸輪軸正時過前或系統效能異常（Bank 1）';

  @override
  String get dtcDescriptionP0016 => '曲軸與凸輪軸位置訊號不同步（Bank 1 感知器 A）';

  @override
  String get dtcDescriptionP0087 => '燃油軌／系統壓力過低';

  @override
  String get dtcDescriptionP0088 => '燃油軌／系統壓力過高';

  @override
  String get dtcDescriptionP0100 => '空氣流量感知器 (MAF) 電路故障';

  @override
  String get dtcDescriptionP0101 => '空氣流量感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0102 => '空氣流量感知器電路輸入過低';

  @override
  String get dtcDescriptionP0103 => '空氣流量感知器電路輸入過高';

  @override
  String get dtcDescriptionP0105 => '進氣歧管絕對壓力／大氣壓力感知器電路故障';

  @override
  String get dtcDescriptionP0106 => '進氣歧管絕對壓力感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0107 => '進氣歧管絕對壓力感知器電路輸入過低';

  @override
  String get dtcDescriptionP0108 => '進氣歧管絕對壓力感知器電路輸入過高';

  @override
  String get dtcDescriptionP0110 => '進氣溫度感知器電路故障';

  @override
  String get dtcDescriptionP0111 => '進氣溫度感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0112 => '進氣溫度感知器電路輸入過低';

  @override
  String get dtcDescriptionP0113 => '進氣溫度感知器電路輸入過高';

  @override
  String get dtcDescriptionP0115 => '冷卻液溫度感知器電路故障';

  @override
  String get dtcDescriptionP0116 => '冷卻液溫度感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0117 => '冷卻液溫度感知器電路輸入過低';

  @override
  String get dtcDescriptionP0118 => '冷卻液溫度感知器電路輸入過高';

  @override
  String get dtcDescriptionP0120 => '節氣門位置感知器電路故障';

  @override
  String get dtcDescriptionP0121 => '節氣門位置感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0122 => '節氣門位置感知器電路輸入過低';

  @override
  String get dtcDescriptionP0123 => '節氣門位置感知器電路輸入過高';

  @override
  String get dtcDescriptionP0125 => '冷卻液溫度不足以進入閉迴路燃油控制';

  @override
  String get dtcDescriptionP0128 => '冷卻液溫度低於節溫器調節溫度';

  @override
  String get dtcDescriptionP0130 => '含氧感知器電路故障 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0131 => '含氧感知器電路電壓過低 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0132 => '含氧感知器電路電壓過高 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0133 => '含氧感知器反應過慢 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0134 => '含氧感知器無活性訊號 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0135 => '含氧感知器加熱器電路故障 (Bank 1 Sensor 1)';

  @override
  String get dtcDescriptionP0136 => '含氧感知器電路故障 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0137 => '含氧感知器電路電壓過低 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0138 => '含氧感知器電路電壓過高 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0140 => '含氧感知器無活性訊號 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0141 => '含氧感知器加熱器電路故障 (Bank 1 Sensor 2)';

  @override
  String get dtcDescriptionP0150 => '含氧感知器電路故障 (Bank 2 Sensor 1)';

  @override
  String get dtcDescriptionP0155 => '含氧感知器加熱器電路故障 (Bank 2 Sensor 1)';

  @override
  String get dtcDescriptionP0156 => '含氧感知器電路故障 (Bank 2 Sensor 2)';

  @override
  String get dtcDescriptionP0161 => '含氧感知器加熱器電路故障 (Bank 2 Sensor 2)';

  @override
  String get dtcDescriptionP0170 => '燃油修正異常 (Bank 1)';

  @override
  String get dtcDescriptionP0171 => '混合比過稀 (Bank 1)';

  @override
  String get dtcDescriptionP0172 => '混合比過濃 (Bank 1)';

  @override
  String get dtcDescriptionP0173 => '燃油修正異常 (Bank 2)';

  @override
  String get dtcDescriptionP0174 => '混合比過稀 (Bank 2)';

  @override
  String get dtcDescriptionP0175 => '混合比過濃 (Bank 2)';

  @override
  String get dtcDescriptionP0190 => '燃油軌壓力感知器電路故障';

  @override
  String get dtcDescriptionP0201 => '噴油嘴電路故障／開路 — 第 1 缸';

  @override
  String get dtcDescriptionP0202 => '噴油嘴電路故障／開路 — 第 2 缸';

  @override
  String get dtcDescriptionP0203 => '噴油嘴電路故障／開路 — 第 3 缸';

  @override
  String get dtcDescriptionP0204 => '噴油嘴電路故障／開路 — 第 4 缸';

  @override
  String get dtcDescriptionP0217 => '引擎過熱';

  @override
  String get dtcDescriptionP0221 => '節氣門／油門踏板位置感知器 B 範圍或效能異常';

  @override
  String get dtcDescriptionP0222 => '節氣門／油門踏板位置感知器 B 電路輸入過低';

  @override
  String get dtcDescriptionP0223 => '節氣門／油門踏板位置感知器 B 電路輸入過高';

  @override
  String get dtcDescriptionP0234 => '渦輪／機械增壓過壓';

  @override
  String get dtcDescriptionP0299 => '渦輪／機械增壓「A」增壓不足';

  @override
  String get dtcDescriptionP0300 => '偵測到隨機/多缸失火';

  @override
  String get dtcDescriptionP0301 => '第 1 缸失火';

  @override
  String get dtcDescriptionP0302 => '第 2 缸失火';

  @override
  String get dtcDescriptionP0303 => '第 3 缸失火';

  @override
  String get dtcDescriptionP0304 => '第 4 缸失火';

  @override
  String get dtcDescriptionP0305 => '第 5 缸失火';

  @override
  String get dtcDescriptionP0306 => '第 6 缸失火';

  @override
  String get dtcDescriptionP0307 => '第 7 缸失火';

  @override
  String get dtcDescriptionP0308 => '第 8 缸失火';

  @override
  String get dtcDescriptionP0316 => '起動後隨即偵測到失火';

  @override
  String get dtcDescriptionP0325 => '爆震感知器電路故障 (Bank 1)';

  @override
  String get dtcDescriptionP0326 => '爆震感知器範圍/效能異常 (Bank 1)';

  @override
  String get dtcDescriptionP0327 => '爆震感知器電路輸入過低 (Bank 1)';

  @override
  String get dtcDescriptionP0328 => '爆震感知器電路輸入過高 (Bank 1)';

  @override
  String get dtcDescriptionP0330 => '爆震感知器電路故障 (Bank 2)';

  @override
  String get dtcDescriptionP0335 => '曲軸位置感知器電路故障';

  @override
  String get dtcDescriptionP0336 => '曲軸位置感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0340 => '凸輪軸位置感知器電路故障';

  @override
  String get dtcDescriptionP0341 => '凸輪軸位置感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0351 => '點火線圈 A 一次/二次電路故障';

  @override
  String get dtcDescriptionP0352 => '點火線圈 B 一次/二次電路故障';

  @override
  String get dtcDescriptionP0353 => '點火線圈 C 一次/二次電路故障';

  @override
  String get dtcDescriptionP0354 => '點火線圈 D 一次/二次電路故障';

  @override
  String get dtcDescriptionP0355 => '點火線圈 E 一次/二次電路故障';

  @override
  String get dtcDescriptionP0356 => '點火線圈 F 一次/二次電路故障';

  @override
  String get dtcDescriptionP0400 => '廢氣再循環 (EGR) 流量故障';

  @override
  String get dtcDescriptionP0401 => '廢氣再循環 (EGR) 流量不足';

  @override
  String get dtcDescriptionP0402 => '廢氣再循環 (EGR) 流量過大';

  @override
  String get dtcDescriptionP0403 => '廢氣再循環 (EGR) 控制電路故障';

  @override
  String get dtcDescriptionP0404 => '廢氣再循環 (EGR) 控制電路範圍/效能異常';

  @override
  String get dtcDescriptionP0410 => '二次空氣噴射系統故障';

  @override
  String get dtcDescriptionP0411 => '二次空氣噴射系統流量不正確';

  @override
  String get dtcDescriptionP0412 => '二次空氣噴射切換閥 A 電路故障';

  @override
  String get dtcDescriptionP0420 => '觸媒轉換器效率低於門檻 (Bank 1)';

  @override
  String get dtcDescriptionP0430 => '觸媒轉換器效率低於門檻 (Bank 2)';

  @override
  String get dtcDescriptionP0440 => '蒸發排放控制系統故障';

  @override
  String get dtcDescriptionP0441 => '蒸發排放系統清除流量不正確';

  @override
  String get dtcDescriptionP0442 => '蒸發排放系統偵測到小漏氣';

  @override
  String get dtcDescriptionP0443 => '蒸發排放清除閥控制電路故障';

  @override
  String get dtcDescriptionP0446 => '蒸發排放通風控制電路故障';

  @override
  String get dtcDescriptionP0447 => '蒸發排放通風控制電路開路';

  @override
  String get dtcDescriptionP0449 => '蒸發排放通風閥/電磁閥電路故障';

  @override
  String get dtcDescriptionP0451 => '蒸發排放壓力感知器範圍/效能異常';

  @override
  String get dtcDescriptionP0452 => '蒸發排放壓力感知器電路輸入過低';

  @override
  String get dtcDescriptionP0453 => '蒸發排放壓力感知器電路輸入過高';

  @override
  String get dtcDescriptionP0455 => '蒸發排放系統偵測到大漏氣';

  @override
  String get dtcDescriptionP0456 => '蒸發排放系統偵測到極小漏氣';

  @override
  String get dtcDescriptionP0480 => '冷卻風扇 1 控制電路故障';

  @override
  String get dtcDescriptionP0500 => '車速感知器故障';

  @override
  String get dtcDescriptionP0505 => '怠速控制系統故障';

  @override
  String get dtcDescriptionP0506 => '怠速轉速低於預期';

  @override
  String get dtcDescriptionP0507 => '怠速轉速高於預期';

  @override
  String get dtcDescriptionP0508 => '怠速控制電路輸入過低';

  @override
  String get dtcDescriptionP0509 => '怠速控制電路輸入過高';

  @override
  String get dtcDescriptionP0560 => '系統電壓故障';

  @override
  String get dtcDescriptionP0562 => '系統電壓過低';

  @override
  String get dtcDescriptionP0563 => '系統電壓過高';

  @override
  String get dtcDescriptionP0603 => '控制模組內部記憶體（KAM）錯誤';

  @override
  String get dtcDescriptionP0605 => '控制模組內部唯讀記憶體（ROM）錯誤';

  @override
  String get dtcDescriptionP0606 => 'ECM/PCM 處理器故障';

  @override
  String get dtcDescriptionP0700 => '變速箱控制模組要求點亮故障燈 —— 故障碼在變速箱模組裡，請另外讀取';

  @override
  String get dtcDescriptionP0701 => '變速箱控制系統範圍/效能異常';

  @override
  String get dtcDescriptionP0702 => '變速箱控制系統電氣故障';

  @override
  String get dtcDescriptionP0705 => '排檔位置感知器電路故障';

  @override
  String get dtcDescriptionP0715 => '輸入軸／渦輪轉速感知器電路故障';

  @override
  String get dtcDescriptionP0720 => '輸出軸轉速感知器電路故障';

  @override
  String get dtcDescriptionP0730 => '檔位比不正確';

  @override
  String get dtcDescriptionP0740 => '扭力轉換器離合器電路故障';

  @override
  String get dtcDescriptionP0741 => '扭力轉換器離合器卡在未鎖定狀態';

  @override
  String get dtcDescriptionP0750 => '換檔電磁閥 A 故障';

  @override
  String get dtcDescriptionP0755 => '換檔電磁閥 B 故障';

  @override
  String get dtcDescriptionP2135 => '節氣門位置感知器 A/B 電壓不一致';

  @override
  String get dtcDescriptionU0100 => '與 ECM/PCM 失去通訊';

  @override
  String get dtcDescriptionU0101 => '與變速箱控制模組失去通訊';

  @override
  String get dtcDescriptionU0121 => '與 ABS 控制模組失去通訊';

  @override
  String get dtcDescriptionU0140 => '與車身控制模組失去通訊';

  @override
  String get dtcDescriptionU0155 => '與儀表板控制模組失去通訊';

  @override
  String get gaugeSkinCluster => '儀表艙';

  @override
  String get gaugeSkinClusterDescription => '車廠儀表板的樣子。指針、270 度刻度盤、凹陷的面盤。';

  @override
  String get gaugeSkinMinimal => '極簡';

  @override
  String get gaugeSkinMinimalDescription => '半圓弧、沒有指針、沒有刻度。要看的是數字，不是動作。';

  @override
  String get gaugeSkinTrack => '賽道';

  @override
  String get gaugeSkinTrackDescription => '分段燈條、無平滑動畫。數值到哪就是哪，不做過渡。';

  @override
  String get gaugeSkinClassic => '經典';

  @override
  String get gaugeSkinClassicDescription => '印刷式面盤、整圈數字、指針像機械錶一樣慢慢定位。';

  @override
  String get gaugeSkinNight => '夜視';

  @override
  String get gaugeSkinNightDescription => '夜間駕駛用。低亮度、淺弧、不做動畫，盡量不搶走注意力。';

  @override
  String get derivedAirflowSourceMaf => 'MAF 感測器';

  @override
  String get derivedAirflowSourceSpeedDensity => 'Speed-Density 推算';

  @override
  String get derivedAirflowSourceUnavailable => '進氣量無法取得';

  @override
  String get derivedFuelSourceStoichiometric => '化學計量比推算';

  @override
  String get derivedFuelSourceUnavailable => '油耗無法取得';

  @override
  String get telemetrySourceDemo => '內建模擬';

  @override
  String get telemetrySourceRig => '測試馬具';

  @override
  String get telemetrySourceFieldApp => '一般 field App 連線';

  @override
  String get fuelTypeGasoline => '汽油';

  @override
  String get fuelTypeDiesel => '柴油';

  @override
  String get fuelTypeLpg => '液化石油氣 (LPG)';

  @override
  String get fuelTypeEthanolE85 => 'E85 酒精汽油';

  @override
  String get drivetrainFwd => '前輪驅動';

  @override
  String get drivetrainRwd => '後輪驅動';

  @override
  String get drivetrainAwd => '四輪驅動';

  @override
  String get assumptionFieldMass => '車重';

  @override
  String get assumptionFieldDragCoefficient => 'Cd';

  @override
  String get assumptionFieldFrontalArea => '迎風面積';

  @override
  String get assumptionFieldRollingResistance => '滾動阻力';

  @override
  String get assumptionFieldDrivetrainEfficiency => '傳動效率';

  @override
  String get assumptionFieldFuelType => '燃料';

  @override
  String get assumptionFieldStoichAfr => 'AFR';

  @override
  String get assumptionFieldFuelDensity => '密度';

  @override
  String get assumptionFieldDisplacement => '排氣量';

  @override
  String get assumptionFieldVolumetricEfficiency => 'VE';

  @override
  String get vehicleFieldOriginGenericDefault => '通用預設';

  @override
  String get vehicleFieldOriginUserEntered => '手動輸入';

  @override
  String get vehicleFieldOriginOfficialRegistry => '官方型錄';

  @override
  String get vehicleFieldOriginManufacturerPublication => '原廠資料';

  @override
  String get vehicleFieldOriginScientificModel => '模型係數';

  @override
  String assumptionWithOrigin(String field, String value, String origin) {
    return '$field $value（$origin）';
  }

  @override
  String assumptionWithoutOrigin(String field, String value) {
    return '$field $value';
  }

  @override
  String get assumptionSeparator => '；';

  @override
  String get datumFormulaHorsepower =>
      'wheelWatts = (m·a + ½ρ·Cd·A·v² + Crr·m·g)·v; engineHp = wheelHp / drivetrainEfficiency';

  @override
  String get datumFormulaFuelRate =>
      'L/h = (MAF g/s) / (AFR × fuel density g/L) × 3600; MAF 可為 PID 0110 或 speed-density（RPM×MAP×排氣量×VE / T_K）; L/100km = (L/h) / speed_kmh × 100';

  @override
  String get datumAssumptionsFromRecording => '估算使用記錄當下的車輛設定';

  @override
  String adapterConcernFirmwareNeverReleasedSummary(String version) {
    return '回報的韌體版本 v$version 官方從未發行';
  }

  @override
  String get adapterConcernFirmwareNeverReleasedDetail =>
      'ELM327 的原廠 Elm Electronics 沒有出過這個版本 —— 這台轉接器上的韌體不是它自稱的那一份。很多這種轉接器仍然可用，但它對自己的描述已經不可靠，遇到讀不到的狀況時值得先懷疑它。';

  @override
  String adapterConcernPpsRefusedSummary(String version) {
    return '自稱 v$version，卻不認得 v1.1 就有的 ATPPS 指令';
  }

  @override
  String get adapterConcernPpsRefusedDetail =>
      '可程式參數摘要（ATPPS）從 ELM327 v1.1 起就存在，連 OBDLink 這類高階轉接器也支援。自稱的版本與實際實作的指令對不起來。';

  @override
  String get adapterConcernNoIdentitySummary => '不回應 AT@1（第一版就有的裝置識別指令）';

  @override
  String get adapterConcernNoIdentityDetail =>
      '這條指令從 ELM327 v1.0 就存在。不回應代表這顆晶片的指令集比任何一版官方韌體都少。';

  @override
  String get telemetryReplaySampled => '預覽已抽樣；匯出保留完整已記錄事件';

  @override
  String get telemetryExportDisclosure =>
      '匯出內容包含訊號名稱、數值、觀測與來源時間、傳輸類型、通訊協定、凍結的 PID 標籤／單位／公式，以及估算假設（車重、空氣阻力、排氣量、燃料等參數）。JSON 可能包含使用者自訂標籤、單位、公式與完整凍結定義。匯出內容不含 VIN、GPS、帳號、轉接器位址、完整車輛設定檔或原始診斷流量。';

  @override
  String get connectTransportCancelled => '連線嘗試在完成前被停止了。';

  @override
  String get connectTransportWifiRouteNoNetwork =>
      '手機沒有連上任何 Wi-Fi 網路，沒有通往轉接器的路由。請先連上轉接器的 Wi-Fi 熱點再試一次。';

  @override
  String get connectTransportWifiRouteAmbiguous =>
      '手機同時連著多個 Wi-Fi，無法判斷哪一個通往轉接器，所以沒有選任何一個。請先關閉不是轉接器的那些連線再試一次。';

  @override
  String get connectTransportWifiRouteRefused =>
      '系統拒絕讓這個連線走 Wi-Fi。手機是連著 Wi-Fi 的，只是不被允許用於這個連線。';

  @override
  String get connectTransportWifiRouteTimeout =>
      '系統沒有回應「讓這個連線走 Wi-Fi」的請求。請等幾秒再試一次。';

  @override
  String get connectTransportWifiRouteUnclassified =>
      '這個連線無法走 Wi-Fi，而系統沒有說明原因。完整的錯誤留在下方的紀錄裡。';

  @override
  String get connectTransportWifiHostUnreachable =>
      '那個位址沒有回應。請確認手機已連上轉接器的 Wi-Fi 熱點 —— 若系統問過「無法連上網際網路，是否繼續使用」，要選繼續使用。關閉行動數據也可能有幫助。';

  @override
  String get connectTransportWifiConnectTimeout => '那個位址在時限內沒有任何回應。';

  @override
  String get connectTransportWifiRouteRestoreFailed =>
      '連線本身成功了，但手機的網路路由無法恢復，所以連線被中斷，而不是把它改過的狀態留著。請重新開啟 App 再試一次。';

  @override
  String get connectTransportBleLinkFailed => '無法連線到轉接器。請確認它已通電且在範圍內。';

  @override
  String get connectTransportBleNoSerialCharacteristic =>
      '裝置連上了，但在它身上沒有找到序列埠，可能不是 ELM327 轉接器。';

  @override
  String get connectTransportClassicAllTiersRefused =>
      '無法連線到轉接器。請先在系統藍牙設定完成配對，並確認它已插上 OBD 埠且電門已開啟。';

  @override
  String get connectTransportClassicConnectTimeout =>
      '連線到轉接器逾時。它可能仍在回應中 —— 請等幾秒再試，不要立刻重試。';

  @override
  String get connectTransportSerialPortOpenFailed =>
      '無法開啟序列埠。請確認系統已為這個轉接器建立序列埠（Windows COMx / Linux /dev/rfcomm*），且電門已開啟。';

  @override
  String get connectTransportSerialDroppedOnOpen => '序列埠開啟後立刻又關閉了。';

  @override
  String get settingsManualCommandNotConnected => '目前沒有連線，這條指令沒有送出。';

  @override
  String get settingsManualCommandLinkDropped =>
      '這條指令還在等待回應時，與轉接器的連線中斷了，所以沒有任何回應。轉接器是否收到這條指令並不確定。';

  @override
  String get settingsManualCommandDisconnectedByApp =>
      '這條指令還在等待回應時，App 主動關閉了連線，所以沒有任何回應。轉接器與車輛都沒有問題。';

  @override
  String get settingsManualCommandAdapterSilentOnResync =>
      '轉接器的回應已經和送出的指令對不上，而它也沒有回應用來重新對齊的檢查，所以連線已中斷。請重新連線後再試一次。';

  @override
  String get settingsManualCommandLinkStoppedResponding =>
      '轉接器安靜得夠久，連線已被中斷。它可能仍有電；能確定的只有這段沉默。';

  @override
  String get settingsManualCommandWriteFailed =>
      '這條指令無法交給轉接器的連線。有多少內容送達轉接器並不確定。';

  @override
  String get settingsManualCommandTimedOut => '在時限內沒有收到回應。請確認轉接器已連線，且車輛電門已開啟。';

  @override
  String get settingsManualCommandOperationRetired => '這個工作階段已經結束或退到背景，指令沒有送出。';

  @override
  String get settingsManualCommandRequestUnaddressable =>
      '這條要求在這輛車使用的匯流排上無法定址，因此沒有送出。再試一次也不會改變。';

  @override
  String get commandFailureBusJ1939 =>
      '這條匯流排是 SAE J1939（重型商用車與機械），不是本 App 讀取的 OBD2 診斷協定，因此無法讀取這次查詢。';

  @override
  String commandFailureUserCanFramingUnknown(
    String protocol,
    String parameter,
  ) {
    return '轉接器設成自訂 CAN 協定 $protocol，其框架由 $parameter 決定。轉接器沒有回報該設定，因此無法確認匯流排格式，也不能安全解碼這次查詢。';
  }

  @override
  String get commandFailureBusUndetermined => '車輛匯流排協定尚未確定，因此無法安全解碼這次查詢。請重新連線。';

  @override
  String get settingsManualCommandCustomFlowControlRejected =>
      '轉接器拒絕了自訂 Flow Control 指令，因此未套用所要求的模式，也沒有產生任何量測值。';

  @override
  String get settingsManualCommandFlowControlRestoreFailed =>
      '轉接器拒絕還原預設 Flow Control（ATFCSM0），因此已停止輪詢，請重新連線後再試。';

  @override
  String get settingsManualCommandExtendedAddressingUnavailable =>
      '此 ELM327 路徑不提供延伸定址。';

  @override
  String get settingsManualCommandRawIsoTpModeUnavailable =>
      '此 ELM327 路徑不提供主機可見的 ISO-TP 重組。';

  @override
  String get settingsManualCommandCanPriorityUnavailable =>
      '此 ELM327 路徑不提供 CAN 優先權程式設計。';

  @override
  String get settingsManualCommandCanReceiveFilterUnavailable =>
      '此 ELM327 路徑不提供 CAN 接收過濾。';

  @override
  String get settingsManualCommandHeaderRestoreFailed =>
      '轉接器拒絕還原標頭（ATSH），無法歸屬回應，重連前拒絕後續指令。';

  @override
  String get manualCommandRefusedEmpty => '沒有輸入指令。';

  @override
  String get manualCommandRefusedMoreThanOneCommand =>
      '指令裡有換行或控制字元，這樣會一次送出多個指令。轉接器以換行分隔指令，所以第二個指令不會經過這裡的任何檢查 —— 包括禁止清除故障碼的那一項。請一次只輸入一個指令。';

  @override
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  ) {
    return '手動指令只接受查詢，不接受會改變轉接器設定的指令。「$command」會改動轉接器狀態，而 App 對轉接器的認知不會跟著更新 —— 接下來的讀數可能來自另一個控制器，而畫面上看不出來。\n可用的查詢：$allowed。';
  }

  @override
  String get manualCommandRefusedClearHasItsOwnButton =>
      '清除故障碼請用故障碼畫面的「清除」按鈕。從這裡送出會跳過確認、覆蓋率檢查與回應驗證，而且只會清到目前選中的那一個控制器。';

  @override
  String manualCommandRefusedCharactersNoObdCommandHas(Object command) {
    return '指令「$command」含有 OBD 指令不會出現的字元。這裡只接受十六進位的服務碼與參數（例如 0100、03、2211A6），或 AT 開頭的轉接器查詢。';
  }

  @override
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed) {
    return '不認得的指令「$command」。這裡只接受唯讀查詢（Mode $allowed）與轉接器查詢指令。';
  }

  @override
  String commandFailureQueryHeaderRefused(Object header) {
    return '轉接器拒絕將這條要求對準到控制器 $header，因此它沒有送出。如果留在轉接器實際持有的位址上，回應會來自沒有人詢問的控制器。';
  }

  @override
  String commandFailureWholeVehicleHeaderRefused(Object address) {
    return '轉接器拒絕切換到 $address 這個位址，而向全車提出的問題必須從它送出。沒有它，回應就無法對應到送出它們的控制器，因此這個要求沒有送出。';
  }

  @override
  String commandFailureLegacyScanWouldBePartial(Object installed) {
    return '這輛車使用的舊式匯流排沒有能觸及每個控制器的標準位址，而轉接器目前指定在控制器 $installed。掃描只會涵蓋那一個控制器，卻會被當成全車結果呈現，因此沒有送出。請重新連線後再掃描一次。';
  }

  @override
  String get pidFormulaEmpty => '公式是空的。';

  @override
  String get pidFormulaEmptySubExpression => '公式有一段是空的 —— 運算子後面沒有東西，或括號裡沒有內容。';

  @override
  String get pidFormulaUnbalancedParentheses => '括號沒有配對：每一個 ( 都需要一個對應的 )。';

  @override
  String pidFormulaUnparsableTerm(String term) {
    return '「$term」不是數值、運算子，也不是這個編輯器認得的名稱。';
  }

  @override
  String get pidFormulaFunctionNestingTooDeep =>
      'ABS()、LOG10()、LOG() 與 SQRT() 巢狀太深，無法求值。請簡化公式。';

  @override
  String get pidFormulaParenthesisNestingTooDeep => '括號巢狀太深，無法求值。請簡化公式。';

  @override
  String get pidFormulaDivisionByZero => '公式除以零。';

  @override
  String get pidFormulaModuloByZero => '公式對零取餘數。';

  @override
  String pidFormulaLog10NonPositiveArgument(double argument) {
    return 'LOG10 的引數必須大於 0，這裡算出來的是 $argument。';
  }

  @override
  String pidFormulaLogNonPositiveArgument(double argument) {
    return 'LOG 的引數必須大於 0，這裡算出來的是 $argument。';
  }

  @override
  String pidFormulaSqrtNegativeArgument(double argument) {
    return 'SQRT 的引數必須大於或等於 0，這裡算出來的是 $argument。';
  }

  @override
  String get pidFormulaResultNotFinite => '這串運算沒有得出可用的數值，因此沒有讀數可顯示。';

  @override
  String pidFormulaByteBeyondResponse(String letter, int count) {
    return '公式參照位元組 $letter，但回應只有 $count 個位元組。';
  }

  @override
  String get pidFormulaBaroControllerUnknown =>
      '這裡無法使用 BARO，因為無法判斷指的是哪一個控制器的大氣壓力。';

  @override
  String get pidFormulaBaroTwoDefinitions =>
      '有兩個定義同時提供大氣壓力，數值可能是其中任何一個，因此無法採用。請移除其中一個測量大氣壓力的錶。';

  @override
  String get pidFormulaBaroNotYetMeasured => '尚未取得大氣壓力量測值，無法計算。';

  @override
  String get pidFormulaBaroMeasurementStale => '大氣壓力量測值已過期，無法計算。';

  @override
  String get pidFormulaBaroParenFormUnsupported =>
      'BARO() 是 Android 氣壓計／ECU 大氣壓（psi），這個方言沒有實作。要用快取的大氣壓力請寫不帶括號的 BARO。';

  @override
  String get pidFormulaInt16Unclaimed =>
      'INT16 尚未被這個方言認領：wiki 寫可代替 (A*255)+B，那不是 (A*256)+B。請把其中一個等式直接寫進公式。';

  @override
  String pidFormulaTimeWindowUnsupported(String term) {
    return '$term 是這個方言尚未實作的延遲、平均或 totalizer Torque 函式，因此無法在這裡求值。它不是 0，也不是 MIN 或 MAX。';
  }

  @override
  String pidFormulaDependencyControllerUnknown(String reference) {
    return '這裡無法解析 $reference，因為無法判斷那個 PID 屬於哪一個控制器。';
  }

  @override
  String pidFormulaDependencyTwoDefinitions(String key) {
    return '有兩個定義同時解讀 $key，數值可能是其中任何一個，因此無法採用。請讓其中一個改用不同的模式+PID。注意：推算數值需要的 PID（010B、010C、010D）本 App 一定會讀取，把面板上的錶移掉不會停止讀取它們。';
  }

  @override
  String pidFormulaDependencyNotYetMeasured(String key) {
    return '尚未取得相依 PID $key 的有效數值。';
  }

  @override
  String get pidFormulaUnidentified => '這個公式無法求值，而編輯器沒有更具體的原因可顯示。';

  @override
  String get pidRejectionMalformedModeAndPid =>
      '不是有效的模式+PID（只接受十六進位字元，且位元組須成對）。';

  @override
  String pidRejectionServiceNotReadOnly(String service, String services) {
    return '服務 $service 不是唯讀查詢，不能週期性發送到車上。只允許 $services（現值、凍結幀、車輛資訊、ReadDataByIdentifier）。';
  }

  @override
  String get pidRejectionFreezeFrameNeedsFrame =>
      '凍結幀查詢需要 PID 與幀編號兩個位元組，例如 020500（PID 05、第 0 幀）。';

  @override
  String get pidRejectionIdentifierNeedsTwoBytes =>
      'ReadDataByIdentifier 需要兩個位元組的識別碼，例如 221101。';

  @override
  String pidRejectionIdentifierWrongLength(String service, int bytes) {
    return '服務 $service 的查詢需要 $bytes 個位元組的識別碼。';
  }

  @override
  String get pidRejectionNameRequired => '請輸入名稱。';

  @override
  String pidRejectionInvalidHeader(String text) {
    return '「$text」不是有效的標頭（11-bit CAN 為 3 碼、舊協定為 6 碼、29-bit CAN 為 8 碼）。';
  }

  @override
  String get pidRejectionBoundsRequired => '請填寫量程的上下限。';

  @override
  String pidRejectionMinNotANumber(String text) {
    return '量程下限「$text」不是有效的數值。';
  }

  @override
  String pidRejectionMaxNotANumber(String text) {
    return '量程上限「$text」不是有效的數值。';
  }

  @override
  String get pidRejectionMinNotFinite => '量程下限必須是有限的數值。';

  @override
  String get pidRejectionMaxNotFinite => '量程上限必須是有限的數值。';

  @override
  String pidRejectionRedlineNotANumber(String text) {
    return '紅線起點「$text」不是有效的數值。';
  }

  @override
  String get pidRejectionRedlineNotFinite => '紅線起點必須是有限的數值。';

  @override
  String get pidRejectionMaxNotAboveMin => '量程上限必須大於下限。';

  @override
  String pidImportMalformedCsv(String detail) {
    return '這個檔案無法以 CSV 讀取：$detail';
  }

  @override
  String get pidImportNoRows => '檔案沒有任何資料列。';

  @override
  String pidImportDuplicateHeaderColumns(String columns) {
    return '標題列有重複的欄位名稱：$columns。無法判斷該用哪一欄，請先修正檔案。';
  }

  @override
  String pidImportMissingRequiredColumns(String columns, String required) {
    return '標題列缺少必要欄位：$columns。$required 都是必要的。';
  }

  @override
  String pidImportRowTooFewColumns(int line) {
    return '第 $line 行：欄位不足，至少需要名稱、簡稱、PID、公式。';
  }

  @override
  String pidImportRowInvalidModeAndPid(int line, String text) {
    return '第 $line 行：「$text」不是有效的模式+PID（只接受十六進位字元，且位元組須成對）。';
  }

  @override
  String pidImportRowEmptyEquation(int line) {
    return '第 $line 行：公式為空。';
  }

  @override
  String pidImportRowRejected(int line, String reason) {
    return '第 $line 行：$reason';
  }

  @override
  String pidImportRowRangeDefaulted(int line, double min, double max) {
    return '第 $line 行：量程留空，已套用預設 $min–$max。請確認這個刻度適合這個感測器。';
  }

  @override
  String get pidImportNothingImportable => '檔案裡有資料列，但沒有任何一列是 PID 定義。';

  @override
  String get dtcCategoryNoAnswer => '這個類別沒有回應。請重新掃描。';

  @override
  String get dtcCategoryError => '這個類別讀取失敗。完整錯誤保留在紀錄裡。';

  @override
  String get dtcCategoryDisconnected => '讀取這個類別時連線中斷。';

  @override
  String get dtcCategoryPending => '控制器已收到請求、仍在處理中。請稍候再掃描一次——這不是拒絕。';

  @override
  String get dtcCategoryUnattributed =>
      '有讀到故障碼，但回應標頭是關閉的，因此不知道是哪些控制器回答。這是部分結果，不是車輛正常。';

  @override
  String dtcCategorySilentControllers(int count, String controllers) {
    return '有 $count 個控制器沒有回應這次查詢（$controllers）。已回應的部分仍然有效，但不能當作全車結果。';
  }

  @override
  String dtcCategoryUnresolvedSources(int count, String addresses) {
    return '有 $count 筆回應無法判斷是哪個控制器送出的（$addresses）。已讀到的結果仍然有效，但不能當作全車結果。請重新掃描。';
  }

  @override
  String dtcCategoryPendingControllers(int count, int answered) {
    return '有 $count 個控制器還在處理這次查詢，$answered 個已回應。結果尚不完整，請稍候再掃描一次。';
  }

  @override
  String dtcCategoryRefusedControllers(int refused, int answered) {
    return '有 $refused 個控制器拒絕回答（$answered 個已回應）。這次掃描無法涵蓋全車，結果並不完整。';
  }

  @override
  String dtcCategoryUnrecognisedResponses(int count, int answered) {
    return '有 $count 筆回應無法辨識（$answered 個已回應）。其餘結果仍然有效，但這次掃描並不完整。';
  }

  @override
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  ) {
    return '$controller 回報有 $claimed 筆已確認故障碼，但這次掃描只讀到 $observed 筆。請以車輛儀表為準，並洽維修廠。';
  }

  @override
  String dtcCategoryMilLitNoCodes(String controller) {
    return '$controller 回報故障燈亮著，但沒有讀到它所屬的故障碼。請以車輛儀表為準，並洽維修廠。';
  }

  @override
  String dtcCategoryMilDisagreement(String controllers) {
    return '車輛自身狀態與讀到的故障碼不符（$controllers）。請以車輛儀表為準，並洽維修廠。';
  }

  @override
  String get connectPairedListFailed => '無法讀取已配對的藍牙清單。請確認藍牙已開啟後再試。';

  @override
  String get connectBleScanUnavailable => '藍牙目前無法使用。請稍後再搜尋。';

  @override
  String get connectBleScanBluez =>
      '找不到可用的 BlueZ／D-Bus 藍牙服務。請確認系統已安裝並啟動 bluetooth 服務後再試。';

  @override
  String get connectBleScanUnclassified => 'BLE 搜尋失敗。';

  @override
  String dtcClearNrcConditions(String controller) {
    return '$controller 拒絕清除，因為目前的車輛狀態不允許。多數控制器在引擎運轉時不會清除故障記憶。請將電門轉到 ON 但不要發動引擎，然後再試一次。';
  }

  @override
  String dtcClearNrcUnsupported(String controller) {
    return '$controller 不支援清除服務（Mode 04）。這輛車的故障碼可能要用原廠或專用診斷設備才能清除。';
  }

  @override
  String dtcClearNrcBusy(String controller) {
    return '$controller 目前忙碌中。請稍候再試一次。';
  }

  @override
  String dtcClearNrcSecurity(String controller) {
    return '$controller 要求先通過安全認證才允許清除，這需要原廠或專用診斷設備。';
  }

  @override
  String dtcClearNrcOther(String controller, String code) {
    return '$controller 拒絕清除（原因碼 $code）。請稍候再試一次。';
  }

  @override
  String dtcClearSilentControllers(int count, String controllers) {
    return '有 $count 個控制器沒有回應清除指令（$controllers）。已回應的控制器已清除，其餘可能仍有故障碼。請重新掃描，不要再送一次清除。';
  }

  @override
  String dtcClearUnresolvedSources(int count, String addresses) {
    return '掃描時有 $count 筆回應無法判斷是哪個控制器送出的（$addresses），因此無法確認清除指令會送到哪些控制器。請重新掃描；若該位址一直沒有再出現，請重新連線後再試。';
  }

  @override
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses) {
    return '清除指令的回應中有 $count 筆無法判斷來源的資料（$addresses）。不要再送一次清除。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String dtcClearNrcConditionsDoNotRepeat(String controller) {
    return '$controller 拒絕清除，因為目前的車輛狀態不允許。多數控制器在引擎運轉時不會清除故障記憶。請將電門轉到 ON 但不要發動引擎，再重新掃描確認哪些故障碼還在。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。';
  }

  @override
  String dtcClearNrcUnsupportedDoNotRepeat(String controller) {
    return '$controller 不支援清除服務（Mode 04）。這輛車的故障碼可能要用原廠或專用診斷設備才能清除。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String dtcClearNrcBusyDoNotRepeat(String controller) {
    return '$controller 目前忙碌中。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String dtcClearNrcSecurityDoNotRepeat(String controller) {
    return '$controller 要求先通過安全認證才允許清除，這需要原廠或專用診斷設備。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。';
  }

  @override
  String dtcClearNrcOtherDoNotRepeat(String controller, String code) {
    return '$controller 拒絕清除（原因碼 $code）。不要再送一次全車清除 —— 重複清除會讓可能已經清除的控制器再一次重置排放就緒狀態。請重新掃描確認哪些故障碼還在。';
  }

  @override
  String get sharePolicyDenied => '目前的連線或行車狀態不允許匯出。';

  @override
  String get shareSafetyChanged => '準備匯出期間狀態已改變，未開啟分享。';

  @override
  String get shareSizeLimit => '匯出檔超過 32 MiB 上限。';

  @override
  String get shareStagingBusy => '先前的分享檔仍在保留期內，請稍後再試。';

  @override
  String get shareCleanupRequired => '分享暫存區需要在重新啟動後檢查。';

  @override
  String get shareSpaceUnknown => '無法確認分享檔所需的可用空間。';

  @override
  String get shareNoSpace => '儲存空間不足，無法準備分享檔。';

  @override
  String get shareHandoffFailed => '檔案已準備完成，但系統分享介面無法開啟。';

  @override
  String get shareStorageFailure => '準備或記錄分享結果時發生儲存錯誤。';

  @override
  String shareTelemetrySubject(String sessionId) {
    return '本機 OBD 紀錄 $sessionId';
  }

  @override
  String shareRawTranscriptSubject(String stamp) {
    return 'Telltale 傳輸紀錄 $stamp';
  }

  @override
  String get shareRecoveredTranscriptSubject => 'Telltale 傳輸紀錄（上一次連線）';

  @override
  String get sharePidCsvSubject => 'Telltale 自訂 PID 定義';

  @override
  String get shareTorqueSubsetCsvSubject => 'Torque 相容 PID 定義';

  @override
  String get shareHumanReportCsvSubject => 'Telltale 人類可讀 PID 報表';

  @override
  String get transcriptExportUnidentified => '匯出失敗。';

  @override
  String get handshakeNoteUnexpected => '此步驟發生未預期的錯誤。完整錯誤保留在紀錄裡。';

  @override
  String pidFormulaUnsupportedConstruct(String term) {
    return '$term 是這個方言尚未實作的 Torque 函式，因此無法在這裡求值。';
  }

  @override
  String pidImportRowFormulaRejected(int line, String reason) {
    return '第 $line 行：$reason';
  }

  @override
  String get telemetryHistoryNeedsForeground => '請回到 App 後再操作';

  @override
  String get telemetrySessionPolicyChanged => '操作期間行車或連線狀態已改變';

  @override
  String get telemetrySessionInvalidId => '紀錄識別碼無效';

  @override
  String get telemetrySessionNotFound => '找不到這筆本機紀錄';

  @override
  String get telemetrySessionStorageFailed => '本機儲存作業失敗';

  @override
  String get telemetrySessionShareFailed => '無法準備或開啟分享';

  @override
  String get pidMutationPersistFailed => '自訂 PID 清單無法寫入。沒有任何變更。';

  @override
  String get powertrainAuthorizeYearOutOfRange => '該年式不在這個設定檔記載的年份範圍內。';

  @override
  String get connectionLayerTransport => '連線方式';

  @override
  String get connectionLayerProtocol => '協定';

  @override
  String get connectionLayerEcu => '控制器回應';

  @override
  String get connectionLayerEvidence => '證據';

  @override
  String get connectionLayerUnknown => '未知';

  @override
  String get connectionLayerNotObserved => '未觀察到';

  @override
  String get connectionLayerObserved => '已觀察';

  @override
  String get connectionLayerAnswered => '有回應';

  @override
  String get connectionLayerSoftware => '軟體';

  @override
  String get connectionLayerDemo => '內建模擬器';

  @override
  String get connectionLayerBle => '藍牙 LE';

  @override
  String get connectionLayerClassic => '藍牙 Classic';

  @override
  String get connectionLayerWifi => '無線網路';

  @override
  String connectionLayerRequestedObserved(String requested, String observed) {
    return '要求 $requested，實際 $observed';
  }

  @override
  String get connectionLayerKwpSubtypeUnknown => 'KWP，5-baud 與 fast 無法分辨';

  @override
  String get connectionFailureOpenSettings => '開啟系統設定。';

  @override
  String get connectionFailureTurnRadioOn => '請開啟藍牙。';

  @override
  String get connectionFailureCheckDistanceOrPower =>
      '適配器可能太遠或沒有供電。那是可能的原因，不是已確認的發現。';

  @override
  String get connectionFailureCheckIgnitionProtocolAdapter =>
      '請檢查電門、協定或適配器能力。沒有回應不能當成這輛車沒有 OBD。';

  @override
  String get connectionFailureRetryOrAuto => '請重試，或把協定設成 Auto。';

  @override
  String get connectionFailureKeepInvalidAndExport =>
      '這筆回應無效。維持無效並匯出有限診斷；它不是讀數。';

  @override
  String get settingsCatalogMarketCa => '加拿大（NRCan）';

  @override
  String get settingsCaPickerTitle => '加拿大官方車輛目錄';

  @override
  String settingsCaPickerScope(int firstYear, int lastYear) {
    return '僅 $firstYear–$lastYear 的加拿大油耗標示列。內燃機、電池電動與插電混合動力維持分開的資源類。相同廠牌／車名不是 EPA 或臺灣認證列。';
  }

  @override
  String get settingsCaMotorNotPower => '電機功率（kW）不是輪馬力，不會套用。';

  @override
  String get settingsCaClassIce => '內燃機';

  @override
  String get settingsCaClassBev => '電池電動';

  @override
  String get settingsCaClassPhev => '插電混合動力';

  @override
  String settingsCaWillApplyOnly(String fields) {
    return '只會套用 $fields。電機 kW、油耗、續航、CO2、VE、Cd、迎風面積、Crr 與傳動效率維持未解。';
  }

  @override
  String get serviceRecipesTitle => '診斷配方與主動測試';

  @override
  String get serviceRecipesSubtitle => '標準規範服務配方與非致動能力探索';

  @override
  String get serviceRecipesSafetyBannerTitle => '零實車候選（Zero Live Candidates）';

  @override
  String get serviceRecipesSafetyBannerBody =>
      '嚴禁實車雙向致動執行（合格實車數：0）。現有配方僅限模擬與基準測試。';

  @override
  String get serviceRecipesDiscoverySection => 'Mode 08 非致動能力探索';

  @override
  String get serviceRecipesDiscoveryDescription =>
      '僅透過 CAN 查詢標準基準 TID（\$00、\$20…），絕不發送致動指令探測。';

  @override
  String get serviceRecipesDiscoveryButton => '探索 Mode 08 支援項目';

  @override
  String get serviceRecipesDiscovering => '正在查詢支援項目…';

  @override
  String serviceRecipesDiscoverySuccess(String tids) {
    return 'ECU 支援 Mode 08。支援 TID：$tids';
  }

  @override
  String get serviceRecipesDiscoveryUnsupported => '此 ECU 不支援 Mode 08';

  @override
  String serviceRecipesDiscoveryUnknown(String reason) {
    return 'Mode 08 支援狀態未知：$reason';
  }

  @override
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks) {
    return '探索未完全完成（$reason）。未完成區塊：$blocks。未查到不代表不支援。';
  }

  @override
  String get serviceRecipesCatalogSection => '可用服務配方清單';

  @override
  String get serviceRecipesSimulationBadge => '模擬可用';

  @override
  String get serviceRecipesLiveBlockedBadge => '禁止實車（0 實車候選）';

  @override
  String serviceRecipesStandard(String standard) {
    return '標準規範：$standard';
  }

  @override
  String serviceRecipesEcuHeader(String header) {
    return '目標 ECU 標頭：$header';
  }

  @override
  String serviceRecipesHash(String hash) {
    return '標準 SHA-256：$hash';
  }

  @override
  String get serviceRecipesDetailTitle => '服務配方詳細資訊';

  @override
  String get serviceRecipesPreconditions => '安全前置條件';

  @override
  String get serviceRecipesRecovery => '控制權釋放／恢復指令';

  @override
  String get serviceRecipesClose => '關閉';

  @override
  String get serviceRecipesDiscoveryRequiresCan => '需要作用中的 OBD-II CAN 匯流排連線。';

  @override
  String serviceRecipesLoadError(String error) {
    return '載入服務配方時發生錯誤：$error';
  }

  @override
  String get serviceRecipesNoPreconditions => '無';

  @override
  String get settingsServiceRecipesEntry => '車行診斷配方與主動測試';

  @override
  String get settingsServiceRecipesDesc => '檢視工作站服務配方並安全探索 Mode 08 支援項目';

  @override
  String get mode08ReasonUnheaderedLimitation =>
      '來源歸因與覆蓋完整度未確認：無標頭回應無法建立跨區塊 ECU 身分';

  @override
  String mode08ReasonNoResponseWithEcu(
    String block,
    String ecu,
    String marker,
  ) {
    return '區塊 $block 來自 $ecu 無回應：$marker';
  }

  @override
  String mode08ReasonNoResponse(String block, String marker) {
    return '區塊 $block 無回應：$marker';
  }

  @override
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc) {
    return '區塊 $block 來自 $ecu 負回應 (NRC $nrc)';
  }

  @override
  String mode08ReasonNegative(String block, String nrc) {
    return '區塊 $block 負回應 (NRC $nrc)';
  }

  @override
  String mode08ReasonMalformedWithEcu(
    String block,
    String ecu,
    String details,
  ) {
    return '區塊 $block 來自 $ecu 格式錯誤：$details';
  }

  @override
  String mode08ReasonMalformed(String block, String details) {
    return '區塊 $block 格式錯誤：$details';
  }

  @override
  String mode08ReasonTimeout(String block) {
    return '區塊 $block 查詢逾時';
  }

  @override
  String get mode08ReasonBudgetExceeded => '在查詢所有區塊前已超出預算時間';

  @override
  String get mode08ReasonSessionDisconnected => '探索期間連線中斷或被取代';

  @override
  String mode08ReasonUnqueriedAnnounced(String blocks) {
    return 'ECU 宣告但未查詢的區塊：$blocks';
  }

  @override
  String get mode08ReasonRequiresCanBus => 'Mode 08 功能探索需要解析的 OBD-II CAN 匯流排';

  @override
  String get mode08ReasonUnexpectedExecution => '查詢支援 TID 時收到非預期的執行回應';

  @override
  String get pidDetailEmptyTitle => '選取 PID';

  @override
  String get pidDetailEmptyBody => '從清單中選取一個 PID 以檢視其定義與即時狀態。';

  @override
  String get pidDetailRangeLabel => '範圍';

  @override
  String get pidDetailPriorityLabel => '優先權';

  @override
  String pidDetailHeaderDefault(String header) {
    return '預設 ($header)';
  }

  @override
  String get dtcSystemOverview => '系統總覽';

  @override
  String get dtcPartialObservationBadge => '部分掃描';

  @override
  String get dtcPartialObservationBody => '此故障碼已讀取，但該類別在所有控制器間的掃描未完整完成。';

  @override
  String get dtcLinkedFreezeFrameTitle => '關聯凍結幀';

  @override
  String get dtcNoLinkedFreezeFrame => '這次掃描沒有可安全歸屬於此故障碼與控制器的凍結幀。';

  @override
  String get performanceGuideTitle => '起步加速測試指南';

  @override
  String get performanceGuideStep1 => '1. 選擇目標車速，然後準備計時';

  @override
  String get performanceGuideStep2 => '2. 將車輛完全停妥，等待畫面顯示已就緒';

  @override
  String get performanceGuideStep3 => '3. 開始加速；偵測到起步後會自動開始計時';

  @override
  String get performanceGuideStep4 => '4. 到達目標車速後即完成本次計時';

  @override
  String get performanceRecordingTrace => '加速中... 正在記錄速度點位';

  @override
  String get performanceNoAnalysisTitle => '沒有足夠的分析資料';

  @override
  String get performanceNoAnalysisBody => '本次計時在取得足夠的車速樣本前已中止，因此無法產生速度軌跡或分段成績。';

  @override
  String get connectActivityReconnectingAutomatically => '轉接器停止回應，正在自動重新連線…';

  @override
  String get connectActivityWaitingForAdapter => '藍牙連線中斷，正在等轉接器回來…';

  @override
  String backgroundMonitoringTitle(String duration) {
    return '背景監看 $duration';
  }

  @override
  String backgroundMonitoringReadings(int readings, String seconds) {
    return '讀到 $readings 筆 · 最長間隔 $seconds 秒';
  }

  @override
  String backgroundMonitoringLinks(int drops, int returns) {
    return '藍牙斷線 $drops 次 · 重新連上 $returns 次';
  }

  @override
  String backgroundMonitoringNoVehicleData(int minutes) {
    return '車輛連續 $minutes 分鐘沒有回傳資料，已停止讀取。';
  }

  @override
  String get backgroundMonitoringNotRestored => '連線已結束，沒有重新連上。';

  @override
  String get ecuStudioRomExportFilesHeading => '本 App 內的匯出檔';

  @override
  String get ecuStudioRomExportFilesNotice =>
      '匯出檔會一直留在本 App 的私人儲存空間，直到你將它刪除。「儲存副本」會把一個檔案交給你在系統對話框中選擇的位置。編輯後的 ROM 映像檔是你的私人資料：若存到雲端資料夾，該副本就會離開這支手機。';

  @override
  String get ecuStudioLoggerExportFilesHeading => '本 App 內的匯出紀錄';

  @override
  String get ecuStudioLoggerExportFilesNotice =>
      '匯出的紀錄會一直留在本 App 的私人儲存空間，直到你將它刪除。「儲存副本」會把一個 CSV 檔交給你在系統對話框中選擇的位置，內容是紀錄的數值，以及你選擇加入時的 ECU ID。若存到雲端資料夾，該副本就會離開這支手機。';

  @override
  String get ecuStudioExportFilesLoading => '正在讀取匯出檔清單。';

  @override
  String get ecuStudioExportFilesListFailed => '無法讀取匯出檔清單。';

  @override
  String get ecuStudioExportFilesEmpty => '本 App 內沒有儲存任何匯出檔。';

  @override
  String ecuStudioExportFilesMore(int shown, int total) {
    return '顯示最新的 $shown 個檔案，共 $total 個。';
  }

  @override
  String ecuStudioExportFileSize(int count) {
    return '大小（位元組）：$count';
  }

  @override
  String get ecuStudioExportFileSaveCopy => '儲存副本';

  @override
  String ecuStudioExportFileSaveCopyOf(String name) {
    return '儲存 $name 的副本';
  }

  @override
  String get ecuStudioExportFileDelete => '刪除';

  @override
  String ecuStudioExportFileDeleteOf(String name) {
    return '從本 App 刪除 $name';
  }

  @override
  String get ecuStudioExportDeleteTitle => '要從本 App 刪除嗎？';

  @override
  String ecuStudioExportDeleteBody(String name) {
    return '$name 將從本 App 的儲存空間移除。你另存到其他位置的副本不受影響。此動作無法復原。';
  }

  @override
  String get ecuStudioExportDeleteCancel => '取消';

  @override
  String get ecuStudioExportDeleteConfirm => '刪除';

  @override
  String ecuStudioExportCopySaved(String name) {
    return '已將 $name 的副本儲存到你選擇的位置。';
  }

  @override
  String ecuStudioExportCopyCancelled(String name) {
    return '未儲存 $name 的副本：對話框在選擇位置前就已關閉。';
  }

  @override
  String ecuStudioExportCopyFailed(String name) {
    return '無法儲存 $name 的副本。若對話框已建立檔案，該檔案可能是空的或不完整。';
  }

  @override
  String ecuStudioExportUnreadable(String name) {
    return '無法讀取 $name，因此沒有交出任何內容。';
  }

  @override
  String ecuStudioExportDeleted(String name) {
    return '已從本 App 刪除 $name。';
  }

  @override
  String ecuStudioExportDeleteFailed(String name) {
    return '無法刪除 $name，它仍在本 App 的儲存空間中。';
  }

  @override
  String get ecuStudioExportBusy => '未執行任何動作：有其他錄製、匯出或分享正在進行。請等它完成後再試。';

  @override
  String ecuStudioExportMissing(String name) {
    return '$name 已不在本 App 的儲存空間中。';
  }

  @override
  String get ecuStudioRigAdapter => '模擬轉接器 (測試版)';

  @override
  String get ecuStudioRigCandidate => '模擬 OpenPort (網路)';

  @override
  String get ecuStudioOfflineToolsNotice =>
      '連接轉接器需要支援 USB 主機模式的 Android 手機。您可以離線使用 ROM 工作區和模擬器。';

  @override
  String get ecuStudioReadCurrentIdentity => '請在 ECU 工作室讀取目前連線的 ECU 識別資料。';

  @override
  String get ecuStudioSimApplyRecipe => '套用模擬復原程序';

  @override
  String get ecuStudioSimRecipeApplied => '模擬復原程序已還原模型的原始內容，並恢復正常模式。';

  @override
  String get ecuStudioSimModelUnavailable => '無法讀取中斷時儲存的模型狀態，結果仍不明。';

  @override
  String get ecuStudioSimRecipeFailed => '模擬復原程序未能完成，仍需復原。';

  @override
  String get ecuStudioLoggerRigFiles =>
      '檔名以 ssm-log-simulated-rig-network- 開頭的檔案，內含測試版本中網路模擬器的資料。';

  @override
  String get ecuStudioSimOperationBackup => '模擬備份';

  @override
  String get ecuStudioSimOperationProgram => '模擬寫入';

  @override
  String get ecuStudioSimRequirementsTrusted => '需求符合已審閱的雜湊值';

  @override
  String get ecuStudioSimStableContext => '預檢期間連線與應用程式皆維持作用中';

  @override
  String get ecuStudioSimRecoverJournal => '復原遺失的模擬紀錄';

  @override
  String get ecuStudioSimRecoveryResolved => '已記錄模擬復原結果';

  @override
  String get ecuStudioHubTemporarilyRefused =>
      '識別資料讀取暫時被拒絕，因為先前請求的回應可能仍會到達。請稍候再試。';

  @override
  String get ecuStudioLoggerStopEcuChangedDuringRun =>
      '紀錄期間，ECU 在確認時回報了不同的 ECU ID 或不同的支援參數。紀錄已停止，之後未再讀取任何資料。請重新連線至 ECU。';

  @override
  String get ecuStudioHubSupportUnknown => '車輛沒有回報它支援哪些識別欄位，因此這份識別資料不完整。';

  @override
  String get ecuStudioHubFieldNotRequested => '未請求';

  @override
  String get ecuStudioHubFieldNotRead => '未讀取：讀取在此欄位之前已停止';

  @override
  String get ecuStudioHubUncertainReply =>
      '讀取識別資料時，有些回覆無法對應到觸發它的請求，因此這份識別資料不完整，也無法確認 VIN。請等幾秒再重新讀取。';

  @override
  String get ecuStudioSimStopReasonPreflightBlocked => '模擬事前檢查有項目未通過，因此無法開始。';

  @override
  String get ecuStudioSimStopReasonConsentDenied => '使用者未同意執行這次模擬。';

  @override
  String get ecuStudioSimStopReasonCancelledByOperator => '這次模擬已取消。';

  @override
  String get ecuStudioSimStopReasonAuthorizationInvalid => '這次模擬的操作授權已失效。';

  @override
  String get ecuStudioSimStopReasonConnectionGenerationChanged =>
      '模擬連線在事前檢查後已變更。';

  @override
  String get ecuStudioSimStopReasonLifecycleEpochChanged =>
      '模擬事前檢查後，應用程式的執行狀態已變更。';

  @override
  String get ecuStudioSimStopReasonLinkOwnershipLost => '模擬器已無法獨占連線。';

  @override
  String get ecuStudioSimStopReasonSupplyStale => '模擬供電電壓讀值的時間不在有效範圍內。';

  @override
  String get ecuStudioSimStopReasonSupplyOutOfRange => '模擬供電電壓讀值超出允許範圍。';

  @override
  String get ecuStudioSimStopReasonSupplyNotMeasured => '模擬器沒有可用的供電電壓量測值。';

  @override
  String get ecuStudioSimStopReasonStationaryObservationStale =>
      '目前無法確認模擬車輛是否靜止。';

  @override
  String get ecuStudioSimStopReasonIdentityChanged => '模擬 ECU 的識別資料與事前檢查時不符。';

  @override
  String get ecuStudioSimStopReasonIdentityNotObserved => '無法讀取模擬 ECU 的識別資料。';

  @override
  String get ecuStudioSimStopReasonReadFailed => '模擬器無法讀取指定的記憶體區塊。';

  @override
  String get ecuStudioSimStopReasonBackupMismatch => '模擬記憶體的讀取結果與備份不符。';

  @override
  String get ecuStudioSimStopReasonBackupNotRepeatable => '模擬器無法確認兩次備份讀取的內容一致。';

  @override
  String get ecuStudioSimStopReasonBackupIncomplete => '模擬器未能完整讀取核對備份所需的資料。';

  @override
  String get ecuStudioSimStopReasonDispatchNotSent => '模擬器未送出最後一個請求。';

  @override
  String get ecuStudioSimStopReasonDispatchUncertain => '模擬器無法確認最後一個請求是否生效。';

  @override
  String get ecuStudioSimStopReasonDispatchRefusedByEcu => '模擬 ECU 拒絕了最後一個請求。';

  @override
  String get ecuStudioSimStopReasonVerifyMismatch => '驗證結果顯示資料與模擬映像檔不符。';

  @override
  String get ecuStudioSimStopReasonVerifyNotObserved => '模擬器未取得可用的驗證結果。';

  @override
  String get ecuStudioSimStopReasonPostObservationFailed => '無法確認模擬 ECU 的最終狀態。';

  @override
  String get ecuStudioSimStopReasonPostIdentityMismatch =>
      '最後檢查未能確認模擬 ECU 的身分、模式與校正資料皆符合預期。';

  @override
  String get ecuStudioSimStopReasonJournalFailure => '模擬器無法儲存工作階段紀錄。';

  @override
  String get ecuStudioSimStopReasonRestoredFromJournal => '重新啟動後，模擬工作階段僅能用於觀察。';

  @override
  String get ecuStudioSimStopReasonObservedAfterInterruption =>
      '模擬器已在中斷後嘗試觀察模型狀態。';

  @override
  String ecuStudioSimStopNextPreflight(String reason) {
    return '$reason請重新執行事前檢查。';
  }

  @override
  String ecuStudioSimStopNextObserve(String reason) {
    return '$reason請觀察模擬 ECU，查看目前狀態。';
  }

  @override
  String ecuStudioSimStopNextReview(String reason) {
    return '$reason請查看模擬結果與紀錄，瞭解復原詳情。';
  }

  @override
  String get ecuStudioSimVehicleStationarityUnconfirmed => '目前無法確認模擬車輛是否靜止。';

  @override
  String get ecuStudioSimArchiveHistory => '封存模擬紀錄並重新開始';

  @override
  String get ecuStudioSimArchiveConfirmation =>
      '要結束這個結果尚未確定的模擬工作階段嗎？模擬器會將紀錄與現有檢查點封存在此裝置上以日期命名的資料夾中，然後建立新的紀錄。';

  @override
  String get ecuStudioSimArchiveFailed => '無法確認封存是否完成。請從紀錄重新啟動模擬器，檢查已儲存的紀錄。';

  @override
  String get ecuStudioRomHashCopyFailed => '無法複製雜湊值。';

  @override
  String ecuStudioExportCopyRefused(String name) {
    return '未儲存 $name 的副本：你選擇的位置不接受這個檔案。';
  }

  @override
  String ecuStudioExportCopyExists(String name) {
    return '未儲存 $name 的副本：你選擇的文件已有內容，本 App 不會覆寫任何文件。請重新儲存並使用新的名稱。';
  }

  @override
  String get ecuStudioExportSaveCopyUnavailable =>
      '這個版本在這台電腦上無法把副本儲存到 App 之外。檔案會留在 App 的儲存空間，直到你將它刪除。';

  @override
  String get ecuStudioRomPickIncomplete => '系統無法交出所有選擇的檔案，因此沒有使用其中任何一個。';

  @override
  String get ecuStudioRomLengthMismatch => '讀到的位元組數與系統回報的檔案大小不符，因此沒有使用這個檔案。';

  @override
  String get ecuStudioRomSaveFailedStale =>
      '未寫入任何內容：顯示摘要後編輯內容已有變動。請檢視變更後再匯出一次。';

  @override
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes) {
    return '已變更的儲存格：至少 $cells 個（清單只列到這裡），分布於 $tables 個表格。與已開啟檔案不同的位元組：$bytes 個。';
  }

  @override
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes) {
    return '變更內容：至少 $cells 個表格儲存格（清單只列到這裡）；與已開啟檔案相比有 $bytes 個位元組不同。';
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
    return '第 $rowFirst 至 $rowLast 列（共 $rows 列），第 $columnFirst 至 $columnLast 欄（共 $columns 欄）。';
  }

  @override
  String get ecuStudioRomGridPreviousRows => '前面的列';

  @override
  String get ecuStudioRomGridNextRows => '後面的列';

  @override
  String get ecuStudioRomGridPreviousColumns => '前面的欄';

  @override
  String get ecuStudioRomGridNextColumns => '後面的欄';

  @override
  String ecuStudioExportCopyHandedOver(String name) {
    return '已將 $name 交給你選擇的位置。本 App 無法在那裡讀回確認；若是雲端資料夾，可能仍在上傳中。';
  }

  @override
  String ecuStudioExportCopyReadBack(String name) {
    return '已將 $name 寫入你選擇的位置，並讀回確認內容相同。若是雲端資料夾，可能仍在上傳中。';
  }

  @override
  String ecuStudioExportCopyLeftBehind(String name) {
    return '未儲存 $name 的副本。你選擇的文件可能仍留在該位置，內容是空的或只有不完整的副本。';
  }

  @override
  String ecuStudioExportDamaged(String name) {
    return '$name 已與匯出時記錄的內容不符，因此沒有交出任何內容。';
  }

  @override
  String ecuStudioExportPairDeleted(String name) {
    return '已從本 App 刪除 $name 及同一匯出的另一個檔案。';
  }

  @override
  String ecuStudioExportDeletePairBody(String name, String partner) {
    return '此匯出的兩個檔案 $name 與 $partner 將從本 App 的儲存空間移除。你另存到其他位置的副本不受影響。此動作無法復原。';
  }

  @override
  String get ecuStudioExportFilesWithheld =>
      '此資料夾中有些項目未列出：它們不屬於本 App 能確認的完整匯出，已原樣保留。';

  @override
  String get ecuStudioExportSaveCopyInDocuments =>
      '這台電腦不提供「儲存副本」：你的匯出檔案已在「文件」資料夾的 ecu_studio 中，請直接從那裡複製。';

  @override
  String get ecuStudioRomSaveFailedWithdrawn => '未保留任何內容：寫入匯出檔案時，ECU 工作室已被關閉。';

  @override
  String get ecuStudioSimJournalFolderMissing => '模擬紀錄資料夾遺失。請還原資料夾，再從紀錄重新啟動。';

  @override
  String get ecuStudioSimJournalFileMissing => '模擬紀錄檔遺失。請先復原紀錄。';

  @override
  String get ecuStudioSimJournalReadFailed => '無法讀取模擬紀錄。請檢查儲存空間，再從紀錄重新啟動。';

  @override
  String get ecuStudioSimCounterScope => '模擬器啟動或重設後的模型計數';

  @override
  String ecuStudioSimBackendAttempts(int count) {
    return '模擬後端嘗試次數：$count';
  }

  @override
  String ecuStudioSimBackendMutatingAttempts(int count) {
    return '模擬後端嘗試變更狀態的次數：$count';
  }

  @override
  String ecuStudioSimSessionMutatingCalls(int count) {
    return '模擬工作階段發出的狀態變更呼叫次數：$count';
  }

  @override
  String get ecuStudioAccessTitle => 'ECU 工作室 (實驗功能)';

  @override
  String get ecuStudioAccessConsent =>
      'ECU 工作室是實驗功能，尚未以實體轉接器或 ECU 驗證。車輛連線僅供讀取，本 App 未提供 ECU 程式寫入功能。';

  @override
  String get ecuStudioAccessEnable => '啟用唯讀存取';

  @override
  String get ecuStudioAccessSaveFailed => '無法儲存設定。重新開啟 App 後請再次確認。';

  @override
  String get ecuStudioAccessOpen => '開啟 ECU 工作室';

  @override
  String get ecuStudioAccessDisabled => 'ECU 工作室已關閉。可在設定的實驗功能中啟用。';

  @override
  String get ecuStudioHubNotice =>
      '請停妥車輛後再操作。本實驗功能僅供讀取車輛資料，無法寫入 ECU。工作室沒有車速讀值，不會依車速鎖定操作。';

  @override
  String get ecuStudioHubAdapter => 'USB 轉接器';

  @override
  String get ecuStudioHubConfig => '僅支援 ISO 15765，11 位元 CAN，500 kbit/s。';

  @override
  String get ecuStudioHubBackground => 'Android 可能會終止背景工作階段。關閉 ECU 工作室即會釋放轉接器。';

  @override
  String get ecuStudioHubIdle => '尚無轉接器工作階段';

  @override
  String get ecuStudioHubListing => '正在尋找 USB 轉接器';

  @override
  String get ecuStudioHubCandidates => '選擇已接上的裝置';

  @override
  String get ecuStudioHubEmpty => '找不到 OpenPort 裝置。請檢查 USB 線。';

  @override
  String get ecuStudioHubRequesting => '等候 USB 存取權限';

  @override
  String get ecuStudioHubOpening => '正在連線並辨識轉接器';

  @override
  String get ecuStudioHubIdentified => '已辨識轉接器';

  @override
  String get ecuStudioHubOpeningChannel => '正在開啟 CAN 通道';

  @override
  String get ecuStudioHubChannelOpen => 'CAN 通道已開啟';

  @override
  String get ecuStudioHubClosed => '轉接器工作階段已關閉';

  @override
  String get ecuStudioHubList => '尋找 USB 裝置';

  @override
  String ecuStudioHubSelect(String device) {
    return '要求存取 $device';
  }

  @override
  String get ecuStudioHubOpenChannel => '開啟 CAN 通道';

  @override
  String get ecuStudioHubClose => '關閉工作階段';

  @override
  String ecuStudioHubFirmware(String version) {
    return '轉接器韌體 $version';
  }

  @override
  String get ecuStudioHubMeasure => '讀取轉接器第 16 腳位';

  @override
  String get ecuStudioHubPinUnknown => '尚無轉接器第 16 腳位讀值。';

  @override
  String get ecuStudioHubNoHost => '無法使用 USB 主機模式。請使用支援此模式的 Android 手機或平板。';

  @override
  String get ecuStudioHubDetached => '轉接器已拔除。請重新接上後再尋找裝置。';

  @override
  String get ecuStudioHubChanged => 'USB 裝置已變更。請重新尋找並選取裝置。';

  @override
  String get ecuStudioHubWrongDevice => '不支援此裝置。請選擇 OpenPort 2.0。';

  @override
  String get ecuStudioHubBootloader => '轉接器處於開機載入模式。請以一般模式重新連接。';

  @override
  String get ecuStudioHubStorage => '轉接器處於儲存模式。請取出 microSD 卡後重新連接。';

  @override
  String get ecuStudioHubInterface => '缺少 USB 資料介面。請選擇一般模式的 OpenPort。';

  @override
  String get ecuStudioHubEndpoints => 'USB 端點不符。請選擇相容的 OpenPort。';

  @override
  String get ecuStudioHubDenied => 'USB 權限未獲准。請重新選取裝置以要求存取。';

  @override
  String get ecuStudioHubRevoked => 'USB 權限已撤銷。請重新要求存取。';

  @override
  String get ecuStudioHubGrant => '尚未取得 USB 權限。請選取裝置以要求存取。';

  @override
  String get ecuStudioHubBusy => '轉接器忙碌中。請等候目前的 USB 操作完成。';

  @override
  String get ecuStudioHubTimeout => 'USB 要求逾時。請檢查轉接器連接狀態。';

  @override
  String get ecuStudioHubIo => 'USB 通訊失敗。請先檢查線材再建立新的工作階段。';

  @override
  String get ecuStudioHubAdapterFault => '轉接器未能完成指令。請檢查連接狀態與模式。';

  @override
  String get ecuStudioHubUnknownWrite => '指令可能已送出。請先檢查轉接器再建立新的工作階段。';

  @override
  String get ecuStudioHubElm => 'ELM 已連線。請先中斷 ELM 連線再使用 OpenPort。';

  @override
  String get ecuStudioHubOwner => '已在本機關閉工作階段。';

  @override
  String get ecuStudioHubIdentity => 'ECU 識別資料';

  @override
  String get ecuStudioHubReadIdentity => '讀取 ECU 識別資料';

  @override
  String get ecuStudioHubNotRead => '尚未讀取識別資料。';

  @override
  String get ecuStudioHubReadingIdentity => '正在讀取 ECU 識別資料';

  @override
  String get ecuStudioHubInterrupted => '識別資料讀取中斷。請檢查轉接器連接狀態。';

  @override
  String get ecuStudioHubProfilesFailed => '無法載入內建設定檔。請重新開啟 ECU 工作室後再檢查。';

  @override
  String ecuStudioHubResponder(String address) {
    return '回應的 ECU 位址 $address';
  }

  @override
  String get ecuStudioHubVin => '車身號碼 (VIN)';

  @override
  String get ecuStudioHubCal => '校正 ID';

  @override
  String get ecuStudioHubCvns => '校正驗證碼 (CVN)';

  @override
  String get ecuStudioHubName => 'ECU 名稱';

  @override
  String get ecuStudioHubShowVin => '顯示完整車身號碼';

  @override
  String get ecuStudioHubHideVin => '隱藏車身號碼';

  @override
  String ecuStudioHubRaw(String field) {
    return '顯示$field的原始位元組';
  }

  @override
  String get ecuStudioHubOk => '已收到數值';

  @override
  String get ecuStudioHubAbsent => '未回報數值';

  @override
  String get ecuStudioHubUnsupported => '此 ECU 不支援';

  @override
  String get ecuStudioHubMalformed => '回應格式異常';

  @override
  String get ecuStudioHubNegative => 'ECU 回覆否定回應';

  @override
  String get ecuStudioHubSingle => '僅回報一組車身號碼';

  @override
  String get ecuStudioHubConflict => '各 ECU 回報的車身號碼不一致';

  @override
  String get ecuStudioHubProfile => 'ECU 設定檔';

  @override
  String get ecuStudioHubProfileUnknown => '設定檔未知';

  @override
  String get ecuStudioHubCandidate => '候選設定檔。下列項目仍待確認：';

  @override
  String get ecuStudioHubAmbiguous => '符合多個設定檔';

  @override
  String get ecuStudioHubExact => '設定檔完全相符';

  @override
  String get ecuStudioHubHardware => '硬體零件編號';

  @override
  String get ecuStudioHubMarket => '車輛銷售市場';

  @override
  String get ecuStudioHubYear => '車輛年式';

  @override
  String get ecuStudioHubTransmission => '變速箱型式';

  @override
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified) {
    return '證據項目：已確認 $confirmed 項，推論 $inferred 項，未驗證 $unverified 項。';
  }

  @override
  String get ecuStudioHubSynthetic => '模擬 ECU 設定檔';

  @override
  String get ecuStudioHubOperations => '操作資格';

  @override
  String get ecuStudioHubAllowed => '設定檔規則允許';

  @override
  String get ecuStudioHubBlocked => '設定檔規則封鎖';

  @override
  String get ecuStudioHubGenericRead => '通用 OBD 讀取';

  @override
  String get ecuStudioHubEnhanced => '進階資料紀錄';

  @override
  String get ecuStudioHubBackup => 'ECU 韌體備份';

  @override
  String get ecuStudioHubEdit => '離線 ROM 編輯';

  @override
  String get ecuStudioHubBench => '測試台 ECU 程式寫入';

  @override
  String get ecuStudioHubLive => '實車 ECU 程式寫入';

  @override
  String get ecuStudioHubNeedIdentity => '需要實車識別資料。';

  @override
  String get ecuStudioHubNotLive => '識別資料並非來自實車。';

  @override
  String get ecuStudioHubNeedProfile => '尚未辨識出 ECU 設定檔。';

  @override
  String get ecuStudioHubNeedExact => '目前僅有候選設定檔。';

  @override
  String get ecuStudioHubRevokedProfile => '此設定檔已撤銷。';

  @override
  String get ecuStudioHubNotGranted => '此設定檔未授權這項操作。';

  @override
  String get ecuStudioHubLowTier => '證據未達所需的驗證等級。';

  @override
  String get ecuStudioHubFixtureOnly => '模擬設定檔無法授權實車操作。';

  @override
  String get ecuStudioHubTools => '工作室工具';

  @override
  String get ecuStudioHubRomTool => '離線 ROM 工作區';

  @override
  String get ecuStudioHubLoggerTool => '診斷紀錄器';

  @override
  String get ecuStudioHubSimTool => '模擬 ECU，不會透過轉接器傳輸';

  @override
  String get ecuStudioHubIdentifyFailed => '無法辨識轉接器。請以一般模式重新連接。';

  @override
  String get ecuStudioHubDemo => '示範識別資料 (模擬)';

  @override
  String get ecuStudioHubReplay => '來自回放的識別資料';

  @override
  String get ecuStudioHubImported => '匯入的識別資料';

  @override
  String get ecuStudioHubOtherIdentity => '此設定檔比對結果屬於另一組識別資料。';

  @override
  String get ecuStudioHubOldProfile => '此設定檔版本已非現行版本。';

  @override
  String get ecuStudioHubMissingCal => '預期的 ECU 未回報相符的校正 ID。';

  @override
  String get ecuStudioHubNone => '沒有已知位址的 ECU 回報有效車身號碼';

  @override
  String ecuStudioHubReading(int mv, String date, String time) {
    return '轉接器第 16 腳位於 $date $time 測得 $mv mV。';
  }

  @override
  String ecuStudioHubObservedAge(int seconds) {
    return '$seconds 秒前測得';
  }

  @override
  String get ecuStudioHubNoRaw => '未保留原始位元組。';

  @override
  String get ecuStudioHubPermissionPrompt => '已有 USB 權限要求。請回應 Android 的權限提示。';

  @override
  String get ecuStudioHubPermissionFailed => 'Android 無法要求 USB 存取權限。請重新選取裝置。';

  @override
  String get ecuStudioHubAlreadyOpen => '轉接器已有連線。請先關閉目前的工作階段。';

  @override
  String get ecuStudioHubReleasing => '上一個工作階段正在釋放 USB 介面。請等候作業完成。';

  @override
  String get ecuStudioHubEvents => '無法接收 USB 事件。請重新開啟 ECU 工作室。';

  @override
  String get ecuStudioHubOpenFailed => '無法開啟 USB 裝置。請重新連接裝置。';

  @override
  String get ecuStudioHubClaimFailed => '無法取得 USB 介面。請關閉正在使用轉接器的 App。';

  @override
  String get ecuStudioHubCancelled => '開啟 USB 裝置的作業已取消。請重新選取裝置。';

  @override
  String get ecuStudioHubPlatform => 'Android USB 服務發生錯誤。請重新啟動 App。';

  @override
  String get ecuStudioHubUsbReply => 'USB 服務傳回無法辨識的回覆。請重新啟動 App。';

  @override
  String get ecuStudioHubNotSent => 'USB 指令未送出。請檢查轉接器連接狀態。';

  @override
  String get ecuStudioHubRejected => '轉接器拒絕指令。請檢查運作模式。';

  @override
  String get ecuStudioHubAdapterReply => '轉接器回覆與預期不符。請檢查運作模式。';

  @override
  String get ecuStudioHubSyncLost => '轉接器資料串流失去同步。請重新連接轉接器。';

  @override
  String get ecuStudioHubStageChanged => '此指令不適用於工作階段目前的階段。請建立新的工作階段。';

  @override
  String get ecuStudioHubProfileNotTrusted => '此設定檔版本尚未獲准用於實車。';

  @override
  String get ecuStudioRomTitle => 'ROM 工作區';

  @override
  String get ecuStudioRomIntro => '此畫面的所有功能都只處理本機上的檔案，不會傳送任何資料到車輛、轉接器或網路。';

  @override
  String get ecuStudioRomFileSection => 'ROM 檔案';

  @override
  String get ecuStudioRomFileEmptyTitle => '尚未開啟 ROM 檔案';

  @override
  String get ecuStudioRomFileEmptyBody =>
      '開啟你自己擁有的 ROM 檔案即可檢視其中的表格。檔案會讀入記憶體，不會上傳。在 Android 上，選擇檔案時會在本 App 的快取中產生一份暫存副本；App 用完該檔案後會立即刪除這份副本。';

  @override
  String get ecuStudioRomOpenFile => '開啟 ROM 檔案';

  @override
  String get ecuStudioRomOpenAnotherFile => '開啟其他 ROM 檔案';

  @override
  String get ecuStudioRomFileNameLabel => '檔案名稱';

  @override
  String get ecuStudioRomFileLengthLabel => '長度（位元組）';

  @override
  String get ecuStudioRomHashLabel => '內容雜湊值（SHA-256）';

  @override
  String get ecuStudioRomCopyHash => '複製完整雜湊值';

  @override
  String get ecuStudioRomHashCopied => '已複製雜湊值。';

  @override
  String get ecuStudioRomProvenanceImported =>
      '匯入的檔案。其中哪些位元組確實是從 ECU 讀出的，目前無從得知。';

  @override
  String ecuStudioRomProvenanceManifest(int read, int total) {
    return '資訊清單記載 $total 個位元組中有 $read 個是從 ECU 讀出的。本 App 無法查證這項記載。';
  }

  @override
  String get ecuStudioRomOriginDesktopImport => '資訊清單記載的來源：由桌面工具匯入。';

  @override
  String get ecuStudioRomOriginEcuReadback => '資訊清單記載的來源：從 ECU 讀回。';

  @override
  String get ecuStudioRomOriginSynthetic => '資訊清單記載的來源：合成的測試資料，並非來自車輛。';

  @override
  String get ecuStudioRomOriginEditedExport => '資訊清單記載的來源：由另一個映像檔編輯後匯出。';

  @override
  String get ecuStudioRomOpenManifest => '開啟備份資訊清單';

  @override
  String get ecuStudioRomRemoveManifest => '移除資訊清單';

  @override
  String get ecuStudioRomManifestFileLabel => '資訊清單檔案';

  @override
  String get ecuStudioRomManifestNone => '尚未為此檔案開啟資訊清單。';

  @override
  String get ecuStudioRomManifestValidated =>
      '資訊清單與此檔案相符：長度相同、雜湊值相同，且其宣告的填充位元組確實存在。';

  @override
  String get ecuStudioRomManifestLengthMismatch => '資訊清單描述的檔案長度與此檔案不同。';

  @override
  String get ecuStudioRomManifestShaMismatch => '資訊清單描述的是不同的內容：其雜湊值與此檔案不同。';

  @override
  String get ecuStudioRomManifestFillMismatch => '資訊清單宣告了一段填充區域，但此檔案中並沒有。';

  @override
  String get ecuStudioRomImageEmpty => '檔案是空的。';

  @override
  String get ecuStudioRomImageOversize => '檔案超過此工作區可接受的 8 MiB。';

  @override
  String get ecuStudioRomImageNonByte => '檔案內容不是位元組序列。';

  @override
  String get ecuStudioRomPickerFailed => '無法開啟檔案選擇視窗。';

  @override
  String get ecuStudioRomReadFailed => '無法讀取檔案。';

  @override
  String get ecuStudioRomDuplicateFileName => '有兩個檔案的名稱相同。請將其中一個改名後再匯入。';

  @override
  String get ecuStudioRomManifestTooLarge => '資訊清單超過本 App 可接受的大小。';

  @override
  String get ecuStudioRomManifestNotJson => '這不是本 App 寫出的資訊清單：檔案不是 JSON 物件。';

  @override
  String get ecuStudioRomManifestUnknownKey => '資訊清單含有本 App 不認得的欄位。';

  @override
  String get ecuStudioRomManifestMissingKey => '資訊清單缺少必要欄位。';

  @override
  String get ecuStudioRomManifestWrongType => '資訊清單的某個欄位型別不正確。';

  @override
  String get ecuStudioRomManifestSchemaVersion => '資訊清單使用本 App 不支援的結構版本。';

  @override
  String get ecuStudioRomManifestUnknownValue => '資訊清單的某個欄位含有本 App 不認得的值。';

  @override
  String get ecuStudioRomManifestInvalidValue => '資訊清單的某個欄位含有無效的值。';

  @override
  String get ecuStudioRomManifestCoverage => '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。';

  @override
  String get ecuStudioRomManifestContradiction => '資訊清單的欄位彼此矛盾。';

  @override
  String ecuStudioRomDetailCode(String code) {
    return '原因代碼：$code';
  }

  @override
  String ecuStudioRomDetailField(String field) {
    return '有問題的欄位：$field';
  }

  @override
  String ecuStudioRomDetailFile(String file) {
    return '有問題的檔案：$file';
  }

  @override
  String ecuStudioRomDetailSubject(String subject) {
    return '此拒絕原因指出的項目：$subject';
  }

  @override
  String get ecuStudioRomProfileSection => 'ECU 設定檔';

  @override
  String get ecuStudioRomProfileIntro =>
      '請選擇此檔案所對應的 ECU。這項選擇是你的聲明；App 不會從檔案或檔名自動判斷。';

  @override
  String get ecuStudioRomChooseProfile => '選擇 ECU 設定檔';

  @override
  String get ecuStudioRomProfilePickerTitle => '此檔案對應哪一個 ECU？';

  @override
  String get ecuStudioRomProfileNoneOption => '不選擇設定檔';

  @override
  String ecuStudioRomProfileStatement(String id, int revision) {
    return '你的聲明：此檔案對應設定檔 $id，修訂版 $revision。';
  }

  @override
  String ecuStudioRomProfileRowDetail(String mcu, int size) {
    return '微控制器 $mcu，ROM 大小 $size 位元組';
  }

  @override
  String get ecuStudioRomProfilesLoading => '正在載入內建的 ECU 設定檔';

  @override
  String get ecuStudioRomProfilesEmpty => '此版本沒有內建任何 ECU 設定檔，因此表格僅供檢視。';

  @override
  String get ecuStudioRomProfilesError => '無法載入內建的 ECU 設定檔，因此無法選擇。';

  @override
  String get ecuStudioRomProfileSynthetic => '測試用的合成設定檔，並未描述任何真實的 ECU。';

  @override
  String ecuStudioRomProfileSizes(int expected, int actual) {
    return '設定檔中的 ROM 大小：$expected 位元組。此檔案長度：$actual 位元組。';
  }

  @override
  String get ecuStudioRomProfileCompatNone => '尚未選擇設定檔，因此表格僅供檢視。';

  @override
  String get ecuStudioRomProfileCompatMatch =>
      '檔案長度與設定檔的 ROM 大小相同。除此之外，並未以設定檔核對檔案的其他內容。';

  @override
  String get ecuStudioRomProfileCompatMismatch =>
      '檔案長度與設定檔的 ROM 大小不同，因此表格僅供檢視。';

  @override
  String get ecuStudioRomTierSynthetic => '此設定檔的依據：合成的測試資料，背後沒有真實的 ECU。';

  @override
  String get ecuStudioRomTierNeedsSource => '此設定檔的依據：尚無經審閱的來源。';

  @override
  String get ecuStudioRomTierNeedsBench => '此設定檔的依據：來源已經審閱，但尚未在測試台上驗證。';

  @override
  String get ecuStudioRomTierBench => '此設定檔的依據：已在測試台上驗證，尚未在車輛上驗證。';

  @override
  String get ecuStudioRomTierVehicle => '此設定檔的依據：已在車輛上驗證。';

  @override
  String get ecuStudioRomEditBlockRevoked => '此設定檔已被撤銷，因此無法編輯。';

  @override
  String get ecuStudioRomEditBlockNotCurrent => '此設定檔不是內建設定檔中的現行版本，因此無法編輯。';

  @override
  String get ecuStudioRomEditBlockNotGranted => '此設定檔未授予離線編輯，因此無法編輯。';

  @override
  String get ecuStudioRomEditBlockOther => '此設定檔的某項規則因本畫面未列出的原因而禁止編輯，因此無法編輯。';

  @override
  String get ecuStudioRomDefinitionSection => '定義檔';

  @override
  String get ecuStudioRomDefinitionIntro =>
      '請匯入此 ROM 的 XML 定義檔（RomRaider 或 EcuFlash 格式）。一份定義可能需要多個檔案。';

  @override
  String get ecuStudioRomImportDefinitions => '匯入定義檔';

  @override
  String get ecuStudioRomClearDefinitions => '移除所有定義檔';

  @override
  String get ecuStudioRomDefinitionNone => '尚未匯入定義檔。';

  @override
  String ecuStudioRomDefinitionIdsFound(int count) {
    return '在檔案中找到的定義數：$count';
  }

  @override
  String get ecuStudioRomDefinitionChoose => '找到多份定義。請選擇適用於此檔案的那一份；App 不會替你選。';

  @override
  String get ecuStudioRomChooseDefinition => '選擇定義';

  @override
  String get ecuStudioRomSearchDefinitions => '依 ID 搜尋定義';

  @override
  String get ecuStudioRomNoDefinitionMatches => '沒有符合搜尋的定義 ID。';

  @override
  String ecuStudioRomDefinitionChosen(String id) {
    return '已選擇的定義：$id';
  }

  @override
  String ecuStudioRomDefinitionChain(String chain) {
    return '繼承順序（由基底開始）：$chain';
  }

  @override
  String get ecuStudioRomWorking => '正在處理檔案';

  @override
  String get ecuStudioRomDefCompatNone => '尚未選擇定義，因此無法列出表格。';

  @override
  String get ecuStudioRomDefCompatMatch => '定義與此檔案相符：大小與內部 ID 都一致。';

  @override
  String get ecuStudioRomDefCompatSize => '大小不符：此定義適用於不同大小的檔案。表格僅供檢視。';

  @override
  String get ecuStudioRomDefCompatId => 'ID 不符：此檔案的內部 ID 與定義不同。表格僅供檢視。';

  @override
  String get ecuStudioRomDefCompatNotCheckable =>
      '無法核對：此定義沒有提供可用來確認它屬於此檔案的資訊。表格僅供檢視。';

  @override
  String get ecuStudioRomDefFailEmptySet => '沒有提供任何定義檔。';

  @override
  String ecuStudioRomDefFailTooManyFiles(int limit) {
    return '檔案過多：一組最多 $limit 個。';
  }

  @override
  String ecuStudioRomDefFailSetTooLarge(int limit) {
    return '所有檔案合計超過 $limit MiB 的上限。';
  }

  @override
  String ecuStudioRomDefFailFileTooLarge(int limit) {
    return '檔案過大：有檔案超過 $limit MiB 的上限。';
  }

  @override
  String get ecuStudioRomDefFailFileEmpty => '有定義檔是空的。';

  @override
  String get ecuStudioRomDefFailFileName => '有檔案名稱不能作為定義名稱使用。';

  @override
  String get ecuStudioRomDefFailEncoding => '無法讀取某個檔案的文字編碼。';

  @override
  String get ecuStudioRomDefFailDoctype =>
      '有檔案含有本 App 不接受的 DOCTYPE 宣告：格式錯誤，或宣告了元素與屬性清單以外的內容。單純的 DOCTYPE 行可以接受。';

  @override
  String get ecuStudioRomDefFailEntity => '有檔案宣告或使用了標準以外的 XML 實體。這類檔案一律拒絕。';

  @override
  String get ecuStudioRomDefFailMalformedXml => '有檔案不是格式正確的 XML。';

  @override
  String get ecuStudioRomDefFailXmlLimit => '有檔案超過 XML 讀取器的限制。';

  @override
  String get ecuStudioRomDefFailUnexpectedRoot =>
      '有檔案既不是 RomRaider 定義，也不是 EcuFlash 定義。';

  @override
  String get ecuStudioRomDefFailMixedFormat =>
      '同一條繼承鏈混用了 RomRaider 與 EcuFlash 定義。';

  @override
  String get ecuStudioRomDefFailMissingId => '有定義缺少 ID。';

  @override
  String get ecuStudioRomDefFailDuplicateId => '有兩份定義使用相同的 ID。';

  @override
  String get ecuStudioRomDefFailBadValue => '有定義含有無法讀取的數值或位元組順序。';

  @override
  String get ecuStudioRomDefFailDuplicateName => '有定義重複指定了相同的換算或相同的基底。';

  @override
  String get ecuStudioRomDefFailPathReference => '有定義以路徑參照其他檔案。只接受單純的名稱。';

  @override
  String get ecuStudioRomDefFailMissingBase =>
      '缺少基底：有定義繼承自不在已匯入檔案中的定義。請匯入包含該定義的檔案。';

  @override
  String get ecuStudioRomDefFailCycle => '繼承循環：這些定義互相繼承，形成循環。';

  @override
  String get ecuStudioRomDefFailTooDeep => '繼承鏈超過 8 層。';

  @override
  String get ecuStudioRomDefFailUnknownDefinition => '所選的定義不在已匯入的檔案中。';

  @override
  String get ecuStudioRomTablesSection => '校正表格';

  @override
  String get ecuStudioRomTablesNeedDefinition => '請先選擇定義，才能列出此檔案的表格。';

  @override
  String ecuStudioRomCountEditable(int count) {
    return '可編輯：$count';
  }

  @override
  String ecuStudioRomCountViewOnly(int count) {
    return '僅供檢視：$count';
  }

  @override
  String ecuStudioRomCountUnavailable(int count) {
    return '無法顯示：$count';
  }

  @override
  String get ecuStudioRomSearchTables => '依名稱搜尋表格';

  @override
  String get ecuStudioRomNoTableMatches => '沒有符合搜尋的表格。';

  @override
  String get ecuStudioRomUncategorized => '未分類';

  @override
  String get ecuStudioRomOpenTable => '開啟表格';

  @override
  String get ecuStudioRomTierEditable => '可編輯';

  @override
  String get ecuStudioRomTierViewOnly => '僅供檢視';

  @override
  String get ecuStudioRomTierUnavailable => '無法顯示';

  @override
  String get ecuStudioRomWhyUnresolved => '定義缺少讀取此表格所需的資訊（位址、儲存型別、大小或位元組順序）。';

  @override
  String get ecuStudioRomWhyUnsupported => '定義在此表格使用了本 App 無法解碼的功能。';

  @override
  String get ecuStudioRomWhyInvalid => '此表格的定義自相矛盾或無法讀取。';

  @override
  String get ecuStudioRomWhyOutsideImage => '此表格或其某個軸位於檔案範圍之外。';

  @override
  String get ecuStudioRomWhyDefSize => '此定義適用於不同大小的檔案。';

  @override
  String get ecuStudioRomWhyDefId => '此檔案的內部 ID 與定義不同。';

  @override
  String get ecuStudioRomWhyDefNotCheckable => '無法確認此定義是否屬於此檔案。';

  @override
  String get ecuStudioRomWhyNoInverse => '定義沒有提供將數值換回儲存資料的公式。';

  @override
  String get ecuStudioRomWhyInverseInvalid => '定義的反向公式無法讀取。';

  @override
  String get ecuStudioRomWhyInverseInconsistent => '定義的反向公式無法還原其正向公式的結果。';

  @override
  String get ecuStudioRomWhyNothingToEdit => '此項目是固定的標籤，而不是儲存在檔案中的數值。';

  @override
  String get ecuStudioRomWhyNoProfile => '尚未選擇 ECU 設定檔。';

  @override
  String get ecuStudioRomWhyProfileGeometry => '檔案長度與所選設定檔的 ROM 大小不同。';

  @override
  String get ecuStudioRomWhyProtected => '此表格碰到設定檔標示為受保護的區域。';

  @override
  String get ecuStudioRomWhyUnreadable => '此表格碰到設定檔標示為無法經由 OBD 讀取的區域。';

  @override
  String get ecuStudioRomWhyChecksumRegion => '此表格碰到設定檔保留給檢查碼表的區域。';

  @override
  String get ecuStudioRomWhyChecksumTable => '此表格與檢查碼表本身重疊。';

  @override
  String get ecuStudioRomWhyInternalId => '此表格涵蓋了定義用來辨識此檔案的位元組。';

  @override
  String get ecuStudioRomWhyManifestMismatch =>
      '已開啟的資訊清單描述的不是此檔案。請開啟正確的資訊清單，或移除目前這份。';

  @override
  String get ecuStudioRomWhyCoverageFill => '資訊清單記載這些位元組是填充資料，而不是從 ECU 讀出的內容。';

  @override
  String get ecuStudioRomWhyCoverageNotRead => '資訊清單記載這些位元組並未從 ECU 讀出。';

  @override
  String ecuStudioRomTableSize(int columns, int rows) {
    return '$columns 欄 × $rows 列';
  }

  @override
  String ecuStudioRomTableUnits(String units) {
    return '數值單位：$units';
  }

  @override
  String get ecuStudioRomUnitNotStated => '未標示單位';

  @override
  String ecuStudioRomAxisColumns(String name, String units) {
    return '欄軸：$name（$units）';
  }

  @override
  String ecuStudioRomAxisRows(String name, String units) {
    return '列軸：$name（$units）';
  }

  @override
  String ecuStudioRomCellLabel(int row, int column) {
    return '第 $row 列，第 $column 欄';
  }

  @override
  String ecuStudioRomCellLabelChanged(int row, int column) {
    return '第 $row 列，第 $column 欄，已變更';
  }

  @override
  String get ecuStudioRomChangedMark => '已改';

  @override
  String get ecuStudioRomNoScaledValue => '無數值';

  @override
  String get ecuStudioRomSelectCellHint => '選取儲存格即可查看其數值。';

  @override
  String ecuStudioRomSelectedCell(int row, int column) {
    return '已選取的儲存格：第 $row 列，第 $column 欄';
  }

  @override
  String ecuStudioRomScaledValue(String value) {
    return '換算後數值：$value';
  }

  @override
  String get ecuStudioRomScaledValueUnavailable => '換算後數值：無法依定義計算';

  @override
  String ecuStudioRomRawValue(String value) {
    return '儲存的原始值：$value';
  }

  @override
  String get ecuStudioRomAdvancedToggle => '顯示位址與原始位元組';

  @override
  String ecuStudioRomCellAddress(String address) {
    return '在檔案中的位移：$address';
  }

  @override
  String ecuStudioRomCellOriginalBytes(String bytes) {
    return '已開啟檔案中的位元組（編輯前）：$bytes';
  }

  @override
  String get ecuStudioRomViewStatusOk => '顯示的是工作副本中的數值，包含你的編輯。';

  @override
  String get ecuStudioRomViewStatusUnknown => '所選的定義中沒有此表格。';

  @override
  String get ecuStudioRomViewStatusUnavailable => '此表格無法顯示，原因如下。';

  @override
  String ecuStudioRomEditFieldLabel(String units) {
    return '新數值（$units）';
  }

  @override
  String get ecuStudioRomEditApply => '寫入工作副本';

  @override
  String get ecuStudioRomEditNotANumber => '請輸入數字。';

  @override
  String ecuStudioRomEditStored(String stored, String requested) {
    return '四捨五入後實際儲存：$stored。你輸入的是 $requested。';
  }

  @override
  String get ecuStudioRomEditRejectNotEditable => '未寫入任何內容：此表格僅供檢視。';

  @override
  String get ecuStudioRomEditRejectCellRange => '未寫入任何內容：該儲存格不在表格範圍內。';

  @override
  String get ecuStudioRomEditRejectNonFinite => '未寫入任何內容：該數值不是有限的數字。';

  @override
  String get ecuStudioRomEditRejectDeclaredRange => '未寫入任何內容：該數值超出定義為此表格宣告的範圍。';

  @override
  String get ecuStudioRomEditRejectStorageRange =>
      '未寫入任何內容：該數值超出此表格儲存型別可容納的範圍。';

  @override
  String get ecuStudioRomEditRejectInverse => '未寫入任何內容：定義的反向公式無法換算此數值。';

  @override
  String get ecuStudioRomEditRejectNoChange => '沒有變更：該儲存格已經儲存這個數值。';

  @override
  String get ecuStudioRomEditRejectInconsistent => '已捨棄這次編輯：它會改動此表格以外的位元組。';

  @override
  String get ecuStudioRomHistoryApplied => '編輯紀錄已移動一步。';

  @override
  String get ecuStudioRomHistoryNothing => '編輯紀錄中沒有可移動的步驟。';

  @override
  String get ecuStudioRomHistoryInconsistent => '已捨棄這個步驟：它會改動所屬表格以外的位元組。';

  @override
  String get ecuStudioRomUndo => '復原上一次編輯';

  @override
  String get ecuStudioRomRedo => '重做已復原的編輯';

  @override
  String get ecuStudioRomChangesSection => '你的編輯';

  @override
  String get ecuStudioRomChangesTitle => '檢視變更';

  @override
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes) {
    return '已變更的儲存格：$cells 個，分布於 $tables 個表格。與已開啟檔案不同的位元組：$bytes 個。';
  }

  @override
  String get ecuStudioRomNoChanges => '沒有變更。工作副本與已開啟的檔案相同。';

  @override
  String get ecuStudioRomReviewChanges => '檢視變更並匯出';

  @override
  String get ecuStudioRomChangedCellsHeading => '已變更的儲存格（變更前與變更後）';

  @override
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  ) {
    return '第 $row 列，第 $column 欄：$before 變為 $after';
  }

  @override
  String get ecuStudioRomChangedRangesHeading => '與已開啟檔案不同的位元組範圍';

  @override
  String ecuStudioRomByteRange(String start, String end, int count) {
    return '從 $start 到 $end（不含）：$count 個位元組';
  }

  @override
  String ecuStudioRomListFirstOf(int shown, int total) {
    return '僅顯示 $total 筆中的前 $shown 筆。';
  }

  @override
  String get ecuStudioRomListCut => '清單已被截短；實際項目比顯示的多。';

  @override
  String get ecuStudioRomChecksumHeading => '檢查碼狀態';

  @override
  String get ecuStudioRomChecksumUnknownLayout =>
      '本 App 不知道此 ROM 的檢查碼表位於何處。檢查碼不會被檢查，也不會被更新。';

  @override
  String get ecuStudioRomChecksumOutOfBounds => '所指定的檢查碼表位置在此檔案範圍之外。';

  @override
  String get ecuStudioRomChecksumReported => '已讀取工作副本的檢查碼表。';

  @override
  String get ecuStudioRomChecksumVerdictOk =>
      '每個啟用中的檢查碼項目都與其涵蓋的位元組相符。這並不代表 ECU 會接受此檔案。';

  @override
  String get ecuStudioRomChecksumVerdictDisabled => '所有檢查碼項目都標示為停用。';

  @override
  String get ecuStudioRomChecksumVerdictMismatch => '至少有一個檢查碼項目與其涵蓋的位元組不符。';

  @override
  String get ecuStudioRomChecksumVerdictUncomputable => '至少有一個檢查碼項目無法計算。';

  @override
  String get ecuStudioRomExport => '匯出為新檔案';

  @override
  String get ecuStudioRomExportTitle => '匯出前請確認';

  @override
  String ecuStudioRomExportChanged(int cells, int bytes) {
    return '變更內容：$cells 個表格儲存格；與已開啟檔案相比有 $bytes 個位元組不同。';
  }

  @override
  String get ecuStudioRomExportChecksumsNotUpdated =>
      '檢查碼未更新：本 App 不知道此 ROM 的檢查碼表位於何處。';

  @override
  String ecuStudioRomExportChecksumsUpdated(int count) {
    return '匯出檔中重新寫入的檢查碼項目數：$count。';
  }

  @override
  String ecuStudioRomExportHashOriginal(String hash) {
    return '已開啟檔案的雜湊值：$hash';
  }

  @override
  String ecuStudioRomExportHashNew(String hash) {
    return '匯出檔的雜湊值：$hash';
  }

  @override
  String get ecuStudioRomReviewNotEligible => '此匯出檔不符合燒錄審查的資格。';

  @override
  String get ecuStudioRomReviewEligible =>
      '本 App 沒有發現會讓此匯出檔被排除在燒錄審查之外的項目。本 App 本身無法燒錄 ECU。';

  @override
  String get ecuStudioRomReviewReasonsHeading => '不符合資格的原因';

  @override
  String get ecuStudioRomBlockerNoProfile => '未選擇 ECU 設定檔。';

  @override
  String get ecuStudioRomBlockerProfileGeometry => '檔案長度與設定檔的 ROM 大小不同。';

  @override
  String get ecuStudioRomBlockerNoDefinition => '未選擇定義。';

  @override
  String get ecuStudioRomBlockerNoManifest =>
      '此檔案沒有附帶備份資訊清單，因此沒有任何資料說明其位元組的來源。';

  @override
  String get ecuStudioRomBlockerManifestNotValidated => '資訊清單描述的不是此檔案。';

  @override
  String get ecuStudioRomBlockerNoChecksumLayout =>
      '本 App 不知道檢查碼表位於何處，因此檢查碼未更新。';

  @override
  String get ecuStudioRomBlockerChecksumEntries => '重新計算後，並非每個檢查碼項目都一致。';

  @override
  String get ecuStudioRomBlockerUnattributed => '部分已變更的位元組不屬於任何表格。';

  @override
  String get ecuStudioRomBlockerChangedNotEditable =>
      '某次編輯同時改動了與其共用位元組、且不可編輯的表格。';

  @override
  String get ecuStudioRomExportNewFileNote =>
      '匯出內容會寫成一個新檔案並附上自己的資訊清單。已開啟的檔案不會被更動。';

  @override
  String get ecuStudioRomExportConfirm => '寫入新檔案';

  @override
  String get ecuStudioRomCancel => '取消';

  @override
  String get ecuStudioRomClose => '關閉';

  @override
  String get ecuStudioRomRefusedUnattributed =>
      '未匯出任何內容：工作副本在所有表格以外的位置與已開啟的檔案不同。';

  @override
  String get ecuStudioRomRefusedChecksumBounds => '未匯出任何內容：檢查碼表的位置在檔案範圍之外。';

  @override
  String get ecuStudioRomRefusedChecksumEntry => '未匯出任何內容：有檢查碼項目無法重新計算。';

  @override
  String get ecuStudioRomRefusedManifest => '未匯出任何內容：無法建立匯出檔的資訊清單。';

  @override
  String get ecuStudioRomRefusedCoverage =>
      '未匯出任何內容：重新計算的檢查碼會被寫入資訊清單宣告為填充的位元組。';

  @override
  String get ecuStudioRomSaving => '正在寫入匯出檔';

  @override
  String ecuStudioRomSaved(String image, String manifest) {
    return '已寫入 App 的文件資料夾：$image 與 $manifest。';
  }

  @override
  String get ecuStudioRomSaveFailedTargetIsSource => '未寫入任何內容：目標位置就是已開啟的檔案本身。';

  @override
  String get ecuStudioRomSaveFailedBusy => '未寫入任何內容：有其他錄製、匯出或分享正在進行。請等它完成後再試。';

  @override
  String get ecuStudioRomSaveFailedStorage => '無法寫入匯出檔，未保留任何內容。';

  @override
  String get ecuStudioRomDiscardTitle => '要捨棄你的編輯嗎？';

  @override
  String get ecuStudioRomDiscardBody => '此步驟會重新開啟工作區。尚未匯出的編輯將會遺失；已匯出的檔案則維持原狀。';

  @override
  String get ecuStudioRomDiscardConfirm => '捨棄編輯';

  @override
  String get ecuStudioRomCompare => '與其他檔案比較';

  @override
  String get ecuStudioRomCompareTitle => '比較 ROM 檔案';

  @override
  String get ecuStudioRomCompareNote => '比較時使用的是檔案開啟當時的內容，不包含你的編輯。';

  @override
  String get ecuStudioRomComparePick => '選擇第二個檔案';

  @override
  String get ecuStudioRomCompareSecondFile => '第二個檔案';

  @override
  String get ecuStudioRomCompareIdentical => '完全相同：兩個檔案的位元組一致。';

  @override
  String get ecuStudioRomCompareDifferent => '不同：兩個檔案的位元組不一致。';

  @override
  String get ecuStudioRomCompareNotComparable => '無法比較：這兩個檔案無法逐位元組比較。';

  @override
  String get ecuStudioRomCompareReasonLength => '兩個檔案的長度不同。';

  @override
  String get ecuStudioRomCompareReasonNothing => '沒有可比較的位元組。';

  @override
  String ecuStudioRomCompareCounts(int differing, int compared) {
    return '不同的位元組：在已比較的 $compared 個中有 $differing 個。';
  }

  @override
  String get ecuStudioRomCompareRangesHeading => '最前面的差異範圍';

  @override
  String ecuStudioRomCompareTables(String tables) {
    return '涉及此範圍的表格：$tables';
  }

  @override
  String get ecuStudioRomCompareNoTable => '所選定義中沒有任何表格涵蓋此範圍。';

  @override
  String get ecuStudioRomCompareNoDefinition => '尚未選擇定義，因此不會將範圍對應到表格。';

  @override
  String get ecuStudioLoggerTitle => 'SSM 紀錄器（唯讀）';

  @override
  String get ecuStudioLoggerNoticeStationary => '僅限車輛靜止時使用。行駛中請勿操作此畫面。';

  @override
  String get ecuStudioLoggerNoticeScreenOnly =>
      '只有此畫面開啟時才會紀錄。離開畫面或 App 進入背景時即停止。';

  @override
  String get ecuStudioLoggerNoLinkTitle => '尚未開啟轉接器工作階段';

  @override
  String get ecuStudioLoggerNoLinkBody => '請先在 ECU 工作室開啟轉接器工作階段。此畫面不提供示範資料。';

  @override
  String get ecuStudioLoggerBackToHub => '返回 ECU 工作室';

  @override
  String get ecuStudioLoggerOriginNotVehicle => '目前的工作階段不是實車。數值來自示範或重播資料。';

  @override
  String get ecuStudioLoggerDefinitionHeading => '紀錄器定義檔';

  @override
  String get ecuStudioLoggerDefinitionEmpty =>
      '尚未匯入紀錄器定義檔。App 未內建任何定義檔：請匯入您自備的 RomRaider 格式 logger.xml。';

  @override
  String get ecuStudioLoggerDefinitionImport => '匯入紀錄器定義檔';

  @override
  String get ecuStudioLoggerDefinitionPickerTitle => '選擇紀錄器定義檔';

  @override
  String get ecuStudioLoggerDefinitionLoading => '正在讀取檔案…';

  @override
  String ecuStudioLoggerDefinitionFile(String name) {
    return '已匯入檔案：$name';
  }

  @override
  String ecuStudioLoggerDefinitionSha(String hash) {
    return 'SHA-256（前 12 碼）：$hash';
  }

  @override
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  ) {
    return '已解析項目。參數：$parameters。開關：$switches。ECU 專屬參數：$extended。';
  }

  @override
  String ecuStudioLoggerDefinitionNotImported(String name, String reason) {
    return '未匯入 $name。$reason';
  }

  @override
  String get ecuStudioLoggerDefinitionPickerFailed => '無法開啟或讀取檔案。未匯入任何內容。';

  @override
  String get ecuStudioLoggerRejectTooLarge => '檔案超過定義檔的大小上限。';

  @override
  String get ecuStudioLoggerRejectEmpty => '檔案是空的。';

  @override
  String get ecuStudioLoggerRejectMalformedEncoding => '檔案內容不符合其宣告的文字編碼。';

  @override
  String get ecuStudioLoggerRejectUnsupportedEncoding => '檔案使用不支援的文字編碼。';

  @override
  String get ecuStudioLoggerRejectDoctype =>
      '檔案含有被拒絕的 DOCTYPE 宣告：格式錯誤，或宣告了元素與屬性清單以外的內容。單純的 DOCTYPE 行可以接受。';

  @override
  String get ecuStudioLoggerRejectEntity => '檔案宣告了 XML 實體，因此被拒絕。';

  @override
  String get ecuStudioLoggerRejectXmlSyntax => '檔案不是格式正確的 XML。';

  @override
  String get ecuStudioLoggerRejectStructureLimit =>
      '檔案超過 XML 讀取器的限制（元素數量、巢狀深度、每個元素的屬性數、屬性長度或文字長度）。';

  @override
  String get ecuStudioLoggerRejectDuplicateAttribute => '檔案中有元素重複了相同的屬性。';

  @override
  String get ecuStudioLoggerRejectWrongRoot =>
      '根元素不是 <logger>，因此不是 RomRaider 格式的紀錄器定義檔。';

  @override
  String get ecuStudioLoggerRejectNoSsm => '檔案中沒有 id 為 SSM 的通訊協定。';

  @override
  String get ecuStudioLoggerRejectDuplicateSsm => '檔案中有多個 id 為 SSM 的通訊協定。';

  @override
  String get ecuStudioLoggerRejectTooManyEntries => '檔案列出的項目超過上限。';

  @override
  String get ecuStudioLoggerRejectInvalidEntryId => '檔案中有項目缺少 id 或 id 過長。';

  @override
  String get ecuStudioLoggerRejectDuplicateEntryId => '檔案中有兩個項目使用相同的 id。';

  @override
  String get ecuStudioLoggerEcuHeading => '紀錄用的 ECU 連線';

  @override
  String ecuStudioLoggerEcuAddress(String request, String response) {
    return '此設定檔假定的引擎 ECU 位址：請求 $request，回應 $response。此處無法變更。';
  }

  @override
  String get ecuStudioLoggerEcuConnect => '連線至 ECU 以進行紀錄';

  @override
  String get ecuStudioLoggerEcuConnectHint =>
      '透過已開啟的轉接器工作階段送出一次 SSM 初始化請求。紀錄器只讀取，不會對 ECU 寫入任何內容。';

  @override
  String get ecuStudioLoggerEcuConnecting => '正在等待 ECU 回應…';

  @override
  String get ecuStudioLoggerEcuNeedsDefinition => '請先匯入紀錄器定義檔。';

  @override
  String ecuStudioLoggerEcuNotConnected(String reason) {
    return '未建立 ECU 連線。$reason';
  }

  @override
  String ecuStudioLoggerEcuId(String id) {
    return 'ECU 回傳的 ID（十六進位）：$id';
  }

  @override
  String get ecuStudioLoggerEcuIdUnknown =>
      'ECU ID：未知。ECU 有回應，但不支援此定義檔中的任何項目；此情況下不會回報 ID。';

  @override
  String ecuStudioLoggerEcuSupported(int supported, int total) {
    return '此 ECU 支援定義檔 $total 個項目中的 $supported 個。';
  }

  @override
  String get ecuStudioLoggerEcuUnavailableHeading => '無法使用的項目（依原因）';

  @override
  String ecuStudioLoggerEcuUnavailableCount(int count) {
    return '此原因的項目數：$count。點一下即可列出。';
  }

  @override
  String get ecuStudioLoggerUnavailableSelectionError =>
      '此項目的請求方式不符合定義檔（未知的 id、重複的 id 或不存在的轉換編號）。';

  @override
  String get ecuStudioLoggerUnavailableDerived => '衍生參數：由其他參數計算而得，此紀錄器不支援。';

  @override
  String get ecuStudioLoggerUnavailableDefinitionDefect =>
      '此項目在定義檔中有缺陷（位址、長度、位元、能力位元設定或標籤）。';

  @override
  String get ecuStudioLoggerUnavailableNoGate =>
      '定義檔未替此項目指定能力位元，因此無法證明 ECU 支援它。';

  @override
  String get ecuStudioLoggerUnavailableGateUnknown =>
      '定義檔指定的能力位元組不在 ECU 的回應範圍內，因此是否支援未知。';

  @override
  String get ecuStudioLoggerUnavailableBitClear => 'ECU 的回應中，此項目的能力位元未設定。';

  @override
  String get ecuStudioLoggerUnavailableEcuIdNotListed => '定義檔未替此項目列出這個 ECU ID。';

  @override
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous =>
      '定義檔替此項目重複列出這個 ECU ID，或其位址被拒絕。';

  @override
  String get ecuStudioLoggerUnavailableNoConversion => '此項目沒有轉換式，無法將位元組換算成數值。';

  @override
  String get ecuStudioLoggerUnavailableConversionUnsupported =>
      '不支援此項目的轉換式（運算式、數字格式、儲存型別或位元組順序）。';

  @override
  String get ecuStudioLoggerUnavailableWidthMismatch => '轉換式的儲存型別與此項目的位元組數不符。';

  @override
  String get ecuStudioLoggerStartAlreadyActive => '已有另一項紀錄器作業正在執行。';

  @override
  String get ecuStudioLoggerStartCapabilityMissing =>
      '已開啟的轉接器工作階段無法指定單一 ECU，而此紀錄器需要這項能力。';

  @override
  String get ecuStudioLoggerStartNoSelection => '尚未選取任何參數。';

  @override
  String get ecuStudioLoggerStartLinkBusy => '轉接器尚未釋放先前的請求。請稍候再試。';

  @override
  String get ecuStudioLoggerStartRetired => 'ECU 回應前，轉接器連線已變更。';

  @override
  String get ecuStudioLoggerStartStopped => 'ECU 回應前已停止。';

  @override
  String get ecuStudioLoggerStartInitNoAnswer => 'ECU 未回應初始化請求。';

  @override
  String get ecuStudioLoggerStartInitMalformed => '無法解讀 ECU 對初始化請求的回應。';

  @override
  String get ecuStudioLoggerStartInitNegative => 'ECU 拒絕了初始化請求。';

  @override
  String get ecuStudioLoggerStartLinkFailure => '轉接器在傳送請求時回報失敗。';

  @override
  String get ecuStudioLoggerStartNothingAvailable => '此 ECU 不支援任何已選取的參數。';

  @override
  String get ecuStudioLoggerStartExceedsCap => '有已選取的參數佔用的位址數超過單一請求的上限。';

  @override
  String get ecuStudioLoggerSelectionHeading => '要紀錄的參數';

  @override
  String ecuStudioLoggerSelectionCount(int count, int cap) {
    return '已選取：$count，上限 $cap';
  }

  @override
  String ecuStudioLoggerSelectionRequests(int count) {
    return '此選取內容每個週期的讀取請求數：$count';
  }

  @override
  String get ecuStudioLoggerSelectionChoose => '選擇參數';

  @override
  String get ecuStudioLoggerSelectionNeedsEcu => '請先連線至 ECU。只能選擇它支援的參數。';

  @override
  String get ecuStudioLoggerSelectionSearch => '依名稱或 id 搜尋';

  @override
  String get ecuStudioLoggerSelectionNoMatch => '沒有符合搜尋條件的支援參數。';

  @override
  String ecuStudioLoggerSelectionCapReached(int cap) {
    return '已達 $cap 個參數的上限。請先移除一個再新增。';
  }

  @override
  String get ecuStudioLoggerSelectionLocked => '紀錄期間無法變更選取內容。請先停止紀錄。';

  @override
  String get ecuStudioLoggerListClose => '關閉清單';

  @override
  String get ecuStudioLoggerRunHeading => '即時紀錄';

  @override
  String get ecuStudioLoggerRunStart => '開始紀錄';

  @override
  String get ecuStudioLoggerRunStop => '停止紀錄';

  @override
  String get ecuStudioLoggerRunStarting => '正在開始：等待 ECU 回應…';

  @override
  String ecuStudioLoggerRunNotStarted(String reason) {
    return '未開始紀錄。$reason';
  }

  @override
  String ecuStudioLoggerRunStopped(String reason) {
    return '紀錄已停止。$reason';
  }

  @override
  String get ecuStudioLoggerRunWaitingFirst => '正在等待第一筆取樣…';

  @override
  String get ecuStudioLoggerRunNoValue => '無數值';

  @override
  String ecuStudioLoggerRunAge(String seconds) {
    return '上次成功讀取：$seconds 秒前';
  }

  @override
  String get ecuStudioLoggerRunAgeNever => '本次紀錄尚未成功讀取';

  @override
  String get ecuStudioLoggerStopRequested => '由您手動停止。';

  @override
  String get ecuStudioLoggerStopAdapterClosed => '轉接器工作階段已關閉，或轉接器已中斷連線。';

  @override
  String get ecuStudioLoggerStopGenerationChanged =>
      '轉接器連線已變更，後端的 ECU 可能不是同一個。';

  @override
  String get ecuStudioLoggerStopTooManyFailures => '連續失敗的讀取請求過多。';

  @override
  String get ecuStudioLoggerStopConsumerFailed => 'App 無法處理某筆取樣。';

  @override
  String get ecuStudioLoggerStopScreenLeft => '已離開此畫面。';

  @override
  String get ecuStudioLoggerStopBackgrounded => 'App 已進入背景。';

  @override
  String get ecuStudioLoggerStopEcuChanged =>
      '回應的 ECU 與選擇參數時的不同。未讀取任何資料。請重新連線至 ECU。';

  @override
  String get ecuStudioLoggerStopGateRefused => '轉接器工作階段未開放此次紀錄所需位址的讀取。未讀取任何資料。';

  @override
  String get ecuStudioLoggerValueOk => '讀取成功';

  @override
  String get ecuStudioLoggerValueStale => '過期：本週期未讀取';

  @override
  String get ecuStudioLoggerValueMalformed => '回應無法使用';

  @override
  String get ecuStudioLoggerValueNoAnswer => 'ECU 無回應';

  @override
  String get ecuStudioLoggerValueNegative => '遭 ECU 拒絕';

  @override
  String get ecuStudioLoggerStatsHeading => '本次工作階段的實測值';

  @override
  String ecuStudioLoggerStatsRate(String value) {
    return '每秒取樣數（實測）：$value';
  }

  @override
  String ecuStudioLoggerStatsLatency(String p50, String p95) {
    return '請求延遲（實測）：p50 $p50 毫秒，p95 $p95 毫秒';
  }

  @override
  String ecuStudioLoggerStatsErrors(int count) {
    return '讀取失敗次數：$count';
  }

  @override
  String ecuStudioLoggerStatsSkipped(int count) {
    return '略過的週期數：$count';
  }

  @override
  String ecuStudioLoggerStatsElapsed(String time) {
    return '經過時間：$time';
  }

  @override
  String get ecuStudioLoggerUnknown => '未知';

  @override
  String get ecuStudioLoggerExportHeading => '匯出本次紀錄';

  @override
  String get ecuStudioLoggerExportNotPersisted =>
      '取樣資料只保留在記憶體中。除非您匯出，否則不會儲存任何內容。';

  @override
  String ecuStudioLoggerExportBuffered(int count) {
    return '記憶體中的取樣筆數：$count';
  }

  @override
  String ecuStudioLoggerExportDropped(int count, int cap) {
    return '已捨棄較舊的取樣：$count 筆。記憶體最多保留 $cap 筆，因此匯出檔不含這些資料。';
  }

  @override
  String get ecuStudioLoggerExportIncludeEcuId => '在檔案中包含 ECU ID';

  @override
  String get ecuStudioLoggerExportButton => '匯出 CSV 檔案';

  @override
  String get ecuStudioLoggerExportWriting => '正在寫入檔案…';

  @override
  String ecuStudioLoggerExportDone(int count, String path) {
    return '已匯出 $count 筆取樣至：$path';
  }

  @override
  String get ecuStudioLoggerExportFailedNoSamples => '沒有可匯出的取樣。';

  @override
  String get ecuStudioLoggerExportFailedBusy => '另一項檔案作業正在進行中。請待其完成後再試。';

  @override
  String get ecuStudioLoggerExportFailedStorage => '無法寫入檔案。未匯出任何內容。';

  @override
  String get ecuStudioSimTitle => '燒錄流程模擬器';

  @override
  String get ecuStudioSimBanner => '模擬。不涉及任何轉接器或車輛。此處的任何操作都不會燒錄真實的 ECU。';

  @override
  String get ecuStudioSimNotAvailable =>
      '本 App 不提供真實 ECU 的燒錄功能。在通過台架驗證與人工核准之前，此功能維持停用。';

  @override
  String get ecuStudioSimLoading => '正在載入模擬 ECU';

  @override
  String get ecuStudioSimLoadFailed => '無法載入合成參考設定檔，因此無法開始模擬。';

  @override
  String get ecuStudioSimSetupHeading => '模擬設定';

  @override
  String get ecuStudioSimInputsHeading => '模擬事前檢查輸入 (開啟即讓該項失敗)';

  @override
  String get ecuStudioSimFaultHeading => '下一次模擬燒錄要注入的故障';

  @override
  String get ecuStudioSimRunHeading => '模擬執行';

  @override
  String get ecuStudioSimChecksHeading => '模擬事前檢查項目';

  @override
  String get ecuStudioSimStepsHeading => '模擬步驟';

  @override
  String get ecuStudioSimResultHeading => '模擬結果';

  @override
  String get ecuStudioSimJournalHeading => '模擬紀錄 (唯讀)';

  @override
  String get ecuStudioSimOracleHeading => '模擬 ECU：模型中實際發生的事';

  @override
  String get ecuStudioSimProfile => '設定檔：合成參考 ECU (模擬，非真實車輛)';

  @override
  String ecuStudioSimImage(String hash) {
    return '要寫入的模擬映像，SHA-256：$hash';
  }

  @override
  String get ecuStudioSimBackupNone => '尚無模擬備份。請先執行模擬備份讀取。';

  @override
  String ecuStudioSimBackupVerified(String hash) {
    return '模擬備份：由模擬讀取兩次，兩次結果一致。SHA-256：$hash';
  }

  @override
  String get ecuStudioSimBackupUnverified => '模擬備份只完整讀取一次；第二次讀取未能確認。';

  @override
  String get ecuStudioSimBackupPartial => '模擬備份不完整：部分位元組從未讀取。';

  @override
  String get ecuStudioSimInputSupplyStale => '供電讀值過舊';

  @override
  String get ecuStudioSimInputSupplyOutOfRange => '供電超出模擬範圍';

  @override
  String get ecuStudioSimInputStorageLow => '手機儲存空間不足';

  @override
  String get ecuStudioSimInputVehicleMoving => '回報車輛移動中';

  @override
  String get ecuStudioSimInputLinkNotOwned => '未獨占連線';

  @override
  String get ecuStudioSimInputAdapterNotAllowed => '轉接器不在允許清單中';

  @override
  String get ecuStudioSimInputBackupMissing => '未提供備份';

  @override
  String get ecuStudioSimInputChecksumMismatch => '映像檢查碼錯誤';

  @override
  String get ecuStudioSimInputImageNotReviewed => '映像與審閱過的不同';

  @override
  String get ecuStudioSimFaultKindLabel => '要注入的故障 (模擬)';

  @override
  String get ecuStudioSimFaultStepLabel => '發生於步驟 (模擬)';

  @override
  String get ecuStudioSimFaultNone => '不注入故障';

  @override
  String get ecuStudioSimFaultLinkLossBeforeBytes => '送出任何位元組前連線中斷';

  @override
  String get ecuStudioSimFaultLinkLossAfterPartialBytes => '送出部分請求後連線中斷';

  @override
  String get ecuStudioSimFaultLinkLossAfterAcceptance => 'ECU 接受後，回覆前連線中斷';

  @override
  String get ecuStudioSimFaultNegativeResponse => '否定回應';

  @override
  String get ecuStudioSimFaultMissingResponse => '無回應 (請求遺失)';

  @override
  String get ecuStudioSimFaultTimeout => '逾時 (ECU 已執行，回覆太晚)';

  @override
  String get ecuStudioSimFaultWatchdogExpiry => '看門狗逾時 (ECU 離開燒錄模式)';

  @override
  String get ecuStudioSimFaultBusError => '匯流排錯誤';

  @override
  String get ecuStudioSimFaultIdentityChanged => '改由另一顆 ECU 回應';

  @override
  String get ecuStudioSimFaultCompetingRequest => '競爭請求使我方請求無法送出';

  @override
  String get ecuStudioSimFaultSupplyDrop => '供電下降';

  @override
  String get ecuStudioSimFaultCorruptedImageBlock => '寫入區塊在傳輸中損壞';

  @override
  String get ecuStudioSimFaultVerificationMismatch => '驗證不符';

  @override
  String get ecuStudioSimFaultCorruptedReadBlock => '讀取區塊在傳輸中損壞';

  @override
  String get ecuStudioSimFaultAcknowledgedWithoutEffect => '已確認但未生效';

  @override
  String get ecuStudioSimFaultJournalStorageFailure => '紀錄儲存失敗';

  @override
  String get ecuStudioSimFaultProcessDeath => 'App 程序被終止';

  @override
  String get ecuStudioSimFaultDuplicateTaps => '重複點按同意與開始';

  @override
  String get ecuStudioSimStepIdentify => '識別 ECU (模擬)';

  @override
  String get ecuStudioSimStepMeasureSupply => '量測供電 (模擬)';

  @override
  String get ecuStudioSimStepEnterProgramming => '進入燒錄模式 (模擬)';

  @override
  String get ecuStudioSimStepRead => '讀取記憶體 (模擬)';

  @override
  String get ecuStudioSimStepErase => '清除 (模擬)';

  @override
  String get ecuStudioSimStepWrite => '寫入 (模擬)';

  @override
  String get ecuStudioSimStepVerify => '驗證 (模擬)';

  @override
  String get ecuStudioSimStepLeaveProgramming => '離開燒錄模式 (模擬)';

  @override
  String get ecuStudioSimStepObserve => '觀察 ECU (模擬)';

  @override
  String ecuStudioSimStepRequests(int count) {
    return '模擬 ECU 收到的請求：$count';
  }

  @override
  String get ecuStudioSimStateUnsupported => '不支援 (模擬)';

  @override
  String get ecuStudioSimStatePreflight => '事前檢查 (模擬)';

  @override
  String get ecuStudioSimStateAwaitingAuthorization => '等待同意 (模擬)';

  @override
  String get ecuStudioSimStatePrepared => '準備開始 (模擬)';

  @override
  String get ecuStudioSimStateBackingUp => '讀取 ECU 中 (模擬)';

  @override
  String get ecuStudioSimStateBackupVerified => '備份已核對 (模擬)';

  @override
  String get ecuStudioSimStateErasing => '清除中 (模擬)';

  @override
  String get ecuStudioSimStateWriting => '寫入中 (模擬)';

  @override
  String get ecuStudioSimStateVerifying => '驗證中 (模擬)';

  @override
  String get ecuStudioSimStateRefused => '已停止，未執行任何破壞性步驟 (模擬)';

  @override
  String get ecuStudioSimStateInterrupted => '已中斷，需要觀察 (模擬)';

  @override
  String get ecuStudioSimStateOutcomeUnknown => '結果未知 (模擬)';

  @override
  String get ecuStudioSimStateRecoveryRequired => '需要復原 (模擬)';

  @override
  String get ecuStudioSimStateVerified => '已在實體裝置上驗證 (模擬中不會出現)';

  @override
  String get ecuStudioSimStateCompletedSimulated => '模擬完成';

  @override
  String get ecuStudioSimNoSession => '尚無模擬工作階段';

  @override
  String get ecuStudioSimCertaintyNotSent => '未送出 (模擬)';

  @override
  String get ecuStudioSimCertaintyAcknowledged => '已送出並獲確認 (模擬)';

  @override
  String get ecuStudioSimCertaintyNoAnswer => '已送出，無回應 (模擬)';

  @override
  String get ecuStudioSimCertaintyPartial => '部分送出或未知 (模擬)';

  @override
  String get ecuStudioSimCertaintyRefused => 'ECU 拒絕 (模擬)';

  @override
  String get ecuStudioSimCertaintyNone => '尚未送出此類請求 (模擬)';

  @override
  String get ecuStudioSimCheckPassed => '通過 (模擬)';

  @override
  String get ecuStudioSimCheckBlocked => '受阻 (模擬)';

  @override
  String get ecuStudioSimCheckNotConfirmed => '未確認 (模擬)';

  @override
  String get ecuStudioSimChecksNote =>
      '只有整個模擬事前檢查都通過時，項目才會顯示為通過。一旦有項目受阻，部分項目就不會再評估。';

  @override
  String get ecuStudioSimBlockerEligibility => '設定檔允許此操作';

  @override
  String get ecuStudioSimBlockerIdentityConnection => '身分是在本次連線讀取';

  @override
  String get ecuStudioSimBlockerOperation => '操作符合此工作';

  @override
  String get ecuStudioSimBlockerRequirementsAbsent => '已宣告燒錄需求';

  @override
  String get ecuStudioSimBlockerRequirementsBinding => '需求屬於此設定檔的確切版本';

  @override
  String get ecuStudioSimBlockerReadableRegions => '已在記憶體範圍內宣告可讀區域';

  @override
  String get ecuStudioSimBlockerProgrammableRegions => '可燒錄區域獲允許且互不重疊';

  @override
  String get ecuStudioSimBlockerRecovery => '此設定檔已示範過復原';

  @override
  String get ecuStudioSimBlockerImageHash => '映像即為已審閱的映像';

  @override
  String get ecuStudioSimBlockerImageLength => '映像長度符合設定檔';

  @override
  String get ecuStudioSimBlockerChecksumLayout => '已宣告檢查碼表';

  @override
  String get ecuStudioSimBlockerChecksum => '映像檢查碼正確';

  @override
  String get ecuStudioSimBlockerEditOutside => '修改僅在允許的區域內';

  @override
  String get ecuStudioSimBlockerBackupAbsent => '已有備份';

  @override
  String get ecuStudioSimBlockerBackupInvalid => '備份完整且屬於此設定檔';

  @override
  String get ecuStudioSimBlockerBackupNotVerified => '備份經兩次讀取且結果一致';

  @override
  String get ecuStudioSimBlockerSupplyRange => '已宣告供電範圍';

  @override
  String get ecuStudioSimBlockerSupplyMeasured => '已量測供電';

  @override
  String get ecuStudioSimBlockerSupplyFresh => '供電讀值夠新';

  @override
  String get ecuStudioSimBlockerSupplyInRange => '供電在宣告範圍內';

  @override
  String get ecuStudioSimBlockerStorage => '可用儲存空間足夠';

  @override
  String get ecuStudioSimBlockerStationary => '已量測車輛靜止';

  @override
  String get ecuStudioSimBlockerLinkOwnership => '已獨占連線';

  @override
  String get ecuStudioSimBlockerCompetingSession => '沒有其他工作階段進行中';

  @override
  String get ecuStudioSimBlockerCompetingActivity => '連線上沒有其他診斷活動';

  @override
  String get ecuStudioSimBlockerAdapter => '轉接器在允許清單中';

  @override
  String get ecuStudioSimBlockerBackendIdentityObserved => 'ECU 已回報身分';

  @override
  String get ecuStudioSimBlockerBackendIdentityMatch => 'ECU 與備份來源相同';

  @override
  String get ecuStudioSimBlockerPriorSession => '沒有尚未觀察的先前工作階段';

  @override
  String get ecuStudioSimBlockerJournal => '紀錄可寫入';

  @override
  String get ecuStudioSimInterruptionNotSent => '中斷類型：請求確定未送出 (模擬)';

  @override
  String get ecuStudioSimInterruptionAccepted => '中斷類型：請求可能已被接受 (模擬)';

  @override
  String get ecuStudioSimInterruptionInProgress => '中斷類型：燒錄進行中 (模擬)';

  @override
  String get ecuStudioSimInterruptionUnknown => '中斷類型：結果未知 (模擬)';

  @override
  String get ecuStudioSimInterruptionNotVerified => '中斷類型：已完成但未驗證 (模擬)';

  @override
  String get ecuStudioSimInterruptionNonresponsive => '中斷類型：已驗證但無回應 (模擬)';

  @override
  String ecuStudioSimGuidanceRecipe(String recipes) {
    return '復原 (模擬)：設定檔宣告了針對此類中斷示範過的程序：$recipes';
  }

  @override
  String get ecuStudioSimGuidanceExternal =>
      '復原 (模擬)：此類中斷沒有示範過的復原方式。請洽合格技師或製造商。';

  @override
  String get ecuStudioSimCancelStopped => '已取消：模擬工作階段已安全停止。';

  @override
  String get ecuStudioSimCancelRequested => '已要求取消：模擬執行會在下一個安全點停止。';

  @override
  String get ecuStudioSimCancelRefusedDestructive => '破壞性階段無法取消 (模擬)。未做任何變更。';

  @override
  String get ecuStudioSimCancelNothing => '沒有可取消的項目 (模擬)。';

  @override
  String get ecuStudioSimReentryNothing => '從紀錄重新啟動 (模擬)：沒有需要復原的項目。';

  @override
  String get ecuStudioSimReentryRebuilt => '從紀錄重新啟動 (模擬)：先前的工作階段已重建，僅供觀察，無法繼續。';

  @override
  String get ecuStudioSimReentryBusy => '從紀錄重新啟動 (模擬)：另一個工作階段占用中。';

  @override
  String get ecuStudioSimReentryOtherBackend => '從紀錄重新啟動 (模擬)：紀錄是由另一種後端寫入。';

  @override
  String get ecuStudioSimPreflightBackup => '事前檢查：模擬備份讀取';

  @override
  String get ecuStudioSimPreflightProgram => '事前檢查：模擬燒錄';

  @override
  String get ecuStudioSimConsent => '同意 (模擬)';

  @override
  String get ecuStudioSimDecline => '不同意';

  @override
  String get ecuStudioSimStart => '開始模擬執行';

  @override
  String get ecuStudioSimCancel => '取消模擬執行';

  @override
  String get ecuStudioSimObserve => '觀察模擬 ECU';

  @override
  String get ecuStudioSimRestart => '模擬程序終止並重新啟動';

  @override
  String get ecuStudioSimReset => '重設模擬';

  @override
  String get ecuStudioSimConsentTitle => '同意此模擬工作階段';

  @override
  String get ecuStudioSimConsentBackup =>
      '模擬會讓模擬 ECU 進入燒錄模式，並讀取全部記憶體兩次。不會清除或寫入任何內容。不涉及任何轉接器或車輛。';

  @override
  String ecuStudioSimConsentProgram(String regions, String hash) {
    return '模擬會先讀取模擬 ECU 並與模擬備份核對，再清除並寫入下列模擬區域：$regions，寫入模擬映像 (SHA-256 $hash)，然後驗證。不涉及任何轉接器或車輛。';
  }

  @override
  String get ecuStudioSimRunning => '模擬執行中';

  @override
  String get ecuStudioSimProcessStopped =>
      '模擬的 App 程序已終止。工作階段物件已不存在。只能從紀錄重新啟動，且重新啟動後只會觀察。';

  @override
  String get ecuStudioSimSecondTapRejected => '第二次同意與第二次開始在第一次進行中送達，已被拒絕 (模擬)。';

  @override
  String get ecuStudioSimJournalEmpty => '尚無模擬紀錄。';

  @override
  String get ecuStudioSimJournalDamaged => '損壞的一行 (無法讀取)';

  @override
  String ecuStudioSimJournalLine(String state, String time, String session) {
    return '$state，時間 $time，工作階段 $session';
  }

  @override
  String get ecuStudioSimJournalSimulatedFlag => '標示為模擬';

  @override
  String ecuStudioSimOracleErases(int count) {
    return '模型實際執行的清除：$count';
  }

  @override
  String ecuStudioSimOracleWrites(int count) {
    return '模型實際執行的寫入：$count';
  }

  @override
  String ecuStudioSimOracleBytesWritten(int count) {
    return '模型寫入的位元組：$count';
  }

  @override
  String ecuStudioSimOracleRefusals(int count) {
    return '模型拒絕的請求：$count';
  }

  @override
  String ecuStudioSimOracleWatchdog(int count) {
    return '模型中的看門狗重置：$count';
  }

  @override
  String ecuStudioSimOracleBelief(int count) {
    return '工作階段認為自己送出的：$count 個變更類請求';
  }

  @override
  String ecuStudioSimOracleReceived(int count) {
    return '模擬 ECU 實際收到的：$count 個變更類請求';
  }

  @override
  String get ecuStudioSimOracleInProgramming => '模型處於燒錄模式';

  @override
  String get ecuStudioSimOracleNotInProgramming => '模型未處於燒錄模式';

  @override
  String get ecuStudioSimOracleMemoryImage => '模型記憶體目前存放的是模擬映像';

  @override
  String get ecuStudioSimOracleMemoryOriginal => '模型記憶體仍是原本的內容';

  @override
  String get ecuStudioSimOracleMemoryNeither => '模型記憶體既不是原本內容也不是模擬映像';

  @override
  String ecuStudioSimOracleMemoryHash(String hash) {
    return '模型記憶體目前的 SHA-256：$hash';
  }

  @override
  String get ecuStudioRomProfileCompatReferenceMatch =>
      '檔案長度與設定檔的 ROM 大小相同，且資訊清單記載的正是此設定檔（ID、版本與雜湊值皆相同）。這只是文件中的記載，無法證明檔案來自哪一顆 ECU。';

  @override
  String get ecuStudioRomProfileCompatReferenceMismatch =>
      '資訊清單記載的設定檔（ID、版本或雜湊值）與所選的不同，因此表格僅供檢視。';

  @override
  String get ecuStudioRomWhyProfileReference =>
      '資訊清單記載的 ECU 設定檔（ID、版本或雜湊值）與所選的不同。';

  @override
  String get ecuStudioRomWhyOfflineEditDenied => '所選設定檔的規則不允許離線編輯。';

  @override
  String get ecuStudioRomEditRejectSharedBytes => '未寫入任何內容：這些位元組也屬於不可編輯的表格或軸。';

  @override
  String get ecuStudioRomChecksumLayoutUnconfirmed =>
      '無法依此檔案、定義與設定檔確認檢查碼表。檢查碼不會被更新，也無法匯出任何內容。';

  @override
  String get ecuStudioRomChecksumDestinationConflict =>
      '檢查碼值會被寫入不得變更的位元組，例如受保護、未讀取或填充的位元組、內部 ID 或其他表格。無法匯出任何內容。';

  @override
  String get ecuStudioRomBlockerReferenceMissing => '資訊清單沒有記載此檔案適用的 ECU 設定檔。';

  @override
  String get ecuStudioRomBlockerSyntheticProfile =>
      '所選設定檔是測試用的合成設定檔，並未描述任何真實的 ECU。';

  @override
  String get ecuStudioRomBlockerAncestry =>
      '此檔案是編輯後的匯出檔，本 App 無法將它追溯到附有相符資訊清單的原始檔案。只有在這次使用期間接續編輯的匯出檔才能追溯，且其原始檔案須與其資訊清單一起開啟。';

  @override
  String get ecuStudioRomBlockerNotReadHere =>
      '本 App 不會從 ECU 讀取 ROM 檔案，因此沒有任何檔案經本 App 驗證為從 ECU 讀出的內容。資訊清單的記載不能代替這一點。';

  @override
  String get ecuStudioRomRefusedLayoutUnconfirmed =>
      '未匯出任何內容：定義與設定檔無法確認檢查碼表的位置、項目數量或計算方式。';

  @override
  String get ecuStudioRomRefusedDestination => '未匯出任何內容：檢查碼值會被寫入不得變更的位元組。';

  @override
  String get ecuStudioRomRefusedIdentification =>
      '未匯出任何內容：編輯後的檔案將不再符合其定義的內部 ID。';

  @override
  String get ecuStudioRomContinueExport => '接續編輯已儲存的匯出檔';

  @override
  String get ecuStudioRomContinuedExport =>
      '接續自這次使用期間儲存的匯出檔。該次編輯的紀錄只會在此畫面開啟期間保留。';

  @override
  String get ecuStudioRomOriginRecordedReadback =>
      '資訊清單記載此檔案是從 ECU 讀回的。本 App 無法確認這一點，因此將此檔案視為匯入的檔案。';
}
