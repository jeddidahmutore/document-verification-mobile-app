import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/document_record.dart';
import '../services/demo_ledger.dart';
import '../services/hashing.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/result_card.dart';

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key, required this.state, this.autoSample});

  final AppState state;

  /// Used for demos and screenshots: verify a bundled sample on open.
  final String? autoSample;

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _hashController = TextEditingController();
  VerifyResult? _result;
  String? _fileName;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final sample = switch (widget.autoSample) {
      'valid' => DemoLedger.sampleValid,
      'revoked' => DemoLedger.sampleRevoked,
      'unknown' => DemoLedger.sampleUnknown,
      _ => null,
    };
    if (sample != null) {
      _fileName = 'sample_${widget.autoSample}.pdf';
      WidgetsBinding.instance.addPostFrameCallback((_) => _check(sample));
    }
  }

  Future<void> _check(String hash) async {
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final r = await widget.state.ledger.verify(hash);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not reach the ledger: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFile() async {
    final picked = await FilePicker.platform.pickFiles(withData: true);
    final file = picked?.files.single;
    if (file?.bytes == null) return;
    setState(() => _fileName = file!.name);
    await _check(fingerprint(file!.bytes!));
  }

  void _checkPastedHash() {
    final h = normaliseHash(_hashController.text);
    if (h == null) {
      setState(() => _error = 'A fingerprint is 64 hexadecimal characters.');
      return;
    }
    _fileName = null;
    _check(h);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Card(
        child: InkWell(
          key: const Key('pick-file'),
          borderRadius: BorderRadius.circular(16),
          onTap: _busy ? null : _pickFile,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Column(children: [
              const Icon(Icons.upload_file_rounded, size: 46, color: AppColors.teal),
              const SizedBox(height: 10),
              Text(_fileName ?? 'Choose a PDF or image to verify',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('The file is hashed on your device and never uploaded.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _hashController,
        decoration: InputDecoration(
          labelText: 'Or paste a SHA-256 fingerprint',
          suffixIcon: IconButton(icon: const Icon(Icons.search_rounded), onPressed: _busy ? null : _checkPastedHash),
        ),
        onSubmitted: (_) => _checkPastedHash(),
      ),
      const SizedBox(height: 16),
      if (_busy) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.revoked)),
      if (_result != null) ResultCard(result: _result!),
      if (!widget.state.ledger.isLive) ...[
        const SectionTitle('Try a sample document'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ActionChip(label: const Text('Genuine degree'), onPressed: () => _check(DemoLedger.sampleValid)),
          ActionChip(label: const Text('Revoked diploma'), onPressed: () => _check(DemoLedger.sampleRevoked)),
          ActionChip(label: const Text('Forged certificate'), onPressed: () => _check(DemoLedger.sampleUnknown)),
        ]),
      ],
    ]);
  }
}
