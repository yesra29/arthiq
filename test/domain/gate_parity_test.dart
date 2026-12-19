import 'dart:convert';
import 'dart:io';

import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

/// `test/fixtures/gate_parity.json` is the shared corpus the Kotlin gates
/// (android/.../Gates.kt) are tested against. This test fails if the file no
/// longer matches the Dart gates. Regenerate with:
///   UPDATE_GATE_PARITY=1 flutter test test/domain/gate_parity_test.dart
const _path = 'test/fixtures/gate_parity.json';

const _gpay = 'com.google.android.apps.nbu.paisa.user';
const _gmsg = 'com.google.android.apps.messaging';

List<Map<String, Object?>> _corpus() {
  final bodies = <String>{};
  final senders = <String>{'AX-HDFCBK-S'};
  for (final f in Directory('test/parser/fixtures').listSync()) {
    if (f is! File || !f.path.endsWith('.json')) continue;
    final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final c in j['cases'] as List) {
      bodies.add(c['body'] as String);
      if (c['sender'] != null) senders.add(c['sender'] as String);
    }
  }
  const extra = [
    'Your OTP is 123456 for Rs.250.00 debited from a/c XX1234',
    'Rs.250.00 debited from a/c XX1234. Check our offers',
    'Rs.5,000.00 is due on 20-12-25 a/c XX1234',
    'Rs.250.00 will be debited from a/c XX1234',
    'Paid ₹250 to SWIGGY FOOD',
    'Received ₹1,000 from FAKE PERSON',
    'You have received a payment request of Rs.250 from X',
    'Payment of Rs.250 failed. a/c XX1234 debited Rs.0',
    'Hello there, no money here',
    'Rs.250 debited',
    'debited from a/c XX1234',
    'INR 99.00 spent on card ending 4321 at FAKE STORE',
    '',
  ];
  bodies.addAll(extra);
  bodies.add('Rs.1 debited a/c XX1234 ${'x' * 2100}');

  const senderCases = [
    'AX-HDFCBK-S',
    'VM-SBIINB-T',
    'vk-icicit-s',
    ' AX-AXISBK-S ',
    '9876543210',
    '+919876543210',
    'AX-HDFCBK-P',
    'AX-HDFCBK',
    'AX-NOTABANK-S',
    'HDFCBK',
    '',
    'AX-HDFCBK-S-X',
    'AX-KOTAKB-T',
  ];
  const good =
      'Rs.250.00 debited from a/c XX1234 on 12-12-25 to VPA shop@fakebank (UPI Ref No 534012345679)';

  final out = <Map<String, Object?>>[];
  for (final b in bodies.toList()..sort()) {
    for (final s in senders.toList()..sort()) {
      out.add({'kind': 'sms', 'sender': s, 'body': b});
      out.add({
        'kind': 'notification',
        'package': _gmsg,
        'title': s,
        'body': b,
      });
    }
    out.add({
      'kind': 'notification',
      'package': _gpay,
      'title': null,
      'body': b,
    });
    out.add({
      'kind': 'notification',
      'package': 'com.unknown.app',
      'title': null,
      'body': b,
    });
  }
  for (final s in senderCases) {
    out.add({'kind': 'sms', 'sender': s, 'body': good});
  }
  out.add({
    'kind': 'notification',
    'package': _gmsg,
    'title': null,
    'body': good,
  });
  out.add({
    'kind': 'notification',
    'package': _gmsg,
    'title': '9876543210',
    'body': good,
  });
  return out;
}

String _decision(GateDecision d) => d.name;

Map<String, Object?> _expect(
  Map<String, Object?> c,
  CaptureGates strict,
  CaptureGates relaxed,
) {
  GateDecision run(CaptureGates g) => c['kind'] == 'sms'
      ? g.checkSms(c['sender'] as String, c['body'] as String)
      : g.checkNotification(
          packageName: c['package'] as String,
          title: c['title'] as String?,
          body: c['body'] as String,
        );
  return {
    ...c,
    'strict': _decision(run(strict)),
    'relaxed': _decision(run(relaxed)),
  };
}

void main() {
  test('gate parity corpus matches the Dart gates', () {
    CaptureGates make(bool relaxed) => CaptureGates(
      senders: BankSenderAllowlist.seeded(),
      apps: NotificationAppAllowlist.seeded(),
      requireAccountOrRefForPaymentApps: !relaxed,
    );
    final strict = make(false), relaxed = make(true);
    final cases = [for (final c in _corpus()) _expect(c, strict, relaxed)];
    final text =
        '${const JsonEncoder.withIndent(' ').convert({'cases': cases})}\n';
    if (Platform.environment['UPDATE_GATE_PARITY'] == '1') {
      File(_path).writeAsStringSync(text);
    }
    expect(File(_path).readAsStringSync(), text);
    // Sanity: the corpus exercises every outcome.
    final seen = <Object?>{
      for (final c in cases) ...[c['strict'], c['relaxed']],
    };
    expect(seen, containsAll(GateDecision.values.map((d) => d.name)));
  });
}
