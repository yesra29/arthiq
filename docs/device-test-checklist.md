# Real-device test checklist

Status of every item below: **NOT YET RUN on a physical device.** Everything
in this app has so far been verified only by automated tests on a Linux
machine (Dart, Drift, widget flows, Kotlin gate unit tests, release builds
and merged-manifest inspection). Tick an item only after doing it on real
hardware, and record the device model, Android version and build flavour.

Test on at least one stock-Android device (Pixel) and one device with an
aggressive battery manager (Xiaomi, Oppo, Vivo or Samsung). Use synthetic or
your own messages; never paste real statements or messages into bug reports.

Builds: `store` (`dev.arthiq.arthiq`) and `full` (`dev.arthiq.arthiq.full`) must
behave identically; repeat the capture sections on both.

## 1. Incoming bank SMS capture
- [ ] Fresh install, onboarding: the SMS disclosure appears before the system
      permission prompt; "Agree and continue" is required.
- [ ] Grant SMS permission. Send yourself a bank-style debit SMS from an
      allow-listed sender: a transaction appears without any confirmation step.
- [ ] A credit SMS appears as income.
- [ ] An OTP / verification SMS is NOT stored (check transactions and capture
      counts).
- [ ] A promotional SMS, a due reminder and a failed-payment SMS are NOT stored.
- [ ] SMS from a non-allow-listed sender is NOT stored.
- [ ] Deny SMS permission: the app still works; notification capture and manual
      entry remain available.
- [ ] Backfill (last 3 months) imports plausible transactions once and does not
      duplicate on a second run.
- [ ] Google Messages / Samsung Messages notifications do NOT create
      transactions (messaging apps are not a notification source).

## 2. Bank and payment app notification capture
- [ ] Grant notification access through the disclosure flow.
- [ ] A notification from an allow-listed payment app (UPI) is captured.
- [ ] A notification from an allow-listed bank app is captured.
- [ ] A notification from a non-listed app is ignored.
- [ ] Revoking notification access in system settings is reflected in the
      Settings status dot.
- [ ] Notification text never appears in `adb logcat` (check for message bodies).

## 3. Background WorkManager execution
- [ ] With the app swiped away, send a bank SMS; after it is delivered, open the
      app: the transaction is present.
- [ ] Without opening the app, wait for the drain worker (and/or trigger it) and
      confirm the row is imported in the background (`adb shell dumpsys jobscheduler`
      or WorkManager inspector).
- [ ] Queue rows are removed only after import (kill the app mid-import; on the
      next run nothing is lost and nothing is doubled).

## 4. Headless Flutter engine
- [ ] The drain worker starts the `ingestMain` entrypoint with the app not
      running, completes, and the process exits without crashing.
- [ ] No crash or ANR in `adb logcat` while the headless engine runs; memory use
      stays reasonable.
- [ ] Opening the UI while the worker runs does not corrupt or lock the database.

## 5. Native capture queue and database persistence
- [ ] Captured items survive: app swipe-away, device reboot, low-memory kill.
- [ ] After a reboot with no app launch, new messages are still queued and later
      imported (BOOT_COMPLETED behaviour).
- [ ] Force-stop the app: messages that arrive while force-stopped are NOT
      delivered by Android (expected). Confirm the app recovers normally when
      next opened.
- [ ] Data survives an app update (install a newer build over the old one);
      database migration from the previous schema version succeeds.
- [ ] Uninstall removes all data; nothing is left on shared storage.

## 6. Duplicate detection
- [ ] The same transaction arriving as SMS and as a notification produces ONE
      transaction (merged).
- [ ] Two genuinely separate payments of the same amount at different times are
      both kept.
- [ ] A transfer between two of your own accounts is excluded from income and
      spend.
- [ ] Re-delivering the same SMS does not duplicate it.

## 7. Battery optimisation and restart behaviour
- [ ] With battery optimisation ON (default), capture still works while the
      device is idle (Doze) at least for SMS; note delays for background import.
- [ ] On the OEM-battery-manager device: with auto-start disabled, note whether
      capture stops; document the steps needed to keep it working.
- [ ] Restart the phone; capture works without opening the app (see 5).
- [ ] App lock: with lock enabled, the app locks on resume; capture still works
      while locked.

## 8. PDF import and currency calculations
- [ ] Settings > Statements > Import bank statement opens the system picker; no
      storage permission is requested.
- [ ] A real text-based statement from each bank you hold (HDFC, ICICI, SBI,
      Axis, Kotak). **Layouts are only tested against synthetic fixtures.**
      Record for each: parsed? row count correct? reconciliation line matches?
      Do not claim a bank as supported until this passes.
- [ ] A password-protected statement: wrong password message, then correct
      password opens it (this path has no automated test with a real encrypted
      file).
- [ ] A scanned / image-only PDF: clear "cannot be read" message, nothing stored.
- [ ] A PDF larger than 25 MB is refused.
- [ ] Statement that does not state a currency forces a confirmation.
- [ ] Import twice: the second import adds nothing.
- [ ] A statement row matching an earlier SMS transaction is merged into it, not
      duplicated; a row matching a manually added transaction is offered as a
      possible duplicate and skipped unless ticked.
- [ ] Cancel at the preview: nothing stored. Kill the app mid-import: no partial
      data.
- [ ] No PDF copy remains on the device afterwards (check app cache and
      `/sdcard` for stray files).
- [ ] Currencies: set a preferred currency; add a manual exchange rate; a
      foreign transaction shows its original amount and the converted amount;
      totals match a hand calculation. A transaction with no rate is reported
      as unconverted and excluded from totals. Adding a later rate does not
      change earlier stored conversions. An ambiguous `$` message asks for
      confirmation and is excluded until confirmed.
- [ ] Airplane mode: everything above still works (the app needs no network).
