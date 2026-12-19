import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/document_record.dart';
import '../services/hashing.dart';
import '../theme.dart';
import '../widgets/common.dart';

const documentTypes = ['Degree certificate', 'Diploma', 'Academic transcript', 'Driver licence', 'Title deed', 'Employment letter'];

class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key, required this.state});
  final AppState state;

  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _holder = TextEditingController();
  String _docType = documentTypes.first;
  String? _hash;
  String? _fileName;
  bool _busy = false;
  DocumentRecord? _issued;
  String? _error;

  Future<void> _pick() async {
    final picked = await FilePicker.platform.pickFiles(withData: true);
    final file = picked?.files.single;
    if (file?.bytes == null) return;
    setState(() {
      _fileName = file!.name;
      _hash = fingerprint(file.bytes!);
      _issued = null;
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _hash == null) {
      setState(() => _error = _hash == null ? 'Choose the document file first.' : null);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final record = await widget.state.ledger.issue(
        hash: _hash!,
        docType: _docType,
        title: _title.text.trim(),
        holder: _holder.text.trim(),
      );
      widget.state.changed();
      setState(() => _issued = record);
    } catch (e) {
      setState(() => _error = '$e'.replaceFirst('Bad state: ', ''));
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Card(
          color: AppColors.navy,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.account_balance_rounded, color: AppColors.teal),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Issuing as ${widget.state.ledger.issuerName}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
        const SectionTitle('1. Document'),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.attach_file_rounded),
          label: Text(_fileName ?? 'Choose the signed PDF'),
        ),
        if (_hash != null) Padding(padding: const EdgeInsets.only(top: 8), child: InfoRow('Fingerprint', shortHash(_hash!), mono: true)),
        const SectionTitle('2. Details'),
        DropdownButtonFormField<String>(
          value: _docType,
          decoration: const InputDecoration(labelText: 'Document type'),
          items: [for (final t in documentTypes) DropdownMenuItem(value: t, child: Text(t))],
          onChanged: (v) => setState(() => _docType = v!),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Title, for example BSc Software Engineering'),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _holder,
          decoration: const InputDecoration(labelText: 'Holder name (kept off chain)'),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the holder' : null,
        ),
        const SizedBox(height: 8),
        Text('Only the fingerprint and document type are written to the blockchain. Names stay with the issuer.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.lock_rounded),
          label: Text(_busy ? 'Anchoring...' : 'Anchor on blockchain'),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: AppColors.revoked))),
        if (_issued != null)
          Card(
            margin: const EdgeInsets.only(top: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.check_circle_rounded, color: AppColors.valid),
                  SizedBox(width: 8),
                  Text('Anchored', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.valid, fontSize: 16)),
                ]),
                const SizedBox(height: 8),
                InfoRow('Document', _issued!.title),
                InfoRow('Transaction', shortHash(_issued!.txHash.substring(2)), mono: true),
              ]),
            ),
          ),
      ]),
    );
  }
}
