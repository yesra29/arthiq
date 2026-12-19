// Fixture-driven tests. Failure messages deliberately print only fixture ids,
// never message bodies (CLAUDE.md: never log SMS or notification bodies).
import 'dart:convert';
import 'dart:io';

import 'package:arthiq/parser/bank_sms_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('test/parser/fixtures');
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('fixture directory is not empty and every file is marked synthetic', () {
    expect(files, isNotEmpty);
    for (final f in files) {
      final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      expect(json['synthetic'], isTrue, reason: f.path);
    }
  });

  for (final f in files) {
    final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    group(f.uri.pathSegments.last, () {
      for (final c in (json['cases'] as List).cast<Map<String, dynamic>>()) {
        final id = c['id'] as String;
        test(id, () {
          final result = parse(
            c['body'] as String,
            sender: c['sender'] as String?,
          );
          final expected = c['expected'] as Map<String, dynamic>?;
          if (expected == null) {
            expect(result, isNull, reason: 'fixture $id should be rejected');
            return;
          }
          expect(result, isNotNull, reason: 'fixture $id should parse');
          expect(
            result!.amountPaise,
            expected['amountPaise'],
            reason: '$id amount',
          );
          expect(result.type.name, expected['type'], reason: '$id type');
          expect(result.last4, expected['last4'], reason: '$id last4');
          expect(result.merchant, expected['merchant'], reason: '$id merchant');
          expect(result.refNo, expected['refNo'], reason: '$id refNo');
          expect(
            result.availableBalancePaise,
            expected['availableBalancePaise'],
            reason: '$id balance',
          );
          expect(
            result.confidence,
            inInclusiveRange(0.0, 1.0),
            reason: '$id confidence',
          );
        });
      }
    });
  }
}
