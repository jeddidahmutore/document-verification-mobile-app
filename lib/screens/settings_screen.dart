import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _rpc = TextEditingController(text: 'https://ethereum-sepolia-rpc.publicnode.com');
  final _contract = TextEditingController();
  final _key = TextEditingController();
  final _issuer = TextEditingController(text: 'ZCAS University');
  late bool _live = widget.state.ledger.isLive;

  void _apply() {
    if (!_live) {
      widget.state.useDemo();
    } else {
      if (!RegExp(r'^0x[0-9a-fA-F]{40}$').hasMatch(_contract.text.trim())) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter the deployed contract address.')));
        return;
      }
      widget.state.useEthereum(
        rpcUrl: _rpc.text.trim(),
        contract: _contract.text.trim(),
        privateKey: _key.text.trim(),
        issuer: _issuer.text.trim(),
      );
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Using ${widget.state.ledger.networkName}')));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      const SectionTitle('Network'),
      Card(
        child: Column(children: [
          RadioListTile<bool>(
            value: false,
            groupValue: _live,
            onChanged: (v) => setState(() => _live = v!),
            title: const Text('Demo ledger'),
            subtitle: const Text('Works offline with sample records. Best for trying the app.'),
          ),
          RadioListTile<bool>(
            value: true,
            groupValue: _live,
            onChanged: (v) => setState(() => _live = v!),
            title: const Text('Ethereum Sepolia testnet'),
            subtitle: const Text('Reads and writes the deployed DocumentRegistry contract.'),
          ),
        ]),
      ),
      if (_live) ...[
        const SectionTitle('Contract'),
        TextField(controller: _rpc, decoration: const InputDecoration(labelText: 'RPC URL')),
        const SizedBox(height: 12),
        TextField(controller: _contract, decoration: const InputDecoration(labelText: 'Contract address (0x...)')),
        const SectionTitle('Issuer (optional)'),
        TextField(controller: _issuer, decoration: const InputDecoration(labelText: 'Institution name')),
        const SizedBox(height: 12),
        TextField(
          controller: _key,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Issuer private key, only needed to issue or revoke'),
        ),
        const SizedBox(height: 6),
        Text('Use a test wallet only. The key stays in memory on this device.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
      const SizedBox(height: 20),
      FilledButton(onPressed: _apply, child: const Text('Save network')),
      const SectionTitle('About'),
      const Card(
        child: ListTile(
          leading: Icon(Icons.shield_rounded, color: AppColors.teal),
          title: Text('VeriDoc 1.0'),
          subtitle: Text('Smart contract: blockchain/contracts/DocumentRegistry.sol'),
        ),
      ),
    ]);
  }
}
