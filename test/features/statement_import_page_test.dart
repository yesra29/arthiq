import 'dart:io';
import 'dart:typed_data';

import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/domain/models.dart';
import 'package:arthiq/features/statement/statement_import_page.dart';
import 'package:arthiq/platform/queue_api.g.dart';
import 'package:arthiq/state/providers.dart';
import 'package:arthiq/statement/layout.dart';
import 'package:arthiq/statement/models.dart';
import 'package:arthiq/statement/pdf_reader.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_queue.dart';

class _Reader implements StatementTextReader {
  _Reader(this.pages, {this.needPassword = false, this.failWith});
  final List<PageText> pages;
  final bool needPassword;
  final StatementProblem? failWith;
  final passwords = <String?>[];
  Uint8List? seen;

  @override
  Future<List<PageText>> read(Uint8List bytes, {String? password}) async {
    seen = bytes;
    passwords.add(password);
    if (failWith != null) throw StatementException(failWith!);
    if (needPassword && password == null) {
      throw const StatementException(StatementProblem.passwordRequired);
    }
    if (needPassword && password != 'secret') {
      throw const StatementException(StatementProblem.wrongPassword);
    }
    return pages;
  }
}

List<PageText> _fixture(String name) => pagesFromMonospace(
  File('test/statement/fixtures/$name.txt').readAsStringSync(),
);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pump();
  }
}

void main() {
  late AppDatabase db;
  late FakeQueue queue;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    queue = FakeQueue()..pickResult = PickedPdf(bytes: Uint8List(64));
  });

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(() => db.close().timeout(const Duration(seconds: 5)));
  }

  Future<void> open(WidgetTester tester, _Reader reader) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          queueApiProvider.overrideWithValue(queue),
          statementReaderProvider.overrideWithValue(reader),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => const MaterialApp(home: StatementImportPage()),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('pick-statement')));
    await settle(tester);
  }

  Future<List<Txn>> txns() => tester0(db);

  testWidgets('pick, preview and import creates transactions', (tester) async {
    await tester.runAsync(
      () => DriftAccountRepository(db).add(
        const Account(id: 0, nickname: 'HDFC', bank: 'HDFC', last4: '1234'),
      ),
    );
    final reader = _Reader(_fixture('hdfc'));
    await open(tester, reader);
    await pick(tester);
    expect(find.text('HDFC Bank statement'), findsOneWidget);
    expect(find.byKey(const Key('statement-counts')), findsOneWidget);
    expect(find.textContaining('10 new'), findsOneWidget);
    await tester.tap(find.byKey(const Key('statement-import')));
    await settle(tester);
    expect(find.text('10 added'), findsOneWidget);
    final all = await tester.runAsync(
      () => DriftTxnRepository(db).between(DateTime(2000), DateTime(2100)),
    );
    expect(all, hasLength(10));
    // The bytes handed to the reader were wiped after parsing.
    expect(reader.seen!.every((b) => b == 0), isTrue);
    await finish(tester);
  });

  testWidgets('importing is blocked until an account is chosen', (
    tester,
  ) async {
    await open(tester, _Reader(_fixture('hdfc')));
    await pick(tester);
    final btn = tester.widget<FilledButton>(
      find.byKey(const Key('statement-import')),
    );
    expect(btn.onPressed, isNull);
    await finish(tester);
  });

  testWidgets('unstated currency must be confirmed', (tester) async {
    await tester.runAsync(
      () => DriftAccountRepository(db).add(
        const Account(id: 0, nickname: 'Kotak', bank: 'KOTAK', last4: '1234'),
      ),
    );
    await open(tester, _Reader(_fixture('kotak')));
    await pick(tester);
    expect(find.text('Confirm currency'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('statement-import')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('statement-currency')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('currency-INR')));
    await settle(tester);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('statement-import')))
          .onPressed,
      isNotNull,
    );
    await finish(tester);
  });

  testWidgets('password protected PDF asks, then reads', (tester) async {
    await tester.runAsync(
      () => DriftAccountRepository(db).add(
        const Account(id: 0, nickname: 'HDFC', bank: 'HDFC', last4: '1234'),
      ),
    );
    final reader = _Reader(_fixture('hdfc'), needPassword: true);
    await open(tester, reader);
    await pick(tester);
    await tester.enterText(find.byKey(const Key('statement-password')), 'bad');
    await tester.tap(find.byKey(const Key('statement-password-ok')));
    await settle(tester);
    expect(find.textContaining('did not work'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('statement-password')),
      'secret',
    );
    await tester.tap(find.byKey(const Key('statement-password-ok')));
    await settle(tester);
    expect(reader.passwords, [null, 'bad', 'secret']);
    expect(find.text('HDFC Bank statement'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('scanned PDF shows an error and allows retry', (tester) async {
    await open(tester, _Reader(const [], failWith: StatementProblem.scanned));
    await pick(tester);
    expect(find.byKey(const Key('statement-error')), findsOneWidget);
    expect(find.byKey(const Key('statement-retry')), findsOneWidget);
    expect(await txns(), isEmpty);
    await finish(tester);
  });

  testWidgets('cancelling the picker changes nothing', (tester) async {
    queue.pickResult = null;
    await open(tester, _Reader(_fixture('hdfc')));
    await pick(tester);
    expect(find.byKey(const Key('pick-statement')), findsOneWidget);
    await finish(tester);
  });

  testWidgets('oversize file is refused', (tester) async {
    queue.pickResult = PickedPdf(error: 'too_large');
    await open(tester, _Reader(_fixture('hdfc')));
    await pick(tester);
    expect(find.textContaining('too large'), findsOneWidget);
    await finish(tester);
  });
}

Future<List<Txn>> tester0(AppDatabase db) =>
    DriftTxnRepository(db).between(DateTime(2000), DateTime(2100));
