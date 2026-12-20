# SMS / notification parser

Pure Dart (imports nothing outside `dart:core`) parser for Indian bank SMS and
UPI-app notification text.

```dart
import 'package:arthiq/parser/bank_sms_parser.dart';

final txn = parse('Rs.250.00 debited from a/c **1234 on 12-12-25 to VPA shop@fakebank '
    '(UPI Ref No 534012345679)');
// ParsedTxn: debit, amountMinor 25000, currency 'INR', last4 '1234', merchant 'shop@fakebank', refNo '534012345679'
```

`ParsedTxn? parse(String body, {String? sender})` returns `null` for anything
that is not a completed credit or debit: OTP / verification codes, offers and
pre-approvals, due reminders, statements, failed or declined payments, future
(`will be debited`) and collect requests.

## Result

| Field | Notes |
|---|---|
| `amountMinor` | Integer minor units (paise for INR). Money is never a `double`. |
| `currency` | ISO 4217 code; `INR` by default, `XXX` when a symbol is ambiguous. |
| `currencyUncertain` | True when the currency was not stated unambiguously and must be confirmed. |
| `type` | `credit` or `debit`. Transfers are detected by the app, not here. |
| `last4` | Trailing account digits as shown (3 or 4 digits); a full account number is ignored. |
| `merchant` | VPA, payee/payer name or purchase location. |
| `refNo` | UPI ref / RRN / bank ref. |
| `availableBalanceMinor` | When the message reports a balance. |
| `confidence` | Heuristic 0–1 from how many fields were found. |

The original message body is never retained, and `ParsedTxn.toString()` omits
merchant and reference.

## Status and limitations

- Tested against **synthetic** fixtures (`test/parser/fixtures/`),
  not verified against current real bank wording. Names, numbers and VPAs in
  fixtures are fake.
- `sender` is accepted but currently unused by the parser.
- INR is the default (`Rs`, `INR`, `₹`). Other currencies are recognised only from ISO codes and unambiguous symbols; an ambiguous symbol such as `$` is never guessed.
- Credit-card bill messages and multi-transaction messages are not modelled.
- Sender allowlists and the transaction content gate are *not* in this package;
  they belong to the app.

## Known limitations (documented, behaviour unchanged)

1. **Strict keyword rejection can drop legitimate transactions.** Any message
   containing `OTP`, `offer`, `pre-approved`, `due`/`overdue`, `reminder`,
   `statement ready`, `failed`/`declined`, `requested` or "will be debited"
   returns `null`, even if it is otherwise a real debit or credit. For example
   a genuine alert whose footer says "check our offers" is lost. This is the
   deliberate trade-off required by the spec (never store non-transactions);
   it favours missed transactions over false ones.
2. **Type detection uses the first debit/credit verb.** When a message
   contains both (for example "debited ... ; FAKE SHOP credited" or a transfer
   receipt), the verb that appears first decides `type`. A message that
   mentions the opposite direction first can be mis-typed.
3. **3-digit account suffixes are ambiguous.** Some banks show only three
   digits (`XX123`). `ParsedTxn.last4` then holds those 3 digits as shown. The
   parser cannot tell which account they belong to; two accounts whose last 4
   digits both end in the same 3 digits (for example `1234` and `5234`) match
   equally. Resolving this (suffix match, bank tie-break, otherwise the
   "Other" account) is the app's account-mapping job, not this package's.

## Tests

```
flutter test test/parser
```
