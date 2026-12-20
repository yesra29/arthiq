import 'dart:io';

import 'package:arthiq/statement/models.dart';
import 'package:arthiq/statement/parser.dart';
import 'package:arthiq/statement/pdf_reader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // pdfrx only records a cache directory; it is never used for statements.
  final tmp = Directory.systemTemp.createTempSync('pdfrx_test');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => tmp.path,
      );
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('a text PDF is read and parsed like the monospace fixture', () async {
    final bytes = File('test/statement/fixtures/hdfc.pdf').readAsBytesSync();
    final pages = await const PdfrxStatementReader().read(bytes);
    expect(pages.length, 2);
    final s = const StatementParser().parse(pages);
    expect(s.bankId, 'hdfc');
    expect(s.rows.length, 10);
    expect(s.reconciles, isTrue);
    expect(s.last4, '1234');
  });

  test('a PDF without a text layer is reported as scanned', () async {
    final bytes = File('test/statement/fixtures/image_only.pdf')
        .readAsBytesSync();
    final pages = await const PdfrxStatementReader().read(bytes);
    expect(
      () => const StatementParser().parse(pages),
      throwsA(
        isA<StatementException>().having(
          (e) => e.problem,
          'problem',
          StatementProblem.scanned,
        ),
      ),
    );
  });

  test('garbage bytes are unreadable, not a crash', () async {
    expect(
      () => const PdfrxStatementReader().read(Uint8List.fromList([1, 2, 3])),
      throwsA(
        isA<StatementException>().having(
          (e) => e.problem,
          'problem',
          StatementProblem.unreadable,
        ),
      ),
    );
  });

  test('oversized input is refused before parsing', () async {
    expect(
      () =>
          const PdfrxStatementReader().read(Uint8List(kMaxStatementBytes + 1)),
      throwsA(isA<StatementException>()),
    );
  });
}
