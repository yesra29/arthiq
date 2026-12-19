import 'package:bank_sms_parser/bank_sms_parser.dart';

void main() {
  // Fake message for illustration.
  final txn = parse(
    'Rs.1,499.00 debited from a/c **1234 on 12-12-25 to VPA fakeshop@fakebank '
    '(UPI Ref No 534012345679)',
    sender: 'AX-HDFCBK-S',
  );
  if (txn == null) {
    print('Not a transaction');
    return;
  }
  print(
    '${txn.type.name} ${txn.amountPaise} paise, a/c ..${txn.last4}, '
    'merchant ${txn.merchant}, ref ${txn.refNo}',
  );
}
