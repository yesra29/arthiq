# Arthiq

A personal, local-first spending tracker for Android. It watches your bank and
payment alerts, records every credit and debit automatically, and shows
monthly totals per account and overall. There is no backend: your financial
data never leaves the device.

## Principles

- **Local-first.** No servers, analytics or network calls for transaction data.
- **Automatic.** Add your accounts once. Transactions are saved as final; there
  is no inbox and no confirmation step.
- **Transfers are not spending.** Money moved between your own accounts is
  excluded from income and spend.
- **Strict filtering.** Only messages that pass a sender/app check and a
  transaction content check are ever stored. OTPs and verification codes are
  never stored. Message text is never logged.

## Repository layout

This is a single Flutter project at the repository root, with one `pubspec.yaml`.

```
lib/
  parser/     SMS / notification text -> transaction (pure Dart, integer minor units)
  statement/  bank statement PDF -> rows, layout parsing, idempotent import
  domain/     models, capture gates, account mapping, de-duplication,
                transfer detection, categories, totals, ingestion service
  data/       Drift database, repositories, settings, native-queue importer
  state/      Riverpod providers
  features/   onboarding, home, transactions, insights, settings, lock, accounts
  platform/   Pigeon bindings and app-lifecycle ingestion trigger
pigeons/        Pigeon definition for the Kotlin <-> Dart API
android/ ios/ web/ windows/ linux/ macos/  platform projects (Kotlin capture code lives in android/)
assets/      bundled assetsKotlin: capture queue, drain worker, Pigeon host
test/         parser/, domain/, data/ and app tests
```

## Capture architecture

1. Kotlin capture points apply the gates, then write accepted messages to a
   Kotlin-owned SQLite queue (`capture_queue.db`).
2. Dart owns the Drift database. It imports queue rows over Pigeon and
   acknowledges (deletes) them only after the Drift transaction commits. The
   native row id is a unique key, so a replay after a crash is harmless.
3. Import runs on app start and resume (the reliable path). A custom AndroidX
   WorkManager worker also boots a headless Flutter engine to import in the
   background (best effort).
4. Kotlin never opens the Drift file.

Capture points, identical in every build: a notification listener
(allow-listed payment and bank apps; messaging apps are not a source), an SMS receiver (`RECEIVE_SMS`) and
a user-triggered backfill of the last three months of SMS (`READ_SMS`). The
`store` and `full` flavours share all code, the manifest and every capability;
they differ only in packaging (application ID, version name, signing key).
Each capture permission is requested only after a prominent in-app disclosure
and an explicit "Agree and continue". The Kotlin gates are a port of the Dart gates and are checked against a shared
corpus (`test/fixtures/gate_parity.json`). Debug builds also include a
receiver that injects test rows (gates still apply).

## Features

Onboarding with explicit capture disclosures, account management (only the
last 4 digits are kept), a month dashboard with per-account cards, a filterable
transaction list with edit, delete and manual add, insights (categories,
six-month trend, top merchants), settings (capture status, notification-app
and sender allow-lists, app lock, SMS backfill, preferred currency, manual
exchange rates, statement import).

### Currencies

Every transaction keeps its original amount and ISO 4217 currency; INR is the
default. Foreign amounts are recognised only from ISO codes and unambiguous
symbols. An ambiguous symbol such as `$` is never guessed: the transaction is
kept with an unknown currency and you are asked to confirm it. Totals and
insights are shown in one preferred currency. Conversion uses exchange rates
you type in yourself (no rate is ever looked up online and the app has no
network permission); the converted amount is stored per transaction and does
not change when later rates are added. Transactions without a usable rate are
reported as unconverted and left out of totals.

### Statement import (PDF)

Settings > Statements > Import bank statement. The PDF is chosen through the
system document picker, read into memory, parsed on the device and never
written to disk or uploaded. You see a preview (period, counts, whether
opening balance + credits - debits equals the closing balance, the difference
shown as-is) and nothing is stored until you press Import.

- Re-importing a statement adds nothing. Rows that match a captured SMS or
  notification are merged into it (verified, missing fields filled, your edits
  kept). Rows matching a transaction you added by hand are flagged as possible
  duplicates and skipped unless you tick them. Suggested transfers between your
  own accounts are off until you opt in.
- Password-protected PDFs ask for the password, which is kept in memory only.
- Scanned (image-only) PDFs are detected and reported as unsupported; there is
  no OCR.
- If the statement does not state its currency you must confirm it.
- Layouts for HDFC, ICICI, SBI, Axis and Kotak exist, but they are built and
  tested against **synthetic** fixtures only. They have not been validated on
  real statements, so a given statement may be rejected or misread; always
  check the preview's reconciliation line.

## Verification status

- Verified (run on a Linux machine): Dart code, Drift import logic, widget
  flows, Pigeon and Drift code generation, `flutter analyze`, `flutter test`,
  and the pure-Kotlin gates (compiled and run on a JVM against the corpus).
- **Not verified:** Android compilation of the Kotlin code and Gradle setup,
  and every real-device behaviour: the headless-engine worker, WorkManager
  timing and quotas, notification-listener and SMS delivery, behaviour after
  swipe-away, reboot and force-stop, and OEM battery managers
  (Xiaomi/Oppo/Vivo/Samsung). Do not treat the background architecture as
  device-tested. Android treats a force-stopped app as stopped: messages that
  arrive then are not delivered.

## Run on Android

One-time setup on your machine:

1. Install Flutter (stable), Android Studio and the Android SDK (Android Studio
   installs the SDK and a JDK 17+ for you).
2. Run `flutter doctor` and fix anything it flags; accept licences with
   `flutter doctor --android-licenses`.
3. Open the repository root folder in Android Studio. Android
   Studio writes `android/local.properties` with your SDK paths itself; that
   file is machine-specific and never committed.
4. `flutter pub get`.

Run (a phone with USB debugging, or an emulator):

```bash
flutter run --flavor store   # Play flavour (applicationId dev.arthiq.arthiq)
flutter run --flavor full    # personal flavour (applicationId ...arthiq.full)
# Both have the same features, including SMS capture.
```

`store` is the default flavour, so the IDE's Run button works. To run `full`
from Android Studio, edit the run configuration and put `--flavor full` in
"Additional run args". After installing, open Arthiq and grant notification
access when onboarding asks. To exercise capture without a real payment, a
debug build accepts an injected test message (the gates still apply).

## Develop

Requires Flutter (stable) with the Android SDK.

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

After editing `pigeons/queue_api.dart` or the Drift tables:

```bash
dart run pigeon --input pigeons/queue_api.dart
dart run build_runner build
```

Test fixtures are synthetic. Never commit real SMS text, names, account numbers
or VPAs.

## Release builds and signing

Release builds need signing keys. Copy `android/key.properties.example` to
`android/key.properties` (git-ignored, as are `*.jks`/`*.keystore`) and fill it
in. A release build fails with a clear message if the key for its flavour is
missing; it never falls back to the debug key.

```bash
flutter build appbundle --release --flavor store   # Google Play (upload key)
flutter build apk --release --flavor full          # direct install (personal key)
```

The `store` and `full` apps have different application IDs and signing keys, so
they install side by side and keep separate data.

## Google Play

The app declares `READ_SMS` and `RECEIVE_SMS`, which Play restricts. Before
publishing, the Play Console Permissions Declaration Form must be approved for
"SMS-based money management" (subject to Google's review; approval is not
guaranteed). If it is rejected, the Play release is held: no reduced build is
published. The notification listener must also be described in the privacy
policy and Data safety form. See Google's "Use of SMS or Call Log permission
groups" and "Permissions and APIs that Access Sensitive Information" policies.
