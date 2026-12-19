/// Parses Indian bank SMS and payment-app notification text into transactions.
///
/// Pure Dart, no Flutter dependency. Amounts are integer paise.
library;

export 'src/parsed_txn.dart' show ParsedTxn, ParsedTxnType;
export 'src/parser.dart' show parse;
