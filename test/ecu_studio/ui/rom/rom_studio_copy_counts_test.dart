// The engine stops listing changed cells at a cap (maxReportedCellChanges,
// 16,384 when this was written). Past it the number of listed cells is a
// lower bound, and the summary and the export confirmation must say so
// instead of printing it as the count. Every sentence is typed by hand.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/rom_studio_copy.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final zh = lookupAppLocalizations(
    const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  );

  test('a complete list gives the count', () {
    expect(
      romChangesSummaryText(en, cells: 3, cellsCut: false, tables: 2, bytes: 4),
      'Changed cells: 3, in 2 tables. Bytes that differ from the opened '
      'file: 4.',
    );
    expect(
      romExportChangedText(en, cells: 3, cellsCut: false, bytes: 4),
      'What changed: 3 table cells; 4 bytes differ from the opened file.',
    );
  });

  test('a cut list gives a lower bound', () {
    expect(
      romChangesSummaryText(
        en,
        cells: 16384,
        cellsCut: true,
        tables: 7,
        bytes: 20000,
      ),
      'Changed cells: at least 16384 (the list stops there), in 7 tables. '
      'Bytes that differ from the opened file: 20000.',
    );
    expect(
      romChangesSummaryText(
        zh,
        cells: 16384,
        cellsCut: true,
        tables: 7,
        bytes: 20000,
      ),
      '已變更的儲存格：至少 16384 個（清單只列到這裡），分布於 7 個表格。'
      '與已開啟檔案不同的位元組：20000 個。',
    );
    expect(
      romExportChangedText(en, cells: 16384, cellsCut: true, bytes: 20000),
      'What changed: at least 16384 table cells (the list stops there); '
      '20000 bytes differ from the opened file.',
    );
    expect(
      romExportChangedText(zh, cells: 16384, cellsCut: true, bytes: 20000),
      '變更內容：至少 16384 個表格儲存格（清單只列到這裡）；'
      '與已開啟檔案相比有 20000 個位元組不同。',
    );
  });
}
