# arthiq_domain

Arthiq's domain logic in pure Dart: no Flutter, no database, no platform code.
Persistence sits behind the interfaces in `lib/src/repositories.dart`;
`package:arthiq_domain/testing.dart` has in-memory fakes.

| Area | Entry points |
|---|---|
| Models | `Account`, `Txn`, `Category`, `RawEvent`, `MonthStatus`, `kOtherAccountId` |
| Gates | `CaptureGates`, `BankSenderAllowlist`, `NotificationAppAllowlist`, `RawEventIntake` |
| Account mapping | `AccountMapper` (suffix match, bank tie-break, UPI default, Other) |
| De-duplication | `TxnMatcher`, `TxnMerger`, `TxnOrigin` |
| Transfers | `TransferDetector` |
| Categories | `CategoryRules` |
| Totals | `TotalsCalculator` |
| Pipeline | `IngestionService` (RawEvent -> Txn) |

Message bodies are never logged or printed, and `toString()` on models and
outcomes omits personal data. `CaptureGates` is the reference for the Kotlin
gates, which must mirror it and its test cases.

This package is a stand-in for `/app/lib/domain` until `/app` exists
(Phase 4); the files can move there unchanged apart from imports.

```
dart test
```
