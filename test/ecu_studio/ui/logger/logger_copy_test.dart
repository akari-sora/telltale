// Every sentence below is typed by hand, one per enum value and language.
// Nothing here is derived from the ARB files or from the mapper under test,
// so a value mapped to the wrong sentence fails by name.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/state/ecu_studio/logger_export_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';
import 'package:torque_obd/ui/screens/ecu_studio/logger/logger_copy.dart';

final AppLocalizations _en = lookupAppLocalizations(const Locale('en'));
final AppLocalizations _zh = lookupAppLocalizations(
  const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
);

void _check<E extends Enum>(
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

const _structureLimit = (
  'The file exceeds a limit of the XML reader (number of elements, nesting '
      'depth, attributes per element, attribute length or text length).',
  '檔案超過 XML 讀取器的限制（元素數量、巢狀深度、每個元素的屬性數、屬性長度或文字長度）。',
);

const _selectionError = (
  'The entry was requested in a way the definition does not allow (unknown '
      'id, repeated id or missing conversion number).',
  '此項目的請求方式不符合定義檔（未知的 id、重複的 id 或不存在的轉換編號）。',
);

void main() {
  test('definition rejection reasons', () {
    _check(SsmDefinitionFailure.values, loggerDefinitionFailureText, {
      SsmDefinitionFailure.tooLarge: (
        'The file is larger than the size limit for definition files.',
        '檔案超過定義檔的大小上限。',
      ),
      SsmDefinitionFailure.emptyFile: ('The file is empty.', '檔案是空的。'),
      SsmDefinitionFailure.malformedEncoding: (
        'The file is not valid text in its declared encoding.',
        '檔案內容不符合其宣告的文字編碼。',
      ),
      SsmDefinitionFailure.unsupportedEncoding: (
        'The file uses a text encoding that is not supported.',
        '檔案使用不支援的文字編碼。',
      ),
      SsmDefinitionFailure.doctypeForbidden: (
        'The file contains a DOCTYPE declaration that is refused: it is '
            'malformed or declares more than elements and attribute lists. A '
            'plain DOCTYPE line is accepted.',
        '檔案含有被拒絕的 DOCTYPE 宣告：格式錯誤，或宣告了元素與屬性清單以外的內容。單純的 DOCTYPE 行可以接受。',
      ),
      SsmDefinitionFailure.entityDeclarationForbidden: (
        'The file declares XML entities, which is refused.',
        '檔案宣告了 XML 實體，因此被拒絕。',
      ),
      SsmDefinitionFailure.xmlSyntax: (
        'The file is not well-formed XML.',
        '檔案不是格式正確的 XML。',
      ),
      SsmDefinitionFailure.tooManyElements: _structureLimit,
      SsmDefinitionFailure.tooDeep: _structureLimit,
      SsmDefinitionFailure.attributeTooLong: _structureLimit,
      SsmDefinitionFailure.tooManyAttributes: _structureLimit,
      SsmDefinitionFailure.duplicateAttribute: (
        'An element in the file repeats the same attribute.',
        '檔案中有元素重複了相同的屬性。',
      ),
      SsmDefinitionFailure.textTooLong: _structureLimit,
      SsmDefinitionFailure.wrongRootElement: (
        'The root element is not <logger>, so this is not a RomRaider-style '
            'logger definition.',
        '根元素不是 <logger>，因此不是 RomRaider 格式的紀錄器定義檔。',
      ),
      SsmDefinitionFailure.noSsmProtocol: (
        'The file has no protocol with the id SSM.',
        '檔案中沒有 id 為 SSM 的通訊協定。',
      ),
      SsmDefinitionFailure.duplicateSsmProtocol: (
        'The file has more than one protocol with the id SSM.',
        '檔案中有多個 id 為 SSM 的通訊協定。',
      ),
      SsmDefinitionFailure.tooManyEntries: (
        'The file lists more entries than the limit allows.',
        '檔案列出的項目超過上限。',
      ),
      SsmDefinitionFailure.invalidEntryId: (
        'An entry in the file has a missing or overlong id.',
        '檔案中有項目缺少 id 或 id 過長。',
      ),
      SsmDefinitionFailure.duplicateEntryId: (
        'Two entries in the file share the same id.',
        '檔案中有兩個項目使用相同的 id。',
      ),
    });
  });

  test('reasons an entry is unavailable', () {
    _check(SsmUnavailableReason.values, loggerUnavailableReasonText, {
      SsmUnavailableReason.unknownId: _selectionError,
      SsmUnavailableReason.duplicateSelection: _selectionError,
      SsmUnavailableReason.unsupportedDerived: (
        'Derived parameter: it is calculated from other parameters, which '
            'this logger does not support.',
        '衍生參數：由其他參數計算而得，此紀錄器不支援。',
      ),
      SsmUnavailableReason.definitionDefect: (
        'The entry is defective in the definition file (address, length, '
            'bit, capability gate or label).',
        '此項目在定義檔中有缺陷（位址、長度、位元、能力位元設定或標籤）。',
      ),
      SsmUnavailableReason.noCapabilityGate: (
        'The definition names no capability bit for this entry, so nothing '
            'shows that the ECU supports it.',
        '定義檔未替此項目指定能力位元，因此無法證明 ECU 支援它。',
      ),
      SsmUnavailableReason.capabilityUnknown: (
        'The capability byte named by the definition lies outside the ECU '
            'answer, so support is unknown.',
        '定義檔指定的能力位元組不在 ECU 的回應範圍內，因此是否支援未知。',
      ),
      SsmUnavailableReason.capabilityBitClear: (
        'The capability bit for this entry is not set in the ECU answer.',
        'ECU 的回應中，此項目的能力位元未設定。',
      ),
      SsmUnavailableReason.ecuIdNotListed: (
        'The definition does not list this ECU ID for the entry.',
        '定義檔未替此項目列出這個 ECU ID。',
      ),
      SsmUnavailableReason.ecuIdAmbiguousOrDefective: (
        'The definition lists this ECU ID more than once for the entry, or '
            'with an address that is refused.',
        '定義檔替此項目重複列出這個 ECU ID，或其位址被拒絕。',
      ),
      SsmUnavailableReason.noConversion: (
        'The entry has no conversion, so its bytes cannot be turned into a '
            'value.',
        '此項目沒有轉換式，無法將位元組換算成數值。',
      ),
      SsmUnavailableReason.conversionIndexOutOfRange: _selectionError,
      SsmUnavailableReason.conversionUnsupported: (
        'The conversion of this entry is not supported (expression, number '
            'format, storage type or byte order).',
        '不支援此項目的轉換式（運算式、數字格式、儲存型別或位元組順序）。',
      ),
      SsmUnavailableReason.storageWidthMismatch: (
        'The storage type of the conversion does not match the number of '
            'bytes of the entry.',
        '轉換式的儲存型別與此項目的位元組數不符。',
      ),
    });
  });

  test('reasons the ECU init or a start failed', () {
    _check(SsmStartFailure.values, loggerStartFailureText, {
      SsmStartFailure.alreadyActive: (
        'Another logger operation is already running.',
        '已有另一項紀錄器作業正在執行。',
      ),
      SsmStartFailure.capabilityMissing: (
        'The open adapter session cannot address a single ECU, which this '
            'logger needs.',
        '已開啟的轉接器工作階段無法指定單一 ECU，而此紀錄器需要這項能力。',
      ),
      SsmStartFailure.noSelection: ('No parameter is selected.', '尚未選取任何參數。'),
      SsmStartFailure.linkBusy: (
        'An earlier request has not been released by the adapter yet. Wait a '
            'moment and try again.',
        '轉接器尚未釋放先前的請求。請稍候再試。',
      ),
      SsmStartFailure.retired: (
        'The adapter connection changed before the ECU answered.',
        'ECU 回應前，轉接器連線已變更。',
      ),
      SsmStartFailure.stoppedDuringStart: (
        'It was stopped before the ECU answered.',
        'ECU 回應前已停止。',
      ),
      SsmStartFailure.initNoAnswer: (
        'The ECU did not answer the init request.',
        'ECU 未回應初始化請求。',
      ),
      SsmStartFailure.initMalformed: (
        'The ECU answer to the init request could not be read.',
        '無法解讀 ECU 對初始化請求的回應。',
      ),
      SsmStartFailure.initNegative: (
        'The ECU refused the init request.',
        'ECU 拒絕了初始化請求。',
      ),
      SsmStartFailure.linkFailure: (
        'The adapter reported a failure while sending the request.',
        '轉接器在傳送請求時回報失敗。',
      ),
      SsmStartFailure.nothingAvailable: (
        'This ECU supports none of the selected parameters.',
        '此 ECU 不支援任何已選取的參數。',
      ),
      SsmStartFailure.parameterExceedsRequestCap: (
        'A selected parameter spans more addresses than one request may '
            'carry.',
        '有已選取的參數佔用的位址數超過單一請求的上限。',
      ),
    });
  });

  test('reasons a run stopped', () {
    _check(LoggerStopCause.values, loggerStopCauseText, {
      LoggerStopCause.requested: ('You stopped it.', '由您手動停止。'),
      LoggerStopCause.adapterClosed: (
        'The adapter session was closed or the adapter was disconnected.',
        '轉接器工作階段已關閉，或轉接器已中斷連線。',
      ),
      LoggerStopCause.generationChanged: (
        'The adapter connection changed, so the ECU behind it may not be the '
            'same one.',
        '轉接器連線已變更，後端的 ECU 可能不是同一個。',
      ),
      LoggerStopCause.tooManyFailures: (
        'Too many read requests failed in a row.',
        '連續失敗的讀取請求過多。',
      ),
      LoggerStopCause.consumerFailed: (
        'The app could not process a sample.',
        'App 無法處理某筆取樣。',
      ),
      LoggerStopCause.screenLeft: ('This screen was left.', '已離開此畫面。'),
      LoggerStopCause.appBackgrounded: (
        'The app went to the background.',
        'App 已進入背景。',
      ),
      LoggerStopCause.ecuChanged: (
        'A different ECU answered than the one the parameters were chosen '
            'for. Nothing was read. Connect to the ECU again.',
        '回應的 ECU 與選擇參數時的不同。未讀取任何資料。請重新連線至 ECU。',
      ),
      LoggerStopCause.ecuNeedsProbe: (
        'Connect to the ECU first. Only parameters it supports can be chosen.',
        '請先連線至 ECU。只能選擇它支援的參數。',
      ),
      LoggerStopCause.ecuChangedDuringRun: (
        'While logging, the ECU answered a check with a different ECU ID or '
            'different supported parameters. Logging stopped and nothing more '
            'was read. Connect to the ECU again.',
        '紀錄期間，ECU 在確認時回報了不同的 ECU ID 或不同的支援參數。紀錄已停止，之後未再讀取任何資料。請重新連線至 ECU。',
      ),
      LoggerStopCause.addressGateRefused: (
        "The adapter session did not open this run's addresses for reading. "
            'Nothing was read.',
        '轉接器工作階段未開放此次紀錄所需位址的讀取。未讀取任何資料。',
      ),
    });
  });

  test('value statuses', () {
    _check(SsmValueStatus.values, loggerValueStatusText, {
      SsmValueStatus.ok: ('Read successfully', '讀取成功'),
      SsmValueStatus.stale: ('Stale: not read in this cycle', '過期：本週期未讀取'),
      SsmValueStatus.malformed: ('Answer could not be used', '回應無法使用'),
      SsmValueStatus.noAnswer: ('No answer from the ECU', 'ECU 無回應'),
      SsmValueStatus.negative: ('Refused by the ECU', '遭 ECU 拒絕'),
    });
  });

  test('export failures', () {
    _check(LoggerExportFailure.values, loggerExportFailureText, {
      LoggerExportFailure.noSamples: (
        'There are no samples to export.',
        '沒有可匯出的取樣。',
      ),
      LoggerExportFailure.busy: (
        'Another file operation is in progress. Try again when it has '
            'finished.',
        '另一項檔案作業正在進行中。請待其完成後再試。',
      ),
      LoggerExportFailure.storageFailure: (
        'The file could not be written. Nothing was exported.',
        '無法寫入檔案。未匯出任何內容。',
      ),
    });
  });
}
