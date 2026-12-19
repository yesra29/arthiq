# Arthiq

A personal, local-first spending tracker for Android (Flutter). All financial
data stays on the device. The authoritative specification is
[`CLAUDE.md`](CLAUDE.md); read it before changing anything.

## Status

| Phase | State |
|---|---|
| 0 Setup | done |
| 1 `bank_sms_parser` | done |
| 2 `arthiq_domain` (pure-Dart domain logic) | done |
| 3 Investigation 1.3.1 (background ingestion) | not started, needs approval |
| 4+ Flutter app, Drift, native capture | not started |

## Layout

```
CLAUDE.md                     project spec and conventions
TOOLCHAIN.md                  Flutter/Dart versions used
packages/bank_sms_parser/     pure-Dart SMS/notification parser (publishable)
packages/arthiq_domain/       pure-Dart domain logic; stand-in for /app/lib/domain
```

`/app` (the Flutter project) does not exist yet.

## Develop

Install the Flutter version in `TOOLCHAIN.md`, then for each package:

```bash
cd packages/bank_sms_parser   # or packages/arthiq_domain
dart pub get
dart format --set-exit-if-changed .
dart analyze
dart test
```

Test fixtures are synthetic. Never commit real SMS text, names, account
numbers or VPAs. Message bodies must never be logged.
