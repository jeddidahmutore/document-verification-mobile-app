import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../models/document_record.dart';
import 'ledger.dart';

/// In memory ledger that behaves like the smart contract, seeded with sample
/// records so the app can be explored without a wallet or test ETH.
class DemoLedger implements DocumentLedger {
  DemoLedger({this.latency = const Duration(milliseconds: 600)}) {
    _seed();
  }

  final Duration latency;
  final Map<String, DocumentRecord> _records = {};
  int _verifications = 0;
  final _rand = Random(42);

  static const issuerAddress = '0x7a3B9c41D2e5F8a0b6C1d4E7f9A2b5C8d1E4f7A0';

  /// Fingerprints of the bundled sample documents, used by the "try a sample" buttons.
  static final sampleValid = _h('ZCAS University | BSc Software Engineering | Merit | 2026');
  static final sampleRevoked = _h('TelOne Centre for Learning | Diploma | withdrawn 2025');
  static final sampleUnknown = _h('A forged certificate that was never issued');

  static String _h(String s) => sha256.convert(utf8.encode(s)).toString();

  @override
  String get networkName => 'Demo ledger (offline)';

  @override
  String get issuerName => 'ZCAS University';

  @override
  bool get isLive => false;

  String _tx() => '0x${List.generate(64, (_) => _rand.nextInt(16).toRadixString(16)).join()}';

  void _seed() {
    final now = DateTime(2026, 12, 18, 10, 30);
    final samples = [
      (sampleValid, 'Degree certificate', 'BSc Software Engineering', 'J. M. Jephtah', 'ZCAS University', 92),
      (_h('ZCAS transcript 2024 2026'), 'Academic transcript', 'BSc Software Engineering transcript', 'J. M. Jephtah', 'ZCAS University', 92),
      (sampleRevoked, 'Diploma', 'Diploma in Software Engineering', 'T. Moyo', 'TelOne Centre for Learning', 400),
      (_h('Class 2 licence 0041'), 'Driver licence', 'Class 2 driving licence', 'R. Chikore', 'Vehicle Inspection Department', 30),
      (_h('Council stand allocation 117'), 'Title deed', 'Stand allocation letter 117', 'S. Ncube', 'Mutare City Council', 12),
    ];
    for (final s in samples) {
      _records[s.$1] = DocumentRecord(
        hash: s.$1,
        docType: s.$2,
        title: s.$3,
        holder: s.$4,
        issuerName: s.$5,
        issuerAddress: issuerAddress,
        issuedAt: now.subtract(Duration(days: s.$6)),
        txHash: _tx(),
      );
    }
    _records[sampleRevoked]!.revokedAt = now.subtract(const Duration(days: 40));
    _verifications = 128;
  }

  @override
  Future<VerifyResult> verify(String hash) async {
    await Future.delayed(latency);
    _verifications++;
    final r = _records[hash];
    if (r == null) return VerifyResult(status: VerifyStatus.notFound, hash: hash);
    return VerifyResult(
      status: r.revoked ? VerifyStatus.revoked : VerifyStatus.valid,
      hash: hash,
      issuerName: r.issuerName,
      issuerAddress: r.issuerAddress,
      docType: r.docType,
      issuedAt: r.issuedAt,
      revokedAt: r.revokedAt,
    );
  }

  @override
  Future<DocumentRecord> issue({
    required String hash,
    required String docType,
    required String title,
    required String holder,
  }) async {
    await Future.delayed(latency);
    if (_records.containsKey(hash)) {
      throw StateError('This document was already issued.');
    }
    final record = DocumentRecord(
      hash: hash,
      docType: docType,
      title: title,
      holder: holder,
      issuerName: issuerName,
      issuerAddress: issuerAddress,
      issuedAt: DateTime.now(),
      txHash: _tx(),
    );
    _records[hash] = record;
    return record;
  }

  @override
  Future<void> revoke(String hash) async {
    await Future.delayed(latency);
    final r = _records[hash];
    if (r == null) throw StateError('Unknown document.');
    if (r.revoked) throw StateError('Already revoked.');
    r.revokedAt = DateTime.now();
  }

  @override
  Future<List<DocumentRecord>> records() async {
    final list = _records.values.toList()..sort((a, b) => b.issuedAt.compareTo(a.issuedAt));
    return list;
  }

  @override
  Future<LedgerStats> stats() async => LedgerStats(
        issued: _records.length,
        revoked: _records.values.where((r) => r.revoked).length,
        issuers: _records.values.map((r) => r.issuerName).toSet().length,
        verifications: _verifications,
      );
}
