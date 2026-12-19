import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// SHA-256 fingerprint of a file, as 64 lowercase hex characters.
///
/// Any change to the file, even one character in a PDF, gives a different
/// fingerprint, so a match proves the file is exactly the one the issuer
/// anchored. The file itself never leaves the device.
String fingerprint(Uint8List bytes) => sha256.convert(bytes).toString();

/// Accepts a hash with or without the 0x prefix and returns 64 hex characters,
/// or null if the text is not a valid SHA-256 hash.
String? normaliseHash(String input) {
  final h = input.trim().toLowerCase().replaceFirst(RegExp(r'^0x'), '');
  return RegExp(r'^[0-9a-f]{64}$').hasMatch(h) ? h : null;
}

String shortHash(String hash) =>
    hash.length <= 16 ? hash : '0x${hash.substring(0, 8)}...${hash.substring(hash.length - 6)}';
