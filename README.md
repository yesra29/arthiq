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
  parser/     SMS / notification text -> transaction (pure Dart, integer paise)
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
(allow-listed payment, bank and SMS apps), an SMS receiver (`RECEIVE_SMS`) and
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
and sender allow-lists, app lock, SMS backfill).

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
cd app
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
