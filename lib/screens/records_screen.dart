import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../models/document_record.dart';
import '../services/hashing.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key, required this.state});
  final AppState state;

  Future<void> _revoke(BuildContext context, DocumentRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Revoke this document?'),
        content: Text('"${r.title}" will show as revoked to everyone who verifies it. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.revoked, minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await state.ledger.revoke(r.hash);
      state.changed();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'.replaceFirst('Bad state: ', ''))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy');
    return FutureBuilder<List<DocumentRecord>>(
      future: state.ledger.records(),
      builder: (context, snap) {
        final items = snap.data ?? [];
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (items.isEmpty) return const Center(child: Text('No documents anchored yet.'));
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final r = items[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                    _Status(revoked: r.revoked),
                  ]),
                  const SizedBox(height: 6),
                  InfoRow('Type', r.docType),
                  InfoRow('Holder', r.holder),
                  InfoRow('Issuer', r.issuerName),
                  InfoRow('Anchored', fmt.format(r.issuedAt)),
                  InfoRow('Fingerprint', shortHash(r.hash), mono: true),
                  if (!r.revoked)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _revoke(context, r),
                        icon: const Icon(Icons.block_rounded, color: AppColors.revoked, size: 18),
                        label: const Text('Revoke', style: TextStyle(color: AppColors.revoked)),
                      ),
                    ),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.revoked});
  final bool revoked;

  @override
  Widget build(BuildContext context) {
    final color = revoked ? AppColors.revoked : AppColors.valid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(revoked ? 'Revoked' : 'Active', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}
