import 'dart:convert';
import 'dart:typed_data';

import 'package:documentverification/main.dart';
import 'package:documentverification/models/document_record.dart';
import 'package:documentverification/services/demo_ledger.dart';
import 'package:documentverification/services/hashing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hashing', () {
    test('fingerprint is the SHA-256 hex digest', () {
      final bytes = Uint8List.fromList(utf8.encode('abc'));
      expect(fingerprint(bytes), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    });

    test('normaliseHash accepts 0x and rejects bad input', () {
      final h = 'A' * 64;
      expect(normaliseHash('0x$h'), 'a' * 64);
      expect(normaliseHash('xyz'), isNull);
    });
  });

  group('DemoLedger', () {
    test('verifies samples with the right status', () async {
      final ledger = DemoLedger(latency: Duration.zero);
      expect((await ledger.verify(DemoLedger.sampleValid)).status, VerifyStatus.valid);
      expect((await ledger.verify(DemoLedger.sampleRevoked)).status, VerifyStatus.revoked);
      expect((await ledger.verify(DemoLedger.sampleUnknown)).status, VerifyStatus.notFound);
    });

    test('issue, then revoke, then reject a second issue', () async {
      final ledger = DemoLedger(latency: Duration.zero);
      final hash = fingerprint(Uint8List.fromList(utf8.encode('new certificate')));
      await ledger.issue(hash: hash, docType: 'Diploma', title: 'Test', holder: 'A');
      expect((await ledger.verify(hash)).status, VerifyStatus.valid);
      await ledger.revoke(hash);
      expect((await ledger.verify(hash)).status, VerifyStatus.revoked);
      expect(() => ledger.issue(hash: hash, docType: 'Diploma', title: 'Again', holder: 'A'), throwsStateError);
    });
  });

  testWidgets('home shows the verify call to action and navigates', (tester) async {
    await tester.pumpWidget(VeriDocApp(ledger: DemoLedger(latency: Duration.zero)));
    await tester.pumpAndSettle();
    expect(find.text('Verify a document'), findsWidgets);
    await tester.tap(find.byKey(const Key('home-verify')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a PDF or image to verify'), findsOneWidget);
  });

  testWidgets('a sample genuine degree verifies as authentic', (tester) async {
    await tester.pumpWidget(VeriDocApp(ledger: DemoLedger(latency: Duration.zero)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verify').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Genuine degree'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Genuine degree'));
    await tester.pumpAndSettle();
    expect(find.text('Authentic document'), findsOneWidget);
    expect(find.text('ZCAS University'), findsOneWidget);
  });
}
