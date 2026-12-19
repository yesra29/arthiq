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

Everything lives in one Flutter app, `app/`, with a single `pubspec.yaml`.

```
app/
  lib/
    parser/     SMS / notification text -> transaction (pure Dart, integer paise)
    domain/     models, capture gates, account mapping, de-duplication,
                transfer detection, categories, totals, ingestion service
    data/       Drift database and the native-queue importer
    platform/   Pigeon bindings and app-lifecycle ingestion trigger
  pigeons/      Pigeon definition for the Kotlin <-> Dart API
  android/      Kotlin: capture queue, drain worker, Pigeon host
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

Status of the capture layer: the queue, worker, Pigeon API and importer are in
place. The SMS receiver, notification listener and the Kotlin port of the
capture gates are **not written yet**, so nothing in a release build writes to
the queue. Debug builds include a receiver that injects test rows.

## Verification status

- Verified (run on a Linux machine): Dart code, Drift import logic, Pigeon and
  Drift code generation, `flutter analyze`, `flutter test`.
- **Not verified:** Android compilation of the Kotlin code and Gradle setup,
  and every real-device behaviour: the headless-engine worker, WorkManager
  timing and quotas, notification-listener and SMS delivery, behaviour after
  swipe-away, reboot and force-stop, and OEM battery managers
  (Xiaomi/Oppo/Vivo/Samsung). Do not treat the background architecture as
  device-tested. Android treats a force-stopped app as stopped: messages that
  arrive then are not delivered.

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
