import 'dart:typed_data';

import '../models/document_record.dart';

/// Where fingerprints are stored. [DemoLedger] keeps them in memory so the app
/// runs anywhere; [EthereumLedger] talks to the deployed smart contract.
abstract class DocumentLedger {
  String get networkName;
  String get issuerName;
  bool get isLive;

  Future<VerifyResult> verify(String hash);
  Future<DocumentRecord> issue({
    required String hash,
    required String docType,
    required String title,
    required String holder,
  });
  Future<void> revoke(String hash);
  Future<List<DocumentRecord>> records();
  Future<LedgerStats> stats();
}

Uint8List hexToBytes32(String hex) {
  final out = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}
