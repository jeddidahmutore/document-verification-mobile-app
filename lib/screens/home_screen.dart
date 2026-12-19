import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../models/document_record.dart';
import '../services/hashing.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state, required this.onNavigate});

  final AppState state;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final ledger = state.ledger;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.navy, Color(0xFF15406E)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.shield_rounded, color: AppColors.teal, size: 28),
            SizedBox(width: 8),
            Text('VeriDoc', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          const Text('Check any certificate, transcript or licence in seconds, without calling the issuer.',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('home-verify'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            onPressed: () => onNavigate(1),
            icon: const Icon(Icons.document_scanner_rounded),
            label: const Text('Verify a document'),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      NetworkChip(name: ledger.networkName, live: ledger.isLive),
      FutureBuilder<LedgerStats>(
        future: ledger.stats(),
        builder: (context, snap) {
          final s = snap.data;
          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.1,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: const EdgeInsets.only(top: 8),
            children: [
              StatCard(label: 'Documents anchored', value: '${s?.issued ?? '...'}', icon: Icons.description_rounded, color: AppColors.navy),
              StatCard(label: 'Verifications', value: '${s?.verifications ?? '...'}', icon: Icons.fact_check_rounded, color: AppColors.teal),
              StatCard(label: 'Issuers', value: '${s?.issuers ?? '...'}', icon: Icons.account_balance_rounded, color: AppColors.valid),
              StatCard(label: 'Revoked', value: '${s?.revoked ?? '...'}', icon: Icons.block_rounded, color: AppColors.revoked),
            ],
          );
        },
      ),
      const SectionTitle('How it works'),
      const _Step(n: 1, title: 'Issuer anchors a fingerprint', text: 'The institution hashes the document with SHA-256 and stores only that fingerprint on Ethereum.'),
      const _Step(n: 2, title: 'Holder shares the file', text: 'The graduate sends the PDF to an employer or university as usual.'),
      const _Step(n: 3, title: 'Anyone verifies it', text: 'VeriDoc hashes the file on the device and checks the fingerprint against the smart contract.'),
      const SectionTitle('Recently anchored'),
      FutureBuilder<List<DocumentRecord>>(
        future: ledger.records(),
        builder: (context, snap) {
          final items = (snap.data ?? []).take(3).toList();
          if (items.isEmpty) return const Text('Nothing anchored in this session yet.');
          return Column(children: [
            for (final r in items)
              Card(
                child: ListTile(
                  leading: Icon(r.revoked ? Icons.gpp_bad_rounded : Icons.verified_rounded,
                      color: r.revoked ? AppColors.revoked : AppColors.valid),
                  title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${r.issuerName} · ${DateFormat('d MMM yyyy').format(r.issuedAt)}'),
                  trailing: Text(shortHash(r.hash).substring(0, 10), style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                ),
              ),
          ]);
        },
      ),
    ]);
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.text});
  final int n;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: CircleAvatar(backgroundColor: AppColors.teal, foregroundColor: Colors.white, child: Text('$n')),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(text),
        ),
      );
}
