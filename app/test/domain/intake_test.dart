import 'dart:async';

import 'package:arthiq/domain/domain.dart';

import '../support/in_memory.dart';

import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const body =
    'Rs.250.00 debited from a/c XX1234 on 12-12-25 to VPA shop@fakebank (UPI Ref No 534012345679)';

void main() {
  late InMemoryRawEventRepository repo;
  late RawEventIntake intake;
  setUp(() {
    repo = InMemoryRawEventRepository();
    intake = RawEventIntake(
      gates: CaptureGates(
        senders: BankSenderAllowlist.seeded(),
        apps: NotificationAppAllowlist.seeded(),
      ),
      rawEvents: repo,
    );
  });

  test('accepted SMS is stored as a RawEvent', () async {
    final r = await intake.captureSms(
      sender: 'AX-HDFCBK-S',
      body: body,
      receivedAt: t0,
    );
    expect(r.decision, GateDecision.accepted);
    expect(r.stored, isNotNull);
    expect(repo.snapshot().length, 1);
    final e = repo.snapshot().single;
    expect(e.source, RawEventSource.sms);
    expect(e.sender, 'AX-HDFCBK-S');
    expect(e.processed, isFalse);
  });

  test('rejected messages are never stored', () async {
    final rejected = <Future<IntakeOutcome>>[
      intake.captureSms(sender: '9876543210', body: body, receivedAt: t0),
      intake.captureSms(sender: 'AX-HDFCBK-P', body: body, receivedAt: t0),
      intake.captureSms(
        sender: 'AX-HDFCBK-T',
        body: '482913 is your OTP for Rs.250 debit a/c XX1234',
        receivedAt: t0,
      ),
      intake.captureSms(
        sender: 'AX-HDFCBK-S',
        body: 'Hi dad, Rs.250 for lunch',
        receivedAt: t0,
      ),
      intake.captureNotification(
        packageName: 'com.random.app',
        body: body,
        receivedAt: t0,
      ),
      intake.captureNotification(
        packageName: gmessages,
        title: 'Mom',
        body: body,
        receivedAt: t0,
      ),
    ];
    for (final f in rejected) {
      final r = await f;
      expect(r.decision, isNot(GateDecision.accepted));
      expect(r.stored, isNull);
    }
    expect(repo.snapshot(), isEmpty);
  });

  test('SMS-app notification stores header and package', () async {
    final r = await intake.captureNotification(
      packageName: gmessages,
      title: 'AX-HDFCBK-S',
      body: body,
      receivedAt: t0,
    );
    expect(r.stored, isNotNull);
    final e = repo.snapshot().single;
    expect(e.source, RawEventSource.notification);
    expect(e.sender, 'AX-HDFCBK-S');
    expect(e.packageName, gmessages);
  });

  test('payment-app notification stores package only', () async {
    await intake.captureNotification(
      packageName: gpay,
      body: body,
      receivedAt: t0,
    );
    final e = repo.snapshot().single;
    expect(e.sender, isNull);
    expect(e.packageName, gpay);
  });

  test('identical message re-posted within 2 minutes is stored once', () async {
    await intake.captureSms(sender: 'AX-HDFCBK-S', body: body, receivedAt: t0);
    final again = await intake.captureSms(
      sender: 'AX-HDFCBK-S',
      body: body,
      receivedAt: t0.add(const Duration(seconds: 30)),
    );
    expect(again.duplicate, isTrue);
    expect(again.stored, isNull);
    expect(repo.snapshot().length, 1);
  });

  test('same text 10 minutes later is a new event', () async {
    await intake.captureSms(sender: 'AX-HDFCBK-S', body: body, receivedAt: t0);
    await intake.captureSms(
      sender: 'AX-HDFCBK-S',
      body: body,
      receivedAt: t0.add(const Duration(minutes: 10)),
    );
    expect(repo.snapshot().length, 2);
  });

  test('nothing is printed or leaked: no body text in output or toString', () async {
    final printed = <String>[];
    final secretBody =
        'SECRETMARKER Rs.250.00 debited from a/c XX1234 UPI Ref No 534012345679';
    late IntakeOutcome ok;
    late IntakeOutcome bad;
    await runZoned(
      () async {
        ok = await intake.captureSms(
          sender: 'AX-HDFCBK-S',
          body: secretBody,
          receivedAt: t0,
        );
        bad = await intake.captureSms(
          sender: '9999999999',
          body: secretBody,
          receivedAt: t0,
        );
      },
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => printed.add(line),
      ),
    );
    expect(printed, isEmpty);
    expect(ok.toString().contains('SECRETMARKER'), isFalse);
    expect(bad.toString().contains('SECRETMARKER'), isFalse);
    expect(repo.snapshot().single.toString().contains('SECRETMARKER'), isFalse);
  });
}
