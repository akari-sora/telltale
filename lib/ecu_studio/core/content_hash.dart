library;

import 'package:crypto/crypto.dart' as crypto;

/// SHA-256 of [bytes] as 64 lowercase hex characters.
///
/// ROM images, definitions and profiles are identified by this digest. It is
/// an integrity check against accidental change. It is not a signature and
/// proves nothing about who produced the bytes.
String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

final RegExp _sha256Pattern = RegExp(r'^[0-9a-f]{64}$');

/// Whether [value] is a canonical lowercase SHA-256 hex digest.
bool isSha256Hex(String? value) =>
    value != null && _sha256Pattern.hasMatch(value);
