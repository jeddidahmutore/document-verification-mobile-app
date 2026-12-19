import 'package:http/http.dart' as http;
import 'package:web3dart/web3dart.dart';

import '../models/document_record.dart';
import 'ledger.dart';
import 'registry_abi.dart';

/// Talks to the deployed DocumentRegistry contract over JSON-RPC.
///
/// Verifying is a free read only call. Issuing and revoking send signed
/// transactions, so they need the issuer's private key, which stays on the
/// device and is never logged.
class EthereumLedger implements DocumentLedger {
  EthereumLedger({
    required this.rpcUrl,
    required String contractAddress,
    this.chainId = 11155111, // Sepolia
    String? issuerPrivateKey,
    this.issuerLabel = 'Issuer',
  })  : _client = Web3Client(rpcUrl, http.Client()),
        _contract = DeployedContract(
          ContractAbi.fromJson(documentRegistryAbi, 'DocumentRegistry'),
          EthereumAddress.fromHex(contractAddress),
        ),
        _credentials = issuerPrivateKey == null || issuerPrivateKey.isEmpty
            ? null
            : EthPrivateKey.fromHex(issuerPrivateKey);

  final String rpcUrl;
  final int chainId;
  final String issuerLabel;
  final Web3Client _client;
  final DeployedContract _contract;
  final EthPrivateKey? _credentials;
  final List<DocumentRecord> _session = [];
  int _verifications = 0;

  @override
  String get networkName => chainId == 11155111 ? 'Ethereum Sepolia' : 'Chain $chainId';

  @override
  String get issuerName => issuerLabel;

  @override
  bool get isLive => true;

  DateTime _time(BigInt seconds) => DateTime.fromMillisecondsSinceEpoch(seconds.toInt() * 1000);

  @override
  Future<VerifyResult> verify(String hash) async {
    _verifications++;
    final out = await _client.call(
      contract: _contract,
      function: _contract.function('verify'),
      params: [hexToBytes32(hash)],
    );
    final exists = out[0] as bool;
    if (!exists) return VerifyResult(status: VerifyStatus.notFound, hash: hash);
    final revoked = out[1] as bool;
    return VerifyResult(
      status: revoked ? VerifyStatus.revoked : VerifyStatus.valid,
      hash: hash,
      issuerAddress: (out[2] as EthereumAddress).hex,
      issuerName: out[3] as String,
      issuedAt: _time(out[4] as BigInt),
      revokedAt: revoked ? _time(out[5] as BigInt) : null,
      docType: out[6] as String,
    );
  }

  EthPrivateKey get _signer {
    final c = _credentials;
    if (c == null) throw StateError('Add an issuer private key in Settings to issue or revoke.');
    return c;
  }

  @override
  Future<DocumentRecord> issue({
    required String hash,
    required String docType,
    required String title,
    required String holder,
  }) async {
    final tx = await _client.sendTransaction(
      _signer,
      Transaction.callContract(
        contract: _contract,
        function: _contract.function('issue'),
        parameters: [hexToBytes32(hash), docType],
      ),
      chainId: chainId,
    );
    final record = DocumentRecord(
      hash: hash,
      docType: docType,
      title: title,
      holder: holder,
      issuerName: issuerLabel,
      issuerAddress: _signer.address.hex,
      issuedAt: DateTime.now(),
      txHash: tx,
    );
    _session.insert(0, record);
    return record;
  }

  @override
  Future<void> revoke(String hash) async {
    await _client.sendTransaction(
      _signer,
      Transaction.callContract(
        contract: _contract,
        function: _contract.function('revoke'),
        parameters: [hexToBytes32(hash)],
      ),
      chainId: chainId,
    );
    for (final r in _session.where((r) => r.hash == hash)) {
      r.revokedAt = DateTime.now();
    }
  }

  @override
  Future<List<DocumentRecord>> records() async => List.unmodifiable(_session);

  @override
  Future<LedgerStats> stats() async {
    final total = await _client.call(contract: _contract, function: _contract.function('totalIssued'), params: []);
    return LedgerStats(
      issued: (total.first as BigInt).toInt(),
      revoked: _session.where((r) => r.revoked).length,
      issuers: 1,
      verifications: _verifications,
    );
  }
}
