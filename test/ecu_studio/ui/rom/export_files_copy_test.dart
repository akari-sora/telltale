// Every outcome of a copy or a deletion of an exported file, in English and
// Traditional Chinese. The expected sentences are typed out here by hand.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/export_files_copy.dart';

void main() {
  const name = 'stock-edited-0123abcd.bin';
  final en = lookupAppLocalizations(const Locale('en'));
  final zh = lookupAppLocalizations(
    const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  );

  const table = <EcuStudioExportFileOutcome, (String, String)>{
    // Handed to the system dialog, not read back: the sentence claims no
    // more than that.
    EcuStudioExportFileOutcome.copySaved: (
      'stock-edited-0123abcd.bin was handed to the place you chose. This app '
          'cannot read it back there, and a cloud folder may still be '
          'uploading it.',
      '已將 stock-edited-0123abcd.bin 交給你選擇的位置。本 App 無法在那裡讀回確認；'
          '若是雲端資料夾，可能仍在上傳中。',
    ),
    EcuStudioExportFileOutcome.copyReadBack: (
      'stock-edited-0123abcd.bin was written to the place you chose and read '
          'back unchanged. A cloud folder may still be uploading it.',
      '已將 stock-edited-0123abcd.bin 寫入你選擇的位置，並讀回確認內容相同。'
          '若是雲端資料夾，可能仍在上傳中。',
    ),
    // Says the document may remain; never asks the operator to delete a
    // document this app cannot prove it made.
    EcuStudioExportFileOutcome.copyLeftBehind: (
      'No copy of stock-edited-0123abcd.bin was saved. The document you chose '
          'may remain at that place, empty or holding an incomplete copy.',
      '未儲存 stock-edited-0123abcd.bin 的副本。你選擇的文件可能仍留在該位置，'
          '內容是空的或只有不完整的副本。',
    ),
    EcuStudioExportFileOutcome.copyCancelled: (
      'No copy of stock-edited-0123abcd.bin was saved: the dialog was closed '
          'without choosing a place.',
      '未儲存 stock-edited-0123abcd.bin 的副本：對話框在選擇位置前就已關閉。',
    ),
    EcuStudioExportFileOutcome.copyFailed: (
      'A copy of stock-edited-0123abcd.bin could not be saved. If the dialog '
          'created a file, it may be empty or incomplete.',
      '無法儲存 stock-edited-0123abcd.bin 的副本。若對話框已建立檔案，該檔案可能是空的或不完整。',
    ),
    EcuStudioExportFileOutcome.copyRefused: (
      'No copy of stock-edited-0123abcd.bin was saved: the place you chose '
          'did not accept the file.',
      '未儲存 stock-edited-0123abcd.bin 的副本：你選擇的位置不接受這個檔案。',
    ),
    EcuStudioExportFileOutcome.copyExists: (
      'No copy of stock-edited-0123abcd.bin was saved: the document you chose '
          'already holds data, and this app never writes over a document. '
          'Save again and choose a new name.',
      '未儲存 stock-edited-0123abcd.bin 的副本：你選擇的文件已有內容，本 App '
          '不會覆寫任何文件。請重新儲存並使用新的名稱。',
    ),
    EcuStudioExportFileOutcome.unreadable: (
      'stock-edited-0123abcd.bin could not be read, so nothing was handed '
          'over.',
      '無法讀取 stock-edited-0123abcd.bin，因此沒有交出任何內容。',
    ),
    EcuStudioExportFileOutcome.deleted: (
      'stock-edited-0123abcd.bin was deleted from this app.',
      '已從本 App 刪除 stock-edited-0123abcd.bin。',
    ),
    EcuStudioExportFileOutcome.pairDeleted: (
      'stock-edited-0123abcd.bin and the other file of its export were '
          'deleted from this app.',
      '已從本 App 刪除 stock-edited-0123abcd.bin 及同一匯出的另一個檔案。',
    ),
    EcuStudioExportFileOutcome.damaged: (
      'stock-edited-0123abcd.bin no longer matches what its export recorded, '
          'so nothing was handed over.',
      'stock-edited-0123abcd.bin 已與匯出時記錄的內容不符，因此沒有交出任何內容。',
    ),
    EcuStudioExportFileOutcome.deleteFailed: (
      'stock-edited-0123abcd.bin could not be deleted. It is still in this '
          "app's storage.",
      '無法刪除 stock-edited-0123abcd.bin，它仍在本 App 的儲存空間中。',
    ),
    EcuStudioExportFileOutcome.busy: (
      'Nothing was done: another recording, export or share is in progress. '
          'Try again when it has finished.',
      '未執行任何動作：有其他錄製、匯出或分享正在進行。請等它完成後再試。',
    ),
    EcuStudioExportFileOutcome.missing: (
      "stock-edited-0123abcd.bin is no longer in this app's storage.",
      'stock-edited-0123abcd.bin 已不在本 App 的儲存空間中。',
    ),
  };

  test('the table covers every outcome', () {
    expect(table.keys.toSet(), EcuStudioExportFileOutcome.values.toSet());
  });

  for (final MapEntry(key: outcome, value: (english, chinese))
      in table.entries) {
    test(outcome.name, () {
      expect(ecuStudioExportFileOutcomeText(en, outcome, name), english);
      expect(ecuStudioExportFileOutcomeText(zh, outcome, name), chinese);
    });
  }
}
