# Arthiq — project guide for Claude Code

## What this app is
A personal, local-first spending tracker for Android (Flutter). It tracks money credited to and
debited from the user's bank accounts (2 to start), automatically, and shows monthly totals
per account and overall.

## Core principles
- **Local-first.** All financial data stays on the device. No backend, no analytics SDKs,
  no network calls for transaction data.
- **Fully automatic, zero confirmation.** The user's only job is adding their bank accounts
  once. Every transaction SMS/notification is parsed and saved immediately as final — no inbox,
  no confirm step. Editing a transaction later is possible but never required. Manual add is
  only a fallback for cash.
- **Transfers are not spending.** Money moved between the user's own accounts is a `transfer`
  and is excluded from income and spend totals.
- **Never store OTPs.** Ignore any message or notification containing an OTP or verification code.
- **Strict filtering before storage.** Nothing that is not a transaction is ever stored,
  logged or passed to Dart.

## Tech stack (do not change without approval)
- Flutter (latest stable), Dart 3, Material 3, light and dark themes
- State: Riverpod
- Storage: Drift (SQLite) — chosen so native Kotlin and Dart can share one DB file safely
- Native Android (Kotlin) for capture, exposed to Dart through Pigeon
- WorkManager (`workmanager` plugin) for background ingestion in a headless Dart isolate
- `local_auth` for app lock, `home_widget` for the home-screen widget, `fl_chart` for charts
- Any dependency not listed here requires approval before it is added.

## Repo layout
```
/app                      Flutter app
  /lib
    /data                 Drift DB, DAOs, repositories
    /domain               models: Account, Txn, RawEvent, Category, MonthStatus
    /features             accounts/, transactions/, home/, insights/, settings/
    /platform             Pigeon-generated bindings + capture service wrapper
  /android/app/src/main/kotlin/...
    SmsReceiver.kt        BroadcastReceiver for SMS_RECEIVED (full flavour only)
    PaymentNotificationListener.kt   NotificationListenerService
    RawEventStore.kt      writes raw events to the shared SQLite table
/packages/bank_sms_parser pure-Dart package, publishable to pub.dev
```

---

# 1. Core MVP requirements

## 1.1 Accounts
- Account setup: user types the full account number OR just the last 4 digits, plus a nickname.
- Store ONLY the last 4 digits; never persist the full number.
- Bank is auto-detected from the first matching SMS sender if the user doesn't pick it.
- One account can be marked default for UPI.

## 1.2 Capture sources (MVP)
- **Notifications** from allowlisted payment, bank and SMS apps (section 1.5) — both flavours.
- **Incoming SMS** via `RECEIVE_SMS` — `full` flavour only.
- **One-time SMS backfill** via `READ_SMS` of the previous 3 months — `full` flavour only,
  optional, user-triggered. Every backfilled message goes through the same sender and content
  gates (section 1.4) before anything is stored.
- **Manual add** — fallback for cash.

## 1.3 Capture pipeline
1. **Native capture (Kotlin)** writes a `RawEvent` row: `source` (sms | notification),
   `sender` / `packageName`, `body`, `receivedAt`. It does no parsing beyond the filtering
   gates. This works while the Flutter engine is not running.
2. **Dart ingestion** (blocked on the investigation in 1.3.1) reads unprocessed `RawEvent`s, runs `bank_sms_parser`, and creates final
   `Txn` rows. Trigger it IMMEDIATELY when a RawEvent is written: the Kotlin side enqueues a
   WorkManager job that runs the Dart ingestion in a headless isolate (`workmanager` plugin
   callback), so the DB, home-screen widget and optional "₹250 debited · HDFC ••1234"
   notification update even when the app is closed. Also run it on app start/resume as a
   safety net.
3. **De-duplication:** the same payment often arrives from several sources (bank SMS, SMS-app
   notification, GPay/PhonePe notification, and later email/statement). Match on amount +
   time window (±10 min) + UPI ref number / last4 when present → one `Txn`.
   Prefer the bank SMS for account mapping and the payment-app notification for merchant name.
4. **Account mapping (automatic):** SMS show only the last 3–4 digits (`XX1234`, `*1234`,
   `XXX123`). Match by suffix: an account matches if its stored digits END WITH the digits in
   the message. If two accounts share a suffix, break the tie with the sender's bank header.
   If no digits (common in UPI app notifications), use the account marked default for UPI.
   If still unmatched, save to an "Other account" bucket — never block or ask.
5. **Auto transfer detection:** a debit from one of the user's accounts and a credit of the same
   amount to another of their accounts within 15 minutes → merge into one `transfer` Txn.
6. **Auto category:** keyword/merchant rules (Swiggy/Zomato → Food, Uber/Ola/Rapido → Travel,
   Amazon/Myntra → Shopping, etc.), defaulting to "Uncategorised".

### 1.3.1 Required investigation before implementing background ingestion
Do NOT implement step 2 (WorkManager + headless Dart ingestion) until this investigation is
done and its findings have been reported to and approved by the user. Investigate and validate:
1. **WorkManager + headless isolate:** how the `workmanager` plugin starts a headless Flutter
   engine/isolate from a Kotlin-enqueued job; whether a job enqueued from native code (SMS
   receiver / NotificationListenerService) can reach the plugin's Dart callback dispatcher;
   expedited-work quotas, minimum delays, and behaviour when the app is force-stopped,
   swiped away, or killed by OEM battery managers (Xiaomi/Oppo/Vivo/Samsung).
2. **Plugin availability in the headless isolate:** which plugins (Drift/sqlite3, Pigeon
   channels, `home_widget`, local notifications) work there, and how plugin registration is done.
3. **Shared Drift SQLite access from Kotlin and Dart:** one DB file written by Kotlin
   (`RawEventStore`) and by Dart (Drift) — WAL mode, busy timeouts, locking between processes
   and isolates, whether the NotificationListenerService runs in the same process as the app,
   how Kotlin creates/opens the schema safely before Drift has run migrations, and how schema
   versions stay in sync.
4. **Alternatives if constraints are found:** e.g. Kotlin writes RawEvents to a separate small
   SQLite file or queue that only Dart reads into Drift; Pigeon `FlutterApi` calls when the
   engine is alive; ingestion on app start/resume only as a fallback.
5. **Deliverable:** a short written report (findings, constraints, recommended architecture,
   risks) and, if needed, a throwaway spike branch. Report any technical constraints before
   implementation. No production code, new dependencies or stack changes without approval.

## 1.4 SMS filtering — transactions only (hard requirement)
Android has no "transactions only" SMS permission, so filtering is done in code, in Kotlin,
BEFORE anything is stored. Non-matching messages are dropped in memory: never written to the DB,
never logged, never sent to Dart. The same gates apply to raw SMS, the READ_SMS backfill and
SMS-app notifications.
1. **Sender gate:** drop 10-digit personal numbers. Accept only DLT headers (`XX-HEADER-S` /
   `XX-HEADER-T`) whose HEADER is in the bank allowlist (user-editable, seeded with major banks
   and UPI apps). Drop `-P` (promotional) always.
2. **Content gate:** must contain an amount (Rs/INR/₹) AND a debit/credit verb AND an account
   (`A/c XX1234`) or UPI ref. Reject anything with OTP/verification code, "due"/"reminder",
   "offer", "pre-approved", "statement is ready".
3. Only messages passing both gates become `RawEvent`s.

**Which gates apply to which source:**
- **Raw SMS, READ_SMS backfill and SMS-app notifications:** validate the original SMS
  sender/header against the bank sender allowlist (sender gate), then apply the transaction
  content gate.
- **Payment-app and bank-app notifications:** validate the notification's package name against
  the app allowlist (section 1.5), then apply the transaction content gate. Do NOT require a
  DLT SMS sender header for these notifications.
- Unit-test both gates with fixtures, including bank OTPs (which arrive on -T/-S headers).

## 1.5 Notification sources (allowlist, user-configurable)
One NotificationListenerService reads notifications ONLY from allowlisted apps, and every
notification still has to pass the transaction content gate.
- **Payment apps:** Google Pay `com.google.android.apps.nbu.paisa.user`, PhonePe
  `com.phonepe.app`, Paytm `net.one97.paytm`, BHIM, CRED, Amazon Pay, Super.money, etc.
- **Bank apps:** Kotak, HDFC, SBI YONO, ICICI iMobile, Axis, etc.
- **SMS apps:** Google Messages `com.google.android.apps.messaging`, Samsung Messages
  `com.samsung.android.messaging`, plus whatever app is the device's default SMS app. Reading
  their notifications captures bank SMS WITHOUT the READ_SMS permission — this is the main
  SMS path for the `store` flavour. Apply the same sender + content gates as raw SMS.
- Settings screen: list of detected payment/bank/SMS apps with toggles, plus "Add an app".
- Never read notifications from apps outside the allowlist.

## 1.6 MVP screens
- **Onboarding:** add accounts, notification-access disclosure, (full flavour) SMS permission
  disclosure and optional 3-month backfill, battery-optimisation guidance for Xiaomi/Oppo/Vivo.
- **Home:** month picker; total credited, total spent, net; one card per account with its
  in/out for the month. Transfers excluded from spend/income.
- **Transactions:** list with filters by account, type and category; tap to edit (optional).
- **Settings:** accounts, notification-source allowlist, bank sender allowlist.
- **App lock** with `local_auth`.

## 1.7 `bank_sms_parser` package
- Pure Dart, no Flutter dependency, zero or minimal deps.
- `ParsedTxn? parse(String body, {String? sender})` returning amount, type, last4, merchant/VPA,
  refNo, availableBalance, confidence.
- Test fixtures in `test/fixtures/` — real formats from HDFC, SBI, ICICI, Axis, Kotak and UPI
  apps, with all names, numbers and VPAs replaced by fakes. Never commit real personal data.
- Must reject OTP / promotional / "payment due" reminder messages (not transactions).

## 1.8 Data model
```dart
Account { id, nickname, bank, last4, isDefaultUpi }
Txn { id, accountId, toAccountId?, type: credit|debit|transfer, amount, date,
      category, merchant?, note?, refNo?, editedByUser: bool,
      source: notification|sms|email|statement|manual,
      verified: bool, excludedByStatement: bool, rawEventId? }
MonthStatus { accountId, month, state: estimated|verified, openingBal?, closingBal?,
              matched, added, removed }
RawEvent { id, source, sender, body, receivedAt, processed }
```
`verified`, `excludedByStatement` and `MonthStatus` are created in the MVP schema (defaults:
`verified = false`, `excludedByStatement = false`, every month `estimated`) so the statement
phase needs no breaking migration.

**MVP scope note:** the `email` and `statement` values of `Txn.source` exist in the data model
for future compatibility ONLY. Email capture (section 2.4) and statement import/reconciliation
(section 2.1) must NOT be implemented as part of the initial MVP — no email parsing, no Gmail
notification handling, no file upload, no reconciliation logic. In the MVP, no code path may
create a `Txn` with `source = email` or `source = statement`.

---

# 2. Post-MVP enhancements
Build these only after the core MVP is working end to end.

## 2.1 Phase 2 — Bank statement import and reconciliation (in scope, later phase)
Not part of initial project setup. **Live sources** produce the running numbers; each month,
per account, is either **Estimated** or **Verified**.
- **No statement uploaded:** live-captured Txns are final. The month shows "Estimated".
- **Statement uploaded** (CSV/XLS/XLSX, or PDF incl. password-protected) for an account + month:
  the statement becomes the source of truth for amounts and dates. Reconcile automatically,
  no user confirmation:
  1. **Match** each statement row to a captured Txn: same account, same type, amount equal,
     date within ±1 day, ref no if both have one. Matched → `verified = true`; if amounts
     differ, the statement amount wins. KEEP the captured merchant and category (statement
     narrations like `UPI/DR/4321/...` are cryptic).
  2. **Statement-only rows** (missed live) → create Txns from the statement (`source =
     statement`, `verified = true`), auto-categorise from the narration.
  3. **Captured-only Txns** (not in statement — failed/reversed payment, duplicate, or parser
     error) → `verified = false, excludedByStatement = true`. Excluded from totals but still
     visible in a "Not in statement" list so nothing silently disappears.
  4. Mark the account-month "Verified" with the statement's opening/closing balance, and show
     a one-line summary: "42 matched · 3 added · 1 removed".
- Re-uploading a statement for the same account-month re-runs reconciliation idempotently.
- Statement parsing lives in its own module with per-bank column mappings (Kotak first) and
  a generic CSV fallback where the user picks columns once per bank.
- Any file-picking or XLS/PDF parsing dependency needs approval before it is added.

## 2.2 Balance reconciliation
Many bank SMS include "Avl Bal". When the balance change between two SMS doesn't match the
captured transactions, auto-create an "Unrecognised ₹X" Txn so totals stay correct.

## 2.3 Insights and widget
- Insights screen: category breakdown, month-by-month trend, top merchants (`fl_chart`).
- Home-screen widget with this month's spend (`home_widget`).
- CSV export and local backup/restore file.

## 2.4 Email capture (future, deferred)
Both layers feed the same RawEvent → parser → de-dup pipeline with `source = email`.
1. **Email-app notifications (possible future enhancement):** add Gmail
   `com.google.android.gm` and Outlook `com.microsoft.office.outlook` to the notification
   allowlist, accepting only notifications whose sender matches an allowlisted bank AND whose
   subject/snippet passes the transaction content gate. Snippets can be truncated — parse
   what's there, rely on SMS for the rest.
2. **Gmail API on-device (deferred until after the core MVP works; do not implement Google
   OAuth before then):** Google Sign-In with `gmail.readonly`, called directly from the device
   (no server). Fetch ONLY matching mail with a Gmail search query, e.g.
   `from:(<bank alert addresses>) subject:(debited OR credited OR transaction) newer_than:90d`,
   then run the same content gate before storing. Uses: backfill of past months on first setup
   and a periodic WorkManager catch-up sync for anything SMS missed.
   - Store only extracted transaction fields + the email's message ID (for de-dup), never full
     email bodies.
   - `gmail.readonly` is a restricted scope: personal use runs in OAuth testing/personal mode;
     public release needs Google restricted-scope verification. Keep it behind the `full`
     flavour until verified.
- De-dup: the same transaction arriving by SMS + email + GPay must become one Txn
  (amount + ±10 min + ref no / last4).

---

# 3. Play Store and release requirements
- **Build flavours:**
  - `store` flavour: notifications (payment, bank and SMS apps) + manual add; statement upload
    once Phase 2 ships. No SMS permissions — first Play release.
  - `full` flavour: everything in `store` + `RECEIVE_SMS` + optional `READ_SMS` 3-month
    backfill. For personal sideload, and for Play only after the SMS declaration is approved.
- `READ_SMS` / `RECEIVE_SMS` require a Play **Permissions Declaration** under the
  "SMS-based money management" exception. The disclosure screen and the declaration must state
  the strict sender + content filtering explicitly.
- Notification access needs a **prominent in-app disclosure** screen with an explicit
  "Allow" tap before sending the user to notification-access settings.
- Ship a privacy policy stating data never leaves the device; Data safety form: no data
  collected or shared.
- If the developer account requires it, run a closed test (12+ testers, 14 continuous days)
  before production; upload the first `store` build early so the clock runs during development.
- Store listing: icon, feature graphic (1024×500), screenshots, short and full description.
- `bank_sms_parser` published to pub.dev with README, example, API docs and tests.

---

## Conventions
- Run `dart format`, `flutter analyze` and tests before calling a task done.
- Write tests for parser logic, filtering gates and de-duplication first.
- Keep commits small, one feature per commit, conventional commit messages.
- Ask before adding a new dependency or changing the tech stack.
- Do not commit or push unless asked.
