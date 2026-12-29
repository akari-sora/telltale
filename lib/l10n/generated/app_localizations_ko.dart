// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get adapterErrorActivityAlert => '버스 활동 경고가 발생했습니다.';

  @override
  String get adapterErrorBufferFull => '어댑터 버퍼가 오버플로되었습니다.';

  @override
  String get adapterErrorBus => '버스 오류입니다. 배선 문제일 수 있습니다.';

  @override
  String get adapterErrorBusBusy => '버스가 사용 중입니다.';

  @override
  String get adapterErrorBusInit => '버스 초기화에 실패했습니다.';

  @override
  String get adapterErrorCan => 'CAN 버스 오류입니다.';

  @override
  String get adapterErrorData => '수신된 데이터가 올바르지 않습니다.';

  @override
  String get adapterErrorFeedback => '신호 피드백 오류입니다.';

  @override
  String get adapterErrorInternal => '어댑터 내부 오류입니다.';

  @override
  String get adapterErrorLowPowerAlert => '어댑터가 곧 저전력 모드로 전환됩니다.';

  @override
  String get adapterErrorLowVoltageReset => '저전압으로 인해 어댑터가 리셋되었습니다.';

  @override
  String get adapterErrorNoData =>
      '응답이 도착하지 않았습니다 — 일시적인 무응답이거나 차량이 이 항목을 지원하지 않을 수 있습니다.';

  @override
  String get adapterErrorStopped => '전송이 중단되었습니다.';

  @override
  String get adapterErrorUnableToConnect =>
      'ECU와 통신할 수 없습니다. 시동 스위치(IG)가 켜져 있는지 확인하십시오.';

  @override
  String get adapterErrorUnknownCommand => '어댑터가 이 명령을 지원하지 않습니다.';

  @override
  String get appTagline => '실시간 차량 텔레메트리';

  @override
  String get appTitle => 'Telltale';

  @override
  String get appearanceSectionTitle => '화면 스타일';

  @override
  String get connectActivityAbortingPreviousConnection =>
      '이전 연결을 중단하는 중입니다. 잠시만 기다려 주십시오…';

  @override
  String get connectAnswerBleWithClassic =>
      'Bluetooth LE를 선택하십시오. 사전 페어링은 필요하지 않으며 앱 안에서 바로 검색하면 됩니다. 시스템 블루투스 페어링 목록에 나타나더라도 그 목록에서 페어링하지 마십시오 — 그 경로로는 작동하지 않습니다. 검색해도 아무것도 나오지 않는다면 박스에 적힌 4.0은 칩 사양일 뿐이므로 대신 Bluetooth Classic을 사용하십시오.';

  @override
  String get connectAnswerBleWithoutClassic =>
      'Bluetooth LE를 선택하십시오. 사전 페어링은 필요하지 않으며 앱 안에서 바로 검색하면 됩니다. 시스템 블루투스 페어링 목록에 나타나더라도 그 목록에서 페어링하지 마십시오 — 그 경로로는 작동하지 않습니다. 검색해도 아무것도 나오지 않는다면 어댑터에 전원이 들어왔는지 확인하거나 대신 Wi-Fi를 시도해 보십시오(이 호스트에서는 Bluetooth Classic을 제공하지 않습니다).';

  @override
  String get connectAnswerClassic =>
      'Bluetooth Classic을 선택하십시오. 먼저 시스템 설정에서 페어링을 완료해야 하며, 앱이 대신 페어링해 줄 수 없습니다. 핀 번호는 보통 1234 또는 0000입니다.';

  @override
  String get connectAnswerWifiDesktop =>
      'Wi-Fi를 선택하십시오. 먼저 이 기기를 해당 네트워크에 연결한 뒤 돌아와서 주소를 입력하십시오.';

  @override
  String get connectAnswerWifiPhone =>
      'Wi-Fi를 선택하십시오. 먼저 휴대폰을 해당 네트워크에 연결한 뒤 돌아와서 주소를 입력하십시오.';

  @override
  String get connectBleBody =>
      'BLE 어댑터는 사전 페어링이 필요하지 않습니다. 검색 후 기기를 선택하십시오 — 흔한 이름은 OBDII, V-LINK, Vgate 또는 IOS-Vlink입니다.';

  @override
  String connectBleEmptyScan(String next) {
    return '검색이 끝났지만 BLE 어댑터를 찾지 못했습니다. 순서대로 확인해 보십시오. 먼저 어댑터의 표시등이 켜져 있는지 확인하십시오(대부분의 OBD 단자는 시동 스위치를 ON으로 돌려야 전원이 공급됩니다). 다음은 통신 거리이므로 차 안에 앉아서 검색하십시오. $next BLE 어댑터는 시스템 설정에서 페어링할 필요가 없으며 페어링해서도 안 됩니다 — 그 경로로는 작동하지 않습니다.';
  }

  @override
  String get connectBleEmptyScanNextClassic =>
      '마지막으로 박스의 사양을 확인하십시오: 2.0 또는 3.0이라고 적혀 있다면 Bluetooth Classic이므로 이 목록에는 절대 나타나지 않습니다. 위쪽의 Bluetooth Classic을 대신 사용하십시오.';

  @override
  String get connectBleEmptyScanNextWifi =>
      '마지막으로 박스의 사양을 확인하십시오: 2.0/3.0이거나 Wi-Fi 전용이라고 적혀 있다면 대신 Wi-Fi를 시도해 보십시오(이 호스트에서는 Bluetooth Classic을 제공하지 않습니다).';

  @override
  String get connectBlePermissionDeniedForever =>
      '블루투스 권한이 영구적으로 거부되었습니다. 시스템이 다시 권한을 묻지 않으므로 앱 설정에서 직접 켜 주십시오.';

  @override
  String get connectBlePermissionNeeded => '검색하려면 블루투스 권한이 필요합니다.';

  @override
  String get connectBleScan => 'BLE 기기 검색';

  @override
  String get connectBleScanning => '검색 중…';

  @override
  String get connectBleUnavailableHost =>
      '이 호스트에서는 아직 Bluetooth LE를 사용할 수 없습니다';

  @override
  String get connectBluetoothOff => '블루투스가 꺼져 있습니다. 먼저 시스템 설정에서 블루투스를 켜 주십시오.';

  @override
  String get connectBluetoothPermissionDeniedForever =>
      '블루투스 권한이 영구적으로 거부되었습니다. 시스템 설정에서 권한을 켠 뒤 다시 시도하십시오.';

  @override
  String get connectBluetoothPermissionNeededForPairedList =>
      '페어링된 어댑터 목록을 보려면 블루투스 권한이 필요합니다.';

  @override
  String get connectBody => 'ELM327 어댑터를 꽂고 시동 스위치를 켜거나, 내장 시뮬레이터를 사용하십시오.';

  @override
  String get connectCancel => '취소';

  @override
  String get connectClassicEmptyLinuxPort =>
      '블루투스 직렬 포트(/dev/rfcomm*)를 찾을 수 없습니다. 먼저 BlueZ로 ELM327을 페어링한 다음 rfcomm bind(또는 이에 상응하는 명령)로 RFCOMM TTY를 생성한 후 다시 시도하십시오.';

  @override
  String get connectClassicEmptyPaired =>
      '페어링된 어댑터를 찾을 수 없습니다. 먼저 시스템 블루투스 설정에서 페어링하십시오(대부분의 ELM327 핀 번호는 1234 또는 0000입니다).';

  @override
  String get connectClassicEmptyWindowsPort =>
      '블루투스 직렬 포트(COMx)를 찾을 수 없습니다. 먼저 Windows 블루투스 설정에서 ELM327을 페어링하고, 장치 관리자에 “Standard Serial over Bluetooth link”가 표시되는지 확인하십시오.';

  @override
  String get connectClassicListLinuxPort =>
      '여기에 BlueZ가 바인딩한 블루투스 직렬 포트(/dev/rfcomm* 등)가 표시됩니다. 목록이 비어 있다는 것은 시스템이 아직 RFCOMM 노드를 생성하지 않았다는 뜻이지 앱이 고장 난 것이 아닙니다.';

  @override
  String get connectClassicListPaired =>
      '시스템에 페어링된 모든 기기가 표시됩니다 — 이어폰과 스피커도 포함되며, 어댑터로 보이는 기기가 먼저 정렬됩니다. 잘못 골랐다면 실패할 때까지 기다리지 말고 취소를 누르십시오. 곧바로 다른 기기를 선택할 수 있습니다.';

  @override
  String get connectClassicListWindowsPort =>
      '블루투스와 연결된 COM 포트(“Standard Serial over Bluetooth link”)가 표시됩니다. 목록이 비어 있다는 것은 시스템이 아직 가상 직렬 포트를 생성하지 않았다는 뜻이지 앱이 고장 난 것이 아닙니다.';

  @override
  String get connectClassicUnavailableHost =>
      'Bluetooth Classic (SPP)은 현재 Android, macOS (IOBluetooth RFCOMM), Windows (COM) 및 Linux (/dev/rfcomm*)에서 사용할 수 있습니다';

  @override
  String get connectClassicUnavailableIos => 'iOS는 서드파티 앱에 블루투스 SPP를 개방하지 않습니다';

  @override
  String get connectConnect => '연결';

  @override
  String get connectDemoBody =>
      '아이들링, 가속, 정속 주행, 감속 사이클을 거치는 2.0 L 터보차저 4기통 엔진을 시뮬레이션하며, 각 신호는 물리적 상관관계를 유지합니다(변속 시 엔진 회전수는 떨어지지만 차속은 계속 상승). 고장 코드, VIN 판독, fastMode 일괄 쿼리가 모두 온전히 작동합니다.';

  @override
  String get connectDemoStart => '시뮬레이터 시작';

  @override
  String get connectHandshakeTitle => 'ELM327 초기화';

  @override
  String get connectHandshakeTitleLastAttempt => 'ELM327 초기화 (지난 시도)';

  @override
  String get connectHeadline => '연결 방식 선택';

  @override
  String get connectIssueAdapterAcceptedThenSilent =>
      '어댑터가 연결은 수락했지만 제한 시간 내에 아무 응답도 하지 않았습니다. 대개 아직 전원이 들어오지 않았거나(대부분의 OBD 단자는 시동 스위치가 ON이어야 전원이 공급됨) 다른 앱이 이미 어댑터에 연결된 상태입니다. 다른 앱이 연결되어 있다면 해당 앱을 닫고 다시 시도하십시오.';

  @override
  String connectIssueAdapterSilentOnReset(String command) {
    return '어댑터가 리셋 명령($command)에 응답하지 않았습니다. 이 기기가 ELM327 어댑터가 아니거나, 잘못된 기기에 연결되었을 수 있습니다.';
  }

  @override
  String get connectIssueAdapterStoppedResponding =>
      '어댑터의 응답이 중단되어 연결이 끊어졌습니다.';

  @override
  String get connectIssueConnectionSetupFailed =>
      '연결을 수립하는 도중 실패했습니다. 어댑터에 전원이 들어와 있고 가까이에 있는지 확인한 뒤 다시 시도하십시오. 전체 오류 내용은 아래 로그에 보관되어 있습니다.';

  @override
  String get connectIssueHandshakeIncomplete =>
      '초기화 과정을 통과하지 못했습니다. 어댑터가 호환되지 않을 수 있습니다.';

  @override
  String connectIssueHandshakeStepFailed(String command, String reason) {
    return '$command 단계에서 초기화에 실패했습니다($reason). 어댑터가 단단히 꽂혀 있고 차량 시동 스위치가 켜져 있는지 확인하십시오.';
  }

  @override
  String get connectIssuePreviousConnectionStillAborting =>
      '이전 연결을 아직 중단하는 중이어서 어댑터가 해제되지 않았습니다. 몇 초 기다린 뒤 다시 시도하십시오.';

  @override
  String get connectLastAdapterConnect => '지금 연결';

  @override
  String get connectLastAdapterForget => '삭제';

  @override
  String get connectLastAdapterTitle => '마지막으로 사용한 어댑터';

  @override
  String get connectOpenAppSettings => '앱 설정 열기';

  @override
  String get connectOpenSystemSettings => '시스템 설정 열기';

  @override
  String get connectOpeningConnection => '연결 여는 중…';

  @override
  String get connectPairedPill => '페어링됨';

  @override
  String get connectQuestionBle =>
      '박스, 판매 페이지 또는 기기 이름에 BLE, 4.0 또는 5.0이라고 적혀 있습니까?';

  @override
  String get connectQuestionClassic =>
      '둘 다 해당하지 않습니까 — 박스에 2.0 또는 3.0이라고 인쇄된 구형 모델입니까?';

  @override
  String get connectQuestionWifiDesktop =>
      '시스템의 Wi-Fi 목록에 새로운 네트워크(예: V-LINK 또는 WiFi_OBDII)가 나타납니까?';

  @override
  String get connectQuestionWifiPhone =>
      '휴대폰의 Wi-Fi 목록에 새로운 네트워크(예: V-LINK 또는 WiFi_OBDII)가 나타납니까?';

  @override
  String get connectSearchAgain => '다시 검색';

  @override
  String connectSignalStrength(int bars, int total) {
    return '신호 강도 $bars/$total';
  }

  @override
  String get connectTranscriptKept =>
      '이번 시도의 전체 진단 통신 기록이 보관되었습니다. 한 줄짜리 메시지보다 이 기록을 가져오시는 편이 훨씬 도움이 됩니다.';

  @override
  String get connectTransportBleDescription => 'GATT UART — 신형 저전력 어댑터';

  @override
  String get connectTransportBleTitle => 'Bluetooth LE';

  @override
  String get connectTransportClassicDescription =>
      'RFCOMM / SPP — 가장 흔한 보급형 ELM327';

  @override
  String get connectTransportClassicTitle => 'Bluetooth Classic';

  @override
  String get connectTransportDemoDescription =>
      '내장 시뮬레이션 ECU — 하드웨어 없이 앱 전체 기능 체험';

  @override
  String get connectTransportDemoTitle => '데모 시뮬레이터';

  @override
  String get connectTransportWifiDescription => 'TCP 포트, 보통 192.168.0.10:35000';

  @override
  String get connectTransportWifiTitle => 'Wi-Fi';

  @override
  String get connectWhichIntro =>
      'SPP나 GATT 같은 용어는 신경 쓰지 마십시오. 어댑터를 꽂았을 때 어떻게 작동하는지만 확인하십시오:';

  @override
  String get connectWhichNoteGuessing =>
      '잘못 골라도 아무 문제 없습니다 — 연결되지 않으면 돌아와서 다른 방식을 시험해 보십시오. 정말 막히면 맨 아래의 「데모 시뮬레이터」로 앱 자체가 정상 작동하는지 먼저 확인하십시오.';

  @override
  String get connectWhichNoteIos =>
      'iPhone은 Wi-Fi 또는 BLE만 사용할 수 있습니다 — 일반 블루투스 ELM327은 iOS에서 전혀 작동하지 않습니다. 이는 OS 제한이므로 다른 앱을 써도 마찬가지입니다.';

  @override
  String get connectWhichTitle => '어느 것을 골라야 할지 모르시겠습니까?';

  @override
  String get connectWifiHostLabel => 'IP 주소';

  @override
  String get connectWifiHostRequired => '어댑터의 IP 주소를 입력하십시오.';

  @override
  String get connectWifiInstructionsDesktop =>
      '먼저 이 컴퓨터를 어댑터가 송출하는 Wi-Fi 핫스팟에 연결한 뒤 주소를 입력하십시오. 인터넷에 연결할 수 없는 네트워크라는 경고가 뜨면 연결 유지를 선택하십시오. 데스크톱 시스템은 대개 핫스팟을 기본 경로로 처리하므로 Android와 같은 별도의 Wi-Fi 경로 바인딩이 필요하지 않습니다.';

  @override
  String get connectWifiInstructionsPhone =>
      '먼저 휴대폰에서 어댑터가 송출하는 Wi-Fi 핫스팟에 연결한 뒤 주소를 입력하십시오. 인터넷에 연결할 수 없는 Wi-Fi 네트워크를 계속 사용할지 시스템이 물으면 연결 유지를 선택하십시오. Android에서는 연결 중에 트래픽이 모바일 데이터로 넘어가지 않도록 Telltale이 Wi-Fi 경로에 고정하려고 시도합니다.';

  @override
  String connectWifiPortInvalid(String value, int min, int max) {
    return '“$value”은(는) 유효한 포트가 아닙니다. 허용 범위는 $min–$max입니다.';
  }

  @override
  String get connectWifiPortLabel => '포트';

  @override
  String connectWifiPortRequired(int port) {
    return '포트를 입력하십시오(대부분의 어댑터는 $port 사용).';
  }

  @override
  String get dashboardBatchedPolling => '일괄 폴링됨';

  @override
  String get dashboardBatchingEnabled => '일괄 요청 허용됨';

  @override
  String get dashboardChoosePids => 'PID 선택';

  @override
  String get dashboardEmptyBody => 'PID 페이지에서 모니터링할 신호를 선택하면 여기에 표시됩니다.';

  @override
  String get dashboardEmptyTitle => '대시보드가 비어 있습니다';

  @override
  String get dashboardGenericObd => '범용 OBD';

  @override
  String get dashboardLocalRecordings => '로컬 기록';

  @override
  String get dashboardNotConnected => '연결 안 됨';

  @override
  String get dashboardPollingModeHelpAction => '폴링 모드 안내';

  @override
  String get dashboardPollingModeHelpBatching =>
      '「일괄 요청 허용됨」은 왕복 횟수를 줄이기 위해 Telltale이 여러 PID 요청을 한 번의 교환으로 묶을 수 있음을 뜻합니다. 즉, 일괄 요청 시도가 허용되어 있고 비활성화되지 않은 상태입니다. 다만 이는 측정 결과가 아니라 허용 상태일 뿐인데, 실제 교환에서 요청이 묶여 전송되었는지는 차량에서 지원이 확인된 PID가 무엇인지와 대기 중인 요청 수에 따라 달라지기 때문입니다.';

  @override
  String get dashboardPollingModeHelpObserved =>
      '「일괄 폴링됨」은 이번 연결에서 실제로 두 개 이상의 PID를 담은 Mode 01 명령이 전송되었음을 뜻합니다. 이는 해당 교환에 대한 기록일 뿐 다음 요청도 묶인다는 보장이 아니며, 처리량에 대한 주장도 아닙니다.';

  @override
  String get dashboardPollingModeHelpRate =>
      'PIDs/s는 지난 1초 동안 관측된 속도일 뿐 지연 시간, 최신성 또는 정확도에 대한 보장이 아닙니다. 어댑터, 버스, ECU, 선택한 PID, 응답 크기 및 오류 여부에 따라 계속 변합니다.';

  @override
  String get dashboardPollingModeHelpSingle =>
      '「단일 요청 모드」는 각 Mode 01 PID를 하나씩 개별적으로 읽어 온다는 뜻입니다. Telltale은 세 가지 경우에 이 모드를 사용합니다. 첫째, 버스가 일괄 요청을 아예 받지 않는 경우(모든 비-CAN 차량), 둘째, 아직 응답한 지원 블록이 없는 경우(차량에서 지원이 확인되지 않은 PID를 묶어서 요청하면 응답이 잘려서 돌아오는 원인이 됨), 셋째, 묶어서 보낸 요청이 다시 각 PID로 분리할 수 있는 형태로 돌아오지 않은 경우(응답이 잘렸거나, 어댑터가 버퍼 가득 참을 보고하며 거부했거나, 응답이 없었을 때)입니다. 판독값은 계속 갱신되며, 이것만으로는 연결 실패를 뜻하지 않습니다.';

  @override
  String get dashboardPollingModeHelpTitle => '폴링 모드';

  @override
  String get dashboardSingleRequestMode => '단일 요청 모드';

  @override
  String get dashboardVinRead => 'VIN 판독됨';

  @override
  String get dashboardWorkspaceGauges => '게이지';

  @override
  String get dashboardWorkspaceTrends => '트렌드';

  @override
  String get datumBadgeCommunityDecode => '커뮤니티 디코드';

  @override
  String get datumBadgeDemo => '시뮬레이션';

  @override
  String get datumBadgeEstimated => '추정';

  @override
  String get datumBadgeExperimental => '실험적';

  @override
  String get datumBadgeFieldVerified => '실차 검증됨';

  @override
  String get datumBadgeInvalid => '무효';

  @override
  String get datumBadgeJustUpdated => '방금 갱신됨';

  @override
  String get datumBadgeOutOfReferenceRange => '범위 벗어남';

  @override
  String get datumBadgePartial => '부분';

  @override
  String get datumBadgeStale => '오래됨';

  @override
  String get datumBadgeTentativeDecode => '잠정 디코드';

  @override
  String get datumBadgeUnverified => '미검증';

  @override
  String get datumBadgeUnverifiedOnThisVehicle => '이 차량에서 미검증';

  @override
  String get datumBadgeUserSupplied => '사용자 제공';

  @override
  String get datumGapModelYearUnknown => '연식 알 수 없음';

  @override
  String get datumGapNoCatalogMatch => '카탈로그 일치 항목 없음';

  @override
  String get datumGapVinNotRead => 'VIN 미판독';

  @override
  String get datumNextStepEstimateOnly => '이 추정값에만 영향을 미치며 다른 판독값은 계속 유효합니다.';

  @override
  String get datumNextStepGenericObd =>
      '범용 OBD를 계속 사용하거나, 직접 차량을 선택하고 파라미터를 입력할 수 있습니다.';

  @override
  String get datumNextStepOtherReadings =>
      '이 실패는 해당 항목에만 영향을 미치며 다른 판독값은 계속 유효합니다.';

  @override
  String get datumNextStepRawOnly =>
      '원본 응답과 오류는 확인할 수 있으나, 둘 다 정상 값으로 간주해서는 안 됩니다.';

  @override
  String get datumReasonAssumptionsUnconfirmed =>
      '가정이 아직 확인되지 않았으나 추정값은 계속 표시됩니다.';

  @override
  String get datumReasonBusError => '버스 오류입니다.';

  @override
  String get datumReasonFormulaError => '공식 오류입니다.';

  @override
  String get datumReasonFuelEstimateMissingInputs =>
      '연료 소모량 추정에 필요한 필수 입력값이 누락되었습니다.';

  @override
  String get datumReasonHeaderNotOnThisBus => '헤더가 이 차량이 사용하는 버스와 일치하지 않습니다.';

  @override
  String get datumReasonHorsepowerEstimateMissingInputs =>
      '마력 추정에 필요한 필수 입력값이 누락되었습니다.';

  @override
  String get datumReasonMalformedPacket => '손상된 패킷입니다. 원본 응답만 확인할 수 있습니다.';

  @override
  String get datumReasonNoAnswer => '응답 없음 — 앱이 약 1분 후에 자동으로 다시 시도합니다.';

  @override
  String get datumReasonNoReadingYet => '아직 판독값이 없습니다.';

  @override
  String get datumReasonNonFiniteValue => '유한한 숫자가 아닙니다.';

  @override
  String get datumReasonOutOfReferenceRangeKept =>
      '일반적인 기준 범위를 벗어났으나 읽힌 그대로 유지되었습니다.';

  @override
  String get datumReasonPidUnsupported => '이 차량은 이 PID를 지원하지 않습니다.';

  @override
  String get datumReasonUnsafeService => '이 서비스는 읽기 전용 쿼리가 아닙니다.';

  @override
  String get datumReasonUnsafeServiceStopped =>
      '이 서비스는 읽기 전용 쿼리가 아니므로 전송하지 않았습니다.';

  @override
  String get datumStatusAssumptions => '가정';

  @override
  String get datumStatusClose => '닫기';

  @override
  String get datumStatusFollowsData => '상태는 데이터를 따름';

  @override
  String get datumStatusDetailsHint => '탭하여 판독값 상태 상세 보기';

  @override
  String get datumStatusUnverifiedExplanation =>
      '「미검증」은 내 차량에서 이 디코더를 실차와 대조한 기록이 여기에 문서화되어 있지 않다는 뜻입니다. 판독값이 틀렸다는 뜻도 아니며, 정확성을 보증한다는 뜻도 아닙니다. 최신성 및 오류 상태는 별도로 표시됩니다.';

  @override
  String get datumStatusFormula => '공식';

  @override
  String get derivedAirflow => '공기 유량';

  @override
  String get derivedEcuFuelTitle => 'ECU 연료 소모 데이터';

  @override
  String get derivedEcuReported => 'ECU 보고값';

  @override
  String get derivedEngineHorsepower => '엔진 마력';

  @override
  String get derivedEstimatedFuelTitle => '추정 연료 소모량';

  @override
  String get derivedEstimatesDetailsTitle => '추정 공식 및 가정';

  @override
  String get derivedEstimatesTitle => '추정값';

  @override
  String get derivedFuelUse => '연료 소모량';

  @override
  String get derivedTorque => '토크';

  @override
  String get derivedUnavailableMessage => '차량 속도와 가속도 데이터가 들어와야 마력을 추정할 수 있습니다';

  @override
  String dtcBothSilentDetail(Object mode) {
    return '차량이 Mode $mode 쿼리에 응답하지 않았고 Mode 03 역시 응답하지 않았습니다 — 따라서 차량이 기능을 지원하지 않는 것인지, 이번 연결에서 단순히 읽지 못한 것인지 판단할 수 없습니다.';
  }

  @override
  String dtcCategoryFault(Object category) {
    return '$category 관련 고장';
  }

  @override
  String get dtcClear => '삭제';

  @override
  String get dtcClearCancel => '취소';

  @override
  String get dtcClearConfirm => '코드 삭제';

  @override
  String get dtcClearDialogBody =>
      '이 작업은 저장됨 및 보류 중 고장 코드를 지우고 고장 표시등을 끄며, 동시에 배출가스 준비 상태를 초기화합니다 — 정기 검사를 통과하려면 차량이 자기진단 주기를 처음부터 다시 완료해야 합니다. 영구 고장 코드(Mode 0A)는 삭제할 수 없습니다.';

  @override
  String get dtcClearDialogFrameUnread =>
      '이번 스캔에서 프리즈 프레임을 읽지 못했습니다 — 차량에 프리즈 프레임이 없다는 뜻은 아닙니다. 먼저 다시 스캔한 뒤 삭제 여부를 결정하십시오.';

  @override
  String dtcClearDialogFrames(Object codes) {
    return '$codes의 프리즈 프레임(고장이 발생한 순간의 엔진 회전수, 냉각수 온도, 부하를 담은 전체 기록)도 함께 삭제되며, 고장이 다시 발생하기 전까지는 다시 읽어 올 수 없습니다.';
  }

  @override
  String get dtcClearDialogTitle => '고장 코드를 삭제하시겠습니까?';

  @override
  String dtcClearDialogUnanswered(int count, Object categories) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이번 스캔에서 범주 $count개',
    );
    return '$_temp0($categories)가 완전히 응답하지 않았으므로, 아직 확인하지 못한 고장 코드가 남아 있을 수 있습니다. 삭제한 뒤에는 다시 읽어 올 수 없습니다.';
  }

  @override
  String get dtcClearCancelledBeforeSend =>
      '앱에서 명령을 전송하기 전에 삭제가 취소되었습니다. 여전히 삭제하려면 다시 스캔한 뒤 시도하십시오.';

  @override
  String get dtcClearConfirmed => '삭제 명령을 전송했습니다.';

  @override
  String get dtcClearFailureDoNotRepeat =>
      '삭제 명령이 이미 차량에 전달되었을 수 있습니다. 다시 보내지 마십시오 — 전체 삭제 명령을 한 번 더 보내면 이미 삭제를 마쳤을 수 있는 제어기의 배출가스 준비 상태가 다시 초기화될 수 있습니다. 무엇이 남았는지 확인하려면 다시 스캔하십시오.';

  @override
  String get dtcClearFailureGeneric =>
      '삭제가 완료되지 않았습니다. 다시 시도할지 결정하기 전에 먼저 다시 스캔하여 현재 고장 코드를 확인하십시오.';

  @override
  String get dtcClearNotAccepted =>
      '삭제에 실패했습니다. 명령을 수락한 제어기가 없습니다. 다시 시도할 수 있습니다.';

  @override
  String get dtcClearPartiallyConfirmed =>
      '최소 한 제어기가 삭제 완료를 보고했으나 나머지 제어기는 확인할 수 없었습니다. 삭제 명령을 다시 보내지 마십시오 — 반복 전송하면 이미 완료된 제어기의 배출가스 준비 상태가 다시 초기화됩니다. 결과를 확인하려면 다시 스캔하십시오.';

  @override
  String get dtcClearPreviousConnectionUnconfirmed =>
      '이전 연결에서 삭제 명령을 보냈으나 결과가 확인되지 않았습니다. 먼저 다시 스캔하여 남아 있는 고장 코드를 확인한 뒤 삭제 여부를 결정하십시오.';

  @override
  String get dtcClearRescanSettled =>
      '이전 삭제 결과를 완전히 확인할 수 없었습니다. 아래는 이번 재스캔 이후의 실제 상태입니다.';

  @override
  String get dtcClearSentUnconfirmed =>
      '삭제 명령을 보냈으나 전송 도중 응답이 손상되어 차량에서 삭제되었는지 알 수 없습니다. 다시 스캔하여 확인하십시오. 다시 삭제 명령을 보내지 마십시오 — 이미 삭제된 상태라면 반복 전송 시 배출가스 준비 상태가 초기화됩니다.';

  @override
  String get dtcClearTimeout =>
      '삭제 명령을 보낸 뒤 아무 응답이 없어 차량에서 삭제되었는지 알 수 없습니다. 다시 스캔하여 확인하십시오. 무작정 삭제 명령을 다시 보내지 마십시오.';

  @override
  String get dtcClearUnexpected =>
      '삭제에 실패하여 차량에서 삭제되었는지 알 수 없습니다. 다시 스캔하여 확인하십시오. 무작정 삭제 명령을 다시 보내지 마십시오.';

  @override
  String get dtcClearing => '삭제 중…';

  @override
  String get dtcScanDisconnectedMidScan => '스캔 도중 연결이 끊어져 이번 스캔이 완료되지 않았습니다.';

  @override
  String get dtcScanInterrupted =>
      '스캔이 도중에 중단되어(앱이 백그라운드로 전환되었거나 연결이 변경되었을 수 있음) 완전한 결과를 얻지 못했습니다. 다시 스캔하십시오.';

  @override
  String get dtcCompleteCleanBody =>
      '응답한 모든 제어기가 고장 코드가 없다고 보고했다는 뜻입니다. 차량의 모든 모듈에 질의했다는 뜻은 아닙니다.';

  @override
  String get dtcCompleteCleanTitle => '응답한 제어기 중 고장 코드를 보고한 곳이 없습니다.';

  @override
  String dtcControllerLabel(Object controller) {
    return '제어기 $controller';
  }

  @override
  String get dtcDismiss => '닫기';

  @override
  String dtcFreezeFrameBody(Object code) {
    return '$code가 확정된 순간 이 제어기가 기록한 값입니다. 고장 코드를 삭제하면 이 기록도 함께 영구 삭제됩니다.';
  }

  @override
  String get dtcFreezeFrameContentsUnknown =>
      '이 제어기에 프리즈 프레임이 있지만 어떤 항목이 들어 있는지 묻는 쿼리에 응답하지 않아 내용을 읽을 수 없었습니다. 다시 스캔하면 읽힐 수 있습니다.';

  @override
  String get dtcFreezeFrameNothingDecodable =>
      '이 제어기에 프리즈 프레임이 있지만 이 앱이 해독할 수 있는 항목이 없습니다.';

  @override
  String get dtcFreezeFrameTitle => '고장 발생 순간의 차량 상태';

  @override
  String dtcFreezeFrameUndecodable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 프리즈 프레임의 다른 항목 $count개는 이 앱에 변환 공식이 없어 목록에 표시되지 않았습니다.',
    );
    return '$_temp0';
  }

  @override
  String dtcFreezeFrameUnreadItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '이번에 항목 $count개를 읽어오지 못했습니다(시간이 부족했거나 제어기가 응답하지 않았을 수 있음). 다시 스캔하면 읽힐 수 있습니다.',
    );
    return '$_temp0';
  }

  @override
  String get dtcFreezeFrameUnreadPanel =>
      '이번 스캔에서 프리즈 프레임을 읽지 못했습니다 — 차량에 프리즈 프레임이 없다는 뜻은 아닙니다. 고장 코드를 삭제하면 고장 발생 순간의 기록이 영구적으로 소멸하므로, 먼저 다시 스캔한 뒤 고장 코드 삭제 여부를 결정하십시오. 매번 스캔 결과가 같다면 이 차량이 프리즈 프레임을 제공하지 않는 것일 수 있습니다.';

  @override
  String dtcGroupHeader(Object label, Object mode, int count) {
    return '$label (Mode $mode) · $count';
  }

  @override
  String get dtcHeadline => '고장 코드';

  @override
  String get dtcListSeparator => ', ';

  @override
  String get dtcManufacturerSpecific => '제조사 고유 코드 — 이 차량의 정비 지침서를 확인하십시오';

  @override
  String get dtcMilOff => '고장 표시등이 켜져 있지 않습니다';

  @override
  String get dtcMilOn => '고장 표시등이 켜져 있습니다';

  @override
  String get dtcMonitorBoostPressure => '부스트 압력';

  @override
  String get dtcMonitorCatalyst => '촉매 변환기';

  @override
  String get dtcMonitorComponents => '종합 부품 모니터';

  @override
  String get dtcMonitorEgr => 'EGR / VVT 시스템';

  @override
  String get dtcMonitorEvaporative => '증발가스 제어 시스템';

  @override
  String get dtcMonitorExhaustSensor => '배기 센서';

  @override
  String get dtcMonitorFuelSystem => '연료 시스템 모니터';

  @override
  String get dtcMonitorGasolineParticulateFilter => '가솔린 미립자 필터 (GPF)';

  @override
  String get dtcMonitorHeatedCatalyst => '가열식 촉매';

  @override
  String get dtcMonitorMisfire => '실화 모니터';

  @override
  String get dtcMonitorNmhcCatalyst => 'NMHC 촉매';

  @override
  String get dtcMonitorNoxAftertreatment => 'NOx / SCR 후처리';

  @override
  String get dtcMonitorOxygenSensor => '산소 센서';

  @override
  String get dtcMonitorOxygenSensorHeater => '산소 센서 히터';

  @override
  String get dtcMonitorParticulateFilter => '미립자 필터';

  @override
  String get dtcMonitorSecondaryAir => '2차 공기 분사 시스템';

  @override
  String dtcNoDescriptionForSubsystem(Object subsystem) {
    return '$subsystem — 이 앱에는 이 코드에 대한 상세 설명이 없습니다';
  }

  @override
  String get dtcNotConnectedBody =>
      '고장 코드를 읽으려면 ELM327 어댑터를 연결하거나 시뮬레이터를 실행해야 합니다.';

  @override
  String get dtcNotConnectedTitle => '연결되지 않음';

  @override
  String get dtcNotScanned => '아직 스캔하지 않음';

  @override
  String dtcPartialCleanOptionalGaps(int count, Object controllers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '제어기 $count개',
    );
    return '세 범주 모두 끝까지 쿼리했습니다. $_temp0($controllers)가 보류 중 고장 코드와 영구 고장 코드를 둘 다 구현하지 않습니다 — 많은 차량에서 정상적인 현상이지만, 바로 이 때문에 차량 전체에 고장이 없다고 단정할 수 없습니다.';
  }

  @override
  String get dtcPartialCleanTitle => '응답한 범주에서는 고장 코드가 보고되지 않았습니다.';

  @override
  String dtcPartialCleanUnanswered(Object categories) {
    return '$categories에서 응답이 없어 상태를 확인할 수 없습니다 — 이는 차량에 문제가 없다는 것과 같지 않습니다.';
  }

  @override
  String dtcPartialCodesRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '고장 코드 $count개를 읽었으나',
    );
    return '이 범주 읽기가 중단되기 전에 $_temp0 조회 범위가 불완전합니다:';
  }

  @override
  String dtcPartiallyAnsweredDetail(Object message) {
    return '이 범주에서 일부 제어기만 응답하고 나머지는 응답하지 않았으므로, 이를 차량 전체의 결과로 간주할 수 없습니다. $message';
  }

  @override
  String get dtcReadFailed => '읽기 실패';

  @override
  String dtcReadFailureDetail(Object label, Object mode, Object message) {
    return '$label (Mode $mode): $message';
  }

  @override
  String get dtcReadinessAllComplete =>
      '이 제어기가 담당하는 모든 배출가스 준비 상태 모니터가 완료되었습니다.';

  @override
  String dtcReadinessIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '모니터 항목 $count개가 아직 완료되지 않았습니다',
    );
    return '$_temp0 — 지금 정기 검사를 받으면 통과하지 못할 수 있습니다.';
  }

  @override
  String get dtcReadinessSaysNothing =>
      '이 제어기는 배출가스 준비 상태 모니터를 전혀 보고하지 않았습니다 — 배출가스 모니터링을 담당하지 않는 제어기일 수 있으며, 이것이 준비 완료를 뜻하지는 않습니다.';

  @override
  String get dtcReadinessTitle => '배출가스 준비 상태';

  @override
  String get dtcRescanFirst => '먼저 다시 스캔';

  @override
  String get dtcRetry => '다시 시도';

  @override
  String get dtcScanBody =>
      'Mode 03 저장됨, Mode 07 보류 중 및 Mode 0A 영구 고장 코드를 읽습니다.';

  @override
  String get dtcScanTitle => '차량 고장 코드 스캔';

  @override
  String get dtcScanning => '스캔 중…';

  @override
  String dtcSelfReportedCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 제어기는 확정된 고장 코드가 $count개 있다고 자체 보고합니다.',
    );
    return '$_temp0';
  }

  @override
  String get dtcSelfReportedNoCodes => '이 제어기는 확정된 고장 코드가 없다고 자체 보고합니다.';

  @override
  String get dtcSilentCategoryHeadline => '이 범주가 응답하지 않았습니다';

  @override
  String get dtcSilentPendingDetail =>
      '보류 중 고장 코드(Mode 07)에 대한 응답이 없었습니다. 이 ECU가 해당 서비스를 구현하지 않았거나 단순히 이번에 읽히지 않은 것일 수 있습니다 — 무응답만으로는 두 경우를 구분할 수 없으며, 보류 중인 고장이 없다는 뜻으로 받아들여서는 안 됩니다. 저장된 고장 코드 결과에는 영향이 없습니다.';

  @override
  String get dtcSilentPermanentDetail =>
      '영구 고장 코드(Mode 0A)에 대한 응답이 없었습니다. 이 범주는 2010년경 OBD-II 세대부터 도입되었으므로 구형 차량은 지원하지 않는 경우가 있습니다 — 하지만 무응답은 단순히 이번에 읽히지 않았다는 뜻일 수도 있으며 두 경우는 구분할 수 없습니다. 저장된 고장 코드 결과에는 영향이 없습니다.';

  @override
  String get dtcStartScan => '스캔 시작';

  @override
  String dtcStoredSilentDetail(Object mode) {
    return '차량이 Mode $mode 쿼리에 응답하지 않았으므로 저장된 고장 코드가 있는지 확인할 수 없습니다. 이는 고장 코드가 없다는 것과 같지 않습니다.';
  }

  @override
  String dtcTotalCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '코드 $count개',
    );
    return '$_temp0';
  }

  @override
  String get dtcUnconfirmed => '확인 불가';

  @override
  String get dtcUnknownError => '알 수 없는 오류';

  @override
  String get dtcUnknownMonitor => '알 수 없는 모니터 항목';

  @override
  String get dtcVerdictCompleteClean => '응답한 제어기에서 보고된 고장 코드 없음';

  @override
  String get dtcVerdictPartialClean => '일부 미확인';

  @override
  String get fieldEventBody =>
      '차량이 완전히 정차했을 때만 동승자나 주차 상태의 운전자가 누르십시오. 이벤트는 원본 OBD 데이터와 동일한 타임라인을 공유하며 즉시 저장을 시도합니다.';

  @override
  String get fieldEventEngineStarted => '엔진 시동';

  @override
  String get fieldEventHeading => '실차 이벤트 마커';

  @override
  String get fieldEventIgnitionOn => '시동 스위치 ON';

  @override
  String get fieldEventMemoryOnly =>
      '현재 세션에 기록되었으나 자동 저장에 실패했습니다 — 지금 진단 통신 기록을 내보내십시오.';

  @override
  String fieldEventRecorded(String marker) {
    return '기록 및 저장 완료: $marker';
  }

  @override
  String get fieldEventRoadTestStarted => '주행 테스트 시작';

  @override
  String get fieldEventThrottleBlip => '가속 페달 짧게 밟기';

  @override
  String get fieldEventUnavailable => '기록할 실시간 차량 연결이 없습니다.';

  @override
  String get gaugeNoData => '데이터 없음';

  @override
  String gaugeNoDataBecause(String reason) {
    return '데이터 없음 — $reason';
  }

  @override
  String gaugeReadingStale(String reading) {
    return '$reading (데이터 오래됨)';
  }

  @override
  String get gaugeUnsupportedByVehicle => '이 차량에서 지원하지 않음';

  @override
  String get handshakeNoteAborted => '이전 단계 실패 후 중단되었습니다.';

  @override
  String get handshakeNoteEcuRefusedSupportQuery =>
      'ECU가 지원 여부 쿼리를 거부했습니다(부정 응답).';

  @override
  String get handshakeNoteEcuSilent => 'ECU가 응답하지 않았습니다.';

  @override
  String get handshakeNoteNotAcknowledged => '어댑터가 이 명령을 확인(ACK)하지 않았습니다.';

  @override
  String get handshakeNoteNotModeOnePositiveReply => '응답이 Mode 01 긍정 응답이 아닙니다.';

  @override
  String get handshakeNotePidEchoMismatch => '응답에 에코된 PID가 요청한 PID와 다릅니다.';

  @override
  String get handshakeNoteSupportMaskTooShort =>
      '지원 여부 응답이 너무 짧습니다(41 00과 추가 4바이트가 필요함).';

  @override
  String get handshakeNoteTimedOut => '시간이 초과되었습니다.';

  @override
  String get handshakeStepAdapterVersion => '어댑터 버전 읽기';

  @override
  String get handshakeStepAdaptiveTiming => '적응형 타이밍 활성화 (데이터시트 권장 설정)';

  @override
  String get handshakeStepBatteryVoltage => '배터리 전압 읽기';

  @override
  String get handshakeStepDeviceIdentity => '기기 식별 문자열 읽기';

  @override
  String get handshakeStepEchoOff => '명령 에코 끄기';

  @override
  String get handshakeStepLinefeedsOff => '줄바꿈 출력 끄기';

  @override
  String get handshakeStepMemoryOff => '메모리 쓰기 끄기';

  @override
  String get handshakeStepNoReason => '응답 없음';

  @override
  String get handshakeStepProtocolAuto => '버스 프로토콜 자동 감지';

  @override
  String get handshakeStepProtocolDescription => '프로토콜 설명 읽기';

  @override
  String get handshakeStepProtocolNumber => '프로토콜 번호 읽기';

  @override
  String get handshakeStepReset => '어댑터 소프트웨어 리셋';

  @override
  String get handshakeStepResponseTimeout => '응답 제한 시간을 약 408 ms로 설정';

  @override
  String get handshakeStepSpacesOff => '공백 출력 끄기 (전송량 1/3 절감)';

  @override
  String get handshakeStepSupportProbe => 'ECU가 지원하는 PID를 질의하여 차량 응답 확인';

  @override
  String get languageSaveFailed => '언어 설정을 저장할 수 없습니다. 다시 시도하십시오.';

  @override
  String get languageSectionTitle => 'Language / 語言';

  @override
  String get navDashboard => '대시보드';

  @override
  String get navDtc => '고장 코드';

  @override
  String get navPerformance => '계측';

  @override
  String get navPid => 'PID';

  @override
  String get navSettings => '설정';

  @override
  String get performanceArm => '타이머 준비';

  @override
  String get performanceDisclaimer =>
      '기록은 OBD 차속 신호를 기준으로 측정됩니다. 대부분의 차량 속도계는 실제보다 1–3 km/h 높게 표시되며 신호 갱신 빈도도 초당 약 10–20회에 불과하므로, 이 결과는 참고용일 뿐 전문 계측 장비와 동등하지 않습니다.';

  @override
  String get performanceHeadline => '가속 테스트';

  @override
  String get performanceNoSpeedSignal =>
      '현재 유효한 차속 신호(PID 010D)가 없습니다. 차속 신호 없이는 가속 테스트 시간을 측정할 수 없습니다.';

  @override
  String get performanceNotConnectedBody =>
      '가속 테스트에는 실시간 차속 데이터가 필요합니다. 어댑터를 연결하거나 내장 시뮬레이터를 시작하십시오.';

  @override
  String get performanceNotConnectedTitle => '연결되지 않음';

  @override
  String get performancePeakSpeed => '최고 속도';

  @override
  String get performanceReset => '초기화';

  @override
  String get performanceSecondsUnit => '초';

  @override
  String get performanceSpeedGaugeLabel => '속도';

  @override
  String get performanceSpeedTraceHeading => '속도 궤적';

  @override
  String get performanceSplitsHeading => '구간 기록';

  @override
  String get performanceStateAborted =>
      '이번 측정은 완료되지 않았으며, 아래는 중단되기 전까지 기록된 내용입니다';

  @override
  String get performanceStateAwaitingSpeedSignal => '차속 신호 대기 중';

  @override
  String performanceStateAwaitingStandstill(String speed) {
    return '먼저 완전히 정차하십시오 — 현재 $speed km/h';
  }

  @override
  String performanceStateFinished(int target) {
    return '0 → $target km/h 완료';
  }

  @override
  String get performanceStateIdle => '목표 속도를 선택한 후 시작하십시오';

  @override
  String get performanceStateRunning => '계측 중';

  @override
  String get performanceStateStaged => '준비 완료 — 출발하면 타이머가 시작됩니다';

  @override
  String get performanceSubhead => '정지 상태에서 목표 속도까지 도달하는 시간을 측정합니다';

  @override
  String get performanceTargetSpeedHeading => '목표 속도';

  @override
  String get pidActionCancel => '취소';

  @override
  String get pidActionDelete => '삭제';

  @override
  String get pidArrangeBody =>
      '드래그하여 순서를 변경하십시오. 대시보드는 왼쪽에서 오른쪽, 위에서 아래 순서로 채워지므로 앞에 배치한 항목이 가장 먼저 보입니다.';

  @override
  String get pidArrangeEmptyMessage =>
      '먼저 목록에서 몇 개 항목을 활성화한 뒤 돌아와서 순서를 정렬하십시오.';

  @override
  String get pidArrangeEmptyTitle => '아직 활성화된 PID가 없습니다';

  @override
  String pidBulkActionAddConfirmed(int count) {
    return '확인된 $count개 추가';
  }

  @override
  String get pidBulkActionAllActive => '모두 이미 활성화됨';

  @override
  String get pidBulkActionIncomplete => '스캔 데이터가 불완전함';

  @override
  String get pidBulkActionLocked => '기록 중에는 변경할 수 없음';

  @override
  String get pidBulkActionPending => '스캔 결과 대기 중';

  @override
  String get pidBulkActionZero => '지원 확인된 PID 없음';

  @override
  String pidBulkAddCount(int count) {
    return '$count개 추가';
  }

  @override
  String pidBulkAddDialogTitle(int count) {
    return '지원이 확인된 PID $count개를 추가하시겠습니까?';
  }

  @override
  String pidBulkAdded(int count) {
    return '지원이 확인된 PID $count개를 추가했습니다.';
  }

  @override
  String pidBulkUnconfirmedBlocks(int count) {
    return '지원 블록 $count개가 아직 미확인 상태입니다 — 이번에는 지원이 명확히 확인된 항목만 추가합니다.';
  }

  @override
  String pidBulkWillAdd(int count) {
    return '$count개를 추가합니다. 활성화된 PID가 많아질수록 각 항목의 갱신 주기가 길어질 수 있습니다.';
  }

  @override
  String pidCapabilityConfirmedCount(int confirmed) {
    return '$confirmed개 확인됨';
  }

  @override
  String get pidCapabilityCoverageNone => '연속된 조회 범위가 아직 확인되지 않음';

  @override
  String pidCapabilityCoverageThroughEnd(String through) {
    return '연속 조회 범위 01–$through (끝까지 도달함)';
  }

  @override
  String pidCapabilityCoverageThroughUnknown(String through) {
    return '연속 조회 범위 01–$through (이후 알 수 없음)';
  }

  @override
  String get pidCapabilityPhaseAttemptFinished => '이번 지원 여부 스캔이 끝났습니다';

  @override
  String get pidCapabilityPhaseInterrupted => '지원 여부 스캔이 중단되었습니다';

  @override
  String get pidCapabilityPhaseNotStarted => '스캔 시작 안 됨';

  @override
  String get pidCapabilityPhaseRunning => '이 차량이 지원하는 항목을 확인하는 중';

  @override
  String pidCapabilitySemantics(String phase, int confirmed, int unknown) {
    return '차량 지원 PID. $phase. $confirmed개 확인됨. 알 수 없는 블록 $unknown개.';
  }

  @override
  String get pidCapabilityTitle => '차량 지원 PID';

  @override
  String pidCapabilityUnknownBlocks(int unknown) {
    return '알 수 없는 블록 $unknown개';
  }

  @override
  String pidEditorCollision(String name) {
    return '다른 사용자 정의 PID가 이미 이 조합($name)을 사용하고 있습니다. 다른 모드 + PID, 헤더 또는 이름 접미사를 사용하십시오.';
  }

  @override
  String pidEditorDeleteBody(String name) {
    return '“$name”의 정의가 제거되고 대시보드에서 해당 게이지가 사라지며, 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get pidEditorDeleteTitle => '이 PID를 삭제하시겠습니까?';

  @override
  String get pidEditorDiscard => '변경 취소';

  @override
  String get pidEditorDiscardBody =>
      '이 PID의 변경 사항이 아직 저장되지 않았으며, 화면을 나가면 변경 사항이 사라집니다.';

  @override
  String get pidEditorDiscardTitle => '저장하지 않은 변경 사항을 버리시겠습니까?';

  @override
  String pidEditorEquationHelper(String valSyntax) {
    return 'A..N은 응답 바이트에 대응하며 SIGNED(), ABS(), LOG10(), $valSyntax, BARO를 사용할 수 있습니다';
  }

  @override
  String get pidEditorFieldEquation => '수식';

  @override
  String get pidEditorFieldHeader => 'CAN 헤더';

  @override
  String get pidEditorFieldMax => '최댓값';

  @override
  String get pidEditorFieldMin => '최솟값';

  @override
  String get pidEditorFieldModeAndPid => '모드 + PID';

  @override
  String get pidEditorFieldName => '이름';

  @override
  String get pidEditorFieldSample => '테스트 응답 바이트';

  @override
  String get pidEditorFieldShortName => '약칭 (게이지에 표시됨)';

  @override
  String get pidEditorFieldUnits => '단위';

  @override
  String get pidEditorHeaderHelper => '7E0 = 엔진';

  @override
  String get pidEditorKeepEditing => '계속 편집';

  @override
  String get pidEditorModeAndPidHelper => '예: 010C 또는 221101';

  @override
  String get pidEditorSampleHelper => '16진수를 입력하는 즉시 계산 결과를 미리 볼 수 있습니다';

  @override
  String get pidEditorSave => '저장';

  @override
  String get pidEditorSectionFormula => '공식';

  @override
  String get pidEditorSectionIdentity => '식별 정보';

  @override
  String get pidEditorSectionQuery => '쿼리';

  @override
  String get pidEditorSectionRangeAndPriority => '게이지 범위 및 우선순위';

  @override
  String get pidEditorTitleEdit => 'PID 편집';

  @override
  String get pidEditorTitleNew => '새 사용자 정의 PID';

  @override
  String pidExportFailed(String error) {
    return '내보내기 실패: $error';
  }

  @override
  String get pidExportNoCustomPids => '내보낼 사용자 정의 PID가 없습니다.';

  @override
  String get pidImportNothingToImport => '가져올 정의가 없습니다.';

  @override
  String pidImportLandedClean(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사용자 정의 PID $count개를 가져왔습니다.',
    );
    return '$_temp0';
  }

  @override
  String pidImportLandedWithNotes(int count, String notes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '항목 $count개를 가져왔습니다($notes).',
      one: '항목 1개를 가져왔습니다($notes).',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteSkippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행 $count개는 문제가 있어 건너뜀',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDefaultedRanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행 $count개에 기본 게이지 범위 적용',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '항목 $count개는 기존 정의를 대체함',
    );
    return '$_temp0';
  }

  @override
  String pidImportNoteDuplicatesInFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행 $count개는 파일 내 다른 행과 중복되어 건너뜀',
    );
    return '$_temp0';
  }

  @override
  String get pidImportPickerFailed => '파일 선택기를 열 수 없습니다.';

  @override
  String get pidImportReadFailed => '파일을 읽을 수 없습니다.';

  @override
  String get pidListSeparator => ', ';

  @override
  String get pidManagerActiveOnly => '활성 항목만';

  @override
  String get pidManagerAdd => '추가';

  @override
  String get pidManagerArrangeDashboard => '대시보드 정렬';

  @override
  String pidManagerCounts(int active, int total) {
    return '$active개 활성화됨 · 총 $total개 사용 가능';
  }

  @override
  String get pidManagerExportCsv => '사용자 정의 PID 내보내기';

  @override
  String get pidManagerExportTorqueCsv => 'Torque 호환 CSV 내보내기';

  @override
  String get pidManagerExportHumanReport => '사람이 읽기 쉬운 PID 보고서 내보내기';

  @override
  String get pidManagerHeadline => 'PID 관리';

  @override
  String get pidManagerImportCsv => 'CSV 가져오기';

  @override
  String get pidManagerMoreActions => '더보기';

  @override
  String get pidManagerNoMatchMessage => '다른 검색어를 입력하거나 사용자 정의 PID를 만드십시오.';

  @override
  String get pidManagerNoMatchTitle => '일치하는 PID 없음';

  @override
  String get pidManagerPowertrainBatteryCatalog => '고전압 배터리 카탈로그';

  @override
  String get pidManagerSearchHint => '이름 또는 PID 코드로 검색…';

  @override
  String get pidPickCsvDialogTitle => 'PID 정의 CSV 파일 선택';

  @override
  String get pidPillCustom => '사용자 정의';

  @override
  String get pidPillUnsupported => '지원 안 됨';

  @override
  String get pidPreviewCannotEvaluate => '계산 불가';

  @override
  String get pidPreviewResultLabel => '계산 결과';

  @override
  String pidPreviewSubstituted(double value, String dependencies) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '미리보기에서는 $dependencies 자리에 임시 값 $valueString을(를) 대입하며, 실제 값은 연결 후 해당 PID에서 읽어옵니다.';
  }

  @override
  String get pidPreviewTitle => '실시간 미리보기';

  @override
  String get pidPriorityHigh => '높음';

  @override
  String get pidPriorityLow => '낮음';

  @override
  String get pidPriorityMedium => '보통';

  @override
  String get pidPriorityVeryLow => '매우 낮음';

  @override
  String get pidRowEdit => '편집';

  @override
  String pidRowShowOnDashboard(String name) {
    return '대시보드에 $name 표시';
  }

  @override
  String pidRowStaleUnits(String units) {
    return '$units · 오래됨';
  }

  @override
  String powertrainAuthorizationGranted(String profile) {
    return '이번 연결에서 $profile의 배터리 신호가 활성화되었습니다';
  }

  @override
  String powertrainAuthorizationRefused(String reason) {
    return '활성화할 수 없음: $reason';
  }

  @override
  String get powertrainCancel => '취소';

  @override
  String powertrainCatalogCounts(int profiles, int probeable) {
    return '프로필: $profiles개 · 단발 판독 가능: $probeable개';
  }

  @override
  String get powertrainCatalogLoadFailedBody =>
      '무결성 검증을 통과하지 못하여 어떠한 차량 데이터도 표시하거나 설치하지 않았습니다.';

  @override
  String get powertrainCatalogLoadFailedTitle => '오프라인 카탈로그를 불러올 수 없음';

  @override
  String get powertrainCatalogNotVerified =>
      '카탈로그가 아직 검증을 통과하지 못하여 아무것도 설치할 수 없습니다.';

  @override
  String get powertrainCatalogRevalidate => '다시 검증';

  @override
  String get powertrainCatalogScopeNote =>
      '카탈로그의 범위는 넓지만 “데이터를 찾았다”는 것이 곧 “이 차량을 지원한다”는 뜻은 아닙니다. 연구 전용(researchOnly) 항목에는 명령이 포함되어 있지 않습니다. Mode 22 실험적 항목은 설치 및 폴링이 가능하지만 모든 값에 미검증 라벨이 붙으며, Mode 21 실험적 항목은 확인할 때마다 한 번씩만 읽습니다.';

  @override
  String get powertrainCatalogSearchHint => '제조사, 모델, 세부 모델 또는 출시 국가 검색…';

  @override
  String get powertrainCatalogTitle => '고전압 배터리 카탈로그';

  @override
  String get powertrainChooseCommandNote =>
      '시도당 명령 1개만 전송: 스캔 없음, 일괄 요청 없음, 자동 재시도 없음.';

  @override
  String get powertrainChooseCommandTitle => '고정된 읽기 전용 쿼리 1개 선택';

  @override
  String get powertrainClose => '닫기';

  @override
  String get powertrainConfirmAccept => '이 차량이 맞습니다';

  @override
  String get powertrainConfirmBody =>
      '설치된 프로필 신호는 이 차량이 해당 모델임을 확인한 뒤에만 읽어오며, 이 확인은 이번 연결에서만 유효합니다.';

  @override
  String get powertrainConfirmButton => '차량 확인';

  @override
  String get powertrainConfirmDialogBody =>
      '확인하면 이번 연결이 유지되는 동안 이 프로필의 읽기 전용 배터리 쿼리를 주기적으로 폴링합니다. 잘못된 프로필을 선택하면 그럴듯해 보이지만 틀린 숫자가 나올 수 있으므로 확실하지 않으면 취소하십시오.';

  @override
  String get powertrainConfirmDialogTitle => '연결된 차량 확인';

  @override
  String get powertrainConfirmTitle => '차량 배터리 신호 확인 대기 중';

  @override
  String get powertrainConnectFirst =>
      '먼저 연결하십시오. 실험적 권한 부여는 연결이 바뀌면 절대 유지되지 않습니다.';

  @override
  String get powertrainConnectionChanged =>
      '연결이 변경되었습니다 — 새 연결에 대해 차량을 다시 확인해 주십시오.';

  @override
  String get powertrainEnableLabInSettings =>
      '먼저 설정에서 실험적 고전압 배터리 실험실을 켜 주십시오.';

  @override
  String get powertrainEvidencePhysicalVehicle => '프로젝트 실차';

  @override
  String get powertrainEvidenceSourceBacked => '출처 자료';

  @override
  String get powertrainEvidenceSyntheticRig => '합성 테스트 리그';

  @override
  String get powertrainExperimentalDataDisclosure =>
      '이는 출처 작성자가 표시한 후보 판독값일 뿐 제조사 보증이나 타 차종 호환 및 안전 보증이 아니며, ELM327은 명령을 전달하기만 합니다. 원본 명령과 응답은 로컬 진단 통신 기록에만 남고 이 기능에 의해 자동으로 업로드되지 않으며, 해독된 값은 PID로 설치되거나 게이지에 추가되지 않습니다. 취소하더라도 일반 OBD 기능에는 아무 영향이 없습니다.';

  @override
  String get powertrainExperimentalDialogTitle => '단발 실험적 읽기 전용 확인';

  @override
  String get powertrainExperimentalIdentityAck =>
      '출처에 기록된 판매 시장, 모델, 연식을 확인했으며 미확인 필드를 받아들입니다';

  @override
  String get powertrainExperimentalParkedAck =>
      '차량이 안전하게 주차되어 있으며, 이 작업은 값을 한 번만 읽어 오고 그 숫자도 내 차량에 맞지 않을 수 있음을 이해합니다';

  @override
  String powertrainExperimentalWireLine(String responder, int bytes) {
    return 'RX $responder 응답만 수락, 페이로드 길이 $bytes bytes';
  }

  @override
  String get powertrainFieldListSeparator => ', ';

  @override
  String get powertrainFieldMarket => '출시 국가';

  @override
  String get powertrainFieldModel => '모델';

  @override
  String get powertrainFieldModelYear => '연식';

  @override
  String get powertrainFieldVariant => '세부 모델';

  @override
  String get powertrainFilterAll => '전체';

  @override
  String get powertrainIdentityEvidenceExact => '직접 증거';

  @override
  String get powertrainIdentityEvidenceNone => '없음';

  @override
  String get powertrainIdentityEvidenceSourcePartial => '부분 증거';

  @override
  String powertrainIdentityEvidenceSummary(String fields, String unconfirmed) {
    return '출처 식별 증거: $fields\n미확인 필드: $unconfirmed';
  }

  @override
  String get powertrainIdentityEvidenceUnknown => '알 수 없음';

  @override
  String get powertrainInstallButton => '배터리 신호 설치';

  @override
  String get powertrainInstallConfirm => '설치';

  @override
  String get powertrainInstallDialogTitle => '이 모델의 배터리 신호 설치';

  @override
  String get powertrainInstallDisclosureCommunity =>
      '설치하면 읽기 전용 배터리 PID가 PID 관리에 추가될 뿐입니다. 판독을 시작하기 전에 연결할 때마다 대시보드에서 이 차량이 해당 모델인지 확인을 요청합니다. 데이터는 커뮤니티 출처에서 왔으며 독립적인 교차 검증을 거쳤으나 여전히 제조사 보증이 아닙니다.';

  @override
  String get powertrainInstallDisclosureExperimental =>
      '설치하면 읽기 전용 배터리 PID가 PID 관리에 추가될 뿐입니다. 판독을 시작하기 전에 연결할 때마다 대시보드에서 이 차량이 해당 모델인지 확인을 요청합니다. 이는 독립적인 교차 검증 요건이 없는 실험적 디코드이며, 이 차량에서 미검증 상태이고 여전히 제조사 보증이 아닙니다.';

  @override
  String get powertrainInstallDisclosureReady =>
      '설치하면 읽기 전용 배터리 PID가 PID 관리에 추가될 뿐입니다. 판독을 시작하기 전에 연결할 때마다 대시보드에서 이 차량이 해당 모델인지 확인을 요청합니다. 출처 데이터는 더 충실하지만 여전히 제조사 보증이 아닙니다.';

  @override
  String get powertrainInstallDisclosureResearchOnly =>
      '설치하면 읽기 전용 배터리 PID가 PID 관리에 추가될 뿐입니다. 판독을 시작하기 전에 연결할 때마다 대시보드에서 이 차량이 해당 모델인지 확인을 요청합니다. 이 항목은 연구 전용이므로 설치해서는 안 됩니다.';

  @override
  String get powertrainInstallCatalogShaMissing =>
      '설치 불가: 이 카탈로그 스냅샷에는 검증된 SHA-256이 없으므로 내부의 어떠한 내용도 신뢰할 수 없습니다.';

  @override
  String get powertrainInstallPersistFailed =>
      '설치 불가: 설치된 프로필 목록을 저장할 수 없었습니다. 다시 시도하십시오. PID 관리에는 아무 항목도 추가되지 않았습니다.';

  @override
  String get powertrainInstallProfileNotInCatalog =>
      '설치 불가: 해당 프로필이 검증된 카탈로그에 없습니다.';

  @override
  String get powertrainInstallProfileNotInstallable =>
      '설치 불가: 이 프로필은 실제 PID로 전환할 수 있는 상태가 아닙니다.';

  @override
  String get powertrainInstallYearOutOfRange =>
      '설치 불가: 선택한 연식이 이 프로필에 문서화된 연도 범위를 벗어납니다.';

  @override
  String get powertrainInstallIdentityAck => '내 차량이 위의 출시 국가, 모델 및 연식과 일치합니다';

  @override
  String get powertrainInstalledRemoveButton => '설치됨 · 신호 제거';

  @override
  String powertrainInstalledSignalsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '신호 $count개를 설치했습니다. PID 페이지에서 대시보드에 추가하십시오. 연결할 때마다 차량 확인이 필요합니다.',
    );
    return '$_temp0';
  }

  @override
  String get powertrainNoMatchBody =>
      '제조사나 모델 이름을 바꾸어 보거나 다른 파워트레인 유형으로 전환해 보십시오.';

  @override
  String get powertrainNoMatchTitle => '일치하는 차량 없음';

  @override
  String get powertrainNotInstallableInThisRelease => '이 릴리스에서는 설치 불가';

  @override
  String powertrainPrimarySource(String name, String license) {
    return '주요 출처: $name ($license)';
  }

  @override
  String get powertrainProbeChecksPassed =>
      '응답자(responder), 에코(echo), 정확한 길이(exact length), 공식 및 범위 검사를 통과했습니다.';

  @override
  String get powertrainProbeConnectForOneShot => '연결 후 단발 읽기 전용 쿼리 실행';

  @override
  String get powertrainProbeConnectToTryOnce => '연결하여 먼저 1회 시험 판독';

  @override
  String get powertrainProbeDidNotFinish =>
      '단발 쿼리가 완료되지 않았습니다. 어떠한 값도 게시되거나 보관되지 않았습니다.';

  @override
  String get powertrainProbeEnableLabFirst => '먼저 설정에서 실험실을 켜 주십시오';

  @override
  String get powertrainProbeInProgress => '1회 판독 중…';

  @override
  String get powertrainProbeNoValuePublished =>
      '어떠한 값도 게시되지 않았습니다. 구조 또는 디코드 오류는 다시 연결할 때까지 격리됩니다.';

  @override
  String get powertrainProbeOnceButton => '1회만 읽기';

  @override
  String get powertrainProbePassedTitle => '단발 쿼리 통과';

  @override
  String get powertrainProbePickOneRead => '명령 1개를 선택하여 1회 판독';

  @override
  String get powertrainProbeReconnectFirst => '다시 연결한 후 재시도';

  @override
  String get powertrainProbeRefusedTitle => '단발 쿼리 거부됨';

  @override
  String get powertrainProbeTryOnceFirst => '먼저 1회 시험 판독';

  @override
  String get powertrainProfileNotVerified => '프로필이 검증된 카탈로그에 없습니다';

  @override
  String get powertrainQuarantinedPill => '격리됨 · 재연결 필요';

  @override
  String get powertrainRefusedCatalogHashInvalid =>
      '승인되지 않음: 카탈로그의 무결성 해시가 유효하지 않으므로 내부의 어떠한 내용도 읽을 수 없습니다.';

  @override
  String get powertrainRefusedCommandNotInProfile =>
      '승인되지 않음: 해당 명령은 이 검증된 프로필에 속한 명령이 아닙니다.';

  @override
  String get powertrainRefusedLabClosed =>
      '이번 판독이 승인되기 전에 실험적 고전압 배터리 실험실이 꺼졌습니다.';

  @override
  String get powertrainRefusedProfileFailedValidation =>
      '승인되지 않음: 이 프로필이 선택한 연식에 대한 카탈로그 검증을 통과하지 못했습니다.';

  @override
  String get powertrainRefusedProfileNotInCatalog =>
      '승인되지 않음: 이 프로필이 검증된 카탈로그에 없습니다.';

  @override
  String get powertrainRefusedProfileNotProbeable =>
      '승인되지 않음: 이 프로필은 실험적 1회 판독이 가능한 프로필이 아닙니다.';

  @override
  String get powertrainRefusedQuarantinedAfterRejectedRead =>
      '이번 연결에서 격리됨: 이전 1회 판독이 구조 검사를 통과하지 못했습니다. 다시 시도하려면 먼저 재연결하십시오.';

  @override
  String get powertrainRefusedNotConnectedOrNotInForeground =>
      '1회 판독이 시작되지 않았습니다: 아무것도 연결되어 있지 않거나 앱이 포그라운드 상태가 아니었습니다.';

  @override
  String get powertrainRefusedNoLiveAuthorization =>
      '1회 판독이 시작되지 않았습니다: 유효한 일회성 권한이 없습니다. 권한이 부여되지 않았거나, 만료되었거나, 쿨다운 중이거나, 격리되었습니다.';

  @override
  String get powertrainRefusedDiscardedAtLifecycleBoundary =>
      '1회 판독이 실행되는 도중 연결 또는 포그라운드 상태가 변경되어 응답을 표시하지 않고 폐기했습니다. 오류가 발생한 것은 아니며 보관된 결과도 없습니다.';

  @override
  String powertrainRefusedQuarantinedAtAttemptCap(int attemptCap) {
    return '이번 연결에서 격리됨: 동일한 명령을 이미 $attemptCap회 시도했습니다. 다시 시도하려면 먼저 재연결하십시오.';
  }

  @override
  String get powertrainResearchOnlyNeverQueries => '연구 전용 — 쿼리하지 않음';

  @override
  String get powertrainRestoreStorageErrorRetry =>
      '이전 설치 항목을 복원하는 중 저장소 오류가 발생하여 다시 예약되었습니다 — 다시 시도하십시오.';

  @override
  String powertrainSecondarySource(String name, String license) {
    return '독립 교차 검증: $name ($license)';
  }

  @override
  String powertrainSignalCount(int count) {
    return '신호: $count개';
  }

  @override
  String powertrainSourceSha256(String hash) {
    return '원본 파일 SHA-256: $hash…';
  }

  @override
  String get powertrainStatusCommunity => '커뮤니티 · 미검증';

  @override
  String get powertrainStatusExperimental => '실험 · 미검증';

  @override
  String get powertrainStatusExperimentalProbeOnly => '실험 · 1회 읽기';

  @override
  String get powertrainStatusReady => '더 충실한 출처 자료';

  @override
  String get powertrainStatusResearchOnly => '연구 전용';

  @override
  String powertrainUninstalledSignalsSnack(String name) {
    return '$name의 설치된 신호를 제거했습니다.';
  }

  @override
  String powertrainVehicleYearFixed(int year) {
    return '연식: $year';
  }

  @override
  String get powertrainVehicleYearLabel => '연식';

  @override
  String get recommendedPurchaseDisclosure =>
      '이 링크는 메인테이너의 제휴 수익 링크이며, 조건에 부합하는 구매가 이루어지면 메인테이너가 수수료를 받을 수 있습니다. 이는 어댑터 인증이나 구매 보증이 아닙니다. 판매 페이지 내용과 하드웨어 리비전은 변경될 수 있으므로 구매 전에 전체 모델 번호와 NCC 인증 번호를 직접 확인하십시오. 다른 판매처를 직접 검색하여 구매하셔도 됩니다.';

  @override
  String get recommendedPurchaseHeading => '추천 어댑터';

  @override
  String recommendedPurchaseModelLine(String model, String approval) {
    return '모델 $model · NCC $approval';
  }

  @override
  String recommendedPurchaseNoAdapterYet(String store) {
    return '아직 어댑터가 없으십니까? $store에서 추천 모델 보기';
  }

  @override
  String recommendedPurchaseOpenFailed(String store) {
    return '$store 링크를 열 수 없습니다';
  }

  @override
  String get recommendedPurchaseShortDisclosureAction => '설정에서 전체 고지 사항 보기';

  @override
  String get recommendedPurchaseShortDisclosureLead =>
      '이 링크는 제휴 수익 링크이며, 어댑터 인증이 아닙니다.';

  @override
  String get recommendedPurchaseStoreShopee => 'Shopee';

  @override
  String recommendedPurchaseViewOnStore(String store) {
    return '$store에서 보기';
  }

  @override
  String get semanticsFieldSeparator => ', ';

  @override
  String get settingsAdapterConcernsFooter =>
      '이 항목들은 어댑터의 자체 보고 내용이 앞뒤가 맞지 않는 부분일 뿐 차량 데이터를 잘못 읽었다는 증거는 아닙니다. 판독값을 확인하는 유일한 방법은 또 다른 독립적인 계측값과 대조하는 것입니다(실차 가이드 참조).';

  @override
  String get settingsAdapterNoContradictions =>
      '자체 보고 정보에서 모순이 발견되지 않았습니다. 이는 어댑터의 자체 보고 내용이 일관된다는 뜻일 뿐 정품 칩이라는 증거도 아니고 보고하는 수치가 정확하다는 증거도 아닙니다. 복제품(클론)의 버전 문자열은 누군가 임의로 적어 넣은 텍스트에 불과합니다.';

  @override
  String get settingsAdapterNoVersion => '(보고된 버전 없음)';

  @override
  String get settingsAdapterSelfReportTitle => '어댑터 자체 보고 정보';

  @override
  String get settingsBatteryLabDialogBody =>
      '이 데이터는 리버스 엔지니어링 출처의 후보 자료일 뿐 제조사 문서가 아니며, 내 차량에 대한 Telltale의 지원도 아닙니다. 읽기 전용 쿼리라도 제어기를 깨울 수 있으며, 해독된 숫자가 그럴듯해 보여도 실제 차량에는 맞지 않을 수 있습니다.';

  @override
  String get settingsBatteryLabDialogTitle => '고전압 배터리 실험실 켜기';

  @override
  String get settingsBatteryLabDisableNotSaved =>
      '이번 실행에서는 고전압 배터리 실험실이 꺼졌지만 설정을 저장할 수 없었습니다. 다음 실행 시 실험실이 다시 표시될 수 있으며, 모든 쿼리는 여전히 개별 확인을 거쳐야 합니다.';

  @override
  String get settingsBatteryLabEnableNotSaved =>
      '고전압 배터리 실험실 설정을 저장할 수 없어 꺼진 상태로 유지됩니다.';

  @override
  String get settingsBatteryLabEvidenceAck =>
      '출처 자료와 합성 테스트가 내 실제 차량에 적용됨을 증명하지 않는다는 점을 이해합니다';

  @override
  String get settingsBatteryLabSwitchSubtitle =>
      '출처가 완전하고 해시로 묶인 단발 읽기 전용 쿼리만 표시합니다. PID 설치, 폴링, 게이지 추가를 하지 않으며 연구 자료를 지원으로 간주하지도 않습니다.';

  @override
  String get settingsBatteryLabSwitchTitle => '고전압 배터리 실험실 (실험적)';

  @override
  String get settingsBatteryLabUnlockReadOnly => '단발 읽기 전용 쿼리만 잠금 해제';

  @override
  String get settingsBatteryLabWireAck =>
      '이 설정은 카탈로그 내 고정된 Mode 21/22 주소에 대한 단발 쿼리만 잠금 해제하며, 스캔, 진단 세션, 보안 액세스, 쓰기 또는 제어는 잠금 해제하지 않음을 이해합니다';

  @override
  String get settingsCancel => '취소';

  @override
  String get settingsCatalogChoose => '공식 카탈로그에서 선택';

  @override
  String get settingsCatalogCorrupt =>
      '공식 오프라인 카탈로그가 손상되었거나 불러올 수 없어 아무 데이터도 적용하지 않았습니다.';

  @override
  String get settingsCatalogNothingApplicable =>
      '이 공식 구성에는 현재 계산 공식에 안전하게 적용할 수 있는 필드가 없어 기존 프로필을 그대로 유지합니다.';

  @override
  String get settingsCatalogScope =>
      '공식 카탈로그: 미국 EPA, 대만 경제부 에너지서(MOEA), 캐나다 NRCan. 각 스냅샷은 해당 출시 국가만 다루며 전 세계 모든 브랜드나 연식을 포함하지 않습니다.';

  @override
  String get settingsCatalogVerifying => '오프라인 카탈로그 검증 중…';

  @override
  String get settingsCatalogChooseMarket => '탐색할 공식 카탈로그 선택';

  @override
  String get settingsCatalogMarketTw => '대만 (MOEA 에너지서)';

  @override
  String get settingsCatalogMarketUs => '미국 (EPA)';

  @override
  String get settingsTwCertificationYear => '인증 연도';

  @override
  String get settingsTwMake => '대만 제조사(make)';

  @override
  String settingsTwPickerScope(int firstYear, int lastYear) {
    return '$firstYear–$lastYear 대만 시장 인증 행만 포함됩니다. 이 연도는 에너지서 인증 서기 연도이며 미국식 모델 연도(model year)가 아닙니다. 제조사/모델 문자열이 일치한다는 사실만으로 EPA 구성이 확인되는 것은 아닙니다.';
  }

  @override
  String get settingsTwPickerTitle => '대만 공식 차량 카탈로그';

  @override
  String get settingsTwReferenceMassNotCurb =>
      '기준 차량 중량은 curb mass(공차 중량)가 아니며 적용되지 않습니다.';

  @override
  String settingsTwWillApplyOnly(String fields) {
    return '$fields 항목만 적용됩니다. 기준 중량, VE, Cd, 전면 투영 면적, Crr 및 동력 전달 효율은 미결정 상태로 남습니다.';
  }

  @override
  String get settingsClose => '닫기';

  @override
  String get settingsConnectionSection => '연결';

  @override
  String get settingsDiagnosticsSection => '진단 통신 기록';

  @override
  String get settingsDisconnect => '연결 해제';

  @override
  String settingsDrivetrainEfficiency(int percent) {
    return '동력 전달 효율 $percent %';
  }

  @override
  String settingsEpaApplyFields(int count) {
    return '공식 필드 $count개 적용';
  }

  @override
  String get settingsEpaChooseExact => '정확한 세부 구성 선택';

  @override
  String get settingsEpaCloseNoFields => '닫기 (적용할 필드 없음)';

  @override
  String settingsEpaConfiguration(int epaId) {
    return 'EPA 구성 $epaId';
  }

  @override
  String settingsEpaCylinders(int count) {
    return '$count기통';
  }

  @override
  String get settingsEpaDriveUnknown => '구동 방식 알 수 없음';

  @override
  String get settingsEpaFuelUnknown => '연료 알 수 없음';

  @override
  String get settingsEpaMake => '제조사 부문 (EPA make)';

  @override
  String get settingsEpaModel => '모델';

  @override
  String get settingsEpaNoConfigurations => '이 모델에 사용 가능한 구성이 없습니다';

  @override
  String get settingsEpaNoSafeFields =>
      '이 구성에는 현재 공식에 안전하게 적용할 수 있는 필드가 없으며, 어떠한 값도 추측하여 채우지 않습니다.';

  @override
  String get settingsEpaPickInOrder => '연식, 제조사 부문, 모델을 순서대로 선택하십시오';

  @override
  String settingsEpaPickerScope(int firstYear, int lastYear) {
    return '$firstYear–$lastYear 미국 시장 스냅샷 구성만 포함됩니다. 이름이 같은 모델이라도 연식, 변속기, 연료 및 EPA ID로 구분해야 합니다.';
  }

  @override
  String get settingsEpaPickerTitle => '미국 EPA 공식 차량 카탈로그';

  @override
  String settingsEpaWillApplyOnly(String fields) {
    return '$fields 항목만 적용됩니다. 차량 중량, VE, Cd, 전면 투영 면적, Crr 및 동력 전달 효율은 미결정 상태로 남습니다.';
  }

  @override
  String get settingsEpaYear => '연식';

  @override
  String get settingsExperimentalSection => '실험적 기능';

  @override
  String get settingsFieldDisplacement => '배기량';

  @override
  String get settingsFieldDragCoefficient => '공기저항계수 Cd';

  @override
  String get settingsFieldDrivetrain => '구동 방식';

  @override
  String get settingsFieldFrontalArea => '전면 투영 면적';

  @override
  String get settingsFieldFuel => '연료';

  @override
  String get settingsFieldMass => '차량 중량';

  @override
  String get settingsFieldMassWithDriver => '차량 중량 (운전자 포함)';

  @override
  String get settingsFieldRollingResistance => '구름 저항 계수 Crr';

  @override
  String get settingsFieldVolumetricEfficiency => '체적 효율 VE';

  @override
  String settingsFuelAfrAndDensity(double afr, int density) {
    return '공연비 $afr · 밀도 $density g/L';
  }

  @override
  String get settingsFuelAndDrivetrainSection => '연료 및 구동 방식';

  @override
  String get settingsFuelTypeLabel => '연료 종류';

  @override
  String get settingsGaugeSkinBody =>
      '단순히 색상만 바뀌는 것이 아닙니다 — 각 스킨마다 다이얼 형태, 바늘, 움직임이 모두 다릅니다. 다크 모드와 라이트 모드 배경 모두에서 작동합니다.';

  @override
  String get settingsGaugeSkinTitle => '게이지 스타일';

  @override
  String get settingsGoToConnect => '연결 화면으로 이동';

  @override
  String get settingsHeadline => '설정';

  @override
  String get settingsLicenseLegalese =>
      '고전압 배터리 데이터 출처, 변환 방식 및 재사용 조건이 이 앱에 함께 포함되어 있습니다.';

  @override
  String get settingsListSeparator => ', ';

  @override
  String get settingsManualCommandBody =>
      '어댑터에 명령 한 줄을 직접 보냅니다 — 예: ATI, ATDPN, 0100. 일반 폴링과 동일한 대기열에 들어가며 새치기하지 않습니다.';

  @override
  String get settingsManualCommandFieldLabel => '명령';

  @override
  String get settingsManualCommandNoContent => '(응답 내용 없음)';

  @override
  String get settingsManualCommandSend => '전송';

  @override
  String get settingsManualCommandTitle => '수동 명령';

  @override
  String get settingsNotConnected => '연결 안 됨';

  @override
  String get settingsOpenSourceLicenses => '오픈 소스 및 데이터 라이선스';

  @override
  String get settingsProfileConfirmAfterConnect => '연결 후 이 차량 확인';

  @override
  String get settingsProfileConfirmButton => '이번 연결에 대해 이 차량 확인';

  @override
  String get settingsProfileConfirmedButton => '이번 연결에서 확인됨';

  @override
  String get settingsProfileConfirmedDetail =>
      '이번 연결에 대해 프로필이 확인되었습니다. 값을 변경하거나 다시 연결하면 새로 확인해야 합니다.';

  @override
  String get settingsProfileEstimatesIntro =>
      '마력, 토크, 연료 소모량은 모두 이 파라미터를 바탕으로 추정됩니다. 입력값이 실제 차량에 가까울수록 추정값도 더 유의미해집니다.';

  @override
  String get settingsProfileNameProvesNothing =>
      '브랜드 이름이나 VIN만으로는 차량 중량, 공기 저항, VE 또는 동력 전달 효율이 증명되지 않습니다.';

  @override
  String get settingsProfileUnconfirmedConnectedDetail =>
      '이번 연결에서 아직 확인되지 않았습니다. 실측 OBD 판독값은 계속 표시되지만 차량 중량, VE, 공기 저항으로 추정한 값은 표시되지 않습니다.';

  @override
  String get settingsProfileUnconfirmedDisconnectedDetail =>
      '확인하기 전에 먼저 이 차량에 연결하십시오. 확인 상태는 다시 연결할 때마다 만료되므로 이전 차량의 프로필이 다음 차량에 그대로 적용되는 일은 없습니다.';

  @override
  String get settingsProvenanceNoneExact =>
      '이 차량에 정확히 일치하는 것으로 결정된 필드가 없습니다. 범용 기본값, 직접 입력한 값, 이전 출처 값 모두 여전히 확인이 필요합니다.';

  @override
  String settingsProvenanceOnlyExact(String fields) {
    return '정확한 공식 출처가 있는 필드: $fields. 나머지 모든 필드는 여전히 하나씩 확인해야 합니다.';
  }

  @override
  String settingsProvenanceOrigins(
    int official,
    int user,
    int generic,
    int scientific,
    int total,
  ) {
    return '출처: 공식/제조사 $official / $total개 필드 · 직접 입력 $user / $total · 범용 기본값 $generic / $total · 과학 모델 $scientific / $total';
  }

  @override
  String settingsProvenancePublishers(String publishers) {
    return '출처 기관: $publishers';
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
    return '결정 상태: 공식 정확 일치 $exact / $total개 필드 · 이번 세션 확인됨 $sessionConfirmed / $total · 미결정 $unresolved / $total · 모호함 $ambiguous / $total · 충돌 $conflict / $total';
  }

  @override
  String get settingsStandardsFooter =>
      '이 앱의 OBD2 구현은 SAE J1979 및 ELM327 데이터시트를 포함한 공개 표준을 따릅니다. 하드웨어 동작에 영향을 미치는 모든 공식과 AT 명령은 교차 검증을 거쳤으며 그 결과는 docs/protocol-deviations.zh-TW.md에 기록되어 있습니다. 이 앱은 Torque 또는 Torque Pro와 무관합니다.';

  @override
  String get settingsThemeDark => '다크';

  @override
  String get settingsThemeLight => '라이트';

  @override
  String get settingsThemeSystem => '시스템 설정 따름';

  @override
  String get settingsVehicleProfileSection => '차량 프로필';

  @override
  String get settingsVinConflict => 'VIN 충돌';

  @override
  String get settingsVinConflictDetail =>
      '제어기들이 서로 다른 VIN을 보고하여 차량 식별 정보를 확인할 수 없습니다. 모든 후보 값을 폐기했습니다.';

  @override
  String get settingsVinNotRead => '아직 VIN을 읽지 않음';

  @override
  String get settingsVinNotReadConnectedDetail =>
      '현재 차량에서 Mode 09 VIN을 읽을 수 있으며 식별 상태는 이번 연결에서만 유지됩니다. 단, 원본 진단 통신 기록에는 여전히 VIN이 포함될 수 있습니다.';

  @override
  String get settingsVinNotReadDisconnectedDetail =>
      '연결되면 차량이 자체 보고하는 VIN을 읽을 수 있으며, 식별 정보는 다음 연결로 넘어가지 않습니다. 단, 원본 진단 통신 기록에는 여전히 VIN이 포함될 수 있습니다.';

  @override
  String get settingsVinRead => 'VIN 읽기';

  @override
  String get settingsVinReading => '읽는 중…';

  @override
  String get settingsVinReportedDetail =>
      'VIN은 차량이 스스로 보고하는 식별 정보일 뿐 모델 사양을 검증해 주지 않습니다. 식별 상태는 다음 연결로 이어지지 않으나 진단 통신 기록에는 여전히 VIN이 포함될 수 있습니다.';

  @override
  String get settingsVinSimulatorReported => '시뮬레이터 보고 VIN';

  @override
  String get settingsVinUnavailable => 'VIN 확인 불가';

  @override
  String get settingsVinUnavailableDetail =>
      '차량이 VIN을 제공하지 않거나, 응답이 불완전했거나, 이번 연결에서 읽히지 않았을 수 있습니다. 어떠한 값도 추측하거나 임의로 글자를 채워 넣지 않습니다.';

  @override
  String get settingsVinVehicleReported => '차량 보고 VIN';

  @override
  String get startupCannotComplete => '시작 검사를 완료할 수 없습니다';

  @override
  String get startupChecking => '로컬 공유 캐시 및 텔레메트리 기록 확인 중';

  @override
  String get startupRestartHint =>
      '로컬 공유 캐시 또는 텔레메트리 기록의 상태를 확인할 수 없습니다. 잘못된 파일을 덮어쓰거나 삭제하거나 공유하지 않도록 Telltale을 완전히 종료한 뒤 다시 실행해 주십시오.';

  @override
  String get startupRestartRequired => '안전하게 계속하려면 앱을 다시 시작해야 합니다';

  @override
  String get startupRetry => '다시 시도';

  @override
  String get startupRetryHint =>
      'Telltale을 포그라운드 상태로 유지한 채 다른 파일 작업이 끝난 뒤 다시 시도하십시오. 시작 검사가 완료될 때까지 기록, 재생, 내보내기 및 삭제 기능은 닫힌 상태로 유지됩니다.';

  @override
  String get telemetryArtifactRestartRequired =>
      '로컬 파일 작업 상태를 확인할 수 없습니다. 계속하기 전에 Telltale을 완전히 종료한 뒤 다시 여십시오';

  @override
  String get telemetryBlockedByRecorder => '먼저 기록을 중지하고 저장하십시오';

  @override
  String get telemetryCancel => '취소';

  @override
  String get telemetryDamagedCollision =>
      '완료된 파일과 미완료 파일이 동일한 ID를 공유하고 있어 어느 쪽도 선택하지 않았습니다';

  @override
  String get telemetryDamagedCorrupt => '기록이 손상되어 안전하게 읽을 수 없습니다';

  @override
  String telemetryDamagedFileTime(String time) {
    return '파일 시간 $time';
  }

  @override
  String get telemetryDelete => '삭제';

  @override
  String telemetryDeleteDamagedBody(String id, String time) {
    return '$id(파일 시간 $time) 항목을 삭제합니다. 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get telemetryDeleteDamagedTitle => '이 손상된 기록을 삭제하시겠습니까?';

  @override
  String get telemetryDeleteDamagedTooltip => '손상된 기록 삭제';

  @override
  String telemetryDeleteFailed(String reason) {
    return '삭제가 완료되지 않았습니다: $reason';
  }

  @override
  String get telemetryDeleteNeedsConfirmation => '먼저 이 삭제 작업을 확인하십시오';

  @override
  String telemetryDeleteSessionBody(String time) {
    return '$time의 기록을 삭제합니다. 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get telemetryDeleteSessionTitle => '이 로컬 기록을 삭제하시겠습니까?';

  @override
  String get telemetryDemoData => '내장 시뮬레이터 데이터';

  @override
  String get telemetryDismissNotice => '닫기';

  @override
  String get telemetryEndedByBackground => 'Telltale이 백그라운드로 전환되어 중지됨';

  @override
  String get telemetryEndedByConfigurationChanged => 'PID 선택이 변경됨';

  @override
  String get telemetryEndedByDisconnect => '연결이 끊어져 중지됨';

  @override
  String telemetryEndedByDurationLimit(int minutes) {
    return '$minutes분 제한에 도달함';
  }

  @override
  String get telemetryEndedByLibrarySizeLimit => '로컬 기록 저장 공간이 가득 참';

  @override
  String get telemetryEndedByRecoveredAfterInterruption => '이전 중단 이후 복구됨';

  @override
  String get telemetryEndedBySessionReplacement => '연결 세션이 교체됨';

  @override
  String get telemetryEndedBySessionSizeLimit => '이 기록의 용량 제한에 도달함';

  @override
  String get telemetryEndedByStorageBackpressure => '저장소 쓰기 속도가 따라가지 못함';

  @override
  String get telemetryEndedByStorageFailure => '저장 실패';

  @override
  String get telemetryEndedByUser => '사용자가 중지함';

  @override
  String get telemetryExport => '내보내기';

  @override
  String get telemetryExportCsv => 'CSV 내보내기';

  @override
  String telemetryExportFailed(String reason) {
    return '내보내기가 완료되지 않았습니다: $reason';
  }

  @override
  String get telemetryExportJson => 'JSON 내보내기';

  @override
  String get telemetryExportSheetTitle => '로컬 기록 내보내기';

  @override
  String telemetryGapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '공백 $count개',
    );
    return '$_temp0';
  }

  @override
  String telemetryHistoryEntrySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '저장된 그룹 $count개 — 오프라인 재생 및 내보내기 가능',
    );
    return '$_temp0';
  }

  @override
  String telemetryLibraryBytes(String used, int limit) {
    return '$used/$limit MiB';
  }

  @override
  String telemetryLibraryGroupCount(int groups, int limit) {
    return '$groups/$limit개 그룹';
  }

  @override
  String telemetryLibraryOmitted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '추가 그룹 $count개 미표시',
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
    return '로컬 저장소: 그룹 $groupLimit개 중 $groups개, $byteLimit MiB 중 $used MiB 사용';
  }

  @override
  String get telemetryNotConnected => '연결 안 됨';

  @override
  String get telemetryOfflineSampledReplay => '오프라인 샘플링 재생';

  @override
  String get telemetryOpenHistory => '로컬 기록 열기';

  @override
  String get telemetryPause => '일시정지';

  @override
  String get telemetryPendingOwnerRecovery =>
      '현재 프로세스가 아직 이 작업을 점유하고 있습니다. 이 상태가 계속되면 Telltale을 완전히 종료한 뒤 다시 여십시오';

  @override
  String telemetryPhraseJoin(String first, String second) {
    return '$first. $second';
  }

  @override
  String get telemetryPlay => '재생';

  @override
  String telemetryRecorderDisclosure(int laneLimit, int activeCount) {
    return '활성화한 OBD 신호만 기록하며 위치, VIN 또는 계정 데이터는 포함하지 않습니다. 트렌드 차트는 최대 $laneLimit개 신호를 표시하지만, 기록 파일은 활성화된 신호 $activeCount개를 모두 보관하고 차량 가정치에 기반한 추정 마력과 추정 연료 소모율을 함께 추가합니다.';
  }

  @override
  String get telemetryRecorderPhaseAwaitingValues => '기록 중 — 아직 수신된 값 없음';

  @override
  String get telemetryRecorderPhaseCompleted => '기록 저장됨';

  @override
  String get telemetryRecorderPhaseFailed => '기록 저장 실패';

  @override
  String get telemetryRecorderPhaseFinalizing => '기록 저장 중';

  @override
  String get telemetryRecorderPhaseIdle => '포그라운드 로컬 기록';

  @override
  String get telemetryRecorderPhasePreparing => '기록 준비 중';

  @override
  String get telemetryRecorderPhaseRecording => '기록 중';

  @override
  String telemetryRecorderStripRecording(String duration) {
    return '기록 중 $duration';
  }

  @override
  String telemetryRecoveryCleaned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '유효한 값이 없는 미완료 파일 $count개를 정리했습니다',
    );
    return '$_temp0';
  }

  @override
  String telemetryRecoveryDamaged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '손상되었거나 충돌하는 파일 $count개는 변경하지 않고 그대로 두었습니다',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryDamagedNote =>
      '손상된 내용은 재생이나 내보내기에 절대 사용되지 않으며, 안전한 상태에서만 수동으로 삭제할 수 있습니다.';

  @override
  String telemetryRecoveryInstalled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '중단되었던 기록 $count개를 안전하게 봉인했습니다',
    );
    return '$_temp0';
  }

  @override
  String get telemetryRecoveryTitle => '기록 파일의 시작 검사를 마쳤습니다';

  @override
  String get telemetryReload => '다시 불러오기';

  @override
  String telemetryReplayBreakCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '끊김 $count회',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayLoadFailed => '기록을 불러올 수 없습니다';

  @override
  String telemetryReplayPositionSemantics(int percent) {
    return '재생 위치 $percent%';
  }

  @override
  String telemetryReplaySampleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '샘플링 지점 $count개',
    );
    return '$_temp0';
  }

  @override
  String get telemetryReplayTitle => '기록 재생';

  @override
  String get telemetryReplayUnreadable => '기록이 손상되었거나 읽을 수 없습니다';

  @override
  String get telemetryRestartToRepairSave =>
      '저장이 완료되지 않았습니다 — 기록을 복구하려면 Telltale을 다시 시작하십시오';

  @override
  String get telemetryRestartToRepairStartup =>
      '시작 정리 작업이 완료되지 않았습니다 — 기록을 복구하려면 Telltale을 다시 시작하십시오';

  @override
  String get telemetryReturnToTrends => '트렌드로 돌아가기';

  @override
  String get telemetryRigData => '테스트 리그 데이터';

  @override
  String telemetrySentenceJoin(String first, String second) {
    return '$first. $second';
  }

  @override
  String get telemetrySessionsDamaged => '손상된 기록 파일';

  @override
  String get telemetrySessionsEmpty => '아직 로컬 기록이 없습니다\n연결한 후 기록을 시작하십시오';

  @override
  String get telemetrySessionsLoadFailed => '불러올 수 없음 — 다시 시도하십시오';

  @override
  String get telemetrySessionsReplayable => '재생 가능한 기록';

  @override
  String get telemetrySessionsTitle => '로컬 기록';

  @override
  String telemetrySignalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '신호 $count개',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStartBusy => '다른 기록 또는 파일 작업이 아직 끝나지 않았습니다';

  @override
  String get telemetryStartCannotCreateFile => '기록 파일을 생성할 수 없습니다';

  @override
  String get telemetryStartInvalidConfiguration =>
      '이 PID 선택은 안전하게 기록할 수 없습니다 — 정의를 확인하십시오';

  @override
  String get telemetryStartInvalidatedBackground =>
      'Telltale이 백그라운드로 전환되어 기록이 시작되지 않았습니다';

  @override
  String get telemetryStartInvalidatedDisconnect => '연결이 끊어져 기록이 시작되지 않았습니다';

  @override
  String get telemetryStartInvalidatedSessionReplacement =>
      '연결 세션이 교체되어 기록이 시작되지 않았습니다';

  @override
  String get telemetryStartLibraryByteLimit =>
      '기록할 로컬 저장 공간이 부족합니다 — 먼저 일부 기록을 내보내거나 삭제하십시오';

  @override
  String telemetryStartLibraryGroupLimit(int limit) {
    return '로컬 기록이 최대 한도($limit개)에 도달했습니다 — 먼저 일부 기록을 내보내거나 삭제하십시오';
  }

  @override
  String get telemetryStartMoving => '먼저 차량을 주차하십시오';

  @override
  String get telemetryStartNeedsActivePid => '먼저 최소 1개의 PID를 활성화하십시오';

  @override
  String get telemetryStartNeedsConnection => '기록을 시작하기 전에 먼저 연결하십시오';

  @override
  String get telemetryStartNeedsForeground =>
      '기록을 시작하기 전에 Telltale을 포그라운드로 전환하십시오';

  @override
  String get telemetryStartRecording => '기록이 시작되었습니다';

  @override
  String get telemetryStartRecordingButton => '기록 시작';

  @override
  String get telemetryStartSpeedUnknown =>
      '차량이 정차 상태인지 확인할 수 없습니다 — 먼저 연결을 해제하십시오';

  @override
  String get telemetryStartTooManyPids =>
      '기록에는 추정 마력과 추정 연료 소모량 열이 포함되므로 먼저 일부 PID를 비활성화하십시오';

  @override
  String get telemetryStarting => '시작 중';

  @override
  String get telemetryStatusBusError => '버스 오류';

  @override
  String telemetryStatusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '상태 $count개',
    );
    return '$_temp0';
  }

  @override
  String get telemetryStatusFormulaError => '공식 오류';

  @override
  String get telemetryStatusHeaderMismatch => '헤더가 현재 버스와 일치하지 않음';

  @override
  String get telemetryStatusNoAnswer => '응답 없음 — 다시 시도 예정';

  @override
  String get telemetryStatusStale => '데이터 오래됨';

  @override
  String get telemetryStatusUnsafeServiceRefusal => '읽기 전용 쿼리가 아님 — 전송하지 않았습니다';

  @override
  String get telemetryStatusUnsupported => '제어기가 이 항목을 지원하지 않는다고 응답했습니다';

  @override
  String get telemetryStopAndSave => '중지 및 저장';

  @override
  String telemetryValueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '유효 값 $count개',
    );
    return '$_temp0';
  }

  @override
  String get transcriptDelete => '삭제';

  @override
  String get transcriptDeleteBusy => '다른 파일 작업이 아직 끝나지 않았습니다.';

  @override
  String get transcriptDeleteFailed => '이전 연결의 진단 통신 기록을 삭제할 수 없습니다.';

  @override
  String get transcriptDeleteRefusedBySafety =>
      '현재 차량 속도 또는 연결 상태에서는 진단 통신 기록을 삭제할 수 없습니다.';

  @override
  String get transcriptExport => '내보내기';

  @override
  String get transcriptExportButton => '통신 기록 내보내기';

  @override
  String get transcriptExportExplanation =>
      '이번 연결의 초기 핸드셰이크와 가장 최근의 원본 통신 데이터를 보관하며, 장시간 연결로 인해 중간 부분이 생략된 경우 파일에 그 사실이 명시됩니다. 차량에서 데이터를 읽지 못할 때는 화면의 한 줄짜리 메시지보다 이 통신 기록을 내보내어 가져오시는 것이 훨씬 큰 도움이 됩니다.';

  @override
  String transcriptExportFailed(String error) {
    return '내보내기 실패: $error';
  }

  @override
  String get transcriptExportWithHex => '16진수(hex) 포함';

  @override
  String get transcriptNothingToExport => '내보낼 진단 통신 기록이 없습니다.';

  @override
  String transcriptRecoveredBody(String timestamp, String size) {
    return '$timestamp에 기록됨, $size. 시스템이 Telltale을 강제 종료했거나 휴대폰 전원이 꺼졌을 때도 보존된 기록입니다.';
  }

  @override
  String get transcriptRecoveredChanged =>
      '이전 연결의 진단 통신 기록이 변경되었습니다 — 다시 확인하십시오.';

  @override
  String get transcriptRecoveredTitle => '이전 연결의 진단 통신 기록';

  @override
  String transcriptSizeBytes(int bytes) {
    String _temp0 = intl.Intl.pluralLogic(
      bytes,
      locale: localeName,
      other: '$bytes바이트',
    );
    return '$_temp0';
  }

  @override
  String get trendAxisNow => '현재';

  @override
  String get trendChooseSignals => '신호 선택';

  @override
  String get trendLiveData => '실시간 데이터';

  @override
  String get trendNoSignalsBody => '먼저 PID 페이지에서 모니터링할 신호를 활성화하십시오.';

  @override
  String get trendNoSignalsTitle => '사용 가능한 트렌드 신호 없음';

  @override
  String get trendNoUnits => '단위 없음';

  @override
  String trendPickSignalsBody(int limit) {
    return '최대 $limit개의 신호를 비교할 수 있습니다. 이 선택은 폴링되는 PID 목록을 변경하지 않습니다.';
  }

  @override
  String get trendPickSignalsTitle => '트렌드 신호 선택';

  @override
  String trendRemoveSignal(String name) {
    return '$name 제거';
  }

  @override
  String get trendSelectionSaveFailed => '트렌드 표시 선택을 저장할 수 없습니다';

  @override
  String trendSheetBody(int limit) {
    return '최대 $limit개까지 선택하십시오. 이 선택은 차트 표시만 변경하며 PID 폴링이나 진행 중인 기록은 변경하지 않습니다.';
  }

  @override
  String trendSheetDone(int selected, int limit) {
    return '완료 · $selected/$limit';
  }

  @override
  String get trendSignalNoLongerActive => '선택한 신호 중 하나가 더 이상 PID 모니터링 목록에 없습니다';

  @override
  String get trendSignalsHeading => '트렌드 신호';

  @override
  String trendTooManySelected(int limit) {
    return '최대 $limit개까지 선택 가능';
  }

  @override
  String trendWindowSemantics(int seconds) {
    return '최근 $seconds초 표시 중';
  }

  @override
  String get wearBack => '뒤로';

  @override
  String get wearBatteryVoltageLabel => '배터리';

  @override
  String get wearBleAdapters => 'BLE 어댑터';

  @override
  String get wearCancel => '취소';

  @override
  String get wearConfirmVehicle => '차량 확인';

  @override
  String get wearConfirmVehicleAccept => '예, 이 차량';

  @override
  String get wearConfirmVehicleBody =>
      '확인하면 이번 연결이 유지되는 동안 이 모델의 읽기 전용 배터리 쿼리를 주기적으로 폴링합니다. 잘못된 모델을 선택하면 그럴듯해 보이지만 틀린 숫자가 반환될 수 있으므로 확실하지 않으면 취소하십시오.';

  @override
  String wearConnectFailed(String adapter) {
    return '연결 실패: $adapter';
  }

  @override
  String get wearConnecting => '연결 중…';

  @override
  String get wearDemoSimulator => '데모 시뮬레이터';

  @override
  String get wearDisconnect => '연결 해제';

  @override
  String get wearDisconnectQuestion => '연결을 해제하시겠습니까?';

  @override
  String get wearNoDevicesFound => '기기를 찾지 못함';

  @override
  String get wearPermissionBluetooth => '블루투스';

  @override
  String get wearPermissionLocation => '위치';

  @override
  String get wearScanAgain => '재스캔';

  @override
  String get wearScanFailed => '스캔 실패 — 다시 시도하십시오';

  @override
  String wearScanPermissionNeeded(String permission) {
    return '스캔하려면 $permission 권한이 필요합니다';
  }

  @override
  String wearScanPermissionPermanentlyDenied(String permission) {
    return '$permission 권한이 영구적으로 거부되었습니다 — 시스템 설정에서 켠 뒤 다시 시도하십시오';
  }

  @override
  String get wearScanning => '스캔 중…';

  @override
  String get telemetryRecorderNotRecording => '기록 중 아님';

  @override
  String get dtcKindStored => '저장됨';

  @override
  String get dtcKindPending => '보류 중';

  @override
  String get dtcKindPermanent => '영구';

  @override
  String get dtcKindStoredExplanation => '확정된 고장이며 대시보드 고장 표시등이 대개 켜집니다.';

  @override
  String get dtcKindPendingExplanation => '한 번 감지되었으나 아직 확정 임계치에 도달하지 않았습니다.';

  @override
  String get dtcKindPermanentExplanation =>
      '진단기로는 삭제할 수 없습니다. 수리가 완료되었음을 ECU가 확인한 뒤에만 스스로 지웁니다.';

  @override
  String get dtcSystemPowertrain => '파워트레인';

  @override
  String get dtcSystemChassis => '섀시';

  @override
  String get dtcSystemBody => '바디';

  @override
  String get dtcSystemNetwork => '네트워크';

  @override
  String get dtcSubsystemFuelAirMeteringAndAuxiliaryEmissions =>
      '연료 및 공기 계량, 보조 배출가스 제어';

  @override
  String get dtcSubsystemFuelAirMetering => '연료 및 공기 계량';

  @override
  String get dtcSubsystemFuelAirMeteringInjectorCircuit =>
      '연료 및 공기 계량 (인젝터 회로)';

  @override
  String get dtcSubsystemIgnitionOrMisfire => '점화 시스템 또는 실화';

  @override
  String get dtcSubsystemAuxiliaryEmissionControls => '보조 배출가스 제어';

  @override
  String get dtcSubsystemSpeedAndIdleControl => '차속 제어 및 공회전(아이들) 제어 시스템';

  @override
  String get dtcSubsystemComputerOutputCircuit => '컴퓨터 출력 회로';

  @override
  String get dtcSubsystemTransmission => '변속기';

  @override
  String get dtcSubsystemControlModuleSignals => '제어 모듈, 입력 및 출력 신호';

  @override
  String get dtcDescriptionB0001 => '운전석 에어백 전개 제어 고장';

  @override
  String get dtcDescriptionP0011 => '캠축 위치 A — 타이밍 과진각 또는 시스템 성능 이상 (뱅크 1)';

  @override
  String get dtcDescriptionP0014 => '캠축 위치 B — 타이밍 과진각 또는 시스템 성능 이상 (뱅크 1)';

  @override
  String get dtcDescriptionP0016 => '크랭크축 위치 – 캠축 위치 상관관계 이상 (뱅크 1 센서 A)';

  @override
  String get dtcDescriptionP0087 => '연료 레일/시스템 압력 너무 낮음';

  @override
  String get dtcDescriptionP0088 => '연료 레일/시스템 압력 너무 높음';

  @override
  String get dtcDescriptionP0100 => '질량 공기 유량 (MAF) 센서 회로 고장';

  @override
  String get dtcDescriptionP0101 => '질량 공기 유량 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0102 => '질량 공기 유량 센서 회로 입력 낮음';

  @override
  String get dtcDescriptionP0103 => '질량 공기 유량 센서 회로 입력 높음';

  @override
  String get dtcDescriptionP0105 => '흡기 매니폴드 절대 압력/대기압 센서 회로 고장';

  @override
  String get dtcDescriptionP0106 => '흡기 매니폴드 절대 압력 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0107 => '흡기 매니폴드 절대 압력 센서 회로 입력 낮음';

  @override
  String get dtcDescriptionP0108 => '흡기 매니폴드 절대 압력 센서 회로 입력 높음';

  @override
  String get dtcDescriptionP0110 => '흡기 온도 센서 회로 고장';

  @override
  String get dtcDescriptionP0111 => '흡기 온도 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0112 => '흡기 온도 센서 회로 입력 낮음';

  @override
  String get dtcDescriptionP0113 => '흡기 온도 센서 회로 입력 높음';

  @override
  String get dtcDescriptionP0115 => '엔진 냉각수 온도 센서 회로 고장';

  @override
  String get dtcDescriptionP0116 => '엔진 냉각수 온도 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0117 => '엔진 냉각수 온도 센서 회로 입력 낮음';

  @override
  String get dtcDescriptionP0118 => '엔진 냉각수 온도 센서 회로 입력 높음';

  @override
  String get dtcDescriptionP0120 => '스로틀 위치 센서 회로 고장';

  @override
  String get dtcDescriptionP0121 => '스로틀 위치 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0122 => '스로틀 위치 센서 회로 입력 낮음';

  @override
  String get dtcDescriptionP0123 => '스로틀 위치 센서 회로 입력 높음';

  @override
  String get dtcDescriptionP0125 => '폐루프 연료 제어를 위한 냉각수 온도 불충분';

  @override
  String get dtcDescriptionP0128 => '냉각수 온도가 서모스탯 조절 온도보다 낮음';

  @override
  String get dtcDescriptionP0130 => '산소 센서 회로 고장 (뱅크 1 센서 1)';

  @override
  String get dtcDescriptionP0131 => '산소 센서 회로 전압 낮음 (뱅크 1 센서 1)';

  @override
  String get dtcDescriptionP0132 => '산소 센서 회로 전압 높음 (뱅크 1 센서 1)';

  @override
  String get dtcDescriptionP0133 => '산소 센서 회로 응답 지연 (뱅크 1 센서 1)';

  @override
  String get dtcDescriptionP0134 => '산소 센서 회로에서 신호 활동이 감지되지 않음 (뱅크 1 센서 1)';

  @override
  String get dtcDescriptionP0135 => '산소 센서 히터 회로 고장 (뱅크 1 센서 1)';

  @override
  String get dtcDescriptionP0136 => '산소 센서 회로 고장 (뱅크 1 센서 2)';

  @override
  String get dtcDescriptionP0137 => '산소 센서 회로 전압 낮음 (뱅크 1 센서 2)';

  @override
  String get dtcDescriptionP0138 => '산소 센서 회로 전압 높음 (뱅크 1 센서 2)';

  @override
  String get dtcDescriptionP0140 => '산소 센서 회로에서 신호 활동이 감지되지 않음 (뱅크 1 센서 2)';

  @override
  String get dtcDescriptionP0141 => '산소 센서 히터 회로 고장 (뱅크 1 센서 2)';

  @override
  String get dtcDescriptionP0150 => '산소 센서 회로 고장 (뱅크 2 센서 1)';

  @override
  String get dtcDescriptionP0155 => '산소 센서 히터 회로 고장 (뱅크 2 센서 1)';

  @override
  String get dtcDescriptionP0156 => '산소 센서 회로 고장 (뱅크 2 센서 2)';

  @override
  String get dtcDescriptionP0161 => '산소 센서 히터 회로 고장 (뱅크 2 센서 2)';

  @override
  String get dtcDescriptionP0170 => '연료 보정(Fuel Trim) 고장 (뱅크 1)';

  @override
  String get dtcDescriptionP0171 => '혼합기 너무 희박함 (뱅크 1)';

  @override
  String get dtcDescriptionP0172 => '혼합기 너무 농후함 (뱅크 1)';

  @override
  String get dtcDescriptionP0173 => '연료 보정(Fuel Trim) 고장 (뱅크 2)';

  @override
  String get dtcDescriptionP0174 => '혼합기 너무 희박함 (뱅크 2)';

  @override
  String get dtcDescriptionP0175 => '혼합기 너무 농후함 (뱅크 2)';

  @override
  String get dtcDescriptionP0190 => '연료 레일 압력 센서 회로 고장';

  @override
  String get dtcDescriptionP0201 => '인젝터 회로 고장 또는 단선 — 실린더 1';

  @override
  String get dtcDescriptionP0202 => '인젝터 회로 고장 또는 단선 — 실린더 2';

  @override
  String get dtcDescriptionP0203 => '인젝터 회로 고장 또는 단선 — 실린더 3';

  @override
  String get dtcDescriptionP0204 => '인젝터 회로 고장 또는 단선 — 실린더 4';

  @override
  String get dtcDescriptionP0217 => '엔진 과열 상태';

  @override
  String get dtcDescriptionP0221 => '스로틀/페달 위치 센서 B 범위/성능 문제';

  @override
  String get dtcDescriptionP0222 => '스로틀/페달 위치 센서 B 회로 입력 낮음';

  @override
  String get dtcDescriptionP0223 => '스로틀/페달 위치 센서 B 회로 입력 높음';

  @override
  String get dtcDescriptionP0234 => '터보차저/슈퍼차저 과급 압력 과다(오버부스트) 상태';

  @override
  String get dtcDescriptionP0299 => '터보차저/슈퍼차저 A 과급 압력 부족(언더부스트) 상태';

  @override
  String get dtcDescriptionP0300 => '무작위 또는 다중 실린더 실화 감지';

  @override
  String get dtcDescriptionP0301 => '실린더 1 실화 감지';

  @override
  String get dtcDescriptionP0302 => '실린더 2 실화 감지';

  @override
  String get dtcDescriptionP0303 => '실린더 3 실화 감지';

  @override
  String get dtcDescriptionP0304 => '실린더 4 실화 감지';

  @override
  String get dtcDescriptionP0305 => '실린더 5 실화 감지';

  @override
  String get dtcDescriptionP0306 => '실린더 6 실화 감지';

  @override
  String get dtcDescriptionP0307 => '실린더 7 실화 감지';

  @override
  String get dtcDescriptionP0308 => '실린더 8 실화 감지';

  @override
  String get dtcDescriptionP0316 => '시동 직후 실화 감지';

  @override
  String get dtcDescriptionP0325 => '노크 센서 회로 고장 (뱅크 1)';

  @override
  String get dtcDescriptionP0326 => '노크 센서 범위/성능 문제 (뱅크 1)';

  @override
  String get dtcDescriptionP0327 => '노크 센서 회로 입력 낮음 (뱅크 1)';

  @override
  String get dtcDescriptionP0328 => '노크 센서 회로 입력 높음 (뱅크 1)';

  @override
  String get dtcDescriptionP0330 => '노크 센서 회로 고장 (뱅크 2)';

  @override
  String get dtcDescriptionP0335 => '크랭크축 위치 센서 회로 고장';

  @override
  String get dtcDescriptionP0336 => '크랭크축 위치 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0340 => '캠축 위치 센서 회로 고장';

  @override
  String get dtcDescriptionP0341 => '캠축 위치 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0351 => '점화 코일 A 1차/2차 회로 고장';

  @override
  String get dtcDescriptionP0352 => '점화 코일 B 1차/2차 회로 고장';

  @override
  String get dtcDescriptionP0353 => '점화 코일 C 1차/2차 회로 고장';

  @override
  String get dtcDescriptionP0354 => '점화 코일 D 1차/2차 회로 고장';

  @override
  String get dtcDescriptionP0355 => '점화 코일 E 1차/2차 회로 고장';

  @override
  String get dtcDescriptionP0356 => '점화 코일 F 1차/2차 회로 고장';

  @override
  String get dtcDescriptionP0400 => '배기가스 재순환 (EGR) 유량 고장';

  @override
  String get dtcDescriptionP0401 => '배기가스 재순환 (EGR) 유량 부족';

  @override
  String get dtcDescriptionP0402 => '배기가스 재순환 (EGR) 유량 과다';

  @override
  String get dtcDescriptionP0403 => '배기가스 재순환 (EGR) 제어 회로 고장';

  @override
  String get dtcDescriptionP0404 => '배기가스 재순환 (EGR) 제어 회로 범위/성능 문제';

  @override
  String get dtcDescriptionP0410 => '2차 공기 분사 시스템 고장';

  @override
  String get dtcDescriptionP0411 => '2차 공기 분사 시스템 부적절한 유량 감지';

  @override
  String get dtcDescriptionP0412 => '2차 공기 분사 시스템 전환 밸브 A 회로 고장';

  @override
  String get dtcDescriptionP0420 => '촉매 시스템 효율 임계치 미달 (뱅크 1)';

  @override
  String get dtcDescriptionP0430 => '촉매 시스템 효율 임계치 미달 (뱅크 2)';

  @override
  String get dtcDescriptionP0440 => '증발가스 제어 시스템 고장';

  @override
  String get dtcDescriptionP0441 => '증발가스 제어 시스템 부적절한 퍼지 유량';

  @override
  String get dtcDescriptionP0442 => '증발가스 제어 시스템 누출 감지 (소량 누출)';

  @override
  String get dtcDescriptionP0443 => '증발가스 제어 시스템 퍼지 제어 밸브 회로 고장';

  @override
  String get dtcDescriptionP0446 => '증발가스 제어 시스템 벤트 제어 회로 고장';

  @override
  String get dtcDescriptionP0447 => '증발가스 제어 시스템 벤트 제어 회로 단선';

  @override
  String get dtcDescriptionP0449 => '증발가스 제어 시스템 벤트 밸브/솔레노이드 회로 고장';

  @override
  String get dtcDescriptionP0451 => '증발가스 제어 시스템 압력 센서 범위/성능 문제';

  @override
  String get dtcDescriptionP0452 => '증발가스 제어 시스템 압력 센서 회로 입력 낮음';

  @override
  String get dtcDescriptionP0453 => '증발가스 제어 시스템 압력 센서 회로 입력 높음';

  @override
  String get dtcDescriptionP0455 => '증발가스 제어 시스템 누출 감지 (대량 누출)';

  @override
  String get dtcDescriptionP0456 => '증발가스 제어 시스템 누출 감지 (극소량 누출)';

  @override
  String get dtcDescriptionP0480 => '냉각 팬 1 제어 회로 고장';

  @override
  String get dtcDescriptionP0500 => '차속 센서 고장';

  @override
  String get dtcDescriptionP0505 => '공회전(아이들) 제어 시스템 고장';

  @override
  String get dtcDescriptionP0506 => '공회전(아이들) 제어 시스템 RPM이 예상보다 낮음';

  @override
  String get dtcDescriptionP0507 => '공회전(아이들) 제어 시스템 RPM이 예상보다 높음';

  @override
  String get dtcDescriptionP0508 => '공회전(아이들) 제어 시스템 회로 낮음';

  @override
  String get dtcDescriptionP0509 => '공회전(아이들) 제어 시스템 회로 높음';

  @override
  String get dtcDescriptionP0560 => '시스템 전압 고장';

  @override
  String get dtcDescriptionP0562 => '시스템 전압 낮음';

  @override
  String get dtcDescriptionP0563 => '시스템 전압 높음';

  @override
  String get dtcDescriptionP0603 => '내부 제어 모듈 상시 유지 메모리 (KAM) 오류';

  @override
  String get dtcDescriptionP0605 => '내부 제어 모듈 읽기 전용 메모리 (ROM) 오류';

  @override
  String get dtcDescriptionP0606 => 'ECM/PCM 프로세서 고장';

  @override
  String get dtcDescriptionP0700 =>
      '변속기 제어 모듈(TCM)이 고장 표시등 점등을 요청함 — 실제 고장 코드는 변속기 모듈에 있으므로 별도로 읽어야 합니다';

  @override
  String get dtcDescriptionP0701 => '변속기 제어 시스템 범위/성능 문제';

  @override
  String get dtcDescriptionP0702 => '변속기 제어 시스템 전기 고장';

  @override
  String get dtcDescriptionP0705 => '변속기 레인지(인히비터) 센서 회로 고장';

  @override
  String get dtcDescriptionP0715 => '입력축/터빈 속도 센서 회로 고장';

  @override
  String get dtcDescriptionP0720 => '출력축 속도 센서 회로 고장';

  @override
  String get dtcDescriptionP0730 => '부적절한 기어비';

  @override
  String get dtcDescriptionP0740 => '토크 컨버터 클러치 회로 고장';

  @override
  String get dtcDescriptionP0741 => '토크 컨버터 클러치 해제 상태 고착';

  @override
  String get dtcDescriptionP0750 => '변속 솔레노이드 A 고장';

  @override
  String get dtcDescriptionP0755 => '변속 솔레노이드 B 고장';

  @override
  String get dtcDescriptionP2135 => '스로틀 위치 센서 A/B 전압 상관관계 이상';

  @override
  String get dtcDescriptionU0100 => 'ECM/PCM과 통신 두절';

  @override
  String get dtcDescriptionU0101 => '변속기 제어 모듈과 통신 두절';

  @override
  String get dtcDescriptionU0121 => 'ABS 제어 모듈과 통신 두절';

  @override
  String get dtcDescriptionU0140 => '바디 제어 모듈(BCM)과 통신 두절';

  @override
  String get dtcDescriptionU0155 => '계기판(클러스터) 제어 모듈과 통신 두절';

  @override
  String get gaugeSkinCluster => '클러스터';

  @override
  String get gaugeSkinClusterDescription =>
      '순정 계기판과 같은 모습입니다. 바늘, 270도 다이얼, 깊이감 있는 문자판을 갖췄습니다.';

  @override
  String get gaugeSkinMinimal => '미니멀';

  @override
  String get gaugeSkinMinimalDescription =>
      '반원형 호만 있고 바늘이나 눈금이 없습니다. 움직임이 아니라 숫자를 바로 읽도록 설계되었습니다.';

  @override
  String get gaugeSkinTrack => '트랙';

  @override
  String get gaugeSkinTrackDescription =>
      '분할 바 형태이며 보간 애니메이션(스무딩)이 없습니다. 중간 과정 없이 들어온 값의 위치에 즉시 표시됩니다.';

  @override
  String get gaugeSkinClassic => '클래식';

  @override
  String get gaugeSkinClassicDescription =>
      '인쇄된 문자판과 원형 전체에 배치된 숫자, 기계식 시계처럼 차분하게 자리 잡는 바늘을 갖췄습니다.';

  @override
  String get gaugeSkinNight => '나이트';

  @override
  String get gaugeSkinNightDescription =>
      '야간 주행용입니다. 낮은 밝기, 완만한 호, 애니메이션 없음 — 운전자의 주의를 최소한으로만 빼앗습니다.';

  @override
  String get derivedAirflowSourceMaf => 'MAF 센서';

  @override
  String get derivedAirflowSourceSpeedDensity => 'Speed-Density 추정';

  @override
  String get derivedAirflowSourceUnavailable => '흡기량 사용 불가';

  @override
  String get derivedFuelSourceStoichiometric => '이론공연비(Stoichiometric) 추정';

  @override
  String get derivedFuelSourceUnavailable => '연료 소모율 사용 불가';

  @override
  String get telemetrySourceDemo => '내장 시뮬레이터';

  @override
  String get telemetrySourceRig => '테스트 리그';

  @override
  String get telemetrySourceFieldApp => '실차용 field 앱 연결';

  @override
  String get fuelTypeGasoline => '가솔린 (휘발유)';

  @override
  String get fuelTypeDiesel => '디젤 (경유)';

  @override
  String get fuelTypeLpg => 'LPG';

  @override
  String get fuelTypeEthanolE85 => 'E85 에탄올';

  @override
  String get drivetrainFwd => '전륜 구동 (FWD)';

  @override
  String get drivetrainRwd => '후륜 구동 (RWD)';

  @override
  String get drivetrainAwd => '사륜 구동 (AWD)';

  @override
  String get assumptionFieldMass => '차량 중량';

  @override
  String get assumptionFieldDragCoefficient => 'Cd';

  @override
  String get assumptionFieldFrontalArea => '전면 투영 면적';

  @override
  String get assumptionFieldRollingResistance => '구름 저항 계수';

  @override
  String get assumptionFieldDrivetrainEfficiency => '동력 전달 효율';

  @override
  String get assumptionFieldFuelType => '연료';

  @override
  String get assumptionFieldStoichAfr => 'AFR';

  @override
  String get assumptionFieldFuelDensity => '밀도';

  @override
  String get assumptionFieldDisplacement => '배기량';

  @override
  String get assumptionFieldVolumetricEfficiency => 'VE';

  @override
  String get vehicleFieldOriginGenericDefault => '범용 기본값';

  @override
  String get vehicleFieldOriginUserEntered => '사용자 직접 입력';

  @override
  String get vehicleFieldOriginOfficialRegistry => '공식 등록부';

  @override
  String get vehicleFieldOriginManufacturerPublication => '제조사 자료';

  @override
  String get vehicleFieldOriginScientificModel => '모델 계수';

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
      'L/h = (MAF g/s) / (AFR × 연료 밀도 g/L) × 3600; MAF는 PID 0110 또는 speed-density(RPM × MAP × 배기량 × VE / T_K); L/100km = (L/h) / speed_kmh × 100';

  @override
  String get datumAssumptionsFromRecording => '이 추정값은 기록 당시의 차량 설정을 사용합니다.';

  @override
  String adapterConcernFirmwareNeverReleasedSummary(String version) {
    return '출시된 적이 없는 펌웨어 버전 v$version을(를) 보고함';
  }

  @override
  String get adapterConcernFirmwareNeverReleasedDetail =>
      'Elm Electronics는 이 버전을 출시한 적이 없으므로 이 어댑터의 펌웨어는 스스로 주장하는 버전이 아닙니다. 이런 어댑터 중 상당수는 여전히 작동하지만, 자체 보고 내용은 신뢰할 수 없으므로 데이터가 읽히지 않을 때 가장 먼저 의심해 볼 만합니다.';

  @override
  String adapterConcernPpsRefusedSummary(String version) {
    return 'v$version이라고 주장하지만 v1.1부터 있었던 ATPPS 명령을 인식하지 못함';
  }

  @override
  String get adapterConcernPpsRefusedDetail =>
      '프로그래머블 파라미터 요약(ATPPS) 명령은 ELM327 v1.1부터 존재했으며 OBDLink 같은 고급 어댑터도 이를 지원합니다. 어댑터가 주장하는 버전과 실제로 구현된 명령 세트가 일치하지 않습니다.';

  @override
  String get adapterConcernNoIdentitySummary =>
      '첫 릴리스부터 있었던 기기 식별 명령 AT@1에 응답하지 않음';

  @override
  String get adapterConcernNoIdentityDetail =>
      '이 명령은 ELM327 v1.0부터 존재했습니다. 이에 응답하지 않는다는 것은 이 칩이 어느 공식 펌웨어보다도 적은 명령 세트만 구현하고 있음을 뜻합니다.';

  @override
  String get telemetryReplaySampled =>
      '미리보기는 샘플링된 데이터이며, 내보내기 파일에는 기록된 모든 이벤트가 온전히 보존됩니다.';

  @override
  String get telemetryExportDisclosure =>
      '내보내기 파일에는 신호 이름, 값, 관측 및 소스 시간, 전송 방식, 프로토콜, 고정된 PID 라벨·단위·공식, 그리고 추정 가정치(차량 중량, 공기 저항, 배기량, 연료 등의 파라미터)가 포함됩니다. JSON에는 사용자가 직접 만든 라벨, 단위, 공식 및 전체 고정 정의도 포함될 수 있습니다. 내보내기 파일에는 VIN, GPS, 계정, 어댑터 주소, 전체 차량 프로필 또는 원본 진단 통신 트래픽이 포함되지 않습니다.';

  @override
  String get connectTransportCancelled => '연결 시도가 완료되기 전에 중지되었습니다.';

  @override
  String get connectTransportWifiRouteNoNetwork =>
      '휴대폰이 어떠한 Wi-Fi 네트워크에도 연결되어 있지 않아 어댑터로 가는 경로가 없습니다. 어댑터의 Wi-Fi 핫스팟에 연결한 뒤 다시 시도하십시오.';

  @override
  String get connectTransportWifiRouteAmbiguous =>
      '휴대폰이 둘 이상의 Wi-Fi 네트워크에 연결되어 있고 어느 쪽이 어댑터인지 명확하지 않아 아무 경로도 선택하지 않았습니다. 어댑터가 아닌 네트워크 연결을 끊은 뒤 다시 시도하십시오.';

  @override
  String get connectTransportWifiRouteRefused =>
      '시스템이 이 연결을 Wi-Fi를 통해 전달하는 것을 거부했습니다. 휴대폰은 Wi-Fi에 연결되어 있지만, 이 용도로 Wi-Fi를 사용하는 것은 허용되지 않았습니다.';

  @override
  String get connectTransportWifiRouteTimeout =>
      '이 연결을 Wi-Fi를 통해 전달해 달라는 요청에 시스템이 응답하지 않았습니다. 몇 초 기다린 뒤 다시 시도하십시오.';

  @override
  String get connectTransportWifiRouteUnclassified =>
      '시스템이 밝히지 않은 이유로 인해 이 연결을 Wi-Fi를 통해 전달할 수 없었습니다. 전체 오류 내용은 아래 로그에 보관되어 있습니다.';

  @override
  String get connectTransportWifiHostUnreachable =>
      '해당 주소에서 아무 응답이 없었습니다. 휴대폰이 어댑터의 Wi-Fi 핫스팟에 연결되어 있는지 확인하십시오 — 인터넷 없이 연결을 유지할지 시스템이 물었다면 연결 유지를 선택해야 합니다. 모바일 데이터를 끄는 것도 도움이 될 수 있습니다.';

  @override
  String get connectTransportWifiConnectTimeout =>
      '해당 주소에서 제한 시간 내에 아무 응답이 없었습니다.';

  @override
  String get connectTransportWifiRouteRestoreFailed =>
      '연결 자체는 이루어졌으나 휴대폰의 네트워크 라우팅을 원래대로 되돌릴 수 없어, 변경된 채로 두는 대신 연결을 끊었습니다. 앱을 다시 시작하고 재시도하십시오.';

  @override
  String get connectTransportBleLinkFailed =>
      '어댑터에 연결할 수 없습니다. 전원이 들어와 있고 통신 범위 안에 있는지 확인하십시오.';

  @override
  String get connectTransportBleNoSerialCharacteristic =>
      '기기에 연결되었으나 직렬 포트를 찾을 수 없어 ELM327 어댑터가 아닐 수 있습니다.';

  @override
  String get connectTransportClassicAllTiersRefused =>
      '어댑터에 연결할 수 없습니다. 먼저 시스템 블루투스 설정에서 페어링하고, 어댑터가 OBD 단자에 꽂혀 있으며 시동 스위치가 켜져 있는지 확인하십시오.';

  @override
  String get connectTransportClassicConnectTimeout =>
      '어댑터 연결 시간이 초과되었습니다. 어댑터가 아직 응답 중일 수 있으므로 곧바로 다시 시도하지 말고 몇 초 기다린 뒤 시도하십시오.';

  @override
  String get connectTransportSerialPortOpenFailed =>
      '직렬 포트를 열 수 없습니다. 시스템이 이 어댑터용 직렬 포트(Windows의 COMx, Linux의 /dev/rfcomm*)를 생성했는지, 그리고 시동 스위치가 켜져 있는지 확인하십시오.';

  @override
  String get connectTransportSerialDroppedOnOpen => '직렬 포트가 열리자마자 즉시 다시 닫혔습니다.';

  @override
  String get settingsManualCommandNotConnected =>
      '아무것도 연결되어 있지 않아 명령을 전송하지 않았습니다.';

  @override
  String get settingsManualCommandLinkDropped =>
      '이 명령이 전송 중일 때 어댑터와의 연결이 끊어져 아무 응답도 받지 못했습니다. 어댑터가 이 명령을 수신했는지는 알 수 없습니다.';

  @override
  String get settingsManualCommandDisconnectedByApp =>
      '이 명령이 전송 중일 때 앱이 연결을 닫았으므로 아무 응답도 받지 못했습니다. 어댑터나 차량에는 아무 문제가 없습니다.';

  @override
  String get settingsManualCommandAdapterSilentOnResync =>
      '어댑터의 응답이 전송된 명령과 어긋났으며, 이를 다시 맞추기 위한 확인 요청에도 응답하지 않아 연결을 끊었습니다. 다시 연결한 후 재시도하십시오.';

  @override
  String get settingsManualCommandLinkStoppedResponding =>
      '어댑터에서 오랫동안 아무 데이터도 오지 않아 연결을 끊었습니다. 전원은 여전히 켜져 있을 수 있으며, 확실히 알 수 있는 것은 응답이 없다는 점뿐입니다.';

  @override
  String get settingsManualCommandWriteFailed =>
      '명령을 어댑터 연결로 전달할 수 없었습니다. 명령이 어디까지 어댑터에 도달했는지는 알 수 없습니다.';

  @override
  String get settingsManualCommandTimedOut =>
      '제한 시간 내에 응답이 도착하지 않았습니다. 어댑터가 연결되어 있고 차량 시동 스위치가 켜져 있는지 확인하십시오.';

  @override
  String get settingsManualCommandOperationRetired =>
      '이 세션이 종료되었거나 백그라운드로 전환되어 명령을 전송하지 않았습니다.';

  @override
  String get settingsManualCommandRequestUnaddressable =>
      '이 요청은 현재 차량이 사용 중인 버스에서 주소를 지정할 수 없어 전송하지 않았습니다. 다시 시도해도 결과는 달라지지 않습니다.';

  @override
  String get commandFailureBusJ1939 =>
      '이 버스는 SAE J1939(대형 상용차 및 중장비 규격)이며 이 앱이 읽는 OBD2 진단 프로토콜이 아니므로 이 쿼리를 읽을 수 없습니다.';

  @override
  String commandFailureUserCanFramingUnknown(
    String protocol,
    String parameter,
  ) {
    return '이 어댑터는 프레임 형식이 $parameter 값으로 결정되는 사용자 정의 CAN 프로토콜($protocol)로 설정되어 있습니다. 어댑터가 해당 설정을 보고하지 않아 버스 형식을 확인할 수 없으며 이 쿼리를 안전하게 해독할 수 없습니다.';
  }

  @override
  String get commandFailureBusUndetermined =>
      '차량 버스 프로토콜이 아직 결정되지 않아 이 쿼리를 안전하게 해독할 수 없습니다. 다시 연결하십시오.';

  @override
  String get settingsManualCommandCustomFlowControlRejected =>
      '어댑터가 사용자 정의 Flow Control 명령을 거부하여 요청한 모드가 적용되지 않았으며 어떠한 계측값도 생성되지 않았습니다.';

  @override
  String get settingsManualCommandFlowControlRestoreFailed =>
      '어댑터가 기본 Flow Control 복원(ATFCSM0)을 거부하여 다시 연결할 때까지 폴링이 중지됩니다.';

  @override
  String get settingsManualCommandExtendedAddressingUnavailable =>
      '이 ELM327 경로에서는 확장 주소 지정(ATCEA)을 사용할 수 없습니다.';

  @override
  String get settingsManualCommandRawIsoTpModeUnavailable =>
      '이 ELM327 경로에서는 호스트에서 확인 가능한 ISO-TP 재조립을 사용할 수 없습니다.';

  @override
  String get settingsManualCommandCanPriorityUnavailable =>
      '이 ELM327 경로에서는 CAN 우선순위 프로그래밍(ATCP/ATCP18)을 사용할 수 없습니다.';

  @override
  String get settingsManualCommandCanReceiveFilterUnavailable =>
      '이 ELM327 경로에서는 CAN 수신 필터링(ATCRA)을 사용할 수 없습니다.';

  @override
  String get settingsManualCommandHeaderRestoreFailed =>
      '어댑터가 헤더 복원(ATSH)을 거부하여 다시 연결할 때까지 폴링이 중지됩니다.';

  @override
  String get manualCommandRefusedEmpty => '입력된 내용이 없어 아무것도 전송하지 않았습니다.';

  @override
  String get manualCommandRefusedMoreThanOneCommand =>
      '이 텍스트에는 줄바꿈이나 제어 문자가 포함되어 있어 한 번에 여러 명령을 보내게 됩니다. 어댑터는 줄바꿈으로 명령을 구분하므로 두 번째 명령은 고장 코드 삭제 차단을 포함한 이곳의 모든 안전 검사를 건너뛰게 됩니다. 한 번에 명령 하나만 보내십시오.';

  @override
  String manualCommandRefusedAdapterStateWouldChange(
    Object command,
    Object allowed,
  ) {
    return '이 입력란은 어댑터 상태를 바꾸는 명령이 아니라 질의만 수락합니다. “$command” 명령은 어댑터 상태를 변경하지만 앱이 파악하고 있는 어댑터 상태 모델은 그대로 남기 때문에, 이후 판독값이 화면에 아무런 표시도 없이 다른 제어기에서 들어올 수 있습니다.\n전송 가능한 질의: $allowed.';
  }

  @override
  String get manualCommandRefusedClearHasItsOwnButton =>
      '고장 코드를 삭제하려면 고장 코드 화면의 「삭제」 버튼을 사용하십시오. 여기서 직접 보내면 확인 절차, 조회 범위 검사, 응답 검증을 모두 건너뛰게 되며 현재 선택된 단일 제어기에만 전달됩니다.';

  @override
  String manualCommandRefusedCharactersNoObdCommandHas(Object command) {
    return '“$command” 명령에 OBD 명령에는 절대 쓰이지 않는 문자가 포함되어 있습니다. 이 입력란은 16진수 서비스 코드 및 파라미터(예: 0100, 03, 2211A6) 또는 AT로 시작하는 어댑터 질의만 수락합니다.';
  }

  @override
  String manualCommandRefusedNotAReadOnlyQuery(Object command, Object allowed) {
    return '“$command”은(는) 이 입력란에서 인식하는 명령이 아닙니다. 읽기 전용 쿼리(Mode $allowed)와 어댑터 질의만 수락합니다.';
  }

  @override
  String commandFailureQueryHeaderRefused(Object header) {
    return '어댑터가 이 요청의 대상을 제어기 $header(으)로 지정하는 것을 거부하여 전송하지 않았습니다. 어댑터가 기존에 유지하던 주소로 그대로 보내면 질의하지도 않은 엉뚱한 제어기에서 응답이 돌아오게 됩니다.';
  }

  @override
  String commandFailureWholeVehicleHeaderRefused(Object address) {
    return '차량 전체에 질의할 때 사용해야 하는 주소 $address(으)로의 전환을 어댑터가 거부했습니다. 이 주소 없이는 응답을 보낸 제어기를 식별할 수 없으므로 요청을 전송하지 않았습니다.';
  }

  @override
  String commandFailureLegacyScanWouldBePartial(Object installed) {
    return '이 차량은 모든 제어기에 도달하는 표준 주소가 없는 구형 버스를 사용하며, 어댑터가 현재 제어기 $installed에 고정되어 있습니다. 이대로 스캔하면 해당 제어기 하나만 조회하면서도 차량 전체의 결과처럼 보이게 되므로 전송하지 않았습니다. 다시 연결한 뒤 스캔하십시오.';
  }

  @override
  String get pidFormulaEmpty => '공식이 비어 있습니다.';

  @override
  String get pidFormulaEmptySubExpression =>
      '공식의 일부가 비어 있습니다 — 연산자 뒤에 아무것도 없거나 괄호 안이 비어 있습니다.';

  @override
  String get pidFormulaUnbalancedParentheses =>
      '괄호 짝이 맞지 않습니다: 모든 (에는 닫는 )가 필요합니다.';

  @override
  String pidFormulaUnparsableTerm(String term) {
    return '“$term”은(는) 이 편집기가 이해할 수 있는 숫자, 연산자 또는 이름이 아닙니다.';
  }

  @override
  String get pidFormulaFunctionNestingTooDeep =>
      'ABS(), LOG10(), LOG() 및 SQRT()가 너무 깊게 중첩되어 계산할 수 없습니다. 공식을 단순화하십시오.';

  @override
  String get pidFormulaParenthesisNestingTooDeep =>
      '괄호가 너무 깊게 중첩되어 계산할 수 없습니다. 공식을 단순화하십시오.';

  @override
  String get pidFormulaDivisionByZero => '공식에서 값을 0으로 나누고 있습니다.';

  @override
  String get pidFormulaModuloByZero => '공식이 0으로 나눈 나머지를 구하려고 합니다.';

  @override
  String pidFormulaLog10NonPositiveArgument(double argument) {
    return 'LOG10의 인수는 0보다 커야 하지만 계산된 값은 $argument입니다.';
  }

  @override
  String pidFormulaLogNonPositiveArgument(double argument) {
    return 'LOG의 인수는 0보다 커야 하지만 계산된 값은 $argument입니다.';
  }

  @override
  String pidFormulaSqrtNegativeArgument(double argument) {
    return 'SQRT의 인수는 0 이상이어야 하지만 계산된 값은 $argument입니다.';
  }

  @override
  String get pidFormulaResultNotFinite => '연산 결과 유효한 숫자가 나오지 않아 표시할 판독값이 없습니다.';

  @override
  String pidFormulaByteBeyondResponse(String letter, int count) {
    return '공식이 바이트 $letter을(를) 참조하지만 응답에는 $count바이트만 포함되어 있습니다.';
  }

  @override
  String get pidFormulaBaroControllerUnknown =>
      '어느 제어기의 대기압을 뜻하는지 알 수 없으므로 여기서 BARO를 사용할 수 없습니다.';

  @override
  String get pidFormulaBaroTwoDefinitions =>
      '두 개의 정의가 동시에 대기압을 제공하고 있어 값이 어느 쪽인지 알 수 없으므로 둘 다 사용할 수 없습니다. 대기압을 측정하는 게이지 중 하나를 제거하십시오.';

  @override
  String get pidFormulaBaroNotYetMeasured => '아직 대기압을 읽지 못해 계산할 수 없습니다.';

  @override
  String get pidFormulaBaroMeasurementStale => '대기압 판독값이 오래되어 계산할 수 없습니다.';

  @override
  String get pidFormulaBaroParenFormUnsupported =>
      'BARO()는 psi 단위의 Android 기압계 / ECU 대기압이며 이 방언에서는 구현하지 않습니다. 캐시된 대기압을 사용하려면 괄호 없이 BARO를 쓰십시오.';

  @override
  String get pidFormulaInt16Unclaimed =>
      'INT16은 이 방언에서 확정되지 않았습니다. 위키에서는 (A*255)+B를 대체할 수 있다고 하지만 이는 (A*256)+B와 다릅니다. 두 수식 중 하나를 공식에 직접 명시하십시오.';

  @override
  String pidFormulaTimeWindowUnsupported(String term) {
    return '$term은(는) 이 방언에서 구현하지 않는 지연, 평균 또는 totalizer Torque 함수이므로 여기서 계산할 수 없습니다. 이 값은 0이 아니며 MIN이나 MAX도 아닙니다.';
  }

  @override
  String pidFormulaDependencyControllerUnknown(String reference) {
    return '해당 PID가 어느 제어기에 속하는지 알 수 없으므로 여기서 $reference을(를) 해석할 수 없습니다.';
  }

  @override
  String pidFormulaDependencyTwoDefinitions(String key) {
    return '두 개의 정의가 동시에 $key을(를) 해독하고 있어 값이 어느 쪽인지 알 수 없으므로 둘 다 사용할 수 없습니다. 둘 중 하나를 다른 모드+PID로 변경하십시오. 참고: 추정값 계산에 필요한 PID(010B, 010C, 010D)는 항상 읽으므로 대시보드에서 게이지를 제거해도 읽기가 중단되지 않습니다.';
  }

  @override
  String pidFormulaDependencyNotYetMeasured(String key) {
    return '아직 $key에 대해 사용할 수 있는 유효 값을 읽지 못했습니다.';
  }

  @override
  String get pidFormulaUnidentified =>
      '이 공식은 계산할 수 없으며, 편집기에 표시할 더 구체적인 원인이 없습니다.';

  @override
  String get pidRejectionMalformedModeAndPid =>
      '유효한 모드+PID가 아닙니다: 16진수 문자만 온전한 바이트 쌍 단위로 입력해야 합니다.';

  @override
  String pidRejectionServiceNotReadOnly(String service, String services) {
    return '서비스 $service은(는) 읽기 전용 쿼리가 아니므로 차량에 반복 전송해서는 안 됩니다. $services(현재 데이터, 프리즈 프레임, 차량 정보 및 ReadDataByIdentifier)만 허용됩니다.';
  }

  @override
  String get pidRejectionFreezeFrameNeedsFrame =>
      '프리즈 프레임 쿼리에는 PID와 프레임 번호 두 바이트가 필요합니다 — 예: 020500 (PID 05, 프레임 0).';

  @override
  String get pidRejectionIdentifierNeedsTwoBytes =>
      'ReadDataByIdentifier에는 2바이트 식별자가 필요합니다 — 예: 221101.';

  @override
  String pidRejectionIdentifierWrongLength(String service, int bytes) {
    return '서비스 $service 쿼리에는 $bytes바이트 식별자가 필요합니다.';
  }

  @override
  String get pidRejectionNameRequired => '이름을 입력하십시오.';

  @override
  String pidRejectionInvalidHeader(String text) {
    return '“$text”은(는) 유효한 헤더가 아닙니다: 11-bit CAN은 3자리, 구형 프로토콜은 6자리, 29-bit CAN은 8자리여야 합니다.';
  }

  @override
  String get pidRejectionBoundsRequired => '게이지 범위의 최솟값과 최댓값을 모두 입력하십시오.';

  @override
  String pidRejectionMinNotANumber(String text) {
    return '하한값 “$text”은(는) 유효한 숫자가 아닙니다.';
  }

  @override
  String pidRejectionMaxNotANumber(String text) {
    return '상한값 “$text”은(는) 유효한 숫자가 아닙니다.';
  }

  @override
  String get pidRejectionMinNotFinite => '하한값은 유한한 숫자여야 합니다.';

  @override
  String get pidRejectionMaxNotFinite => '상한값은 유한한 숫자여야 합니다.';

  @override
  String pidRejectionRedlineNotANumber(String text) {
    return '레드존 시작값 “$text”은(는) 유효한 숫자가 아닙니다.';
  }

  @override
  String get pidRejectionRedlineNotFinite => '레드존 시작값은 유한한 숫자여야 합니다.';

  @override
  String get pidRejectionMaxNotAboveMin => '상한값은 하한값보다 커야 합니다.';

  @override
  String pidImportMalformedCsv(String detail) {
    return '이 파일을 CSV로 읽을 수 없습니다: $detail';
  }

  @override
  String get pidImportNoRows => '파일에 데이터 행이 없습니다.';

  @override
  String pidImportDuplicateHeaderColumns(String columns) {
    return '헤더 행에 동일한 열 이름이 두 번 나타납니다: $columns. 어느 열을 사용해야 할지 알 수 없으므로 먼저 파일을 수정하십시오.';
  }

  @override
  String pidImportMissingRequiredColumns(String columns, String required) {
    return '헤더 행에 필수 열이 누락되었습니다: $columns. $required 열이 모두 필요합니다.';
  }

  @override
  String pidImportRowTooFewColumns(int line) {
    return '$line행: 셀 개수가 부족합니다 — 최소한 이름, 약칭, PID 및 공식이 필요합니다.';
  }

  @override
  String pidImportRowInvalidModeAndPid(int line, String text) {
    return '$line행: “$text”은(는) 유효한 모드+PID가 아닙니다(16진수 문자만 온전한 바이트 쌍 단위로 허용됨).';
  }

  @override
  String pidImportRowEmptyEquation(int line) {
    return '$line행: 공식 셀이 비어 있습니다.';
  }

  @override
  String pidImportRowRejected(int line, String reason) {
    return '$line행: $reason';
  }

  @override
  String pidImportRowRangeDefaulted(int line, double min, double max) {
    return '$line행: 게이지 범위가 비어 있어 기본값 $min–$max을(를) 적용했습니다. 이 눈금 범위가 해당 센서에 맞는지 확인하십시오.';
  }

  @override
  String get pidImportNothingImportable =>
      '파일에 행이 들어 있지만 PID 정의에 해당하는 행이 하나도 없습니다.';

  @override
  String get dtcCategoryNoAnswer => '이 범주에 대한 응답이 없었습니다. 다시 스캔하십시오.';

  @override
  String get dtcCategoryError =>
      '이 범주를 읽을 수 없었습니다. 전체 오류 내용은 진단 통신 기록에 보관되어 있습니다.';

  @override
  String get dtcCategoryDisconnected => '이 범주를 읽는 도중 연결이 끊어졌습니다.';

  @override
  String get dtcCategoryPending =>
      '제어기가 요청을 수신하여 아직 처리 중입니다. 잠시 기다린 뒤 다시 스캔하십시오 — 이는 거부가 아닙니다.';

  @override
  String get dtcCategoryUnattributed =>
      '고장 코드가 반환되었으나 응답 헤더가 꺼져 있어 어느 제어기가 응답했는지 알 수 없습니다. 정상 결과가 아니라 불완전한 부분 결과로 취급하십시오.';

  @override
  String dtcCategorySilentControllers(int count, String controllers) {
    return '제어기 $count개($controllers)가 이번 쿼리에 응답하지 않았습니다. 돌아온 응답은 유효하지만 이를 차량 전체의 결과로 간주할 수 없습니다.';
  }

  @override
  String dtcCategoryUnresolvedSources(int count, String addresses) {
    return '응답 $count건($addresses)의 발신 제어기를 식별할 수 없었습니다. 읽힌 고장 코드는 여전히 유효하지만 이를 차량 전체의 결과로 간주할 수 없습니다. 다시 스캔하십시오.';
  }

  @override
  String dtcCategoryPendingControllers(int count, int answered) {
    return '제어기 $count개가 아직 이 요청을 처리 중입니다($answered개 응답 완료). 결과가 불완전하므로 잠시 기다린 뒤 다시 스캔하십시오.';
  }

  @override
  String dtcCategoryRefusedControllers(int refused, int answered) {
    return '제어기 $refused개가 응답을 거부했습니다($answered개 응답 완료). 이번 스캔은 차량 전체를 포괄할 수 없습니다.';
  }

  @override
  String dtcCategoryUnrecognisedResponses(int count, int answered) {
    return '응답 $count건을 읽을 수 없었습니다($answered개 응답 완료). 나머지 결과는 유효하지만 이번 스캔은 불완전합니다.';
  }

  @override
  String dtcCategoryMilCountMismatch(
    String controller,
    int claimed,
    int observed,
  ) {
    return '$controller 제어기는 확정된 고장 코드 $claimed개를 보고했으나 이번 스캔에서는 $observed개만 읽혔습니다. 차량 계기판의 경고등을 기준으로 삼고 정비소를 방문하십시오.';
  }

  @override
  String dtcCategoryMilLitNoCodes(String controller) {
    return '$controller 제어기는 고장 표시등(MIL) 점등을 보고했으나 해당 제어기의 고장 코드가 하나도 읽히지 않았습니다. 차량 계기판의 경고등을 기준으로 삼고 정비소를 방문하십시오.';
  }

  @override
  String dtcCategoryMilDisagreement(String controllers) {
    return '차량 자체 상태($controllers)가 읽힌 고장 코드와 일치하지 않습니다. 차량 계기판의 경고등을 기준으로 삼고 정비소를 방문하십시오.';
  }

  @override
  String get connectPairedListFailed =>
      '페어링된 블루투스 목록을 읽을 수 없습니다. 블루투스가 켜져 있는지 확인한 뒤 다시 시도하십시오.';

  @override
  String get connectBleScanUnavailable =>
      '지금 블루투스를 사용할 수 없습니다. 잠시 기다린 뒤 다시 검색하십시오.';

  @override
  String get connectBleScanBluez =>
      '사용 가능한 BlueZ/D-Bus 블루투스 서비스를 찾을 수 없습니다. bluetooth 서비스를 설치 및 시작한 뒤 다시 시도하십시오.';

  @override
  String get connectBleScanUnclassified => 'BLE 검색에 실패했습니다.';

  @override
  String dtcClearNrcConditions(String controller) {
    return '현재 차량 상태가 허용하지 않아 $controller 제어기가 삭제를 거부했습니다. 대부분의 제어기는 엔진이 작동 중일 때 고장 메모리를 삭제하지 않습니다. 엔진을 끄고 시동 스위치만 ON으로 돌린 뒤 다시 시도하십시오.';
  }

  @override
  String dtcClearNrcUnsupported(String controller) {
    return '$controller 제어기는 Mode 04 삭제를 지원하지 않습니다. 제조사 또는 딜러 전용 진단 장비가 필요할 수 있습니다.';
  }

  @override
  String dtcClearNrcBusy(String controller) {
    return '$controller 제어기가 사용 중입니다. 잠시 기다린 뒤 다시 시도하십시오.';
  }

  @override
  String dtcClearNrcSecurity(String controller) {
    return '$controller 제어기는 삭제 전에 보안 액세스(Security Access)를 요구합니다. 제조사 또는 딜러 전용 진단 장비가 필요합니다.';
  }

  @override
  String dtcClearNrcOther(String controller, String code) {
    return '$controller 제어기가 삭제를 거부했습니다(사유 코드 $code). 잠시 기다린 뒤 다시 시도하십시오.';
  }

  @override
  String dtcClearSilentControllers(int count, String controllers) {
    return '제어기 $count개($controllers)가 삭제 명령에 응답하지 않았습니다. 응답한 제어기에서는 고장 코드가 삭제되었으나 나머지 제어기에는 여전히 코드가 남아 있을 수 있습니다. 다시 스캔하십시오. 삭제 명령을 다시 보내지 마십시오.';
  }

  @override
  String dtcClearUnresolvedSources(int count, String addresses) {
    return '이번 스캔의 응답 $count건($addresses)에 대해 발신 제어기를 식별할 수 없어 삭제 명령이 어느 제어기에 도달할지 알 수 없습니다. 다시 스캔하십시오. 해당 주소가 다시 나타나지 않으면 재연결한 뒤 시도하십시오.';
  }

  @override
  String dtcClearUnresolvedSourcesDoNotRepeat(int count, String addresses) {
    return '삭제 응답 중 $count건($addresses)의 발신 제어기를 식별할 수 없었습니다. 삭제 명령을 다시 보내지 마십시오. 남아 있는 코드를 확인하려면 다시 스캔하십시오.';
  }

  @override
  String dtcClearNrcConditionsDoNotRepeat(String controller) {
    return '현재 차량 상태가 허용하지 않아 $controller 제어기가 삭제를 거부했습니다. 대부분의 제어기는 엔진이 작동 중일 때 고장 메모리를 삭제하지 않습니다. 엔진을 끄고 시동 스위치만 ON으로 돌린 뒤 다시 스캔하여 남아 있는 코드를 확인하십시오. 전체 삭제 명령을 다시 보내지 마십시오 — 한 번 더 보내면 이미 삭제를 마쳤을 수 있는 제어기의 배출가스 준비 상태가 다시 초기화될 수 있습니다.';
  }

  @override
  String dtcClearNrcUnsupportedDoNotRepeat(String controller) {
    return '$controller 제어기는 Mode 04 삭제를 지원하지 않습니다. 제조사 또는 딜러 전용 진단 장비가 필요할 수 있습니다. 전체 삭제 명령을 다시 보내지 마십시오 — 한 번 더 보내면 이미 삭제를 마쳤을 수 있는 제어기의 배출가스 준비 상태가 다시 초기화될 수 있습니다. 남아 있는 코드를 확인하려면 다시 스캔하십시오.';
  }

  @override
  String dtcClearNrcBusyDoNotRepeat(String controller) {
    return '$controller 제어기가 사용 중입니다. 전체 삭제 명령을 다시 보내지 마십시오 — 한 번 더 보내면 이미 삭제를 마쳤을 수 있는 제어기의 배출가스 준비 상태가 다시 초기화될 수 있습니다. 남아 있는 코드를 확인하려면 다시 스캔하십시오.';
  }

  @override
  String dtcClearNrcSecurityDoNotRepeat(String controller) {
    return '$controller 제어기는 삭제 전에 보안 액세스(Security Access)를 요구합니다. 제조사 또는 딜러 전용 진단 장비가 필요합니다. 전체 삭제 명령을 다시 보내지 마십시오 — 한 번 더 보내면 이미 삭제를 마쳤을 수 있는 제어기의 배출가스 준비 상태가 다시 초기화될 수 있습니다.';
  }

  @override
  String dtcClearNrcOtherDoNotRepeat(String controller, String code) {
    return '$controller 제어기가 삭제를 거부했습니다(사유 코드 $code). 전체 삭제 명령을 다시 보내지 마십시오 — 한 번 더 보내면 이미 삭제를 마쳤을 수 있는 제어기의 배출가스 준비 상태가 다시 초기화될 수 있습니다. 남아 있는 코드를 확인하려면 다시 스캔하십시오.';
  }

  @override
  String get sharePolicyDenied => '현재 연결 또는 주행 상태에서는 내보내기가 허용되지 않습니다.';

  @override
  String get shareSafetyChanged => '내보내기를 준비하는 도중 상태가 변경되어 공유 창을 열지 않았습니다.';

  @override
  String get shareSizeLimit => '내보내기 파일이 32 MiB 제한을 초과합니다.';

  @override
  String get shareStagingBusy => '이전 공유 파일이 아직 보존 기간 내에 있습니다. 잠시 후 다시 시도하십시오.';

  @override
  String get shareCleanupRequired => '다시 시작한 후 공유 임시 영역을 검사해야 합니다.';

  @override
  String get shareSpaceUnknown => '공유 파일에 필요한 여유 공간을 확인할 수 없습니다.';

  @override
  String get shareNoSpace => '공유 파일을 준비할 저장 공간이 부족합니다.';

  @override
  String get shareHandoffFailed => '파일은 준비되었으나 시스템 공유 시트를 열 수 없었습니다.';

  @override
  String get shareStorageFailure => '공유를 준비하거나 기록하는 도중 저장소 오류가 발생했습니다.';

  @override
  String shareTelemetrySubject(String sessionId) {
    return '로컬 OBD 기록 $sessionId';
  }

  @override
  String shareRawTranscriptSubject(String stamp) {
    return 'Telltale 통신 로그 $stamp';
  }

  @override
  String get shareRecoveredTranscriptSubject => 'Telltale 통신 로그 (지난 연결)';

  @override
  String get sharePidCsvSubject => 'Telltale 사용자 정의 PID 정의';

  @override
  String get shareTorqueSubsetCsvSubject => 'Torque 호환 PID 정의';

  @override
  String get shareHumanReportCsvSubject => '사람이 읽기 쉬운 Telltale PID 보고서';

  @override
  String get transcriptExportUnidentified => '내보내기에 실패했습니다.';

  @override
  String get handshakeNoteUnexpected =>
      '예기치 않은 오류로 인해 이 단계가 실패했습니다. 전체 오류 내용은 진단 통신 기록에 보관되어 있습니다.';

  @override
  String pidFormulaUnsupportedConstruct(String term) {
    return '$term은(는) 이 방언에서 구현하지 않는 Torque 함수이므로 여기서 공식을 계산할 수 없습니다.';
  }

  @override
  String pidImportRowFormulaRejected(int line, String reason) {
    return '$line행: $reason';
  }

  @override
  String get telemetryHistoryNeedsForeground => '계속하기 전에 Telltale 화면으로 돌아오십시오.';

  @override
  String get telemetrySessionPolicyChanged => '이 작업 도중 주행 또는 연결 상태가 변경되었습니다.';

  @override
  String get telemetrySessionInvalidId => '이 기록 ID는 유효하지 않습니다.';

  @override
  String get telemetrySessionNotFound => '이 로컬 기록을 찾을 수 없습니다.';

  @override
  String get telemetrySessionStorageFailed => '로컬 저장소 작업에 실패했습니다.';

  @override
  String get telemetrySessionShareFailed => '공유를 준비하거나 열 수 없었습니다.';

  @override
  String get pidMutationPersistFailed =>
      '사용자 정의 PID 목록을 저장할 수 없었습니다. 아무것도 변경되지 않았습니다.';

  @override
  String get powertrainAuthorizeYearOutOfRange =>
      '선택한 연식이 이 프로필에 문서화된 연도 범위를 벗어납니다.';

  @override
  String get connectionLayerTransport => '연결 방식';

  @override
  String get connectionLayerProtocol => '프로토콜';

  @override
  String get connectionLayerEcu => 'ECU 응답';

  @override
  String get connectionLayerEvidence => '증거';

  @override
  String get connectionLayerUnknown => '알 수 없음';

  @override
  String get connectionLayerNotObserved => '관측되지 않음';

  @override
  String get connectionLayerObserved => '관측됨';

  @override
  String get connectionLayerAnswered => '응답함';

  @override
  String get connectionLayerSoftware => '소프트웨어';

  @override
  String get connectionLayerDemo => '데모 시뮬레이터';

  @override
  String get connectionLayerBle => 'Bluetooth LE';

  @override
  String get connectionLayerClassic => 'Bluetooth Classic';

  @override
  String get connectionLayerWifi => 'Wi-Fi';

  @override
  String connectionLayerRequestedObserved(String requested, String observed) {
    return '요청 $requested, 확정 $observed';
  }

  @override
  String get connectionLayerKwpSubtypeUnknown => 'KWP, 5-baud와 fast 구분 불가';

  @override
  String get connectionFailureOpenSettings => '시스템 설정을 여십시오.';

  @override
  String get connectionFailureTurnRadioOn => '블루투스를 켜십시오.';

  @override
  String get connectionFailureCheckDistanceOrPower =>
      '어댑터가 통신 범위를 벗어났거나 전원이 공급되지 않았을 수 있습니다. 이는 가능한 원인일 뿐 확정된 진단 결과가 아닙니다.';

  @override
  String get connectionFailureCheckIgnitionProtocolAdapter =>
      '시동 스위치, 프로토콜 또는 어댑터 성능을 확인하십시오. 응답이 없다는 것이 차량에 OBD가 없다는 증거는 아닙니다.';

  @override
  String get connectionFailureRetryOrAuto => '다시 시도하거나 프로토콜을 Auto로 설정하십시오.';

  @override
  String get connectionFailureKeepInvalidAndExport =>
      '응답이 유효하지 않습니다. 무효 상태로 유지하고 제한된 진단 기록을 내보내십시오 — 이는 판독값이 아닙니다.';

  @override
  String get settingsCatalogMarketCa => '캐나다 (NRCan)';

  @override
  String get settingsCaPickerTitle => '캐나다 공식 차량 카탈로그';

  @override
  String settingsCaPickerScope(int firstYear, int lastYear) {
    return '$firstYear–$lastYear 캐나다 시장 연비 등급 행만 포함됩니다. 내연기관(ICE), 배터리 전기차(BEV), 플러그인 하이브리드(PHEV)는 별도 분류로 유지됩니다. 제조사/모델 문자열이 일치한다는 사실만으로 EPA 또는 대만 구성이 확인되는 것은 아닙니다.';
  }

  @override
  String get settingsCaMotorNotPower =>
      '킬로와트(kW) 단위의 모터 출력은 휠 마력이 아니며 적용되지 않습니다.';

  @override
  String get settingsCaClassIce => '내연기관 (ICE)';

  @override
  String get settingsCaClassBev => '배터리 전기차 (BEV)';

  @override
  String get settingsCaClassPhev => '플러그인 하이브리드 (PHEV)';

  @override
  String settingsCaWillApplyOnly(String fields) {
    return '$fields 항목만 적용됩니다. 모터 kW, 연비, 주행 가능 거리, CO2, VE, Cd, 전면 투영 면적, Crr 및 동력 전달 효율은 미결정 상태로 남습니다.';
  }

  @override
  String get serviceRecipesTitle => '서비스 레시피 및 능동 진단';

  @override
  String get serviceRecipesSubtitle =>
      '표준 참조 서비스 레시피 및 비구동(Non-Actuating) 기능 탐색';

  @override
  String get serviceRecipesSafetyBannerTitle =>
      '실차 실행 대상 없음 (Zero Live Candidates)';

  @override
  String get serviceRecipesSafetyBannerBody =>
      '실제 차량에 대한 물리적 구동(액추에이션)은 엄격히 금지됩니다(적격 차량 0대). 제공되는 레시피는 시뮬레이션 픽스처 전용입니다.';

  @override
  String get serviceRecipesDiscoverySection =>
      'Mode 08 비구동(Non-Actuating) 기능 탐색';

  @override
  String get serviceRecipesDiscoveryDescription =>
      '어떠한 부품도 작동시키지 않고 CAN을 통해 표준 기본 테스트 ID(\$00, \$20, ...) 지원 여부만 쿼리합니다.';

  @override
  String get serviceRecipesDiscoveryButton => 'Mode 08 지원 TID 탐색';

  @override
  String get serviceRecipesDiscovering => '지원되는 TID 쿼리 중...';

  @override
  String serviceRecipesDiscoverySuccess(String tids) {
    return 'ECU가 Mode 08을 지원합니다. 지원 TID: $tids';
  }

  @override
  String get serviceRecipesDiscoveryUnsupported => '이 ECU는 Mode 08을 지원하지 않습니다';

  @override
  String serviceRecipesDiscoveryUnknown(String reason) {
    return 'Mode 08 지원 여부를 알 수 없음: $reason';
  }

  @override
  String serviceRecipesDiscoveryPartialWarning(String reason, String blocks) {
    return '탐색이 일부만 완료되었습니다($reason). 미완료 블록: $blocks. 참고: 조회되지 않았다는 것이 지원하지 않는다는 뜻은 아닙니다.';
  }

  @override
  String get serviceRecipesCatalogSection => '사용 가능한 서비스 레시피';

  @override
  String get serviceRecipesSimulationBadge => '시뮬레이션 가능';

  @override
  String get serviceRecipesLiveBlockedBadge => '실차 차단됨 (실차 대상 0대)';

  @override
  String serviceRecipesStandard(String standard) {
    return '표준 규격: $standard';
  }

  @override
  String serviceRecipesEcuHeader(String header) {
    return 'ECU 헤더: $header';
  }

  @override
  String serviceRecipesHash(String hash) {
    return '정규 형식 해시: $hash';
  }

  @override
  String get serviceRecipesDetailTitle => '서비스 레시피 상세 정보';

  @override
  String get serviceRecipesPreconditions => '안전 전제 조건';

  @override
  String get serviceRecipesRecovery => '복구 명령';

  @override
  String get serviceRecipesClose => '닫기';

  @override
  String get serviceRecipesDiscoveryRequiresCan =>
      '활성화된 OBD-II CAN 버스 연결이 필요합니다.';

  @override
  String serviceRecipesLoadError(String error) {
    return '서비스 레시피를 불러오는 중 오류 발생: $error';
  }

  @override
  String get serviceRecipesNoPreconditions => '없음';

  @override
  String get settingsServiceRecipesEntry => '서비스 레시피 및 능동 테스트';

  @override
  String get settingsServiceRecipesDesc =>
      '정비 서비스 레시피를 살펴보고 지원되는 Mode 08 테스트를 탐색합니다';

  @override
  String get mode08ReasonUnheaderedLimitation =>
      '출처 귀속 및 조회 범위 미확인: 헤더가 없는 응답으로는 블록 간 ECU 식별 정보를 확립할 수 없습니다';

  @override
  String mode08ReasonNoResponseWithEcu(
    String block,
    String ecu,
    String marker,
  ) {
    return '$ecu에서 블록 $block 응답 없음: $marker';
  }

  @override
  String mode08ReasonNoResponse(String block, String marker) {
    return '블록 $block 응답 없음: $marker';
  }

  @override
  String mode08ReasonNegativeWithEcu(String block, String ecu, String nrc) {
    return '$ecu에서 블록 $block 부정 응답 (NRC $nrc)';
  }

  @override
  String mode08ReasonNegative(String block, String nrc) {
    return '블록 $block 부정 응답 (NRC $nrc)';
  }

  @override
  String mode08ReasonMalformedWithEcu(
    String block,
    String ecu,
    String details,
  ) {
    return '$ecu에서 블록 $block 형식 오류 응답: $details';
  }

  @override
  String mode08ReasonMalformed(String block, String details) {
    return '블록 $block 형식 오류 응답: $details';
  }

  @override
  String mode08ReasonTimeout(String block) {
    return '블록 $block 쿼리 시간 초과';
  }

  @override
  String get mode08ReasonBudgetExceeded => '모든 블록을 쿼리하기 전에 탐색 한도에 도달함';

  @override
  String get mode08ReasonSessionDisconnected => '탐색 도중 세션 연결이 끊어졌거나 교체됨';

  @override
  String mode08ReasonUnqueriedAnnounced(String blocks) {
    return 'ECU가 알렸으나 아직 쿼리하지 않은 블록: $blocks';
  }

  @override
  String get mode08ReasonRequiresCanBus =>
      'Mode 08 기능 탐색에는 확인된 OBD-II CAN 버스가 필요합니다';

  @override
  String get mode08ReasonUnexpectedExecution =>
      '지원 TID 쿼리에 대해 예기치 않은 실행 응답이 수신됨';

  @override
  String get pidDetailEmptyTitle => 'PID 선택';

  @override
  String get pidDetailEmptyBody => '목록에서 PID를 선택하여 정의와 실시간 상태를 확인하십시오.';

  @override
  String get pidDetailRangeLabel => '범위';

  @override
  String get pidDetailPriorityLabel => '우선순위';

  @override
  String pidDetailHeaderDefault(String header) {
    return '기본값 ($header)';
  }

  @override
  String get dtcSystemOverview => '시스템 개요';

  @override
  String get dtcPartialObservationBadge => '부분 스캔';

  @override
  String get dtcPartialObservationBody =>
      '이 고장 코드는 읽혔으나, 이 범주에 대한 전체 제어기 스캔이 끝까지 완료되지 않았습니다.';

  @override
  String get dtcLinkedFreezeFrameTitle => '연관된 프리즈 프레임';

  @override
  String get dtcNoLinkedFreezeFrame =>
      '이번 스캔에는 이 고장 코드 및 제어기와 안전하게 연결할 수 있는 프리즈 프레임이 없습니다.';

  @override
  String get performanceGuideTitle => '가속 측정 가이드';

  @override
  String get performanceGuideStep1 => '1. 목표 속도를 선택한 후 타이머를 준비합니다';

  @override
  String get performanceGuideStep2 => '2. 차량을 완전히 정차시키고 준비 완료 표시가 뜰 때까지 기다립니다';

  @override
  String get performanceGuideStep3 =>
      '3. 출발하여 가속합니다. 움직임이 감지되면 자동으로 타이머가 시작됩니다';

  @override
  String get performanceGuideStep4 => '4. 목표 속도에 도달하면 측정이 완료됩니다';

  @override
  String get performanceRecordingTrace => '가속 중... 속도 궤적 기록 중';

  @override
  String get performanceNoAnalysisTitle => '분석 데이터 없음';

  @override
  String get performanceNoAnalysisBody =>
      '속도 궤적이나 구간 기록을 생성하기에 충분한 속도 샘플이 기록되기 전에 측정이 중지되었습니다.';

  @override
  String get connectActivityReconnectingAutomatically =>
      '어댑터 응답이 중단되어 자동으로 다시 연결하는 중입니다…';

  @override
  String get connectActivityWaitingForAdapter =>
      '블루투스 연결이 끊어졌습니다. 어댑터가 돌아오기를 기다리는 중입니다…';

  @override
  String backgroundMonitoringTitle(String duration) {
    return '백그라운드 모니터링 $duration';
  }

  @override
  String backgroundMonitoringReadings(int readings, String seconds) {
    return '읽은 값 $readings개 · 최장 간격 $seconds초';
  }

  @override
  String backgroundMonitoringLinks(int drops, int returns) {
    return '블루투스 끊김 $drops회 · 재연결 $returns회';
  }

  @override
  String backgroundMonitoringNoVehicleData(int minutes) {
    return '차량이 $minutes분 동안 데이터를 보내지 않아 읽기를 중지했습니다.';
  }

  @override
  String get backgroundMonitoringNotRestored => '연결이 종료되었고 복구되지 않았습니다.';

  @override
  String get ecuStudioRomExportFilesHeading => '이 앱에 저장된 내보낸 파일';

  @override
  String get ecuStudioRomExportFilesNotice =>
      '내보낸 파일은 삭제할 때까지 이 앱의 전용 저장 공간에 남습니다. \'사본 저장\'은 시스템 대화상자에서 고른 위치로 파일 하나를 넘깁니다. 편집한 ROM 이미지는 개인 데이터이므로, 클라우드 폴더에 저장한 사본은 이 휴대전화를 벗어납니다.';

  @override
  String get ecuStudioLoggerExportFilesHeading => '이 앱에 저장된 내보낸 로그';

  @override
  String get ecuStudioLoggerExportFilesNotice =>
      '내보낸 로그는 삭제할 때까지 이 앱의 전용 저장 공간에 남습니다. \'사본 저장\'은 시스템 대화상자에서 고른 위치로 CSV 파일 하나를 넘깁니다. 기록된 값과, 포함하도록 선택한 경우 ECU ID가 들어 있습니다. 클라우드 폴더에 저장한 사본은 이 휴대전화를 벗어납니다.';

  @override
  String get ecuStudioExportFilesLoading => '내보낸 파일 목록을 읽는 중입니다.';

  @override
  String get ecuStudioExportFilesListFailed => '내보낸 파일 목록을 읽을 수 없습니다.';

  @override
  String get ecuStudioExportFilesEmpty => '이 앱에 저장된 내보낸 파일이 없습니다.';

  @override
  String ecuStudioExportFilesMore(int shown, int total) {
    return '전체 $total개 중 최신 $shown개를 표시합니다.';
  }

  @override
  String ecuStudioExportFileSize(int count) {
    return '크기(바이트): $count';
  }

  @override
  String get ecuStudioExportFileSaveCopy => '사본 저장';

  @override
  String ecuStudioExportFileSaveCopyOf(String name) {
    return '$name의 사본 저장';
  }

  @override
  String get ecuStudioExportFileDelete => '삭제';

  @override
  String ecuStudioExportFileDeleteOf(String name) {
    return '이 앱에서 $name 삭제';
  }

  @override
  String get ecuStudioExportDeleteTitle => '이 앱에서 삭제할까요?';

  @override
  String ecuStudioExportDeleteBody(String name) {
    return '$name이(가) 이 앱의 저장 공간에서 삭제됩니다. 다른 곳에 저장한 사본에는 영향이 없습니다. 되돌릴 수 없습니다.';
  }

  @override
  String get ecuStudioExportDeleteCancel => '취소';

  @override
  String get ecuStudioExportDeleteConfirm => '삭제';

  @override
  String ecuStudioExportCopySaved(String name) {
    return '$name의 사본을 선택한 위치에 저장했습니다.';
  }

  @override
  String ecuStudioExportCopyCancelled(String name) {
    return '$name의 사본을 저장하지 않았습니다. 위치를 고르지 않고 대화상자를 닫았습니다.';
  }

  @override
  String ecuStudioExportCopyFailed(String name) {
    return '$name의 사본을 저장할 수 없습니다. 대화상자가 파일을 만들었다면 그 파일은 비어 있거나 불완전할 수 있습니다.';
  }

  @override
  String ecuStudioExportUnreadable(String name) {
    return '$name을(를) 읽을 수 없어 아무것도 넘기지 않았습니다.';
  }

  @override
  String ecuStudioExportDeleted(String name) {
    return '이 앱에서 $name을(를) 삭제했습니다.';
  }

  @override
  String ecuStudioExportDeleteFailed(String name) {
    return '$name을(를) 삭제할 수 없습니다. 이 앱의 저장 공간에 그대로 있습니다.';
  }

  @override
  String get ecuStudioExportBusy =>
      '아무 작업도 하지 않았습니다. 다른 기록, 내보내기 또는 공유가 진행 중입니다. 끝난 뒤 다시 시도하세요.';

  @override
  String ecuStudioExportMissing(String name) {
    return '$name은(는) 더 이상 이 앱의 저장 공간에 없습니다.';
  }

  @override
  String get ecuStudioRigAdapter => '모의 어댑터 (시험용 빌드)';

  @override
  String get ecuStudioRigCandidate => '모의 OpenPort (네트워크)';

  @override
  String get ecuStudioOfflineToolsNotice =>
      '어댑터를 연결하려면 USB 호스트를 지원하는 Android 휴대전화가 필요합니다. ROM 작업 공간과 시뮬레이터는 오프라인으로 사용할 수 있습니다.';

  @override
  String get ecuStudioReadCurrentIdentity => '허브에서 현재 연결된 ECU의 식별 정보를 읽으세요.';

  @override
  String get ecuStudioSimApplyRecipe => '모의 복구 절차 적용';

  @override
  String get ecuStudioSimRecipeApplied => '모의 복구 절차로 모델의 원래 내용과 정상 모드를 복원했습니다.';

  @override
  String get ecuStudioSimModelUnavailable =>
      '중단 시 저장된 모델 상태를 읽을 수 없습니다. 결과는 여전히 알 수 없습니다.';

  @override
  String get ecuStudioSimRecipeFailed => '모의 복구 절차를 완료하지 못했습니다. 여전히 복구가 필요합니다.';

  @override
  String get ecuStudioLoggerRigFiles =>
      '이름이 ssm-log-simulated-rig-network- 로 시작하는 파일에는 테스트 빌드의 네트워크 시뮬레이터 데이터가 들어 있습니다.';

  @override
  String get ecuStudioSimOperationBackup => '모의 백업';

  @override
  String get ecuStudioSimOperationProgram => '모의 프로그래밍';

  @override
  String get ecuStudioSimRequirementsTrusted => '요구 사항이 검토된 해시값과 일치함';

  @override
  String get ecuStudioSimStableContext => '사전 점검 중 연결과 앱이 활성 상태로 유지됨';

  @override
  String get ecuStudioSimRecoverJournal => '손실된 시뮬레이션 기록 복구';

  @override
  String get ecuStudioSimRecoveryResolved => '모의 복구 기록 완료';

  @override
  String get ecuStudioHubTemporarilyRefused =>
      '이전 요청에 대한 응답이 아직 도착할 수 있어 식별 정보 읽기가 일시적으로 거부되었습니다. 잠시 후 다시 시도하세요.';

  @override
  String get ecuStudioLoggerStopEcuChangedDuringRun =>
      '기록 중 확인에서 ECU가 다른 ECU ID 또는 다른 지원 파라미터로 응답했습니다. 기록을 중지했으며 이후로는 아무것도 읽지 않았습니다. ECU에 다시 연결하세요.';

  @override
  String get ecuStudioHubSupportUnknown =>
      '차량이 어떤 식별 항목을 지원하는지 알리지 않아 이 식별 정보는 불완전합니다.';

  @override
  String get ecuStudioHubFieldNotRequested => '요청하지 않음';

  @override
  String get ecuStudioHubFieldNotRead => '읽지 않음: 이 항목 전에 읽기가 중단됨';

  @override
  String get ecuStudioHubUncertainReply =>
      '식별 정보를 읽는 동안 일부 응답을 해당 요청과 연결할 수 없었습니다. 따라서 이 식별 정보는 불완전하며 확인된 VIN이 없습니다. 몇 초 기다린 후 다시 읽으세요.';

  @override
  String get ecuStudioSimStopReasonPreflightBlocked =>
      '시뮬레이션 사전 점검에서 충족되지 않은 조건이 있어 시작할 수 없습니다.';

  @override
  String get ecuStudioSimStopReasonConsentDenied =>
      '이번 시뮬레이션 실행에 대한 동의가 거부되었습니다.';

  @override
  String get ecuStudioSimStopReasonCancelledByOperator => '시뮬레이션 실행이 취소되었습니다.';

  @override
  String get ecuStudioSimStopReasonAuthorizationInvalid =>
      '이번 시뮬레이션에 대한 동의가 더 이상 유효하지 않습니다.';

  @override
  String get ecuStudioSimStopReasonConnectionGenerationChanged =>
      '사전 점검 후 시뮬레이션 연결이 변경되었습니다.';

  @override
  String get ecuStudioSimStopReasonLifecycleEpochChanged =>
      '시뮬레이션 사전 점검 후 앱의 실행 상태가 변경되었습니다.';

  @override
  String get ecuStudioSimStopReasonLinkOwnershipLost =>
      '시뮬레이터가 더 이상 연결을 단독으로 사용할 수 없습니다.';

  @override
  String get ecuStudioSimStopReasonSupplyStale => '시뮬레이션 전압 측정값의 유효 시간이 지났습니다.';

  @override
  String get ecuStudioSimStopReasonSupplyOutOfRange =>
      '시뮬레이션에서 측정한 전압이 허용 범위를 벗어났습니다.';

  @override
  String get ecuStudioSimStopReasonSupplyNotMeasured =>
      '시뮬레이터에 사용할 수 있는 전압 측정값이 없습니다.';

  @override
  String get ecuStudioSimStopReasonStationaryObservationStale =>
      '시뮬레이션 차량이 현재 정지 상태인지 확인할 수 없습니다.';

  @override
  String get ecuStudioSimStopReasonIdentityChanged =>
      '시뮬레이션 ECU의 식별 정보가 사전 점검 때와 일치하지 않습니다.';

  @override
  String get ecuStudioSimStopReasonIdentityNotObserved =>
      '시뮬레이션 ECU의 식별 정보를 읽을 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonReadFailed =>
      '시뮬레이터가 요청된 메모리 블록을 읽을 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonBackupMismatch =>
      '시뮬레이션 메모리에서 읽은 데이터가 백업과 일치하지 않았습니다.';

  @override
  String get ecuStudioSimStopReasonBackupNotRepeatable =>
      '시뮬레이터가 백업을 위해 두 번 읽은 데이터가 일치하는지 확인할 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonBackupIncomplete =>
      '시뮬레이터가 백업 확인에 필요한 데이터를 모두 읽을 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonDispatchNotSent =>
      '시뮬레이터가 마지막 요청을 보내지 않았습니다.';

  @override
  String get ecuStudioSimStopReasonDispatchUncertain =>
      '시뮬레이터는 마지막 요청이 실제로 반영되었는지 확인할 수 없습니다.';

  @override
  String get ecuStudioSimStopReasonDispatchRefusedByEcu =>
      '시뮬레이션 ECU가 마지막 요청을 거부했습니다.';

  @override
  String get ecuStudioSimStopReasonVerifyMismatch =>
      '검증 결과 데이터가 시뮬레이션 이미지와 일치하지 않았습니다.';

  @override
  String get ecuStudioSimStopReasonVerifyNotObserved =>
      '시뮬레이터가 사용할 수 있는 검증 결과를 받지 못했습니다.';

  @override
  String get ecuStudioSimStopReasonPostObservationFailed =>
      '시뮬레이터가 모델의 최종 상태를 확인할 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonPostIdentityMismatch =>
      '최종 점검에서 시뮬레이션 ECU의 식별 정보, 모드 및 보정값이 모두 예상과 일치하는지 확인할 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonJournalFailure =>
      '시뮬레이터가 세션 기록을 저장할 수 없었습니다.';

  @override
  String get ecuStudioSimStopReasonRestoredFromJournal =>
      '재시작 후에는 시뮬레이션 세션에서 관찰만 할 수 있습니다.';

  @override
  String get ecuStudioSimStopReasonObservedAfterInterruption =>
      '시뮬레이터가 중단 후 모델의 상태를 관찰하려고 했습니다.';

  @override
  String ecuStudioSimStopNextPreflight(String reason) {
    return '$reason 사전 점검을 다시 실행하세요.';
  }

  @override
  String ecuStudioSimStopNextObserve(String reason) {
    return '$reason 시뮬레이션 ECU를 관찰해 현재 상태를 확인하세요.';
  }

  @override
  String ecuStudioSimStopNextReview(String reason) {
    return '$reason 복구 세부 정보는 시뮬레이션 결과와 기록에서 확인하세요.';
  }

  @override
  String get ecuStudioSimVehicleStationarityUnconfirmed =>
      '시뮬레이션 차량이 현재 정지 상태인지 확인할 수 없습니다.';

  @override
  String get ecuStudioSimArchiveHistory => '시뮬레이션 기록을 보관하고 다시 시작';

  @override
  String get ecuStudioSimArchiveConfirmation =>
      '이 시뮬레이션 세션을 미해결 상태로 남길까요? 시뮬레이터는 기록과 저장된 체크포인트를 이 기기에 날짜별로 보관한 뒤 새 기록을 시작합니다.';

  @override
  String get ecuStudioSimArchiveFailed =>
      '보관 완료 여부를 확인할 수 없습니다. 기록에서 시뮬레이터를 다시 시작해 저장된 기록을 확인하세요.';

  @override
  String get ecuStudioRomHashCopyFailed => '해시를 복사할 수 없습니다.';

  @override
  String ecuStudioExportCopyRefused(String name) {
    return '$name의 사본을 저장하지 않았습니다. 고른 위치에서 파일을 받아들이지 않았습니다.';
  }

  @override
  String ecuStudioExportCopyExists(String name) {
    return '$name의 사본을 저장하지 않았습니다. 고른 문서에 이미 데이터가 있으며, 이 앱은 문서를 덮어쓰지 않습니다. 다시 저장하고 새 이름을 고르세요.';
  }

  @override
  String get ecuStudioExportSaveCopyUnavailable =>
      '이 빌드에서는 이 컴퓨터에서 앱 밖으로 사본을 저장할 수 없습니다. 파일은 삭제할 때까지 앱의 저장 공간에 남습니다.';

  @override
  String get ecuStudioRomPickIncomplete =>
      '시스템이 고른 파일을 모두 넘기지 못해 어느 파일도 사용하지 않았습니다.';

  @override
  String get ecuStudioRomLengthMismatch =>
      '읽은 바이트 수가 시스템이 알려 준 파일 크기와 맞지 않습니다. 이 파일은 사용하지 않았습니다.';

  @override
  String get ecuStudioRomSaveFailedStale =>
      '아무것도 기록되지 않았습니다. 요약을 표시한 뒤 편집 내용이 바뀌었습니다. 변경 사항을 확인한 뒤 다시 내보내세요.';

  @override
  String ecuStudioRomChangesSummaryAtLeast(int cells, int tables, int bytes) {
    return '변경된 셀: 최소 $cells개(목록은 여기까지), $tables개 테이블. 연 파일과 다른 바이트: $bytes개.';
  }

  @override
  String ecuStudioRomExportChangedAtLeast(int cells, int bytes) {
    return '변경 내용: 테이블 셀 최소 $cells개(목록은 여기까지). 연 파일과 다른 바이트는 $bytes개입니다.';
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
    return '$rowFirst~$rowLast행(전체 $rows행), $columnFirst~$columnLast열(전체 $columns열).';
  }

  @override
  String get ecuStudioRomGridPreviousRows => '이전 행';

  @override
  String get ecuStudioRomGridNextRows => '다음 행';

  @override
  String get ecuStudioRomGridPreviousColumns => '이전 열';

  @override
  String get ecuStudioRomGridNextColumns => '다음 열';

  @override
  String ecuStudioExportCopyHandedOver(String name) {
    return '$name을(를) 고른 위치에 넘겼습니다. 이 앱은 그곳에서 파일을 다시 읽어 확인할 수 없으며, 클라우드 폴더라면 아직 업로드 중일 수 있습니다.';
  }

  @override
  String ecuStudioExportCopyReadBack(String name) {
    return '$name을(를) 고른 위치에 쓰고 다시 읽어 바뀌지 않았음을 확인했습니다. 클라우드 폴더라면 아직 업로드 중일 수 있습니다.';
  }

  @override
  String ecuStudioExportCopyLeftBehind(String name) {
    return '$name의 사본을 저장하지 않았습니다. 고른 문서가 그 위치에 남아 있을 수 있으며, 비어 있거나 불완전한 사본이 들어 있습니다.';
  }

  @override
  String ecuStudioExportDamaged(String name) {
    return '$name이(가) 내보낼 때 기록한 내용과 더 이상 일치하지 않아 아무것도 넘기지 않았습니다.';
  }

  @override
  String ecuStudioExportPairDeleted(String name) {
    return '$name과(와) 같은 내보내기의 다른 파일을 이 앱에서 삭제했습니다.';
  }

  @override
  String ecuStudioExportDeletePairBody(String name, String partner) {
    return '이 내보내기의 두 파일 $name과(와) $partner을(를) 이 앱의 저장 공간에서 삭제합니다. 다른 곳에 저장한 사본에는 영향이 없습니다. 이 작업은 되돌릴 수 없습니다.';
  }

  @override
  String get ecuStudioExportFilesWithheld =>
      '이 폴더에는 목록에 표시되지 않는 항목이 있습니다. 이 앱이 확인할 수 있는 완전한 내보내기에 속하지 않기 때문이며, 그대로 둡니다.';

  @override
  String get ecuStudioExportSaveCopyInDocuments =>
      '이 컴퓨터에서는 \'사본 저장\'을 제공하지 않습니다. 내보낸 파일은 이미 문서 폴더의 ecu_studio 안에 있으니 그곳에서 복사하세요.';

  @override
  String get ecuStudioRomSaveFailedWithdrawn =>
      '아무것도 남기지 않았습니다. 내보내기를 쓰는 동안 ECU 스튜디오가 꺼졌습니다.';

  @override
  String get ecuStudioSimJournalFolderMissing =>
      '시뮬레이션 기록 폴더가 없습니다. 폴더를 복원한 후 기록에서 다시 시작하세요.';

  @override
  String get ecuStudioSimJournalFileMissing =>
      '시뮬레이션 기록 파일이 없습니다. 기록을 복구해야 합니다.';

  @override
  String get ecuStudioSimJournalReadFailed =>
      '시뮬레이션 기록을 읽을 수 없습니다. 저장소를 확인한 후 기록에서 다시 시작하세요.';

  @override
  String get ecuStudioSimCounterScope => '시뮬레이터 시작 또는 초기화 이후의 모델 집계';

  @override
  String ecuStudioSimBackendAttempts(int count) {
    return '시뮬레이션 백엔드 시도 횟수: $count';
  }

  @override
  String ecuStudioSimBackendMutatingAttempts(int count) {
    return '시뮬레이션 백엔드의 상태 변경 시도 횟수: $count';
  }

  @override
  String ecuStudioSimSessionMutatingCalls(int count) {
    return '시뮬레이션 세션의 상태 변경 호출 횟수: $count';
  }

  @override
  String get ecuStudioAccessTitle => 'ECU 스튜디오 (실험 기능)';

  @override
  String get ecuStudioAccessConsent =>
      'ECU 스튜디오는 실험 기능입니다. 실제 어댑터나 ECU에서 검증되지 않았습니다. 차량 데이터는 읽기 전용이며 이 앱에서는 ECU를 프로그래밍할 수 없습니다.';

  @override
  String get ecuStudioAccessEnable => '읽기 전용 접근 허용';

  @override
  String get ecuStudioAccessSaveFailed => '설정을 저장하지 못했습니다. 앱을 다시 시작한 후 확인하세요.';

  @override
  String get ecuStudioAccessOpen => 'ECU 스튜디오 열기';

  @override
  String get ecuStudioAccessDisabled =>
      'ECU 스튜디오가 꺼져 있습니다. 설정의 실험 기능에서 켤 수 있습니다.';

  @override
  String get ecuStudioHubNotice =>
      '주차한 상태에서만 사용하세요. 이 실험 기능은 차량 데이터 읽기 전용이며 ECU 프로그래밍을 지원하지 않습니다. 차속을 읽거나 속도에 따라 조작을 잠그지 않습니다.';

  @override
  String get ecuStudioHubAdapter => 'USB 어댑터';

  @override
  String get ecuStudioHubConfig => 'ISO 15765, 11비트 CAN, 500 kbit/s만 지원합니다.';

  @override
  String get ecuStudioHubBackground =>
      'Android가 백그라운드 세션을 종료할 수 있습니다. ECU 스튜디오를 닫으면 어댑터 연결을 해제합니다.';

  @override
  String get ecuStudioHubIdle => '어댑터 세션 없음';

  @override
  String get ecuStudioHubListing => 'USB 어댑터 검색 중';

  @override
  String get ecuStudioHubCandidates => '연결된 기기 선택';

  @override
  String get ecuStudioHubEmpty => 'OpenPort 기기를 찾지 못했습니다. USB 케이블을 확인하세요.';

  @override
  String get ecuStudioHubRequesting => 'USB 권한 대기 중';

  @override
  String get ecuStudioHubOpening => '어댑터 연결 및 식별 중';

  @override
  String get ecuStudioHubIdentified => '어댑터 식별됨';

  @override
  String get ecuStudioHubOpeningChannel => 'CAN 채널 여는 중';

  @override
  String get ecuStudioHubChannelOpen => 'CAN 채널 열림';

  @override
  String get ecuStudioHubClosed => '어댑터 세션 종료됨';

  @override
  String get ecuStudioHubList => 'USB 기기 찾기';

  @override
  String ecuStudioHubSelect(String device) {
    return '$device 접근 권한 요청';
  }

  @override
  String get ecuStudioHubOpenChannel => 'CAN 채널 열기';

  @override
  String get ecuStudioHubClose => '세션 닫기';

  @override
  String ecuStudioHubFirmware(String version) {
    return '어댑터 펌웨어 $version';
  }

  @override
  String get ecuStudioHubMeasure => '어댑터 16번 핀 읽기';

  @override
  String get ecuStudioHubPinUnknown => '어댑터 16번 핀 측정값이 아직 없습니다.';

  @override
  String get ecuStudioHubNoHost =>
      'USB 호스트를 사용할 수 없습니다. USB 호스트를 지원하는 Android 휴대전화나 태블릿을 사용하세요.';

  @override
  String get ecuStudioHubDetached => '어댑터 연결이 끊겼습니다. 다시 연결한 뒤 기기를 검색하세요.';

  @override
  String get ecuStudioHubChanged => 'USB 기기가 변경되었습니다. 다시 검색하여 선택하세요.';

  @override
  String get ecuStudioHubWrongDevice => '지원하지 않는 기기입니다. OpenPort 2.0을 선택하세요.';

  @override
  String get ecuStudioHubBootloader => '부트로더 모드입니다. 일반 모드에서 어댑터를 다시 연결하세요.';

  @override
  String get ecuStudioHubStorage => '저장소 모드입니다. microSD 카드를 빼고 어댑터를 다시 연결하세요.';

  @override
  String get ecuStudioHubInterface =>
      'USB 데이터 인터페이스가 없습니다. 일반 모드의 OpenPort를 선택하세요.';

  @override
  String get ecuStudioHubEndpoints =>
      'USB 엔드포인트가 예상과 다릅니다. 호환되는 OpenPort를 선택하세요.';

  @override
  String get ecuStudioHubDenied => 'USB 권한이 거부되었습니다. 기기를 다시 선택해 권한을 요청하세요.';

  @override
  String get ecuStudioHubRevoked => 'USB 권한이 취소되었습니다. 접근 권한을 다시 요청하세요.';

  @override
  String get ecuStudioHubGrant => 'USB 권한을 받지 못했습니다. 기기를 선택해 권한을 요청하세요.';

  @override
  String get ecuStudioHubBusy => '어댑터가 사용 중입니다. USB 작업이 끝날 때까지 기다리세요.';

  @override
  String get ecuStudioHubTimeout => 'USB 요청 시간이 초과되었습니다. 어댑터 연결을 확인하세요.';

  @override
  String get ecuStudioHubIo => 'USB 통신에 실패했습니다. 새 세션을 시작하기 전에 케이블을 확인하세요.';

  @override
  String get ecuStudioHubAdapterFault => '어댑터가 명령을 완료하지 못했습니다. 연결과 모드를 확인하세요.';

  @override
  String get ecuStudioHubUnknownWrite =>
      '명령이 전송되었을 수 있습니다. 새 세션을 시작하기 전에 어댑터를 확인하세요.';

  @override
  String get ecuStudioHubElm =>
      'ELM 세션이 연결되어 있습니다. OpenPort를 사용하기 전에 연결을 해제하세요.';

  @override
  String get ecuStudioHubOwner => '이 기기에서 세션을 종료했습니다.';

  @override
  String get ecuStudioHubIdentity => 'ECU 식별 정보';

  @override
  String get ecuStudioHubReadIdentity => 'ECU 식별 정보 읽기';

  @override
  String get ecuStudioHubNotRead => '아직 식별 정보를 읽지 않았습니다.';

  @override
  String get ecuStudioHubReadingIdentity => 'ECU 식별 정보 읽는 중';

  @override
  String get ecuStudioHubInterrupted => '식별 정보 읽기가 중단되었습니다. 어댑터 연결을 확인하세요.';

  @override
  String get ecuStudioHubProfilesFailed =>
      '내장 프로필을 불러오지 못했습니다. ECU 스튜디오를 다시 열어 확인하세요.';

  @override
  String ecuStudioHubResponder(String address) {
    return '응답 ECU 주소 $address';
  }

  @override
  String get ecuStudioHubVin => '차대번호 (VIN)';

  @override
  String get ecuStudioHubCal => '보정 ID';

  @override
  String get ecuStudioHubCvns => '보정 검증 번호 (CVN)';

  @override
  String get ecuStudioHubName => 'ECU 이름';

  @override
  String get ecuStudioHubShowVin => '차대번호 전체 보기';

  @override
  String get ecuStudioHubHideVin => '차대번호 숨기기';

  @override
  String ecuStudioHubRaw(String field) {
    return '$field 원시 바이트 보기';
  }

  @override
  String get ecuStudioHubOk => '값 수신됨';

  @override
  String get ecuStudioHubAbsent => '보고된 값 없음';

  @override
  String get ecuStudioHubUnsupported => '이 ECU에서 지원하지 않음';

  @override
  String get ecuStudioHubMalformed => '잘못된 응답 형식';

  @override
  String get ecuStudioHubNegative => 'ECU 부정 응답';

  @override
  String get ecuStudioHubSingle => '보고된 차대번호 한 종류';

  @override
  String get ecuStudioHubConflict => '응답한 ECU의 차대번호 불일치';

  @override
  String get ecuStudioHubProfile => 'ECU 프로필';

  @override
  String get ecuStudioHubProfileUnknown => '프로필 알 수 없음';

  @override
  String get ecuStudioHubCandidate => '후보 프로필. 확인이 필요한 항목:';

  @override
  String get ecuStudioHubAmbiguous => '여러 프로필 일치';

  @override
  String get ecuStudioHubExact => '프로필 정확히 일치';

  @override
  String get ecuStudioHubHardware => '하드웨어 부품 번호';

  @override
  String get ecuStudioHubMarket => '차량 판매 시장';

  @override
  String get ecuStudioHubYear => '차량 연식';

  @override
  String get ecuStudioHubTransmission => '변속기 유형';

  @override
  String ecuStudioHubEvidence(int confirmed, int inferred, int unverified) {
    return '근거 항목: 확인 $confirmed건, 추론 $inferred건, 미검증 $unverified건.';
  }

  @override
  String get ecuStudioHubSynthetic => '모의 ECU 프로필';

  @override
  String get ecuStudioHubOperations => '작업 허용 여부';

  @override
  String get ecuStudioHubAllowed => '프로필 규칙에서 허용';

  @override
  String get ecuStudioHubBlocked => '프로필 규칙에서 차단';

  @override
  String get ecuStudioHubGenericRead => '일반 OBD 읽기';

  @override
  String get ecuStudioHubEnhanced => '고급 데이터 기록';

  @override
  String get ecuStudioHubBackup => 'ECU 플래시 백업';

  @override
  String get ecuStudioHubEdit => '오프라인 ROM 편집';

  @override
  String get ecuStudioHubBench => '벤치 ECU 프로그래밍';

  @override
  String get ecuStudioHubLive => '실차 ECU 프로그래밍';

  @override
  String get ecuStudioHubNeedIdentity => '실차에서 읽은 식별 정보가 필요합니다.';

  @override
  String get ecuStudioHubNotLive => '실차에서 읽은 식별 정보가 아닙니다.';

  @override
  String get ecuStudioHubNeedProfile => '식별된 ECU 프로필이 없습니다.';

  @override
  String get ecuStudioHubNeedExact => '현재 프로필은 후보일 뿐입니다.';

  @override
  String get ecuStudioHubRevokedProfile => '프로필이 철회되었습니다.';

  @override
  String get ecuStudioHubNotGranted => '이 프로필은 해당 작업을 허용하지 않습니다.';

  @override
  String get ecuStudioHubLowTier => '근거가 필요한 검증 수준에 미치지 못합니다.';

  @override
  String get ecuStudioHubFixtureOnly => '모의 프로필은 실차 작업을 허용할 수 없습니다.';

  @override
  String get ecuStudioHubTools => '스튜디오 도구';

  @override
  String get ecuStudioHubRomTool => '오프라인 ROM 작업 공간';

  @override
  String get ecuStudioHubLoggerTool => '진단 기록기';

  @override
  String get ecuStudioHubSimTool => '모의 ECU, 어댑터 통신 없음';

  @override
  String get ecuStudioHubIdentifyFailed => '어댑터를 식별하지 못했습니다. 일반 모드에서 다시 연결하세요.';

  @override
  String get ecuStudioHubDemo => '데모 식별 정보 (모의)';

  @override
  String get ecuStudioHubReplay => '재생 자료의 식별 정보';

  @override
  String get ecuStudioHubImported => '가져온 식별 정보';

  @override
  String get ecuStudioHubOtherIdentity => '이 프로필 일치는 다른 식별 정보에 해당합니다.';

  @override
  String get ecuStudioHubOldProfile => '이 프로필 버전은 더 이상 최신 버전이 아닙니다.';

  @override
  String get ecuStudioHubMissingCal => '예상 ECU에서 일치하는 보정 ID를 보고하지 않았습니다.';

  @override
  String get ecuStudioHubNone => '식별된 ECU에서 보고한 유효 차대번호 없음';

  @override
  String ecuStudioHubReading(int mv, String date, String time) {
    return '$date $time 어댑터 16번 핀 측정값은 $mv mV입니다.';
  }

  @override
  String ecuStudioHubObservedAge(int seconds) {
    return '$seconds초 전에 측정';
  }

  @override
  String get ecuStudioHubNoRaw => '보관된 원시 바이트가 없습니다.';

  @override
  String get ecuStudioHubPermissionPrompt =>
      'USB 권한 요청이 대기 중입니다. Android 권한 창에 응답하세요.';

  @override
  String get ecuStudioHubPermissionFailed =>
      'Android가 USB 권한을 요청하지 못했습니다. 기기를 다시 선택하세요.';

  @override
  String get ecuStudioHubAlreadyOpen => '어댑터가 이미 열려 있습니다. 현재 세션을 닫으세요.';

  @override
  String get ecuStudioHubReleasing =>
      '이전 세션이 USB 인터페이스를 해제하고 있습니다. 완료될 때까지 기다리세요.';

  @override
  String get ecuStudioHubEvents => 'USB 이벤트를 받을 수 없습니다. ECU 스튜디오를 다시 여세요.';

  @override
  String get ecuStudioHubOpenFailed => 'USB 기기를 열 수 없습니다. 다시 연결하세요.';

  @override
  String get ecuStudioHubClaimFailed =>
      'USB 인터페이스를 확보할 수 없습니다. 어댑터를 사용하는 앱을 닫으세요.';

  @override
  String get ecuStudioHubCancelled => 'USB 연결이 취소되었습니다. 기기를 다시 선택하세요.';

  @override
  String get ecuStudioHubPlatform =>
      'Android USB 서비스에 오류가 발생했습니다. 앱을 다시 시작하세요.';

  @override
  String get ecuStudioHubUsbReply => 'USB 서비스의 응답을 읽을 수 없습니다. 앱을 다시 시작하세요.';

  @override
  String get ecuStudioHubNotSent => 'USB 명령이 전송되지 않았습니다. 어댑터 연결을 확인하세요.';

  @override
  String get ecuStudioHubRejected => '어댑터가 명령을 거부했습니다. 작동 모드를 확인하세요.';

  @override
  String get ecuStudioHubAdapterReply => '어댑터 응답이 예상과 다릅니다. 작동 모드를 확인하세요.';

  @override
  String get ecuStudioHubSyncLost => '어댑터 데이터 동기화가 끊겼습니다. 어댑터를 다시 연결하세요.';

  @override
  String get ecuStudioHubStageChanged =>
      '현재 세션 단계에서 이 명령을 사용할 수 없습니다. 새 세션을 시작하세요.';

  @override
  String get ecuStudioHubProfileNotTrusted => '이 프로필 버전은 실차용으로 승인되지 않았습니다.';

  @override
  String get ecuStudioRomTitle => 'ROM 작업 공간';

  @override
  String get ecuStudioRomIntro =>
      '이 화면의 모든 기능은 이 기기에 있는 파일만 다룹니다. 차량, 어댑터, 네트워크로는 아무것도 보내지 않습니다.';

  @override
  String get ecuStudioRomFileSection => 'ROM 파일';

  @override
  String get ecuStudioRomFileEmptyTitle => '열린 ROM 파일 없음';

  @override
  String get ecuStudioRomFileEmptyBody =>
      '본인 소유의 ROM 파일을 열면 테이블을 볼 수 있습니다. 파일은 메모리로 읽어 들이며 업로드하지 않습니다. Android에서는 파일을 고르면 이 앱의 캐시에 임시 사본이 만들어지며, 앱은 파일 처리를 마치는 즉시 그 사본을 삭제합니다.';

  @override
  String get ecuStudioRomOpenFile => 'ROM 파일 열기';

  @override
  String get ecuStudioRomOpenAnotherFile => '다른 ROM 파일 열기';

  @override
  String get ecuStudioRomFileNameLabel => '파일 이름';

  @override
  String get ecuStudioRomFileLengthLabel => '길이(바이트)';

  @override
  String get ecuStudioRomHashLabel => '내용 해시(SHA-256)';

  @override
  String get ecuStudioRomCopyHash => '전체 해시 복사';

  @override
  String get ecuStudioRomHashCopied => '해시를 복사했습니다.';

  @override
  String get ecuStudioRomProvenanceImported =>
      '가져온 파일입니다. 어느 바이트가 실제로 ECU에서 읽은 것인지는 알 수 없습니다.';

  @override
  String ecuStudioRomProvenanceManifest(int read, int total) {
    return '매니페스트에는 $total바이트 중 $read바이트를 ECU에서 읽었다고 적혀 있습니다. 이 앱은 그 내용을 확인할 수 없습니다.';
  }

  @override
  String get ecuStudioRomOriginDesktopImport => '매니페스트에 기록된 출처: 데스크톱 도구에서 가져옴.';

  @override
  String get ecuStudioRomOriginEcuReadback => '매니페스트에 기록된 출처: ECU에서 읽어 옴.';

  @override
  String get ecuStudioRomOriginSynthetic =>
      '매니페스트에 기록된 출처: 합성 테스트 데이터이며 차량에서 나온 것이 아님.';

  @override
  String get ecuStudioRomOriginEditedExport =>
      '매니페스트에 기록된 출처: 다른 이미지를 편집해 내보낸 것.';

  @override
  String get ecuStudioRomOpenManifest => '백업 매니페스트 열기';

  @override
  String get ecuStudioRomRemoveManifest => '매니페스트 제거';

  @override
  String get ecuStudioRomManifestFileLabel => '매니페스트 파일';

  @override
  String get ecuStudioRomManifestNone => '이 파일에 대해 열린 매니페스트가 없습니다.';

  @override
  String get ecuStudioRomManifestValidated =>
      '매니페스트가 이 파일과 일치합니다. 길이와 해시가 같고, 선언된 채움 바이트도 있습니다.';

  @override
  String get ecuStudioRomManifestLengthMismatch =>
      '매니페스트는 이 파일과 길이가 다른 파일을 설명하고 있습니다.';

  @override
  String get ecuStudioRomManifestShaMismatch =>
      '매니페스트는 다른 내용을 설명하고 있습니다. 해시가 이 파일과 다릅니다.';

  @override
  String get ecuStudioRomManifestFillMismatch =>
      '매니페스트에 선언된 채움 영역이 이 파일에는 없습니다.';

  @override
  String get ecuStudioRomImageEmpty => '파일이 비어 있습니다.';

  @override
  String get ecuStudioRomImageOversize => '파일이 이 작업 공간에서 허용하는 8 MiB보다 큽니다.';

  @override
  String get ecuStudioRomImageNonByte => '파일 내용이 바이트열이 아닙니다.';

  @override
  String get ecuStudioRomPickerFailed => '파일 선택 창을 열 수 없습니다.';

  @override
  String get ecuStudioRomReadFailed => '파일을 읽을 수 없습니다.';

  @override
  String get ecuStudioRomDuplicateFileName =>
      '이름이 같은 파일이 두 개 있습니다. 하나의 이름을 바꾼 뒤 다시 가져오세요.';

  @override
  String get ecuStudioRomManifestTooLarge => '매니페스트가 이 앱에서 허용하는 크기보다 큽니다.';

  @override
  String get ecuStudioRomManifestNotJson =>
      '이 앱이 기록한 매니페스트가 아닙니다. 파일이 JSON 객체가 아닙니다.';

  @override
  String get ecuStudioRomManifestUnknownKey => '매니페스트에 이 앱이 모르는 필드가 있습니다.';

  @override
  String get ecuStudioRomManifestMissingKey => '매니페스트에 필수 필드가 없습니다.';

  @override
  String get ecuStudioRomManifestWrongType => '매니페스트 필드 하나의 형식이 잘못되었습니다.';

  @override
  String get ecuStudioRomManifestSchemaVersion =>
      '매니페스트가 이 앱에서 지원하지 않는 스키마 버전을 사용합니다.';

  @override
  String get ecuStudioRomManifestUnknownValue =>
      '매니페스트 필드 하나에 이 앱이 모르는 값이 들어 있습니다.';

  @override
  String get ecuStudioRomManifestInvalidValue => '매니페스트 필드 하나에 잘못된 값이 들어 있습니다.';

  @override
  String get ecuStudioRomManifestCoverage =>
      '매니페스트의 범위 목록이 파일의 모든 바이트를 정확히 한 번씩 설명하지 않습니다.';

  @override
  String get ecuStudioRomManifestContradiction => '매니페스트의 필드들이 서로 모순됩니다.';

  @override
  String ecuStudioRomDetailCode(String code) {
    return '사유 코드: $code';
  }

  @override
  String ecuStudioRomDetailField(String field) {
    return '문제가 된 필드: $field';
  }

  @override
  String ecuStudioRomDetailFile(String file) {
    return '문제가 된 파일: $file';
  }

  @override
  String ecuStudioRomDetailSubject(String subject) {
    return '거부 사유에서 가리킨 항목: $subject';
  }

  @override
  String get ecuStudioRomProfileSection => 'ECU 프로필';

  @override
  String get ecuStudioRomProfileIntro =>
      '이 파일이 대상으로 하는 ECU를 선택하세요. 이 선택은 사용자의 진술이며, 앱이 파일이나 파일 이름에서 알아내는 것이 아닙니다.';

  @override
  String get ecuStudioRomChooseProfile => 'ECU 프로필 선택';

  @override
  String get ecuStudioRomProfilePickerTitle => '이 파일은 어느 ECU용입니까?';

  @override
  String get ecuStudioRomProfileNoneOption => '프로필 없음';

  @override
  String ecuStudioRomProfileStatement(String id, int revision) {
    return '사용자의 진술: 이 파일은 프로필 $id, 리비전 $revision용입니다.';
  }

  @override
  String ecuStudioRomProfileRowDetail(String mcu, int size) {
    return '마이크로컨트롤러 $mcu, ROM 크기 $size바이트';
  }

  @override
  String get ecuStudioRomProfilesLoading => '내장 ECU 프로필을 불러오는 중';

  @override
  String get ecuStudioRomProfilesEmpty =>
      '이 빌드에는 내장된 ECU 프로필이 없어 테이블은 보기 전용으로 유지됩니다.';

  @override
  String get ecuStudioRomProfilesError => '내장 ECU 프로필을 불러오지 못해 선택할 수 없습니다.';

  @override
  String get ecuStudioRomProfileSynthetic =>
      '테스트용 합성 프로필입니다. 실제 ECU를 설명하지 않습니다.';

  @override
  String ecuStudioRomProfileSizes(int expected, int actual) {
    return '프로필의 ROM 크기: $expected바이트. 이 파일의 길이: $actual바이트.';
  }

  @override
  String get ecuStudioRomProfileCompatNone => '선택된 프로필이 없어 테이블은 보기 전용으로 유지됩니다.';

  @override
  String get ecuStudioRomProfileCompatMatch =>
      '파일 길이가 프로필의 ROM 크기와 같습니다. 그 밖의 내용은 프로필과 대조하지 않았습니다.';

  @override
  String get ecuStudioRomProfileCompatMismatch =>
      '파일 길이가 프로필의 ROM 크기와 달라 테이블은 보기 전용으로 유지됩니다.';

  @override
  String get ecuStudioRomTierSynthetic =>
      '이 프로필의 근거: 합성 테스트 데이터이며 실제 ECU에 기반하지 않습니다.';

  @override
  String get ecuStudioRomTierNeedsSource => '이 프로필의 근거: 아직 검토된 출처가 없습니다.';

  @override
  String get ecuStudioRomTierNeedsBench =>
      '이 프로필의 근거: 출처는 검토했지만 벤치에서 확인한 것은 없습니다.';

  @override
  String get ecuStudioRomTierBench => '이 프로필의 근거: 벤치에서 확인했으며 차량에서는 확인하지 않았습니다.';

  @override
  String get ecuStudioRomTierVehicle => '이 프로필의 근거: 차량에서 확인했습니다.';

  @override
  String get ecuStudioRomEditBlockRevoked => '이 프로필은 철회되어 편집할 수 없습니다.';

  @override
  String get ecuStudioRomEditBlockNotCurrent =>
      '이 프로필은 내장 프로필 중 현재 버전이 아니어서 편집할 수 없습니다.';

  @override
  String get ecuStudioRomEditBlockNotGranted =>
      '이 프로필은 오프라인 편집을 허용하지 않아 편집할 수 없습니다.';

  @override
  String get ecuStudioRomEditBlockOther =>
      '이 프로필의 규칙이 이 화면에 나와 있지 않은 이유로 편집을 막고 있어 편집할 수 없습니다.';

  @override
  String get ecuStudioRomDefinitionSection => '정의 파일';

  @override
  String get ecuStudioRomDefinitionIntro =>
      '이 ROM의 XML 정의 파일(RomRaider 또는 EcuFlash 형식)을 가져오세요. 정의 하나에 파일이 여러 개 필요할 수 있습니다.';

  @override
  String get ecuStudioRomImportDefinitions => '정의 파일 가져오기';

  @override
  String get ecuStudioRomClearDefinitions => '정의 파일 모두 제거';

  @override
  String get ecuStudioRomDefinitionNone => '가져온 정의 파일이 없습니다.';

  @override
  String ecuStudioRomDefinitionIdsFound(int count) {
    return '파일에서 찾은 정의 수: $count';
  }

  @override
  String get ecuStudioRomDefinitionChoose =>
      '정의가 여러 개 발견되었습니다. 이 파일에 맞는 것을 선택하세요. 앱이 대신 고르지 않습니다.';

  @override
  String get ecuStudioRomChooseDefinition => '정의 선택';

  @override
  String get ecuStudioRomSearchDefinitions => 'ID로 정의 검색';

  @override
  String get ecuStudioRomNoDefinitionMatches => '검색과 일치하는 정의 ID가 없습니다.';

  @override
  String ecuStudioRomDefinitionChosen(String id) {
    return '선택한 정의: $id';
  }

  @override
  String ecuStudioRomDefinitionChain(String chain) {
    return '상속 순서(기반이 먼저): $chain';
  }

  @override
  String get ecuStudioRomWorking => '파일 처리 중';

  @override
  String get ecuStudioRomDefCompatNone => '선택된 정의가 없어 테이블을 나열할 수 없습니다.';

  @override
  String get ecuStudioRomDefCompatMatch => '정의가 이 파일과 일치합니다. 크기와 내부 ID가 맞습니다.';

  @override
  String get ecuStudioRomDefCompatSize =>
      '크기 불일치: 이 정의는 크기가 다른 파일용입니다. 테이블은 보기 전용입니다.';

  @override
  String get ecuStudioRomDefCompatId =>
      'ID 불일치: 이 파일의 내부 ID가 정의와 다릅니다. 테이블은 보기 전용입니다.';

  @override
  String get ecuStudioRomDefCompatNotCheckable =>
      '확인 불가: 이 정의에는 이 파일용인지 확인할 방법이 없습니다. 테이블은 보기 전용입니다.';

  @override
  String get ecuStudioRomDefFailEmptySet => '정의 파일이 제공되지 않았습니다.';

  @override
  String ecuStudioRomDefFailTooManyFiles(int limit) {
    return '파일이 너무 많습니다. 한 세트는 최대 $limit개입니다.';
  }

  @override
  String ecuStudioRomDefFailSetTooLarge(int limit) {
    return '파일 전체 크기가 한도인 $limit MiB를 넘습니다.';
  }

  @override
  String ecuStudioRomDefFailFileTooLarge(int limit) {
    return '너무 큼: 한도인 $limit MiB를 넘는 파일이 있습니다.';
  }

  @override
  String get ecuStudioRomDefFailFileEmpty => '빈 정의 파일이 있습니다.';

  @override
  String get ecuStudioRomDefFailFileName => '정의 이름으로 쓸 수 없는 파일 이름이 있습니다.';

  @override
  String get ecuStudioRomDefFailEncoding => '파일의 텍스트 인코딩을 읽을 수 없습니다.';

  @override
  String get ecuStudioRomDefFailDoctype =>
      '이 앱이 받아들이지 않는 DOCTYPE 선언이 들어 있는 파일이 있습니다. 형식이 잘못되었거나 요소와 속성 목록 외의 내용을 선언합니다. 단순한 DOCTYPE 줄은 받아들입니다.';

  @override
  String get ecuStudioRomDefFailEntity =>
      '표준이 아닌 XML 엔티티를 선언하거나 사용하는 파일이 있습니다. 이런 파일은 거부됩니다.';

  @override
  String get ecuStudioRomDefFailMalformedXml => '올바른 형식의 XML이 아닌 파일이 있습니다.';

  @override
  String get ecuStudioRomDefFailXmlLimit => 'XML 리더의 한도를 넘는 파일이 있습니다.';

  @override
  String get ecuStudioRomDefFailUnexpectedRoot =>
      'RomRaider 정의도 EcuFlash 정의도 아닌 파일이 있습니다.';

  @override
  String get ecuStudioRomDefFailMixedFormat =>
      '하나의 상속 체인에 RomRaider 정의와 EcuFlash 정의가 섞여 있습니다.';

  @override
  String get ecuStudioRomDefFailMissingId => 'ID가 없는 정의가 있습니다.';

  @override
  String get ecuStudioRomDefFailDuplicateId => 'ID가 같은 정의가 두 개 있습니다.';

  @override
  String get ecuStudioRomDefFailBadValue =>
      '읽을 수 없는 숫자나 바이트 순서가 들어 있는 정의가 있습니다.';

  @override
  String get ecuStudioRomDefFailDuplicateName =>
      '같은 스케일링이나 같은 기반을 두 번 지정한 정의가 있습니다.';

  @override
  String get ecuStudioRomDefFailPathReference =>
      '다른 파일을 경로로 참조하는 정의가 있습니다. 단순한 이름만 허용됩니다.';

  @override
  String get ecuStudioRomDefFailMissingBase =>
      '기반 누락: 가져온 파일에 없는 정의를 상속하는 정의가 있습니다. 해당 정의가 들어 있는 파일을 가져오세요.';

  @override
  String get ecuStudioRomDefFailCycle => '상속 순환: 정의들이 서로를 순환하며 상속합니다.';

  @override
  String get ecuStudioRomDefFailTooDeep => '상속 체인이 8단계를 넘습니다.';

  @override
  String get ecuStudioRomDefFailUnknownDefinition => '선택한 정의가 가져온 파일에 없습니다.';

  @override
  String get ecuStudioRomTablesSection => '캘리브레이션 테이블';

  @override
  String get ecuStudioRomTablesNeedDefinition => '이 파일의 테이블을 나열하려면 정의를 선택하세요.';

  @override
  String ecuStudioRomCountEditable(int count) {
    return '편집 가능: $count';
  }

  @override
  String ecuStudioRomCountViewOnly(int count) {
    return '보기 전용: $count';
  }

  @override
  String ecuStudioRomCountUnavailable(int count) {
    return '표시 불가: $count';
  }

  @override
  String get ecuStudioRomSearchTables => '이름으로 테이블 검색';

  @override
  String get ecuStudioRomNoTableMatches => '검색과 일치하는 테이블이 없습니다.';

  @override
  String get ecuStudioRomUncategorized => '카테고리 없음';

  @override
  String get ecuStudioRomOpenTable => '테이블을 엽니다';

  @override
  String get ecuStudioRomTierEditable => '편집 가능';

  @override
  String get ecuStudioRomTierViewOnly => '보기 전용';

  @override
  String get ecuStudioRomTierUnavailable => '표시 불가';

  @override
  String get ecuStudioRomWhyUnresolved =>
      '정의에 이 테이블을 읽는 데 필요한 정보(주소, 저장 형식, 크기 또는 바이트 순서)가 빠져 있습니다.';

  @override
  String get ecuStudioRomWhyUnsupported =>
      '정의가 이 테이블에 이 앱이 해석하지 못하는 기능을 사용합니다.';

  @override
  String get ecuStudioRomWhyInvalid => '이 테이블의 정의가 자체적으로 모순되거나 읽을 수 없습니다.';

  @override
  String get ecuStudioRomWhyOutsideImage => '테이블 또는 그 축 하나가 이 파일 범위를 벗어납니다.';

  @override
  String get ecuStudioRomWhyDefSize => '이 정의는 크기가 다른 파일용입니다.';

  @override
  String get ecuStudioRomWhyDefId => '이 파일의 내부 ID가 정의와 다릅니다.';

  @override
  String get ecuStudioRomWhyDefNotCheckable => '이 정의가 이 파일용인지 확인할 수 없습니다.';

  @override
  String get ecuStudioRomWhyNoInverse => '정의에 값을 저장 데이터로 되돌리는 공식이 없습니다.';

  @override
  String get ecuStudioRomWhyInverseInvalid => '정의의 역변환 공식을 읽을 수 없습니다.';

  @override
  String get ecuStudioRomWhyInverseInconsistent =>
      '정의의 역변환 공식이 정변환 공식의 결과를 되돌리지 못합니다.';

  @override
  String get ecuStudioRomWhyNothingToEdit => '이 항목은 고정 라벨이며 파일에 저장된 값이 아닙니다.';

  @override
  String get ecuStudioRomWhyNoProfile => '선택된 ECU 프로필이 없습니다.';

  @override
  String get ecuStudioRomWhyProfileGeometry => '파일 길이가 선택한 프로필의 ROM 크기와 다릅니다.';

  @override
  String get ecuStudioRomWhyProtected => '테이블이 프로필에서 보호 영역으로 표시한 구간에 걸쳐 있습니다.';

  @override
  String get ecuStudioRomWhyUnreadable =>
      '테이블이 프로필에서 OBD로 읽을 수 없다고 한 구간에 걸쳐 있습니다.';

  @override
  String get ecuStudioRomWhyChecksumRegion =>
      '테이블이 프로필에서 체크섬 테이블용으로 잡아 둔 구간에 걸쳐 있습니다.';

  @override
  String get ecuStudioRomWhyChecksumTable => '테이블이 체크섬 테이블 자체와 겹칩니다.';

  @override
  String get ecuStudioRomWhyInternalId =>
      '테이블이 정의가 이 파일을 식별하는 데 쓰는 바이트를 포함합니다.';

  @override
  String get ecuStudioRomWhyManifestMismatch =>
      '열려 있는 매니페스트는 이 파일을 설명하지 않습니다. 올바른 매니페스트를 열거나 이 매니페스트를 제거하세요.';

  @override
  String get ecuStudioRomWhyCoverageFill =>
      '매니페스트에 따르면 이 바이트들은 채움 데이터이며 ECU에서 읽은 내용이 아닙니다.';

  @override
  String get ecuStudioRomWhyCoverageNotRead =>
      '매니페스트에 따르면 이 바이트들은 ECU에서 읽지 않았습니다.';

  @override
  String ecuStudioRomTableSize(int columns, int rows) {
    return '$columns열 × $rows행';
  }

  @override
  String ecuStudioRomTableUnits(String units) {
    return '값의 단위: $units';
  }

  @override
  String get ecuStudioRomUnitNotStated => '단위 표시 없음';

  @override
  String ecuStudioRomAxisColumns(String name, String units) {
    return '열 축: $name ($units)';
  }

  @override
  String ecuStudioRomAxisRows(String name, String units) {
    return '행 축: $name ($units)';
  }

  @override
  String ecuStudioRomCellLabel(int row, int column) {
    return '$row행 $column열';
  }

  @override
  String ecuStudioRomCellLabelChanged(int row, int column) {
    return '$row행 $column열, 변경됨';
  }

  @override
  String get ecuStudioRomChangedMark => '변경';

  @override
  String get ecuStudioRomNoScaledValue => '값 없음';

  @override
  String get ecuStudioRomSelectCellHint => '셀을 선택하면 값을 볼 수 있습니다.';

  @override
  String ecuStudioRomSelectedCell(int row, int column) {
    return '선택한 셀: $row행 $column열';
  }

  @override
  String ecuStudioRomScaledValue(String value) {
    return '환산 값: $value';
  }

  @override
  String get ecuStudioRomScaledValueUnavailable => '환산 값: 정의로는 계산할 수 없음';

  @override
  String ecuStudioRomRawValue(String value) {
    return '저장된 원시 값: $value';
  }

  @override
  String get ecuStudioRomAdvancedToggle => '주소와 원시 바이트 표시';

  @override
  String ecuStudioRomCellAddress(String address) {
    return '파일 내 오프셋: $address';
  }

  @override
  String ecuStudioRomCellOriginalBytes(String bytes) {
    return '연 파일의 바이트(편집 전): $bytes';
  }

  @override
  String get ecuStudioRomViewStatusOk => '표시된 값은 작업 사본의 값이며 사용자의 편집이 포함됩니다.';

  @override
  String get ecuStudioRomViewStatusUnknown => '이 테이블은 선택한 정의에 없습니다.';

  @override
  String get ecuStudioRomViewStatusUnavailable => '이 테이블은 아래 이유로 표시할 수 없습니다.';

  @override
  String ecuStudioRomEditFieldLabel(String units) {
    return '새 값 ($units)';
  }

  @override
  String get ecuStudioRomEditApply => '작업 사본에 쓰기';

  @override
  String get ecuStudioRomEditNotANumber => '숫자를 입력하세요.';

  @override
  String ecuStudioRomEditStored(String stored, String requested) {
    return '반올림 후 저장된 값: $stored. 입력한 값은 $requested입니다.';
  }

  @override
  String get ecuStudioRomEditRejectNotEditable =>
      '아무것도 기록되지 않았습니다. 이 테이블은 보기 전용입니다.';

  @override
  String get ecuStudioRomEditRejectCellRange =>
      '아무것도 기록되지 않았습니다. 그 셀은 테이블 범위 밖입니다.';

  @override
  String get ecuStudioRomEditRejectNonFinite =>
      '아무것도 기록되지 않았습니다. 값이 유한한 숫자가 아닙니다.';

  @override
  String get ecuStudioRomEditRejectDeclaredRange =>
      '아무것도 기록되지 않았습니다. 값이 정의에서 이 테이블에 선언한 범위를 벗어납니다.';

  @override
  String get ecuStudioRomEditRejectStorageRange =>
      '아무것도 기록되지 않았습니다. 값이 이 테이블의 저장 형식에 맞지 않습니다.';

  @override
  String get ecuStudioRomEditRejectInverse =>
      '아무것도 기록되지 않았습니다. 정의의 역변환 공식으로 이 값을 변환할 수 없었습니다.';

  @override
  String get ecuStudioRomEditRejectNoChange =>
      '변경 없음: 그 셀에는 이미 그 값이 저장되어 있습니다.';

  @override
  String get ecuStudioRomEditRejectInconsistent =>
      '편집을 버렸습니다. 이 테이블 밖의 바이트를 바꾸게 되기 때문입니다.';

  @override
  String get ecuStudioRomHistoryApplied => '편집 기록이 한 단계 이동했습니다.';

  @override
  String get ecuStudioRomHistoryNothing => '편집 기록에 이동할 단계가 없습니다.';

  @override
  String get ecuStudioRomHistoryInconsistent =>
      '이 단계를 버렸습니다. 해당 테이블 밖의 바이트를 바꾸게 되기 때문입니다.';

  @override
  String get ecuStudioRomUndo => '마지막 편집 실행 취소';

  @override
  String get ecuStudioRomRedo => '실행 취소한 편집 다시 실행';

  @override
  String get ecuStudioRomChangesSection => '내 편집';

  @override
  String get ecuStudioRomChangesTitle => '변경 내용 검토';

  @override
  String ecuStudioRomChangesSummary(int cells, int tables, int bytes) {
    return '변경된 셀: $cells개($tables개 테이블). 연 파일과 다른 바이트: $bytes개.';
  }

  @override
  String get ecuStudioRomNoChanges => '변경 사항이 없습니다. 작업 사본이 연 파일과 같습니다.';

  @override
  String get ecuStudioRomReviewChanges => '변경 내용 검토 및 내보내기';

  @override
  String get ecuStudioRomChangedCellsHeading => '변경된 셀(변경 전과 후)';

  @override
  String ecuStudioRomCellChange(
    int row,
    int column,
    String before,
    String after,
  ) {
    return '$row행 $column열: $before에서 $after(으)로 변경';
  }

  @override
  String get ecuStudioRomChangedRangesHeading => '연 파일과 다른 바이트 범위';

  @override
  String ecuStudioRomByteRange(String start, String end, int count) {
    return '$start부터 $end 직전까지: $count바이트';
  }

  @override
  String ecuStudioRomListFirstOf(int shown, int total) {
    return '$total개 중 처음 $shown개를 표시합니다.';
  }

  @override
  String get ecuStudioRomListCut => '목록이 잘렸습니다. 표시된 것보다 항목이 더 있습니다.';

  @override
  String get ecuStudioRomChecksumHeading => '체크섬 상태';

  @override
  String get ecuStudioRomChecksumUnknownLayout =>
      '이 앱은 이 ROM의 체크섬 테이블이 어디에 있는지 모릅니다. 체크섬은 확인하지도 갱신하지도 않습니다.';

  @override
  String get ecuStudioRomChecksumOutOfBounds =>
      '지정된 체크섬 테이블 위치가 이 파일 범위를 벗어납니다.';

  @override
  String get ecuStudioRomChecksumReported => '작업 사본의 체크섬 테이블을 읽었습니다.';

  @override
  String get ecuStudioRomChecksumVerdictOk =>
      '활성화된 모든 체크섬 항목이 해당 바이트와 일치합니다. 이것이 ECU가 무엇을 받아들이는지를 말해 주지는 않습니다.';

  @override
  String get ecuStudioRomChecksumVerdictDisabled =>
      '모든 체크섬 항목이 비활성으로 표시되어 있습니다.';

  @override
  String get ecuStudioRomChecksumVerdictMismatch =>
      '체크섬 항목 중 적어도 하나가 해당 바이트와 일치하지 않습니다.';

  @override
  String get ecuStudioRomChecksumVerdictUncomputable =>
      '체크섬 항목 중 적어도 하나를 계산할 수 없습니다.';

  @override
  String get ecuStudioRomExport => '새 파일로 내보내기';

  @override
  String get ecuStudioRomExportTitle => '내보내기 전에';

  @override
  String ecuStudioRomExportChanged(int cells, int bytes) {
    return '변경 내용: 테이블 셀 $cells개. 연 파일과 다른 바이트는 $bytes개입니다.';
  }

  @override
  String get ecuStudioRomExportChecksumsNotUpdated =>
      '체크섬은 갱신되지 않았습니다. 이 앱은 이 ROM의 체크섬 테이블이 어디에 있는지 모릅니다.';

  @override
  String ecuStudioRomExportChecksumsUpdated(int count) {
    return '내보내기에서 다시 기록한 체크섬 항목 수: $count.';
  }

  @override
  String ecuStudioRomExportHashOriginal(String hash) {
    return '연 파일의 해시: $hash';
  }

  @override
  String ecuStudioRomExportHashNew(String hash) {
    return '내보내기의 해시: $hash';
  }

  @override
  String get ecuStudioRomReviewNotEligible => '이 내보내기는 프로그래밍 검토 대상이 될 수 없습니다.';

  @override
  String get ecuStudioRomReviewEligible =>
      '이 앱은 이 내보내기를 프로그래밍 검토에서 제외할 사유를 찾지 못했습니다. 앱 자체는 ECU를 프로그래밍할 수 없습니다.';

  @override
  String get ecuStudioRomReviewReasonsHeading => '대상이 될 수 없는 이유';

  @override
  String get ecuStudioRomBlockerNoProfile => 'ECU 프로필을 선택하지 않았습니다.';

  @override
  String get ecuStudioRomBlockerProfileGeometry => '파일 길이가 프로필의 ROM 크기와 다릅니다.';

  @override
  String get ecuStudioRomBlockerNoDefinition => '정의를 선택하지 않았습니다.';

  @override
  String get ecuStudioRomBlockerNoManifest =>
      '이 파일에는 백업 매니페스트가 없어 바이트의 출처를 알려 주는 것이 없습니다.';

  @override
  String get ecuStudioRomBlockerManifestNotValidated =>
      '매니페스트가 이 파일을 설명하지 않습니다.';

  @override
  String get ecuStudioRomBlockerNoChecksumLayout =>
      '이 앱은 체크섬 테이블의 위치를 몰라 체크섬을 갱신하지 않았습니다.';

  @override
  String get ecuStudioRomBlockerChecksumEntries =>
      '다시 계산한 뒤에도 모든 체크섬 항목이 일치하지는 않습니다.';

  @override
  String get ecuStudioRomBlockerUnattributed =>
      '변경된 바이트 일부가 어느 테이블에도 속하지 않습니다.';

  @override
  String get ecuStudioRomBlockerChangedNotEditable =>
      '어떤 편집이 같은 바이트를 공유하는 편집 불가 테이블도 변경했습니다.';

  @override
  String get ecuStudioRomExportNewFileNote =>
      '내보내기는 자체 매니페스트가 딸린 새 파일로 기록됩니다. 연 파일은 변경되지 않습니다.';

  @override
  String get ecuStudioRomExportConfirm => '새 파일 기록';

  @override
  String get ecuStudioRomCancel => '취소';

  @override
  String get ecuStudioRomClose => '닫기';

  @override
  String get ecuStudioRomRefusedUnattributed =>
      '아무것도 내보내지 않았습니다. 작업 사본이 어느 테이블에도 속하지 않는 위치에서 연 파일과 다릅니다.';

  @override
  String get ecuStudioRomRefusedChecksumBounds =>
      '아무것도 내보내지 않았습니다. 체크섬 테이블 위치가 파일 범위를 벗어납니다.';

  @override
  String get ecuStudioRomRefusedChecksumEntry =>
      '아무것도 내보내지 않았습니다. 다시 계산할 수 없는 체크섬 항목이 있습니다.';

  @override
  String get ecuStudioRomRefusedManifest =>
      '아무것도 내보내지 않았습니다. 내보내기용 매니페스트를 만들 수 없었습니다.';

  @override
  String get ecuStudioRomRefusedCoverage =>
      '아무것도 내보내지 않았습니다. 다시 계산한 체크섬이 매니페스트에서 채움으로 선언한 바이트에 기록되게 됩니다.';

  @override
  String get ecuStudioRomSaving => '내보내기 파일 기록 중';

  @override
  String ecuStudioRomSaved(String image, String manifest) {
    return '앱의 문서 폴더에 기록했습니다: $image 및 $manifest.';
  }

  @override
  String get ecuStudioRomSaveFailedTargetIsSource =>
      '아무것도 기록되지 않았습니다. 대상이 연 파일 자체가 됩니다.';

  @override
  String get ecuStudioRomSaveFailedBusy =>
      '아무것도 기록되지 않았습니다. 다른 기록, 내보내기 또는 공유가 진행 중입니다. 끝난 뒤 다시 시도하세요.';

  @override
  String get ecuStudioRomSaveFailedStorage =>
      '내보내기 파일을 기록할 수 없었습니다. 남은 것은 없습니다.';

  @override
  String get ecuStudioRomDiscardTitle => '편집 내용을 버릴까요?';

  @override
  String get ecuStudioRomDiscardBody =>
      '이 단계는 작업 공간을 다시 엽니다. 내보내지 않은 편집은 사라지며, 이미 내보낸 파일은 그대로 남습니다.';

  @override
  String get ecuStudioRomDiscardConfirm => '편집 버리기';

  @override
  String get ecuStudioRomCompare => '다른 파일과 비교';

  @override
  String get ecuStudioRomCompareTitle => 'ROM 파일 비교';

  @override
  String get ecuStudioRomCompareNote =>
      '비교에는 열었을 때의 파일을 사용하며 사용자의 편집은 포함되지 않습니다.';

  @override
  String get ecuStudioRomComparePick => '두 번째 파일 선택';

  @override
  String get ecuStudioRomCompareSecondFile => '두 번째 파일';

  @override
  String get ecuStudioRomCompareIdentical => '동일: 두 파일의 바이트가 같습니다.';

  @override
  String get ecuStudioRomCompareDifferent => '다름: 두 파일의 바이트가 같지 않습니다.';

  @override
  String get ecuStudioRomCompareNotComparable =>
      '비교 불가: 두 파일은 바이트 단위로 비교할 수 없습니다.';

  @override
  String get ecuStudioRomCompareReasonLength => '두 파일의 길이가 다릅니다.';

  @override
  String get ecuStudioRomCompareReasonNothing => '비교할 바이트가 없습니다.';

  @override
  String ecuStudioRomCompareCounts(int differing, int compared) {
    return '다른 바이트: 비교한 $compared개 중 $differing개.';
  }

  @override
  String get ecuStudioRomCompareRangesHeading => '처음 나오는 차이 범위';

  @override
  String ecuStudioRomCompareTables(String tables) {
    return '이 범위에 걸친 테이블: $tables';
  }

  @override
  String get ecuStudioRomCompareNoTable => '선택한 정의에는 이 범위를 포함하는 테이블이 없습니다.';

  @override
  String get ecuStudioRomCompareNoDefinition =>
      '선택된 정의가 없어 범위를 테이블과 대응시키지 않습니다.';

  @override
  String get ecuStudioLoggerTitle => 'SSM 로거(읽기 전용)';

  @override
  String get ecuStudioLoggerNoticeStationary =>
      '차량이 정지한 상태에서만 사용하세요. 주행 중에는 이 화면을 조작하지 마세요.';

  @override
  String get ecuStudioLoggerNoticeScreenOnly =>
      '로깅은 이 화면이 열려 있는 동안에만 실행됩니다. 화면을 벗어나거나 앱이 백그라운드로 가면 중지됩니다.';

  @override
  String get ecuStudioLoggerNoLinkTitle => '열려 있는 어댑터 세션이 없습니다';

  @override
  String get ecuStudioLoggerNoLinkBody =>
      '먼저 ECU Studio 허브에서 어댑터 세션을 여세요. 이 화면에는 데모 데이터가 없습니다.';

  @override
  String get ecuStudioLoggerBackToHub => 'ECU Studio 허브로 돌아가기';

  @override
  String get ecuStudioLoggerOriginNotVehicle =>
      '열려 있는 세션은 실제 차량이 아닙니다. 값은 데모 또는 재생 데이터입니다.';

  @override
  String get ecuStudioLoggerDefinitionHeading => '로거 정의';

  @override
  String get ecuStudioLoggerDefinitionEmpty =>
      '가져온 로거 정의가 없습니다. 앱에는 포함되어 있지 않습니다. 직접 준비한 RomRaider 형식의 logger.xml 파일을 가져오세요.';

  @override
  String get ecuStudioLoggerDefinitionImport => '로거 정의 가져오기';

  @override
  String get ecuStudioLoggerDefinitionPickerTitle => '로거 정의 파일 선택';

  @override
  String get ecuStudioLoggerDefinitionLoading => '파일을 읽는 중…';

  @override
  String ecuStudioLoggerDefinitionFile(String name) {
    return '가져온 파일: $name';
  }

  @override
  String ecuStudioLoggerDefinitionSha(String hash) {
    return 'SHA-256(앞 12자리): $hash';
  }

  @override
  String ecuStudioLoggerDefinitionCounts(
    int parameters,
    int switches,
    int extended,
  ) {
    return '분석한 항목. 파라미터: $parameters. 스위치: $switches. ECU 전용 파라미터: $extended.';
  }

  @override
  String ecuStudioLoggerDefinitionNotImported(String name, String reason) {
    return '$name 파일을 가져오지 않았습니다. $reason';
  }

  @override
  String get ecuStudioLoggerDefinitionPickerFailed =>
      '파일을 열거나 읽을 수 없습니다. 아무것도 가져오지 않았습니다.';

  @override
  String get ecuStudioLoggerRejectTooLarge => '파일이 정의 파일의 크기 제한을 초과합니다.';

  @override
  String get ecuStudioLoggerRejectEmpty => '파일이 비어 있습니다.';

  @override
  String get ecuStudioLoggerRejectMalformedEncoding =>
      '파일이 선언된 인코딩의 올바른 텍스트가 아닙니다.';

  @override
  String get ecuStudioLoggerRejectUnsupportedEncoding =>
      '파일이 지원되지 않는 텍스트 인코딩을 사용합니다.';

  @override
  String get ecuStudioLoggerRejectDoctype =>
      '파일에 거부되는 DOCTYPE 선언이 있습니다. 형식이 잘못되었거나 요소와 속성 목록 외의 내용을 선언합니다. 단순한 DOCTYPE 줄은 받아들입니다.';

  @override
  String get ecuStudioLoggerRejectEntity => '파일이 XML 엔티티를 선언하고 있어 거부되었습니다.';

  @override
  String get ecuStudioLoggerRejectXmlSyntax => '파일이 올바른 형식의 XML이 아닙니다.';

  @override
  String get ecuStudioLoggerRejectStructureLimit =>
      '파일이 XML 리더의 제한(요소 수, 중첩 깊이, 요소당 속성 수, 속성 길이 또는 텍스트 길이)을 초과합니다.';

  @override
  String get ecuStudioLoggerRejectDuplicateAttribute =>
      '파일의 한 요소에 같은 속성이 반복됩니다.';

  @override
  String get ecuStudioLoggerRejectWrongRoot =>
      '루트 요소가 <logger>가 아니므로 RomRaider 형식의 로거 정의가 아닙니다.';

  @override
  String get ecuStudioLoggerRejectNoSsm => '파일에 id가 SSM인 프로토콜이 없습니다.';

  @override
  String get ecuStudioLoggerRejectDuplicateSsm =>
      '파일에 id가 SSM인 프로토콜이 둘 이상 있습니다.';

  @override
  String get ecuStudioLoggerRejectTooManyEntries => '파일의 항목 수가 제한을 초과합니다.';

  @override
  String get ecuStudioLoggerRejectInvalidEntryId =>
      '파일의 한 항목에 id가 없거나 id가 너무 깁니다.';

  @override
  String get ecuStudioLoggerRejectDuplicateEntryId => '파일의 두 항목이 같은 id를 사용합니다.';

  @override
  String get ecuStudioLoggerEcuHeading => '로깅용 ECU 연결';

  @override
  String ecuStudioLoggerEcuAddress(String request, String response) {
    return '이 프로필이 가정하는 엔진 ECU 주소: 요청 $request, 응답 $response. 여기서는 변경할 수 없습니다.';
  }

  @override
  String get ecuStudioLoggerEcuConnect => '로깅을 위해 ECU에 연결';

  @override
  String get ecuStudioLoggerEcuConnectHint =>
      '열려 있는 어댑터 세션을 통해 SSM 초기화 요청을 한 번 보냅니다. 로거는 읽기만 하며 ECU에 아무것도 쓰지 않습니다.';

  @override
  String get ecuStudioLoggerEcuConnecting => 'ECU 응답을 기다리는 중…';

  @override
  String get ecuStudioLoggerEcuNeedsDefinition => '먼저 로거 정의를 가져오세요.';

  @override
  String ecuStudioLoggerEcuNotConnected(String reason) {
    return 'ECU 연결이 이루어지지 않았습니다. $reason';
  }

  @override
  String ecuStudioLoggerEcuId(String id) {
    return 'ECU가 반환한 ID(16진수): $id';
  }

  @override
  String get ecuStudioLoggerEcuIdUnknown =>
      'ECU ID: 알 수 없음. ECU가 응답했지만 이 정의의 항목을 하나도 지원하지 않으며, 이 경우 ID는 보고되지 않습니다.';

  @override
  String ecuStudioLoggerEcuSupported(int supported, int total) {
    return '이 ECU는 정의의 항목 $total개 중 $supported개를 지원합니다.';
  }

  @override
  String get ecuStudioLoggerEcuUnavailableHeading => '사용할 수 없는 항목(사유별)';

  @override
  String ecuStudioLoggerEcuUnavailableCount(int count) {
    return '이 사유의 항목 수: $count. 탭하면 목록이 표시됩니다.';
  }

  @override
  String get ecuStudioLoggerUnavailableSelectionError =>
      '이 항목이 정의에서 허용하지 않는 방식으로 요청되었습니다(알 수 없는 id, 중복된 id 또는 없는 변환 번호).';

  @override
  String get ecuStudioLoggerUnavailableDerived =>
      '파생 파라미터: 다른 파라미터로부터 계산되며, 이 로거는 이를 지원하지 않습니다.';

  @override
  String get ecuStudioLoggerUnavailableDefinitionDefect =>
      '이 항목은 정의 파일에서 결함이 있습니다(주소, 길이, 비트, 지원 비트 지정 또는 라벨).';

  @override
  String get ecuStudioLoggerUnavailableNoGate =>
      '정의에 이 항목의 지원 비트가 지정되어 있지 않아 ECU가 지원한다는 근거가 없습니다.';

  @override
  String get ecuStudioLoggerUnavailableGateUnknown =>
      '정의에서 지정한 지원 바이트가 ECU 응답 범위를 벗어나 있어 지원 여부를 알 수 없습니다.';

  @override
  String get ecuStudioLoggerUnavailableBitClear =>
      'ECU 응답에서 이 항목의 지원 비트가 설정되어 있지 않습니다.';

  @override
  String get ecuStudioLoggerUnavailableEcuIdNotListed =>
      '정의에 이 항목에 대한 이 ECU ID가 나열되어 있지 않습니다.';

  @override
  String get ecuStudioLoggerUnavailableEcuIdAmbiguous =>
      '정의에 이 항목에 대한 이 ECU ID가 두 번 이상 나열되어 있거나, 거부되는 주소로 지정되어 있습니다.';

  @override
  String get ecuStudioLoggerUnavailableNoConversion =>
      '이 항목에는 변환이 없어 바이트를 값으로 바꿀 수 없습니다.';

  @override
  String get ecuStudioLoggerUnavailableConversionUnsupported =>
      '이 항목의 변환은 지원되지 않습니다(수식, 숫자 형식, 저장 형식 또는 바이트 순서).';

  @override
  String get ecuStudioLoggerUnavailableWidthMismatch =>
      '변환의 저장 형식이 이 항목의 바이트 수와 일치하지 않습니다.';

  @override
  String get ecuStudioLoggerStartAlreadyActive => '다른 로거 작업이 이미 실행 중입니다.';

  @override
  String get ecuStudioLoggerStartCapabilityMissing =>
      '열려 있는 어댑터 세션은 단일 ECU를 지정할 수 없으며, 이 로거에는 그 기능이 필요합니다.';

  @override
  String get ecuStudioLoggerStartNoSelection => '선택한 파라미터가 없습니다.';

  @override
  String get ecuStudioLoggerStartLinkBusy =>
      '이전 요청이 아직 어댑터에서 해제되지 않았습니다. 잠시 후 다시 시도하세요.';

  @override
  String get ecuStudioLoggerStartRetired => 'ECU가 응답하기 전에 어댑터 연결이 변경되었습니다.';

  @override
  String get ecuStudioLoggerStartStopped => 'ECU가 응답하기 전에 중지되었습니다.';

  @override
  String get ecuStudioLoggerStartInitNoAnswer => 'ECU가 초기화 요청에 응답하지 않았습니다.';

  @override
  String get ecuStudioLoggerStartInitMalformed =>
      '초기화 요청에 대한 ECU 응답을 해석할 수 없습니다.';

  @override
  String get ecuStudioLoggerStartInitNegative => 'ECU가 초기화 요청을 거부했습니다.';

  @override
  String get ecuStudioLoggerStartLinkFailure => '요청을 보내는 중 어댑터가 오류를 보고했습니다.';

  @override
  String get ecuStudioLoggerStartNothingAvailable =>
      '이 ECU는 선택한 파라미터를 하나도 지원하지 않습니다.';

  @override
  String get ecuStudioLoggerStartExceedsCap =>
      '선택한 파라미터 중 하나가 한 번의 요청에 담을 수 있는 주소 수를 초과합니다.';

  @override
  String get ecuStudioLoggerSelectionHeading => '기록할 파라미터';

  @override
  String ecuStudioLoggerSelectionCount(int count, int cap) {
    return '선택됨: $count(최대 $cap)';
  }

  @override
  String ecuStudioLoggerSelectionRequests(int count) {
    return '이 선택의 주기당 읽기 요청 수: $count';
  }

  @override
  String get ecuStudioLoggerSelectionChoose => '파라미터 선택';

  @override
  String get ecuStudioLoggerSelectionNeedsEcu =>
      '먼저 ECU에 연결하세요. ECU가 지원하는 파라미터만 선택할 수 있습니다.';

  @override
  String get ecuStudioLoggerSelectionSearch => '이름 또는 id로 검색';

  @override
  String get ecuStudioLoggerSelectionNoMatch => '검색과 일치하는 지원 파라미터가 없습니다.';

  @override
  String ecuStudioLoggerSelectionCapReached(int cap) {
    return '파라미터 제한 $cap개에 도달했습니다. 다른 것을 추가하려면 하나를 제거하세요.';
  }

  @override
  String get ecuStudioLoggerSelectionLocked =>
      '로깅 중에는 선택을 변경할 수 없습니다. 변경하려면 로깅을 중지하세요.';

  @override
  String get ecuStudioLoggerListClose => '목록 닫기';

  @override
  String get ecuStudioLoggerRunHeading => '실시간 로깅';

  @override
  String get ecuStudioLoggerRunStart => '로깅 시작';

  @override
  String get ecuStudioLoggerRunStop => '로깅 중지';

  @override
  String get ecuStudioLoggerRunStarting => '시작 중: ECU 응답을 기다리는 중…';

  @override
  String ecuStudioLoggerRunNotStarted(String reason) {
    return '로깅이 시작되지 않았습니다. $reason';
  }

  @override
  String ecuStudioLoggerRunStopped(String reason) {
    return '로깅이 중지되었습니다. $reason';
  }

  @override
  String get ecuStudioLoggerRunWaitingFirst => '첫 번째 샘플을 기다리는 중…';

  @override
  String get ecuStudioLoggerRunNoValue => '값 없음';

  @override
  String ecuStudioLoggerRunAge(String seconds) {
    return '마지막 정상 읽기: $seconds초 전';
  }

  @override
  String get ecuStudioLoggerRunAgeNever => '이번 로깅에서 아직 정상 읽기가 없습니다';

  @override
  String get ecuStudioLoggerStopRequested => '사용자가 중지했습니다.';

  @override
  String get ecuStudioLoggerStopAdapterClosed => '어댑터 세션이 닫혔거나 어댑터 연결이 끊어졌습니다.';

  @override
  String get ecuStudioLoggerStopGenerationChanged =>
      '어댑터 연결이 변경되어 연결된 ECU가 같은 것이 아닐 수 있습니다.';

  @override
  String get ecuStudioLoggerStopTooManyFailures => '읽기 요청이 연속으로 너무 많이 실패했습니다.';

  @override
  String get ecuStudioLoggerStopConsumerFailed => '앱이 샘플을 처리하지 못했습니다.';

  @override
  String get ecuStudioLoggerStopScreenLeft => '이 화면을 벗어났습니다.';

  @override
  String get ecuStudioLoggerStopBackgrounded => '앱이 백그라운드로 전환되었습니다.';

  @override
  String get ecuStudioLoggerStopEcuChanged =>
      '파라미터를 선택했을 때와 다른 ECU가 응답했습니다. 아무것도 읽지 않았습니다. ECU에 다시 연결하세요.';

  @override
  String get ecuStudioLoggerStopGateRefused =>
      '어댑터 세션이 이번 기록의 주소 읽기를 허용하지 않았습니다. 아무것도 읽지 않았습니다.';

  @override
  String get ecuStudioLoggerValueOk => '정상적으로 읽음';

  @override
  String get ecuStudioLoggerValueStale => '오래됨: 이번 주기에 읽지 않음';

  @override
  String get ecuStudioLoggerValueMalformed => '응답을 사용할 수 없음';

  @override
  String get ecuStudioLoggerValueNoAnswer => 'ECU 응답 없음';

  @override
  String get ecuStudioLoggerValueNegative => 'ECU가 거부함';

  @override
  String get ecuStudioLoggerStatsHeading => '이번 세션에서 측정한 값';

  @override
  String ecuStudioLoggerStatsRate(String value) {
    return '초당 샘플 수(측정값): $value';
  }

  @override
  String ecuStudioLoggerStatsLatency(String p50, String p95) {
    return '요청 지연 시간(측정값): p50 ${p50}ms, p95 ${p95}ms';
  }

  @override
  String ecuStudioLoggerStatsErrors(int count) {
    return '읽기 실패 횟수: $count';
  }

  @override
  String ecuStudioLoggerStatsSkipped(int count) {
    return '건너뛴 주기 수: $count';
  }

  @override
  String ecuStudioLoggerStatsElapsed(String time) {
    return '경과 시간: $time';
  }

  @override
  String get ecuStudioLoggerUnknown => '알 수 없음';

  @override
  String get ecuStudioLoggerExportHeading => '이번 세션 내보내기';

  @override
  String get ecuStudioLoggerExportNotPersisted =>
      '샘플은 메모리에만 보관됩니다. 내보내지 않으면 아무것도 저장되지 않습니다.';

  @override
  String ecuStudioLoggerExportBuffered(int count) {
    return '메모리에 있는 샘플 수: $count';
  }

  @override
  String ecuStudioLoggerExportDropped(int count, int cap) {
    return '삭제된 이전 샘플: $count개. 메모리에는 최대 $cap개까지만 보관되므로 내보내기에 포함되지 않습니다.';
  }

  @override
  String get ecuStudioLoggerExportIncludeEcuId => '파일에 ECU ID 포함';

  @override
  String get ecuStudioLoggerExportButton => 'CSV 파일 내보내기';

  @override
  String get ecuStudioLoggerExportWriting => '파일을 쓰는 중…';

  @override
  String ecuStudioLoggerExportDone(int count, String path) {
    return '샘플 $count개를 다음 위치로 내보냈습니다: $path';
  }

  @override
  String get ecuStudioLoggerExportFailedNoSamples => '내보낼 샘플이 없습니다.';

  @override
  String get ecuStudioLoggerExportFailedBusy =>
      '다른 파일 작업이 진행 중입니다. 완료된 후 다시 시도하세요.';

  @override
  String get ecuStudioLoggerExportFailedStorage =>
      '파일을 쓸 수 없습니다. 아무것도 내보내지 않았습니다.';

  @override
  String get ecuStudioSimTitle => '프로그래밍 절차 시뮬레이터';

  @override
  String get ecuStudioSimBanner =>
      '시뮬레이션입니다. 어댑터나 차량은 사용하지 않습니다. 여기서는 실제 ECU를 프로그래밍하지 않습니다.';

  @override
  String get ecuStudioSimNotAvailable =>
      '이 앱에서는 실제 ECU 프로그래밍을 사용할 수 없습니다. 벤치 검증과 사람의 승인을 거칠 때까지 비활성 상태로 유지됩니다.';

  @override
  String get ecuStudioSimLoading => '시뮬레이션 ECU를 불러오는 중';

  @override
  String get ecuStudioSimLoadFailed => '합성 참조 프로필을 불러올 수 없어 시뮬레이션을 시작할 수 없습니다.';

  @override
  String get ecuStudioSimSetupHeading => '시뮬레이션 설정';

  @override
  String get ecuStudioSimInputsHeading => '시뮬레이션 사전 점검 입력 (켜면 해당 항목이 실패합니다)';

  @override
  String get ecuStudioSimFaultHeading => '다음 프로그래밍 시뮬레이션에 넣을 고장';

  @override
  String get ecuStudioSimRunHeading => '시뮬레이션 실행';

  @override
  String get ecuStudioSimChecksHeading => '시뮬레이션 사전 점검 항목';

  @override
  String get ecuStudioSimStepsHeading => '시뮬레이션 단계';

  @override
  String get ecuStudioSimResultHeading => '시뮬레이션 결과';

  @override
  String get ecuStudioSimJournalHeading => '시뮬레이션 기록 (읽기 전용)';

  @override
  String get ecuStudioSimOracleHeading => '시뮬레이션 ECU: 모델에서 실제로 일어난 일';

  @override
  String get ecuStudioSimProfile => '프로필: 합성 참조 ECU (시뮬레이션, 실제 차량 아님)';

  @override
  String ecuStudioSimImage(String hash) {
    return '기록할 시뮬레이션 이미지, SHA-256: $hash';
  }

  @override
  String get ecuStudioSimBackupNone =>
      '아직 시뮬레이션 백업이 없습니다. 먼저 시뮬레이션 백업 읽기를 실행하세요.';

  @override
  String ecuStudioSimBackupVerified(String hash) {
    return '시뮬레이션 백업: 시뮬레이션이 두 번 읽었고 두 결과가 같습니다. SHA-256: $hash';
  }

  @override
  String get ecuStudioSimBackupUnverified =>
      '시뮬레이션 백업은 한 번만 완전히 읽혔고 두 번째 읽기로 확인되지 않았습니다.';

  @override
  String get ecuStudioSimBackupPartial => '시뮬레이션 백업이 불완전합니다: 읽지 못한 바이트가 있습니다.';

  @override
  String get ecuStudioSimInputSupplyStale => '전원 측정값이 너무 오래됨';

  @override
  String get ecuStudioSimInputSupplyOutOfRange => '전원이 시뮬레이션 범위를 벗어남';

  @override
  String get ecuStudioSimInputStorageLow => '휴대폰 저장 공간 부족';

  @override
  String get ecuStudioSimInputVehicleMoving => '차량이 움직이는 것으로 보고됨';

  @override
  String get ecuStudioSimInputLinkNotOwned => '연결을 독점하지 않음';

  @override
  String get ecuStudioSimInputAdapterNotAllowed => '어댑터가 허용 목록에 없음';

  @override
  String get ecuStudioSimInputBackupMissing => '백업을 제공하지 않음';

  @override
  String get ecuStudioSimInputChecksumMismatch => '이미지 체크섬 오류';

  @override
  String get ecuStudioSimInputImageNotReviewed => '검토한 것과 다른 이미지';

  @override
  String get ecuStudioSimFaultKindLabel => '넣을 고장 (시뮬레이션)';

  @override
  String get ecuStudioSimFaultStepLabel => '발생 단계 (시뮬레이션)';

  @override
  String get ecuStudioSimFaultNone => '고장 없음';

  @override
  String get ecuStudioSimFaultLinkLossBeforeBytes => '바이트를 보내기 전에 연결 끊김';

  @override
  String get ecuStudioSimFaultLinkLossAfterPartialBytes => '요청 일부를 보낸 뒤 연결 끊김';

  @override
  String get ecuStudioSimFaultLinkLossAfterAcceptance =>
      'ECU가 수락한 뒤 응답 전에 연결 끊김';

  @override
  String get ecuStudioSimFaultNegativeResponse => '부정 응답';

  @override
  String get ecuStudioSimFaultMissingResponse => '응답 없음 (요청 유실)';

  @override
  String get ecuStudioSimFaultTimeout => '시간 초과 (ECU는 실행했지만 응답이 늦음)';

  @override
  String get ecuStudioSimFaultWatchdogExpiry => '워치독 만료 (ECU가 프로그래밍 모드에서 나감)';

  @override
  String get ecuStudioSimFaultBusError => '버스 오류';

  @override
  String get ecuStudioSimFaultIdentityChanged => '다른 ECU가 응답함';

  @override
  String get ecuStudioSimFaultCompetingRequest => '경쟁 요청 때문에 우리 요청을 보내지 못함';

  @override
  String get ecuStudioSimFaultSupplyDrop => '전원 저하';

  @override
  String get ecuStudioSimFaultCorruptedImageBlock => '기록 블록이 전송 중 손상됨';

  @override
  String get ecuStudioSimFaultVerificationMismatch => '검증 불일치';

  @override
  String get ecuStudioSimFaultCorruptedReadBlock => '읽기 블록이 전송 중 손상됨';

  @override
  String get ecuStudioSimFaultAcknowledgedWithoutEffect => '확인됐지만 효과 없음';

  @override
  String get ecuStudioSimFaultJournalStorageFailure => '기록 저장 실패';

  @override
  String get ecuStudioSimFaultProcessDeath => '앱 프로세스 중지';

  @override
  String get ecuStudioSimFaultDuplicateTaps => '동의와 시작을 두 번 탭';

  @override
  String get ecuStudioSimStepIdentify => 'ECU 식별 (시뮬레이션)';

  @override
  String get ecuStudioSimStepMeasureSupply => '전원 측정 (시뮬레이션)';

  @override
  String get ecuStudioSimStepEnterProgramming => '프로그래밍 모드 진입 (시뮬레이션)';

  @override
  String get ecuStudioSimStepRead => '메모리 읽기 (시뮬레이션)';

  @override
  String get ecuStudioSimStepErase => '지우기 (시뮬레이션)';

  @override
  String get ecuStudioSimStepWrite => '쓰기 (시뮬레이션)';

  @override
  String get ecuStudioSimStepVerify => '검증 (시뮬레이션)';

  @override
  String get ecuStudioSimStepLeaveProgramming => '프로그래밍 모드 종료 (시뮬레이션)';

  @override
  String get ecuStudioSimStepObserve => 'ECU 관찰 (시뮬레이션)';

  @override
  String ecuStudioSimStepRequests(int count) {
    return '시뮬레이션 ECU가 받은 요청: $count';
  }

  @override
  String get ecuStudioSimStateUnsupported => '지원되지 않음 (시뮬레이션)';

  @override
  String get ecuStudioSimStatePreflight => '사전 점검 (시뮬레이션)';

  @override
  String get ecuStudioSimStateAwaitingAuthorization => '동의 대기 중 (시뮬레이션)';

  @override
  String get ecuStudioSimStatePrepared => '시작 준비됨 (시뮬레이션)';

  @override
  String get ecuStudioSimStateBackingUp => 'ECU 읽는 중 (시뮬레이션)';

  @override
  String get ecuStudioSimStateBackupVerified => '백업 확인됨 (시뮬레이션)';

  @override
  String get ecuStudioSimStateErasing => '지우는 중 (시뮬레이션)';

  @override
  String get ecuStudioSimStateWriting => '쓰는 중 (시뮬레이션)';

  @override
  String get ecuStudioSimStateVerifying => '검증 중 (시뮬레이션)';

  @override
  String get ecuStudioSimStateRefused => '중지됨, 파괴적인 작업 없음 (시뮬레이션)';

  @override
  String get ecuStudioSimStateInterrupted => '중단됨, 관찰 필요 (시뮬레이션)';

  @override
  String get ecuStudioSimStateOutcomeUnknown => '결과 알 수 없음 (시뮬레이션)';

  @override
  String get ecuStudioSimStateRecoveryRequired => '복구 필요 (시뮬레이션)';

  @override
  String get ecuStudioSimStateVerified => '실제 장치에서 검증됨 (시뮬레이션에서는 도달하지 않음)';

  @override
  String get ecuStudioSimStateCompletedSimulated => '시뮬레이션 완료';

  @override
  String get ecuStudioSimNoSession => '아직 시뮬레이션 세션 없음';

  @override
  String get ecuStudioSimCertaintyNotSent => '보내지 않음 (시뮬레이션)';

  @override
  String get ecuStudioSimCertaintyAcknowledged => '보냄, 확인됨 (시뮬레이션)';

  @override
  String get ecuStudioSimCertaintyNoAnswer => '보냄, 응답 없음 (시뮬레이션)';

  @override
  String get ecuStudioSimCertaintyPartial => '일부 보냄 또는 알 수 없음 (시뮬레이션)';

  @override
  String get ecuStudioSimCertaintyRefused => 'ECU가 거부함 (시뮬레이션)';

  @override
  String get ecuStudioSimCertaintyNone => '이 종류의 요청은 아직 없음 (시뮬레이션)';

  @override
  String get ecuStudioSimCheckPassed => '통과 (시뮬레이션)';

  @override
  String get ecuStudioSimCheckBlocked => '차단됨 (시뮬레이션)';

  @override
  String get ecuStudioSimCheckNotConfirmed => '확인되지 않음 (시뮬레이션)';

  @override
  String get ecuStudioSimChecksNote =>
      '시뮬레이션 사전 점검 전체가 통과했을 때만 통과로 표시합니다. 다른 항목이 차단하면 평가되지 않는 항목이 있습니다.';

  @override
  String get ecuStudioSimBlockerEligibility => '프로필이 이 작업을 허용함';

  @override
  String get ecuStudioSimBlockerIdentityConnection => '이 연결에서 식별 정보를 읽음';

  @override
  String get ecuStudioSimBlockerOperation => '작업에 맞는 동작임';

  @override
  String get ecuStudioSimBlockerRequirementsAbsent => '프로그래밍 요구 사항이 선언됨';

  @override
  String get ecuStudioSimBlockerRequirementsBinding => '요구 사항이 이 프로필 개정판에 속함';

  @override
  String get ecuStudioSimBlockerReadableRegions => '읽을 수 있는 영역이 메모리 안에 선언됨';

  @override
  String get ecuStudioSimBlockerProgrammableRegions =>
      '프로그래밍 가능한 영역이 허용되고 겹치지 않음';

  @override
  String get ecuStudioSimBlockerRecovery => '이 프로필에서 복구가 시연됨';

  @override
  String get ecuStudioSimBlockerImageHash => '검토한 이미지와 같음';

  @override
  String get ecuStudioSimBlockerImageLength => '이미지 길이가 프로필에 맞음';

  @override
  String get ecuStudioSimBlockerChecksumLayout => '체크섬 표가 선언됨';

  @override
  String get ecuStudioSimBlockerChecksum => '이미지 체크섬이 올바름';

  @override
  String get ecuStudioSimBlockerEditOutside => '변경이 허용된 영역 안에 있음';

  @override
  String get ecuStudioSimBlockerBackupAbsent => '백업이 있음';

  @override
  String get ecuStudioSimBlockerBackupInvalid => '백업이 완전하고 이 프로필의 것임';

  @override
  String get ecuStudioSimBlockerBackupNotVerified => '백업을 두 번 읽어 결과가 같음';

  @override
  String get ecuStudioSimBlockerSupplyRange => '전원 범위가 선언됨';

  @override
  String get ecuStudioSimBlockerSupplyMeasured => '전원을 측정함';

  @override
  String get ecuStudioSimBlockerSupplyFresh => '전원 측정값이 최신임';

  @override
  String get ecuStudioSimBlockerSupplyInRange => '전원이 선언된 범위 안에 있음';

  @override
  String get ecuStudioSimBlockerStorage => '여유 저장 공간 충분';

  @override
  String get ecuStudioSimBlockerStationary => '차량 정지를 측정함';

  @override
  String get ecuStudioSimBlockerLinkOwnership => '연결을 독점함';

  @override
  String get ecuStudioSimBlockerCompetingSession => '다른 세션이 진행 중이지 않음';

  @override
  String get ecuStudioSimBlockerCompetingActivity => '연결에 다른 진단 활동 없음';

  @override
  String get ecuStudioSimBlockerAdapter => '어댑터가 허용 목록에 있음';

  @override
  String get ecuStudioSimBlockerBackendIdentityObserved => 'ECU가 자신을 식별함';

  @override
  String get ecuStudioSimBlockerBackendIdentityMatch => 'ECU가 백업을 가져온 그 ECU임';

  @override
  String get ecuStudioSimBlockerPriorSession => '관찰하지 않은 이전 세션이 없음';

  @override
  String get ecuStudioSimBlockerJournal => '기록을 쓸 수 있음';

  @override
  String get ecuStudioSimInterruptionNotSent => '중단: 요청을 보내지 않은 것이 확실함 (시뮬레이션)';

  @override
  String get ecuStudioSimInterruptionAccepted => '중단: 요청이 수락됐을 수 있음 (시뮬레이션)';

  @override
  String get ecuStudioSimInterruptionInProgress => '중단: 프로그래밍 진행 중 (시뮬레이션)';

  @override
  String get ecuStudioSimInterruptionUnknown => '중단: 결과 알 수 없음 (시뮬레이션)';

  @override
  String get ecuStudioSimInterruptionNotVerified => '중단: 완료됐지만 검증되지 않음 (시뮬레이션)';

  @override
  String get ecuStudioSimInterruptionNonresponsive => '중단: 검증됐지만 응답 없음 (시뮬레이션)';

  @override
  String ecuStudioSimGuidanceRecipe(String recipes) {
    return '복구 (시뮬레이션): 프로필에 이 종류의 중단에 대해 시연된 절차가 선언되어 있습니다: $recipes';
  }

  @override
  String get ecuStudioSimGuidanceExternal =>
      '복구 (시뮬레이션): 이 종류의 중단에 대해 시연된 복구 방법이 없습니다. 자격 있는 기술자나 제조사에 문의하세요.';

  @override
  String get ecuStudioSimCancelStopped => '취소됨: 시뮬레이션 세션이 깔끔하게 멈췄습니다.';

  @override
  String get ecuStudioSimCancelRequested =>
      '취소 요청됨: 시뮬레이션 실행은 다음 안전 지점에서 멈춥니다.';

  @override
  String get ecuStudioSimCancelRefusedDestructive =>
      '파괴적 단계에서는 취소할 수 없습니다 (시뮬레이션). 아무것도 바뀌지 않았습니다.';

  @override
  String get ecuStudioSimCancelNothing => '취소할 것이 없습니다 (시뮬레이션).';

  @override
  String get ecuStudioSimReentryNothing => '기록에서 다시 시작 (시뮬레이션): 복구할 것이 없습니다.';

  @override
  String get ecuStudioSimReentryRebuilt =>
      '기록에서 다시 시작 (시뮬레이션): 이전 세션을 관찰 전용으로 다시 만들었습니다. 계속할 수 없습니다.';

  @override
  String get ecuStudioSimReentryBusy =>
      '기록에서 다시 시작 (시뮬레이션): 다른 세션이 자리를 차지하고 있습니다.';

  @override
  String get ecuStudioSimReentryOtherBackend =>
      '기록에서 다시 시작 (시뮬레이션): 기록을 다른 종류의 백엔드가 썼습니다.';

  @override
  String get ecuStudioSimPreflightBackup => '사전 점검: 시뮬레이션 백업 읽기';

  @override
  String get ecuStudioSimPreflightProgram => '사전 점검: 시뮬레이션 프로그래밍';

  @override
  String get ecuStudioSimConsent => '동의 (시뮬레이션)';

  @override
  String get ecuStudioSimDecline => '동의하지 않음';

  @override
  String get ecuStudioSimStart => '시뮬레이션 실행 시작';

  @override
  String get ecuStudioSimCancel => '시뮬레이션 실행 취소';

  @override
  String get ecuStudioSimObserve => '시뮬레이션 ECU 관찰';

  @override
  String get ecuStudioSimRestart => '프로세스 종료를 시뮬레이션하고 다시 시작';

  @override
  String get ecuStudioSimReset => '시뮬레이션 초기화';

  @override
  String get ecuStudioSimConsentTitle => '이 시뮬레이션 세션에 대한 동의';

  @override
  String get ecuStudioSimConsentBackup =>
      '시뮬레이션은 시뮬레이션 ECU를 프로그래밍 모드로 전환하고 전체 메모리를 두 번 읽습니다. 지우거나 쓰는 것은 없습니다. 어댑터나 차량은 사용하지 않습니다.';

  @override
  String ecuStudioSimConsentProgram(String regions, String hash) {
    return '시뮬레이션은 시뮬레이션 ECU를 읽어 시뮬레이션 백업과 대조한 뒤, 다음 시뮬레이션 영역을 지우고 시뮬레이션 이미지 (SHA-256 $hash)로 쓴 다음 검증합니다: $regions. 어댑터나 차량은 사용하지 않습니다.';
  }

  @override
  String get ecuStudioSimRunning => '시뮬레이션 실행 중';

  @override
  String get ecuStudioSimProcessStopped =>
      '시뮬레이션 앱 프로세스가 중지되었습니다. 세션 객체는 사라졌습니다. 기록에서 다시 시작하는 것만 가능하며, 다시 시작해도 관찰만 합니다.';

  @override
  String get ecuStudioSimSecondTapRejected =>
      '첫 번째가 진행 중일 때 들어온 두 번째 동의와 두 번째 시작은 거부되었습니다 (시뮬레이션).';

  @override
  String get ecuStudioSimJournalEmpty => '아직 시뮬레이션 기록이 없습니다.';

  @override
  String get ecuStudioSimJournalDamaged => '손상된 줄 (읽을 수 없음)';

  @override
  String ecuStudioSimJournalLine(String state, String time, String session) {
    return '$state, 시각 $time, 세션 $session';
  }

  @override
  String get ecuStudioSimJournalSimulatedFlag => '시뮬레이션으로 표시됨';

  @override
  String ecuStudioSimOracleErases(int count) {
    return '모델이 수행한 지우기: $count';
  }

  @override
  String ecuStudioSimOracleWrites(int count) {
    return '모델이 수행한 쓰기: $count';
  }

  @override
  String ecuStudioSimOracleBytesWritten(int count) {
    return '모델이 쓴 바이트: $count';
  }

  @override
  String ecuStudioSimOracleRefusals(int count) {
    return '모델이 거부한 요청: $count';
  }

  @override
  String ecuStudioSimOracleWatchdog(int count) {
    return '모델의 워치독 재설정: $count';
  }

  @override
  String ecuStudioSimOracleBelief(int count) {
    return '세션이 보냈다고 믿는 변경 요청: $count';
  }

  @override
  String ecuStudioSimOracleReceived(int count) {
    return '시뮬레이션 ECU가 받은 변경 요청: $count';
  }

  @override
  String get ecuStudioSimOracleInProgramming => '모델이 프로그래밍 모드임';

  @override
  String get ecuStudioSimOracleNotInProgramming => '모델이 프로그래밍 모드가 아님';

  @override
  String get ecuStudioSimOracleMemoryImage => '모델 메모리에 지금 시뮬레이션 이미지가 있음';

  @override
  String get ecuStudioSimOracleMemoryOriginal => '모델 메모리에 원래 내용이 그대로 있음';

  @override
  String get ecuStudioSimOracleMemoryNeither => '모델 메모리가 원래 내용도 시뮬레이션 이미지도 아님';

  @override
  String ecuStudioSimOracleMemoryHash(String hash) {
    return '현재 모델 메모리의 SHA-256: $hash';
  }

  @override
  String get ecuStudioRomProfileCompatReferenceMatch =>
      '파일 길이가 프로필의 ROM 크기와 같고, 매니페스트에 바로 이 프로필(ID, 리비전, 해시 일치)이 적혀 있습니다. 이는 문서에 적힌 내용일 뿐이며, 파일이 어느 ECU에서 왔는지를 보여 주지는 않습니다.';

  @override
  String get ecuStudioRomProfileCompatReferenceMismatch =>
      '매니페스트에 적힌 프로필(ID, 리비전 또는 해시)이 선택한 프로필과 달라 테이블은 보기 전용으로 유지됩니다.';

  @override
  String get ecuStudioRomWhyProfileReference =>
      '매니페스트에 적힌 ECU 프로필(ID, 리비전 또는 해시)이 선택한 프로필과 다릅니다.';

  @override
  String get ecuStudioRomWhyOfflineEditDenied =>
      '선택한 프로필의 규칙상 오프라인 편집이 허용되지 않습니다.';

  @override
  String get ecuStudioRomEditRejectSharedBytes =>
      '아무것도 기록되지 않았습니다. 이 바이트는 편집할 수 없는 테이블이나 축에도 속합니다.';

  @override
  String get ecuStudioRomChecksumLayoutUnconfirmed =>
      '이 파일, 정의, 프로필로는 체크섬 테이블을 확인할 수 없었습니다. 체크섬은 갱신되지 않으며 아무것도 내보낼 수 없습니다.';

  @override
  String get ecuStudioRomChecksumDestinationConflict =>
      '체크섬 값이 바뀌면 안 되는 바이트(보호, 미판독 또는 채움 바이트, 내부 ID, 다른 테이블 등)에 기록되게 됩니다. 아무것도 내보낼 수 없습니다.';

  @override
  String get ecuStudioRomBlockerReferenceMissing =>
      '매니페스트에 이 파일이 대상으로 하는 ECU 프로필이 적혀 있지 않습니다.';

  @override
  String get ecuStudioRomBlockerSyntheticProfile =>
      '선택한 프로필은 테스트용 합성 프로필이며 실제 ECU를 설명하지 않습니다.';

  @override
  String get ecuStudioRomBlockerAncestry =>
      '이 파일은 편집 후 내보낸 파일이며, 이 앱은 일치하는 매니페스트가 있는 원본까지 이 파일을 추적할 수 없습니다. 추적할 수 있는 것은 이번 세션에서 이어서 편집한 내보내기뿐이며, 그것도 원본을 매니페스트와 함께 연 경우에만 가능합니다.';

  @override
  String get ecuStudioRomBlockerNotReadHere =>
      '이 앱은 ECU에서 ROM 파일을 읽지 않으므로, ECU에서 읽은 것으로 검증한 파일이 없습니다. 매니페스트에 적힌 내용은 이를 대신하지 않습니다.';

  @override
  String get ecuStudioRomRefusedLayoutUnconfirmed =>
      '아무것도 내보내지 않았습니다. 정의와 프로필로는 체크섬 테이블의 위치, 항목 수, 계산 방식을 확인할 수 없습니다.';

  @override
  String get ecuStudioRomRefusedDestination =>
      '아무것도 내보내지 않았습니다. 체크섬 값이 바뀌면 안 되는 바이트에 기록되게 됩니다.';

  @override
  String get ecuStudioRomRefusedIdentification =>
      '아무것도 내보내지 않았습니다. 편집한 파일이 정의의 내부 ID와 더 이상 일치하지 않게 됩니다.';

  @override
  String get ecuStudioRomContinueExport => '저장한 내보내기 계속 편집';

  @override
  String get ecuStudioRomContinuedExport =>
      '이번 세션에서 저장한 내보내기에서 이어서 편집하고 있습니다. 그 편집 기록은 이 화면이 열려 있는 동안에만 유지됩니다.';

  @override
  String get ecuStudioRomOriginRecordedReadback =>
      '매니페스트에는 이 파일을 ECU에서 읽어 온 것으로 기록되어 있습니다. 이 앱은 이를 확인할 수 없어 가져온 파일로 취급합니다.';
}
