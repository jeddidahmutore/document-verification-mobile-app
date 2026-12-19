import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/document_record.dart';
import '../services/hashing.dart';
import '../theme.dart';
import 'common.dart';

class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.result});
  final VerifyResult result;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy, HH:mm');
    final (color, icon, title, subtitle) = switch (result.status) {
      VerifyStatus.valid => (AppColors.valid, Icons.verified_rounded, 'Authentic document',
          'This file matches a record anchored by the issuer and has not been revoked.'),
      VerifyStatus.revoked => (AppColors.revoked, Icons.gpp_bad_rounded, 'Revoked by issuer',
          'The issuer anchored this document but has since withdrawn it. Do not accept it.'),
      VerifyStatus.notFound => (AppColors.unknown, Icons.help_rounded, 'No record found',
          'No issuer has anchored this exact file. It may be altered, forged or never issued.'),
    };

    return Card(
      key: const Key('result-card'),
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 13)),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Column(children: [
            if (result.issuerName != null) InfoRow('Issuer', result.issuerName!),
            if (result.docType != null) InfoRow('Document type', result.docType!),
            if (result.issuedAt != null) InfoRow('Anchored on', date.format(result.issuedAt!)),
            if (result.revokedAt != null) InfoRow('Revoked on', date.format(result.revokedAt!)),
            if (result.issuerAddress != null) InfoRow('Issuer wallet', shortHash(result.issuerAddress!.substring(2)), mono: true),
            InfoRow('Fingerprint', shortHash(result.hash), mono: true),
          ]),
        ),
      ]),
    );
  }
}
