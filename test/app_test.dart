import 'package:arthiq/app.dart';
import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/data/settings_repository.dart';
import 'package:arthiq/domain/models.dart';
import 'package:arthiq/features/home/home_page.dart' show greetingFor;
import 'package:arthiq/features/lock/lock_gate.dart';
import 'package:arthiq/state/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_queue.dart';

class _Auth implements Authenticator {
  _Auth(this.ok, {this.available = true});
  final bool ok;
  final bool available;
  int calls = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate() async {
    calls++;
    return ok;
  }
}

Future<void> phone(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(w);
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await t.pump();
  }
}

Widget app(AppDatabase db, FakeQueue q, {Authenticator? auth}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(db),
    queueApiProvider.overrideWithValue(q),
    splashDurationProvider.overrideWithValue(Duration.zero),
    if (auth != null) authenticatorProvider.overrideWithValue(auth),
  ],
  child: const ArthiqApp(),
);

void main() {
  late AppDatabase db;
  late FakeQueue queue;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    queue = FakeQueue();
  });

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(() => db.close().timeout(const Duration(seconds: 5)));
  }

  testWidgets('first run shows onboarding; finishing it opens Home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await phone(tester, app(db, queue));
    await settle(tester);
    expect(find.text('Your spending, tracked automatically.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pump();
    expect(find.text('Allow notification access'), findsOneWidget);

    await tester.tap(find.byKey(const Key('allow-notifications')));
    await settle(tester);
    // The prominent disclosure comes first; Android's screen is not opened yet.
    expect(find.byKey(const Key('notification-disclosure')), findsOneWidget);
    expect(queue.notificationSettingsOpened, 0);
    await tester.tap(find.byKey(const Key('disclosure-agree')));
    await settle(tester);
    expect(queue.notificationSettingsOpened, 1);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await settle(tester);
    expect(find.text('Total Credited'), findsOneWidget);
    expect((await SettingsRepository(db).load()).onboarded, isTrue);
    // Gate config was pushed to the native side.
    expect(queue.gateConfig, isNotNull);
    await finish(tester);
  });

  testWidgets('SMS permission is requested only after explicit consent', (
    tester,
  ) async {
    queue.smsAvailable = true;
    await phone(tester, app(db, queue));
    await settle(tester);
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pump();

    // Declining does not request the permission.
    await tester.ensureVisible(find.byKey(const Key('allow-sms')));
    await tester.tap(find.byKey(const Key('allow-sms')));
    await settle(tester);
    expect(find.byKey(const Key('sms-disclosure')), findsOneWidget);
    await tester.tap(find.byKey(const Key('disclosure-decline')));
    await settle(tester);
    expect(queue.smsGranted, isFalse);

    // Tapping outside or pressing back is not consent.
    await tester.tap(find.byKey(const Key('allow-sms')));
    await settle(tester);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    expect(find.byKey(const Key('sms-disclosure')), findsOneWidget);
    expect(queue.smsGranted, isFalse);

    // Only the explicit action requests it.
    await tester.tap(find.byKey(const Key('disclosure-agree')));
    await settle(tester);
    expect(queue.smsGranted, isTrue);
    await finish(tester);
  });

  test('greeting follows the time of day', () {
    String at(int h) => greetingFor(DateTime(2026, 1, 1, h));
    expect(at(5), 'Good morning');
    expect(at(11), 'Good morning');
    expect(at(12), 'Good afternoon');
    expect(at(16), 'Good afternoon');
    expect(at(17), 'Good evening');
    expect(at(20), 'Good evening');
    expect(at(21), 'Good night');
    expect(at(2), 'Good night');
  });

  testWidgets('home shows month totals from stored transactions', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await SettingsRepository(db).setOnboarded(true);
      final acc = await DriftAccountRepository(db).add(
        Account.fromNumber(id: 0, nickname: 'Salary', accountNumber: '1234'),
      );
      final now = DateTime.now();
      final txns = DriftTxnRepository(db);
      await txns.insert(
        Txn(
          accountId: acc.id,
          type: TxnType.debit,
          amountMinor: 25000,
          date: now,
          source: TxnSource.manual,
        ),
      );
      await txns.insert(
        Txn(
          accountId: acc.id,
          type: TxnType.credit,
          amountMinor: 100000,
          date: now,
          source: TxnSource.manual,
        ),
      );
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await phone(tester, app(db, queue));
    await settle(tester);
    expect(find.byKey(const Key('figure-Spent')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('figure-Spent'))).data,
      '₹250',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('figure-Credited'))).data,
      '₹1,000',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('figure-Net'))).data,
      '+₹750',
    );
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('••1234'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('app lock blocks content until authentication succeeds', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final r = SettingsRepository(db);
      await r.setOnboarded(true);
      await r.setLockEnabled(true);
    });
    final auth = _Auth(false);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await phone(tester, app(db, queue, auth: auth));
    await settle(tester);
    expect(find.text('Total Credited'), findsNothing);
    expect(find.text('Unlock'), findsOneWidget);
    expect(auth.calls, greaterThan(0));
    await finish(tester);
  });

  testWidgets('settings lists only apps installed on the device', (
    tester,
  ) async {
    await tester.runAsync(() => SettingsRepository(db).setOnboarded(true));
    queue.installed = {'com.phonepe.app'};
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await phone(tester, app(db, queue));
    await settle(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.dragUntilVisible(
      find.text('PhonePe'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    expect(find.text('PhonePe'), findsOneWidget);
    expect(find.text('CRED'), findsNothing);
    expect(find.text('Paytm'), findsNothing);
    await finish(tester);
  });

  testWidgets('app lock cannot be enabled without a phone screen lock', (
    tester,
  ) async {
    await tester.runAsync(() => SettingsRepository(db).setOnboarded(true));
    final auth = _Auth(true, available: false);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await phone(tester, app(db, queue, auth: auth));
    await settle(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.dragUntilVisible(
      find.text('App lock'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -200));
    await settle(tester);
    await tester.tap(find.text('App lock'));
    await settle(tester);
    expect(find.text('Set up a screen lock first'), findsOneWidget);
    expect(auth.calls, 0);
    expect(
      (await tester.runAsync(() => SettingsRepository(db).load()))!.lockEnabled,
      isFalse,
    );
    await finish(tester);
  });

  testWidgets('app lock turns on after a successful authentication', (
    tester,
  ) async {
    await tester.runAsync(() => SettingsRepository(db).setOnboarded(true));
    final auth = _Auth(true);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await phone(tester, app(db, queue, auth: auth));
    await settle(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.dragUntilVisible(
      find.text('App lock'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -200));
    await settle(tester);
    await tester.tap(find.text('App lock'));
    await settle(tester);
    expect(auth.calls, 1);
    expect(
      (await tester.runAsync(() => SettingsRepository(db).load()))!.lockEnabled,
      isTrue,
    );
    await finish(tester);
  });
}
