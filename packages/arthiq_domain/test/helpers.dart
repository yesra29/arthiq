import 'package:arthiq_domain/arthiq_domain.dart';
import 'package:arthiq_domain/testing.dart';

final t0 = DateTime(2025, 12, 12, 10, 0);

const hdfcAcct = Account(
  id: 1,
  nickname: 'HDFC',
  bank: 'HDFC',
  last4: '1234',
  isDefaultUpi: true,
);
const sbiAcct = Account(id: 2, nickname: 'SBI', bank: 'SBI', last4: '5678');

const gpay = 'com.google.android.apps.nbu.paisa.user';
const phonepe = 'com.phonepe.app';
const gmessages = 'com.google.android.apps.messaging';

RawEvent smsEvent(String sender, String body, DateTime at) => RawEvent(
  source: RawEventSource.sms,
  sender: sender,
  body: body,
  receivedAt: at,
);

RawEvent notifEvent(String pkg, String body, DateTime at, {String? header}) =>
    RawEvent(
      source: RawEventSource.notification,
      sender: header,
      packageName: pkg,
      body: body,
      receivedAt: at,
    );

class Env {
  Env(List<Account> accts)
    : accounts = InMemoryAccountRepository(accts),
      txns = InMemoryTxnRepository(),
      raw = InMemoryRawEventRepository() {
    service = IngestionService(
      accounts: accounts,
      txns: txns,
      rawEvents: raw,
      apps: NotificationAppAllowlist.seeded(),
    );
  }
  final InMemoryAccountRepository accounts;
  final InMemoryTxnRepository txns;
  final InMemoryRawEventRepository raw;
  late final IngestionService service;

  /// Stores [e] as a RawEvent and runs ingestion on it.
  Future<IngestionOutcome> ingest(RawEvent e) async =>
      service.process(await raw.add(e));
}

Env makeEnv([List<Account>? accts]) => Env(accts ?? [hdfcAcct, sbiAcct]);

// Synthetic message bodies (fake numbers only).
const hdfcDebit250 =
    'Sent Rs.250.00 From HDFC Bank A/c **1234 To SWIGGY FOOD On 12/12/25 Ref 534012345678';
const gpayPaid250 = 'Paid ₹250 to SWIGGY FOOD';
const hdfcDebit500 =
    'Rs.500.00 debited from a/c XX1234 on 12-12-25 to VPA self@fakebank (UPI Ref No 111111111111)';
const sbiCredit500 =
    'Rs.500.00 credited to a/c XX5678 on 12-12-25 by a/c linked to VPA self2@fakebank (UPI Ref No 111111111111)';

extension DateTimePlus on DateTime {
  DateTime operator +(Duration d) => add(d);
}
