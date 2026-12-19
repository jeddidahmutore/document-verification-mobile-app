/// A document fingerprint anchored on the ledger.
class DocumentRecord {
  DocumentRecord({
    required this.hash,
    required this.docType,
    required this.title,
    required this.holder,
    required this.issuerName,
    required this.issuerAddress,
    required this.issuedAt,
    required this.txHash,
    this.revokedAt,
  });

  final String hash;
  final String docType;
  final String title;
  final String holder;
  final String issuerName;
  final String issuerAddress;
  final DateTime issuedAt;
  final String txHash;
  DateTime? revokedAt;

  bool get revoked => revokedAt != null;
}

enum VerifyStatus { valid, revoked, notFound }

/// The answer to "is this document genuine?".
class VerifyResult {
  const VerifyResult({
    required this.status,
    required this.hash,
    this.issuerName,
    this.issuerAddress,
    this.docType,
    this.issuedAt,
    this.revokedAt,
  });

  final VerifyStatus status;
  final String hash;
  final String? issuerName;
  final String? issuerAddress;
  final String? docType;
  final DateTime? issuedAt;
  final DateTime? revokedAt;
}

class LedgerStats {
  const LedgerStats({required this.issued, required this.revoked, required this.issuers, required this.verifications});

  final int issued;
  final int revoked;
  final int issuers;
  final int verifications;
}
