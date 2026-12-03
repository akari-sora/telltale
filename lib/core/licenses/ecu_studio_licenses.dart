/// Packaged attribution and licence surface for ECU Studio's adapted sources.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const ecuStudioLicenseAssets = <String>[
  'THIRD_PARTY_NOTICES_ECU_STUDIO.md',
  'assets/licenses/GPL-3.0.txt',
];

bool _registered = false;

Future<String> loadEcuStudioLicenseText({AssetBundle? bundle}) async {
  final source = bundle ?? rootBundle;
  final sections = <String>[];
  for (final asset in ecuStudioLicenseAssets) {
    sections.add(await source.loadString(asset));
  }
  return sections.join(
    '\n\n============================================================\n\n',
  );
}

/// Registers the ECU Studio notices with Flutter's standard licence page.
///
/// Idempotent, like the powertrain battery registration, so tests and hot
/// reload cannot add the entry twice. Assets are read only when the licence
/// page is opened.
void registerEcuStudioLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Telltale ECU Studio sources',
    ], await loadEcuStudioLicenseText());
  });
}
