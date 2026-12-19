import 'package:flutter/foundation.dart';

import 'services/demo_ledger.dart';
import 'services/ethereum_ledger.dart';
import 'services/ledger.dart';

/// Holds the active ledger and lets screens refresh when it changes.
class AppState extends ChangeNotifier {
  AppState({DocumentLedger? ledger}) : _ledger = ledger ?? DemoLedger();

  DocumentLedger _ledger;
  DocumentLedger get ledger => _ledger;

  void useDemo() {
    _ledger = DemoLedger();
    notifyListeners();
  }

  void useEthereum({required String rpcUrl, required String contract, String? privateKey, String issuer = 'Issuer'}) {
    _ledger = EthereumLedger(rpcUrl: rpcUrl, contractAddress: contract, issuerPrivateKey: privateKey, issuerLabel: issuer);
    notifyListeners();
  }

  /// Called after issuing or revoking so lists and counters refresh.
  void changed() => notifyListeners();
}
