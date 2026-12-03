// Every sentence below is a literal, one per enum value and language, and
// the value -> sentence table was written from what each engine value
// means, not read from the mapper under test. A value mapped to the wrong
// sentence fails by name. The three definition limits (2048 files, 256 MiB
// per set, 16 MiB per file) are the engine's constants at the time of
// writing; the screen reads them from the engine.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/service_recipes/active_test_profile.dart'
    show EvidenceQualificationTier;
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_compare.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_workspace.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/rom_studio_copy.dart';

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

void main() {
  test('romImageRejectionText', () {
    _check(RomImageRejection.values, romImageRejectionText, {
      RomImageRejection.empty: ('The file is empty.', '檔案是空的。'),
      RomImageRejection.oversize: (
        'The file is larger than the 8 MiB this workspace accepts.',
        '檔案超過此工作區可接受的 8 MiB。',
      ),
      RomImageRejection.nonByteValue: (
        'The file content is not a sequence of bytes.',
        '檔案內容不是位元組序列。',
      ),
    });
  });

  test('romFileFailureText', () {
    _check(RomStudioFileFailure.values, romFileFailureText, {
      RomStudioFileFailure.pickerFailed: (
        'The file dialog could not be opened.',
        '無法開啟檔案選擇視窗。',
      ),
      RomStudioFileFailure.readFailed: (
        'The file could not be read.',
        '無法讀取檔案。',
      ),
      RomStudioFileFailure.duplicateFileName: (
        'Two of the files have the same name. Rename one and import again.',
        '有兩個檔案的名稱相同。請將其中一個改名後再匯入。',
      ),
      RomStudioFileFailure.pickIncomplete: (
        'The system could not hand over every chosen file, so none of them '
            'was used.',
        '系統無法交出所有選擇的檔案，因此沒有使用其中任何一個。',
      ),
      RomStudioFileFailure.lengthMismatch: (
        'The bytes read do not match the size the system reported for the '
            'file. The file was not used.',
        '讀到的位元組數與系統回報的檔案大小不符，因此沒有使用這個檔案。',
      ),
    });
  });

  test('romManifestRejectionText', () {
    _check(RomManifestRejection.values, romManifestRejectionText, {
      RomManifestRejection.inputTooLarge: (
        'The manifest is larger than this app accepts.',
        '資訊清單超過本 App 可接受的大小。',
      ),
      RomManifestRejection.notJson: (
        'This is not a manifest written by this app: the file is not a JSON object.',
        '這不是本 App 寫出的資訊清單：檔案不是 JSON 物件。',
      ),
      RomManifestRejection.notAnObject: (
        'This is not a manifest written by this app: the file is not a JSON object.',
        '這不是本 App 寫出的資訊清單：檔案不是 JSON 物件。',
      ),
      RomManifestRejection.unknownKey: (
        'The manifest contains a field this app does not know.',
        '資訊清單含有本 App 不認得的欄位。',
      ),
      RomManifestRejection.missingKey: (
        'The manifest lacks a required field.',
        '資訊清單缺少必要欄位。',
      ),
      RomManifestRejection.wrongType: (
        'A manifest field has the wrong type.',
        '資訊清單的某個欄位型別不正確。',
      ),
      RomManifestRejection.unsupportedSchemaVersion: (
        'The manifest uses a schema version this app does not support.',
        '資訊清單使用本 App 不支援的結構版本。',
      ),
      RomManifestRejection.unknownEnumValue: (
        'A manifest field holds a value this app does not know.',
        '資訊清單的某個欄位含有本 App 不認得的值。',
      ),
      RomManifestRejection.invalidSha256: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.invalidLength: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.invalidText: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.invalidTimestamp: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.invalidInterval: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.invalidRevision: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.invalidFillByte: (
        'A manifest field holds an invalid value.',
        '資訊清單的某個欄位含有無效的值。',
      ),
      RomManifestRejection.coverageEmpty: (
        'The manifest\'s coverage list does not describe every byte of the file exactly once.',
        '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。',
      ),
      RomManifestRejection.coverageTooManySegments: (
        'The manifest\'s coverage list does not describe every byte of the file exactly once.',
        '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。',
      ),
      RomManifestRejection.coverageGap: (
        'The manifest\'s coverage list does not describe every byte of the file exactly once.',
        '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。',
      ),
      RomManifestRejection.coverageOverlap: (
        'The manifest\'s coverage list does not describe every byte of the file exactly once.',
        '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。',
      ),
      RomManifestRejection.coveragePastEnd: (
        'The manifest\'s coverage list does not describe every byte of the file exactly once.',
        '資訊清單的涵蓋範圍清單沒有把檔案的每個位元組恰好描述一次。',
      ),
      RomManifestRejection.baselineRequired: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.baselineNotAllowed: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.parentRequired: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.parentNotAllowed: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.verificationWithUnreadBytes: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.originNotAllowedForReadback: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.sameAcquisition: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.comparisonUnproven: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
      RomManifestRejection.comparisonMismatch: (
        'Fields of the manifest contradict each other.',
        '資訊清單的欄位彼此矛盾。',
      ),
    });
  });

  test('romManifestCompatibilityText', () {
    _check(ManifestCompatibility.values, romManifestCompatibilityText, {
      ManifestCompatibility.noManifest: (
        'No manifest is open for this file.',
        '尚未為此檔案開啟資訊清單。',
      ),
      ManifestCompatibility.validated: (
        'The manifest matches this file: same length, same hash, and the fill bytes it declares are present.',
        '資訊清單與此檔案相符：長度相同、雜湊值相同，且其宣告的填充位元組確實存在。',
      ),
      ManifestCompatibility.lengthMismatch: (
        'The manifest describes a file of a different length than this one.',
        '資訊清單描述的檔案長度與此檔案不同。',
      ),
      ManifestCompatibility.shaMismatch: (
        'The manifest describes different content: its hash differs from this file\'s.',
        '資訊清單描述的是不同的內容：其雜湊值與此檔案不同。',
      ),
      ManifestCompatibility.fillByteMismatch: (
        'The manifest declares a filled region that this file does not contain.',
        '資訊清單宣告了一段填充區域，但此檔案中並沒有。',
      ),
    });
  });

  test('romImageOriginText', () {
    _check(RomImageOrigin.values, romImageOriginText, {
      RomImageOrigin.desktopToolImport: (
        'Origin recorded in the manifest: imported from a desktop tool.',
        '資訊清單記載的來源：由桌面工具匯入。',
      ),
      RomImageOrigin.ecuReadback: (
        'Origin recorded in the manifest: read back from an ECU.',
        '資訊清單記載的來源：從 ECU 讀回。',
      ),
      RomImageOrigin.syntheticFixture: (
        'Origin recorded in the manifest: synthetic test data, not from a vehicle.',
        '資訊清單記載的來源：合成的測試資料，並非來自車輛。',
      ),
      RomImageOrigin.editedExport: (
        'Origin recorded in the manifest: an edited export of another image.',
        '資訊清單記載的來源：由另一個映像檔編輯後匯出。',
      ),
    });
  });

  test('romProfileCompatibilityText', () {
    _check(ProfileCompatibility.values, romProfileCompatibilityText, {
      ProfileCompatibility.noProfile: (
        'No profile is chosen, so tables stay view only.',
        '尚未選擇設定檔，因此表格僅供檢視。',
      ),
      ProfileCompatibility.lengthMatchesGeometry: (
        'The file length equals the profile\'s ROM size. Nothing else about the file was checked against the profile.',
        '檔案長度與設定檔的 ROM 大小相同。除此之外，並未以設定檔核對檔案的其他內容。',
      ),
      ProfileCompatibility.lengthMismatch: (
        'The file length differs from the profile\'s ROM size, so tables stay view only.',
        '檔案長度與設定檔的 ROM 大小不同，因此表格僅供檢視。',
      ),
      // Agreement between the manifest and the choice, not an ECU reading.
      ProfileCompatibility.referenceMatches: (
        'The file length equals the profile\'s ROM size, and the manifest names this same profile (ID, revision and hash). That is what the documents state. It does not show which ECU the file came from.',
        '檔案長度與設定檔的 ROM 大小相同，且資訊清單記載的正是此設定檔（ID、版本與雜湊值皆相同）。這只是文件中的記載，無法證明檔案來自哪一顆 ECU。',
      ),
      ProfileCompatibility.referenceMismatch: (
        'The manifest names a different profile (ID, revision or hash) than the one chosen, so tables stay view only.',
        '資訊清單記載的設定檔（ID、版本或雜湊值）與所選的不同，因此表格僅供檢視。',
      ),
    });
  });

  test('romEvidenceTierText', () {
    _check(EvidenceQualificationTier.values, romEvidenceTierText, {
      EvidenceQualificationTier.syntheticFixture: (
        'Evidence behind this profile: a synthetic fixture, with no real ECU behind it.',
        '此設定檔的依據：合成的測試資料，背後沒有真實的 ECU。',
      ),
      EvidenceQualificationTier.needsSource: (
        'Evidence behind this profile: no reviewed source yet.',
        '此設定檔的依據：尚無經審閱的來源。',
      ),
      EvidenceQualificationTier.needsBench: (
        'Evidence behind this profile: a source was reviewed; nothing was checked on a bench.',
        '此設定檔的依據：來源已經審閱，但尚未在測試台上驗證。',
      ),
      EvidenceQualificationTier.benchQualified: (
        'Evidence behind this profile: checked on a bench, not on a vehicle.',
        '此設定檔的依據：已在測試台上驗證，尚未在車輛上驗證。',
      ),
      EvidenceQualificationTier.vehicleQualified: (
        'Evidence behind this profile: checked on a vehicle.',
        '此設定檔的依據：已在車輛上驗證。',
      ),
    });
  });

  test('romEditBlockText', () {
    _check(RomStudioEditBlock.values, romEditBlockText, {
      RomStudioEditBlock.profileRevoked: (
        'This profile has been revoked, so editing is off.',
        '此設定檔已被撤銷，因此無法編輯。',
      ),
      RomStudioEditBlock.profileNotCurrent: (
        'This profile is not a current revision in the bundled set, so editing is off.',
        '此設定檔不是內建設定檔中的現行版本，因此無法編輯。',
      ),
      RomStudioEditBlock.profileDoesNotGrantOfflineEdit: (
        'This profile does not grant offline editing, so editing is off.',
        '此設定檔未授予離線編輯，因此無法編輯。',
      ),
      RomStudioEditBlock.otherEligibilityBlocker: (
        'A rule of this profile blocks editing for a reason this screen does not list, so editing is off.',
        '此設定檔的某項規則因本畫面未列出的原因而禁止編輯，因此無法編輯。',
      ),
    });
  });

  test('romDefinitionFailureText', () {
    _check(DefinitionFailure.values, romDefinitionFailureText, {
      DefinitionFailure.emptySet: (
        'No definition file was given.',
        '沒有提供任何定義檔。',
      ),
      DefinitionFailure.tooManyFiles: (
        'Too many files: one set holds at most 2048.',
        '檔案過多：一組最多 2048 個。',
      ),
      DefinitionFailure.setTooLarge: (
        'The files together are larger than the 256 MiB limit.',
        '所有檔案合計超過 256 MiB 的上限。',
      ),
      DefinitionFailure.invalidFileName: (
        'A file name is not acceptable as a definition name.',
        '有檔案名稱不能作為定義名稱使用。',
      ),
      DefinitionFailure.fileTooLarge: (
        'Too large: a file is over the 16 MiB limit.',
        '檔案過大：有檔案超過 16 MiB 的上限。',
      ),
      DefinitionFailure.fileEmpty: ('A definition file is empty.', '有定義檔是空的。'),
      DefinitionFailure.malformedEncoding: (
        'The text encoding of a file cannot be read.',
        '無法讀取某個檔案的文字編碼。',
      ),
      DefinitionFailure.unsupportedEncoding: (
        'The text encoding of a file cannot be read.',
        '無法讀取某個檔案的文字編碼。',
      ),
      DefinitionFailure.doctypeForbidden: (
        'A file contains a DOCTYPE declaration this app does not accept: it is malformed or declares more than elements and attribute lists. A plain DOCTYPE line is accepted.',
        '有檔案含有本 App 不接受的 DOCTYPE 宣告：格式錯誤，或宣告了元素與屬性清單以外的內容。單純的 DOCTYPE 行可以接受。',
      ),
      DefinitionFailure.entityDeclarationForbidden: (
        'A file declares or uses XML entities other than the standard ones. Such files are refused.',
        '有檔案宣告或使用了標準以外的 XML 實體。這類檔案一律拒絕。',
      ),
      DefinitionFailure.entityReferenceForbidden: (
        'A file declares or uses XML entities other than the standard ones. Such files are refused.',
        '有檔案宣告或使用了標準以外的 XML 實體。這類檔案一律拒絕。',
      ),
      DefinitionFailure.malformedXml: (
        'A file is not well-formed XML.',
        '有檔案不是格式正確的 XML。',
      ),
      DefinitionFailure.duplicateAttribute: (
        'A file is not well-formed XML.',
        '有檔案不是格式正確的 XML。',
      ),
      DefinitionFailure.tooManyElements: (
        'A file exceeds a limit of the XML reader.',
        '有檔案超過 XML 讀取器的限制。',
      ),
      DefinitionFailure.tooDeep: (
        'A file exceeds a limit of the XML reader.',
        '有檔案超過 XML 讀取器的限制。',
      ),
      DefinitionFailure.attributeTooLong: (
        'A file exceeds a limit of the XML reader.',
        '有檔案超過 XML 讀取器的限制。',
      ),
      DefinitionFailure.tooManyAttributes: (
        'A file exceeds a limit of the XML reader.',
        '有檔案超過 XML 讀取器的限制。',
      ),
      DefinitionFailure.textTooLong: (
        'A file exceeds a limit of the XML reader.',
        '有檔案超過 XML 讀取器的限制。',
      ),
      DefinitionFailure.tooManyTables: (
        'A file exceeds a limit of the XML reader.',
        '有檔案超過 XML 讀取器的限制。',
      ),
      DefinitionFailure.unexpectedRoot: (
        'A file is neither a RomRaider nor an EcuFlash definition.',
        '有檔案既不是 RomRaider 定義，也不是 EcuFlash 定義。',
      ),
      DefinitionFailure.mixedFormat: (
        'One inheritance chain mixes RomRaider and EcuFlash definitions.',
        '同一條繼承鏈混用了 RomRaider 與 EcuFlash 定義。',
      ),
      DefinitionFailure.missingXmlId: ('A definition has no ID.', '有定義缺少 ID。'),
      DefinitionFailure.duplicateXmlId: (
        'Two definitions share the same ID.',
        '有兩份定義使用相同的 ID。',
      ),
      DefinitionFailure.invalidNumber: (
        'A definition holds a number or a byte order that cannot be read.',
        '有定義含有無法讀取的數值或位元組順序。',
      ),
      DefinitionFailure.unknownEndian: (
        'A definition holds a number or a byte order that cannot be read.',
        '有定義含有無法讀取的數值或位元組順序。',
      ),
      DefinitionFailure.duplicateScalingName: (
        'A definition names the same scaling or the same base twice.',
        '有定義重複指定了相同的換算或相同的基底。',
      ),
      DefinitionFailure.duplicateBaseReference: (
        'A definition names the same scaling or the same base twice.',
        '有定義重複指定了相同的換算或相同的基底。',
      ),
      DefinitionFailure.pathLikeReference: (
        'A definition refers to another file by a path. Only plain names are accepted.',
        '有定義以路徑參照其他檔案。只接受單純的名稱。',
      ),
      DefinitionFailure.missingBase: (
        'Missing base: a definition inherits from one that is not in the imported files. Import the file that contains it.',
        '缺少基底：有定義繼承自不在已匯入檔案中的定義。請匯入包含該定義的檔案。',
      ),
      DefinitionFailure.inheritanceCycle: (
        'Inheritance cycle: the definitions inherit from each other in a circle.',
        '繼承循環：這些定義互相繼承，形成循環。',
      ),
      DefinitionFailure.inheritanceTooDeep: (
        'The inheritance chain is deeper than 8 levels.',
        '繼承鏈超過 8 層。',
      ),
      DefinitionFailure.unknownDefinition: (
        'The chosen definition is not in the imported files.',
        '所選的定義不在已匯入的檔案中。',
      ),
    });
  });

  test('romDefinitionCompatibilityText', () {
    _check(DefinitionCompatibility.values, romDefinitionCompatibilityText, {
      DefinitionCompatibility.noDefinition: (
        'No definition is chosen, so no table can be listed.',
        '尚未選擇定義，因此無法列出表格。',
      ),
      DefinitionCompatibility.match: (
        'The definition matches this file: the size and the internal ID agree.',
        '定義與此檔案相符：大小與內部 ID 都一致。',
      ),
      DefinitionCompatibility.sizeMismatch: (
        'Size mismatch: the definition is for a file of a different size. Tables are view only.',
        '大小不符：此定義適用於不同大小的檔案。表格僅供檢視。',
      ),
      DefinitionCompatibility.idMismatch: (
        'ID mismatch: the internal ID in this file differs from the definition\'s. Tables are view only.',
        'ID 不符：此檔案的內部 ID 與定義不同。表格僅供檢視。',
      ),
      DefinitionCompatibility.notCheckable: (
        'Not checkable: the definition gives no way to check that it belongs to this file. Tables are view only.',
        '無法核對：此定義沒有提供可用來確認它屬於此檔案的資訊。表格僅供檢視。',
      ),
    });
  });

  test('romTableTierText', () {
    _check(TableAccessTier.values, romTableTierText, {
      TableAccessTier.editable: ('Can be edited', '可編輯'),
      TableAccessTier.viewOnly: ('View only', '僅供檢視'),
      TableAccessTier.unavailable: ('Cannot be shown', '無法顯示'),
    });
  });

  test('romTableAccessReasonText', () {
    _check(TableAccessReason.values, romTableAccessReasonText, {
      TableAccessReason.definitionUnresolved: (
        'The definition leaves out something needed to read this table (address, storage type, size or byte order).',
        '定義缺少讀取此表格所需的資訊（位址、儲存型別、大小或位元組順序）。',
      ),
      TableAccessReason.definitionUnsupported: (
        'The definition uses a feature for this table that this app does not decode.',
        '定義在此表格使用了本 App 無法解碼的功能。',
      ),
      TableAccessReason.definitionInvalid: (
        'The definition of this table contradicts itself or cannot be read.',
        '此表格的定義自相矛盾或無法讀取。',
      ),
      TableAccessReason.footprintOutsideImage: (
        'The table or one of its axes lies outside this file.',
        '此表格或其某個軸位於檔案範圍之外。',
      ),
      TableAccessReason.definitionSizeMismatch: (
        'The definition is for a file of a different size.',
        '此定義適用於不同大小的檔案。',
      ),
      TableAccessReason.definitionIdMismatch: (
        'The internal ID in this file differs from the definition\'s.',
        '此檔案的內部 ID 與定義不同。',
      ),
      TableAccessReason.definitionNotCheckable: (
        'It cannot be checked that the definition belongs to this file.',
        '無法確認此定義是否屬於此檔案。',
      ),
      TableAccessReason.scalingHasNoInverse: (
        'The definition gives no formula for turning a value back into stored data.',
        '定義沒有提供將數值換回儲存資料的公式。',
      ),
      TableAccessReason.scalingInverseInvalid: (
        'The definition\'s reverse formula cannot be read.',
        '定義的反向公式無法讀取。',
      ),
      TableAccessReason.scalingInverseInconsistent: (
        'The definition\'s reverse formula does not undo its forward formula.',
        '定義的反向公式無法還原其正向公式的結果。',
      ),
      TableAccessReason.nothingToEdit: (
        'This entry holds fixed labels, not values stored in the file.',
        '此項目是固定的標籤，而不是儲存在檔案中的數值。',
      ),
      TableAccessReason.noProfile: (
        'No ECU profile is chosen.',
        '尚未選擇 ECU 設定檔。',
      ),
      TableAccessReason.profileGeometryMismatch: (
        'The file length differs from the chosen profile\'s ROM size.',
        '檔案長度與所選設定檔的 ROM 大小不同。',
      ),
      TableAccessReason.profileReferenceMismatch: (
        'The manifest names a different ECU profile (ID, revision or hash) than the one chosen.',
        '資訊清單記載的 ECU 設定檔（ID、版本或雜湊值）與所選的不同。',
      ),
      TableAccessReason.offlineEditDenied: (
        'The chosen profile\'s rules do not allow offline editing.',
        '所選設定檔的規則不允許離線編輯。',
      ),
      TableAccessReason.overlapsProtectedRegion: (
        'The table touches a region the profile marks as protected.',
        '此表格碰到設定檔標示為受保護的區域。',
      ),
      TableAccessReason.overlapsUnreadableRegion: (
        'The table touches a region the profile says cannot be read over OBD.',
        '此表格碰到設定檔標示為無法經由 OBD 讀取的區域。',
      ),
      TableAccessReason.overlapsChecksumRegion: (
        'The table touches the region the profile reserves for the checksum table.',
        '此表格碰到設定檔保留給檢查碼表的區域。',
      ),
      TableAccessReason.overlapsChecksumTable: (
        'The table overlaps the checksum table itself.',
        '此表格與檢查碼表本身重疊。',
      ),
      TableAccessReason.overlapsInternalId: (
        'The table covers the bytes the definition identifies this file by.',
        '此表格涵蓋了定義用來辨識此檔案的位元組。',
      ),
      TableAccessReason.manifestDoesNotMatchImage: (
        'The open manifest does not describe this file. Open the right manifest or remove this one.',
        '已開啟的資訊清單描述的不是此檔案。請開啟正確的資訊清單，或移除目前這份。',
      ),
      TableAccessReason.coverageSyntheticFill: (
        'The manifest says these bytes are fill, not content read from an ECU.',
        '資訊清單記載這些位元組是填充資料，而不是從 ECU 讀出的內容。',
      ),
      TableAccessReason.coverageNotRead: (
        'The manifest says these bytes were not read from the ECU.',
        '資訊清單記載這些位元組並未從 ECU 讀出。',
      ),
    });
  });

  test('romTableViewStatusText', () {
    _check(TableViewStatus.values, romTableViewStatusText, {
      TableViewStatus.ok: (
        'Values shown are those of the working copy, including your edits.',
        '顯示的是工作副本中的數值，包含你的編輯。',
      ),
      TableViewStatus.unknownTable: (
        'This table is not in the chosen definition.',
        '所選的定義中沒有此表格。',
      ),
      TableViewStatus.unavailable: (
        'This table cannot be shown, for the reasons below.',
        '此表格無法顯示，原因如下。',
      ),
    });
  });

  test('romCellEditRejectionText', () {
    _check(CellEditRejection.values, romCellEditRejectionText, {
      CellEditRejection.unknownTable: (
        'This table is not in the chosen definition.',
        '所選的定義中沒有此表格。',
      ),
      CellEditRejection.tableNotEditable: (
        'Nothing was written: this table is view only.',
        '未寫入任何內容：此表格僅供檢視。',
      ),
      CellEditRejection.overlapsNonEditableTable: (
        'Nothing was written: these bytes also belong to a table or axis that may not be edited.',
        '未寫入任何內容：這些位元組也屬於不可編輯的表格或軸。',
      ),
      CellEditRejection.cellOutOfRange: (
        'Nothing was written: that cell is outside the table.',
        '未寫入任何內容：該儲存格不在表格範圍內。',
      ),
      CellEditRejection.nonFinite: (
        'Nothing was written: the value is not a finite number.',
        '未寫入任何內容：該數值不是有限的數字。',
      ),
      CellEditRejection.outOfDeclaredRange: (
        'Nothing was written: the value is outside the range the definition declares for this table.',
        '未寫入任何內容：該數值超出定義為此表格宣告的範圍。',
      ),
      CellEditRejection.outOfStorageRange: (
        'Nothing was written: the value does not fit this table\'s storage type.',
        '未寫入任何內容：該數值超出此表格儲存型別可容納的範圍。',
      ),
      CellEditRejection.inverseFailed: (
        'Nothing was written: the definition\'s reverse formula could not convert this value.',
        '未寫入任何內容：定義的反向公式無法換算此數值。',
      ),
      CellEditRejection.noChange: (
        'Nothing changed: the cell already stores that value.',
        '沒有變更：該儲存格已經儲存這個數值。',
      ),
      CellEditRejection.internalInconsistency: (
        'The edit was discarded: it would have changed bytes outside this table.',
        '已捨棄這次編輯：它會改動此表格以外的位元組。',
      ),
    });
  });

  test('romHistoryOutcomeText', () {
    _check(HistoryStepOutcome.values, romHistoryOutcomeText, {
      HistoryStepOutcome.applied: (
        'The edit history moved one step.',
        '編輯紀錄已移動一步。',
      ),
      HistoryStepOutcome.nothingToStep: (
        'There is no step to take in the edit history.',
        '編輯紀錄中沒有可移動的步驟。',
      ),
      HistoryStepOutcome.internalInconsistency: (
        'The step was discarded: it would have changed bytes outside its table.',
        '已捨棄這個步驟：它會改動所屬表格以外的位元組。',
      ),
    });
  });

  test('romChecksumStateText', () {
    _check(WorkspaceChecksumState.values, romChecksumStateText, {
      WorkspaceChecksumState.unknownLayout: (
        'This app does not know where this ROM\'s checksum table is. Checksums are not checked and are not updated.',
        '本 App 不知道此 ROM 的檢查碼表位於何處。檢查碼不會被檢查，也不會被更新。',
      ),
      WorkspaceChecksumState.tableOutOfBounds: (
        'The stated location of the checksum table lies outside this file.',
        '所指定的檢查碼表位置在此檔案範圍之外。',
      ),
      // Both refuse every export, so both say so.
      WorkspaceChecksumState.layoutUnconfirmed: (
        'The checksum table could not be confirmed for this file, definition and profile. Checksums are not updated, and nothing can be exported.',
        '無法依此檔案、定義與設定檔確認檢查碼表。檢查碼不會被更新，也無法匯出任何內容。',
      ),
      WorkspaceChecksumState.destinationConflict: (
        'A checksum value would be written into bytes that must not change, such as protected, unread or fill bytes, the internal ID or another table. Nothing can be exported.',
        '檢查碼值會被寫入不得變更的位元組，例如受保護、未讀取或填充的位元組、內部 ID 或其他表格。無法匯出任何內容。',
      ),
      WorkspaceChecksumState.reported: (
        'The checksum table of the working copy was read.',
        '已讀取工作副本的檢查碼表。',
      ),
    });
  });

  test('romChecksumVerdictText', () {
    _check(ChecksumTableVerdict.values, romChecksumVerdictText, {
      ChecksumTableVerdict.allActiveEntriesOk: (
        'Every active checksum entry agrees with the bytes it covers. This says nothing about what an ECU accepts.',
        '每個啟用中的檢查碼項目都與其涵蓋的位元組相符。這並不代表 ECU 會接受此檔案。',
      ),
      ChecksumTableVerdict.allDisabled: (
        'Every checksum entry is marked as disabled.',
        '所有檢查碼項目都標示為停用。',
      ),
      ChecksumTableVerdict.hasMismatch: (
        'At least one checksum entry does not agree with the bytes it covers.',
        '至少有一個檢查碼項目與其涵蓋的位元組不符。',
      ),
      ChecksumTableVerdict.hasUncomputableEntry: (
        'At least one checksum entry cannot be computed.',
        '至少有一個檢查碼項目無法計算。',
      ),
    });
  });

  test('romFlashReviewVerdictText', () {
    _check(FlashReviewVerdict.values, romFlashReviewVerdictText, {
      FlashReviewVerdict.eligibleForReview: (
        'This app found nothing that rules the export out of a programming review. The app itself cannot program an ECU.',
        '本 App 沒有發現會讓此匯出檔被排除在燒錄審查之外的項目。本 App 本身無法燒錄 ECU。',
      ),
      FlashReviewVerdict.notEligible: (
        'This export is not eligible for programming review.',
        '此匯出檔不符合燒錄審查的資格。',
      ),
    });
  });

  test('romFlashReviewBlockerText', () {
    _check(FlashReviewBlocker.values, romFlashReviewBlockerText, {
      FlashReviewBlocker.noProfile: (
        'No ECU profile was chosen.',
        '未選擇 ECU 設定檔。',
      ),
      FlashReviewBlocker.profileGeometryMismatch: (
        'The file length differs from the profile\'s ROM size.',
        '檔案長度與設定檔的 ROM 大小不同。',
      ),
      FlashReviewBlocker.profileReferenceMismatch: (
        'The manifest names a different ECU profile (ID, revision or hash) than the one chosen.',
        '資訊清單記載的 ECU 設定檔（ID、版本或雜湊值）與所選的不同。',
      ),
      FlashReviewBlocker.profileReferenceMissing: (
        'The manifest does not name the ECU profile the file is for.',
        '資訊清單沒有記載此檔案適用的 ECU 設定檔。',
      ),
      FlashReviewBlocker.offlineEditDenied: (
        'The chosen profile\'s rules do not allow offline editing.',
        '所選設定檔的規則不允許離線編輯。',
      ),
      FlashReviewBlocker.syntheticProfile: (
        'The chosen profile is a synthetic test profile and describes no real ECU.',
        '所選設定檔是測試用的合成設定檔，並未描述任何真實的 ECU。',
      ),
      FlashReviewBlocker.noDefinition: ('No definition was chosen.', '未選擇定義。'),
      FlashReviewBlocker.definitionSizeMismatch: (
        'The definition is for a file of a different size.',
        '此定義適用於不同大小的檔案。',
      ),
      FlashReviewBlocker.definitionIdMismatch: (
        'The internal ID in this file differs from the definition\'s.',
        '此檔案的內部 ID 與定義不同。',
      ),
      FlashReviewBlocker.definitionNotCheckable: (
        'It cannot be checked that the definition belongs to this file.',
        '無法確認此定義是否屬於此檔案。',
      ),
      FlashReviewBlocker.noManifest: (
        'The file came without a backup manifest, so nothing states where its bytes come from.',
        '此檔案沒有附帶備份資訊清單，因此沒有任何資料說明其位元組的來源。',
      ),
      FlashReviewBlocker.manifestNotValidated: (
        'The manifest does not describe this file.',
        '資訊清單描述的不是此檔案。',
      ),
      // Raised for every validated manifest, even one stating that every
      // byte was read, so it must not say that bytes are missing; and the
      // app has no readback of its own, so it must not suggest one.
      FlashReviewBlocker.provenanceNotDeviceReadback: (
        'This app does not read ROM files from an ECU, so it has not verified any file as an ECU readback. What a manifest states does not count for this.',
        '本 App 不會從 ECU 讀取 ROM 檔案，因此沒有任何檔案經本 App 驗證為從 ECU 讀出的內容。資訊清單的記載不能代替這一點。',
      ),
      // Raised for a reopened file and for a continued export whose first
      // original had no validated manifest, so it names both conditions.
      FlashReviewBlocker.editAncestryUnverified: (
        'This file is an edited export that this app cannot trace back to an original with a matching manifest. Only an export continued in this session can be traced, and only if its original was opened with its manifest.',
        '此檔案是編輯後的匯出檔，本 App 無法將它追溯到附有相符資訊清單的原始檔案。只有在這次使用期間接續編輯的匯出檔才能追溯，且其原始檔案須與其資訊清單一起開啟。',
      ),
      FlashReviewBlocker.noChecksumLayout: (
        'This app does not know where the checksum table is, so checksums were not updated.',
        '本 App 不知道檢查碼表位於何處，因此檢查碼未更新。',
      ),
      FlashReviewBlocker.checksumEntriesNotAllOk: (
        'Not every checksum entry is consistent after recomputing.',
        '重新計算後，並非每個檢查碼項目都一致。',
      ),
      FlashReviewBlocker.unattributedBytes: (
        'Some changed bytes belong to no table.',
        '部分已變更的位元組不屬於任何表格。',
      ),
      FlashReviewBlocker.changedTableNotEditable: (
        'An edit also changed a table that shares its bytes and is not editable.',
        '某次編輯同時改動了與其共用位元組、且不可編輯的表格。',
      ),
    });
  });

  test('romExportRefusalText', () {
    _check(RomExportRefusal.values, romExportRefusalText, {
      RomExportRefusal.unattributedChanges: (
        'Nothing was exported: the working copy differs from the opened file outside any table.',
        '未匯出任何內容：工作副本在所有表格以外的位置與已開啟的檔案不同。',
      ),
      RomExportRefusal.checksumLayoutUnconfirmed: (
        'Nothing was exported: the definition and profile do not confirm where the checksum table is, how many entries it has or how it is computed.',
        '未匯出任何內容：定義與設定檔無法確認檢查碼表的位置、項目數量或計算方式。',
      ),
      RomExportRefusal.checksumDestinationConflict: (
        'Nothing was exported: a checksum value would be written into bytes that must not change.',
        '未匯出任何內容：檢查碼值會被寫入不得變更的位元組。',
      ),
      RomExportRefusal.exportIdentificationMismatch: (
        'Nothing was exported: the edited file would no longer match its definition\'s internal ID.',
        '未匯出任何內容：編輯後的檔案將不再符合其定義的內部 ID。',
      ),
      RomExportRefusal.checksumTableOutOfBounds: (
        'Nothing was exported: the checksum table location lies outside the file.',
        '未匯出任何內容：檢查碼表的位置在檔案範圍之外。',
      ),
      RomExportRefusal.checksumEntryNotComputable: (
        'Nothing was exported: a checksum entry cannot be recomputed.',
        '未匯出任何內容：有檢查碼項目無法重新計算。',
      ),
      RomExportRefusal.manifestRejected: (
        'Nothing was exported: the manifest for the export could not be built.',
        '未匯出任何內容：無法建立匯出檔的資訊清單。',
      ),
      RomExportRefusal.coverageContradicted: (
        'Nothing was exported: a recomputed checksum would be written into bytes the manifest declares as fill.',
        '未匯出任何內容：重新計算的檢查碼會被寫入資訊清單宣告為填充的位元組。',
      ),
    });
  });

  test('romSaveFailureText', () {
    _check(RomStudioSaveFailure.values, romSaveFailureText, {
      RomStudioSaveFailure.targetIsSource: (
        'Nothing was written: the target would be the opened file itself.',
        '未寫入任何內容：目標位置就是已開啟的檔案本身。',
      ),
      RomStudioSaveFailure.artifactBusy: (
        'Nothing was written: another recording, export or share is in progress. Try again when it has finished.',
        '未寫入任何內容：有其他錄製、匯出或分享正在進行。請等它完成後再試。',
      ),
      RomStudioSaveFailure.storageFailure: (
        'The export files could not be written. Nothing was kept.',
        '無法寫入匯出檔，未保留任何內容。',
      ),
      RomStudioSaveFailure.stale: (
        'Nothing was written: the edits changed after the summary was shown. '
            'Review the changes and export again.',
        '未寫入任何內容：顯示摘要後編輯內容已有變動。請檢視變更後再匯出一次。',
      ),
      RomStudioSaveFailure.accessWithdrawn: (
        'Nothing was kept: ECU Studio was switched off while the export was '
            'being written.',
        '未保留任何內容：寫入匯出檔案時，ECU 工作室已被關閉。',
      ),
    });
  });

  test('romCompareVerdictText', () {
    _check(RomCompareVerdict.values, romCompareVerdictText, {
      RomCompareVerdict.identical: (
        'Identical: the two files have the same bytes.',
        '完全相同：兩個檔案的位元組一致。',
      ),
      RomCompareVerdict.different: (
        'Different: the two files do not have the same bytes.',
        '不同：兩個檔案的位元組不一致。',
      ),
      RomCompareVerdict.notComparable: (
        'Not comparable: the two files cannot be compared byte by byte.',
        '無法比較：這兩個檔案無法逐位元組比較。',
      ),
    });
  });

  test('romNotComparableReasonText', () {
    _check(RomNotComparableReason.values, romNotComparableReasonText, {
      RomNotComparableReason.lengthMismatch: (
        'The two files have different lengths.',
        '兩個檔案的長度不同。',
      ),
      RomNotComparableReason.nothingToCompare: (
        'There is no byte to compare.',
        '沒有可比較的位元組。',
      ),
    });
  });
}
