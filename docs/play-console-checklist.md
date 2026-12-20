# Google Play Console checklist (preparation only)

Nothing here has been submitted. Complete device testing first
(`docs/device-test-checklist.md`). If the SMS permission declaration is
rejected, **hold the Play release**; do not ship a reduced build to work around
it without a fresh decision.

## Facts the forms must match (from the app as built)
- Application ID `dev.arthiq.arthiq` (flavour `store`). The `full` flavour is
  not distributed on Play.
- Permissions: `RECEIVE_SMS`, `READ_SMS`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`,
  `FOREGROUND_SERVICE`, `USE_BIOMETRIC`, `USE_FINGERPRINT`, `ACCESS_NETWORK_STATE`
  (WorkManager). Notification listener service is declared. **No `INTERNET`
  permission in the release manifest.**
- All financial data stays on the device. No account, backend, analytics, ads or
  cloud storage. Statement PDFs are read into memory and never stored or sent.
- Re-check these against the final merged manifest of the exact bundle you
  upload.

## 1. SMS permission declaration (Permissions Declaration Form)
- [ ] Core functionality: "SMS-based money management" (automatic expense
      tracking from bank transaction SMS). Confirm the exact category wording
      in the current form.
- [ ] Justification text: SMS is used only to detect completed bank debit/credit
      alerts from allow-listed senders; OTPs and non-transactional messages are
      discarded before storage; message bodies are never logged or uploaded.
- [ ] Explain why `READ_SMS` is needed (one-time backfill of the last 3 months,
      user-triggered) and `RECEIVE_SMS` (live capture).
- [ ] Prepare a demo video: onboarding disclosure, permission prompt, a
      transaction appearing from an SMS, and where the user can revoke access.
- [ ] Confirm the app is not (and does not claim to be) the default SMS app.
- [ ] Remember approval is at Google's discretion and not guaranteed.

## 2. Notification-listener disclosure
- [ ] The in-app prominent disclosure (shown before the system settings screen)
      states what is read (notifications from allow-listed payment and bank
      apps only), why, and that nothing leaves the device.
- [ ] Store listing and description mention notification access.
- [ ] Messaging apps (Google Messages, Samsung Messages) are not read through
      notifications.
- [ ] Verify the user can switch it off and the app keeps working.

## 3. Data safety form
- [ ] Data collected / shared: declare per the final app. Transaction, account
      (last 4 digits only) and SMS-derived data are processed on-device only;
      with no transmission off the device, answer the "collected" questions
      accordingly and re-read Google's current definitions (on-device processing
      rules) before answering.
- [ ] Data not shared with third parties; no data sold.
- [ ] Encryption in transit: not applicable (no network transfer); state it
      carefully and do not over-claim at-rest encryption unless implemented.
- [ ] Data deletion: uninstall removes all data; document any in-app delete.
- [ ] Re-audit transitive packages before answering (pdfrx pulls in url_launcher,
      http, crypto, archive, path_provider and others); confirm none make network
      calls in the release build.

## 4. Privacy policy requirements
- [ ] Public, stable HTTPS URL, linked in the store listing and in the app.
- [ ] Covers: what is read (bank SMS, payment/bank notifications, statement
      PDFs you choose), that processing is on-device, nothing uploaded, no
      analytics, no third-party sharing, retention (until deletion/uninstall),
      how to revoke permissions, deletion, and contact details for the developer.
- [ ] Mentions manual exchange rates (no online rate lookups) and that OTPs are
      never stored.
- [ ] Developer name and contact address are real and monitored.

## 5. Internal testing requirements
- [ ] Create a developer account and the app entry (`dev.arthiq.arthiq`).
- [ ] Enrol in Play App Signing. **Create a real upload keystore yourself and
      keep it safe; the keys used in automated builds so far are throwaway
      test keys and must never be used for release.**
- [ ] Build the bundle: `flutter build appbundle --release --flavor store` with
      the real upload key.
- [ ] Upload to the Internal testing track; add testers by email list.
- [ ] Complete App content: privacy policy, ads (none), app access, content
      rating questionnaire, target audience (not directed to children),
      financial-features declaration, data safety, permissions declaration.
- [ ] Check the pre-launch report and Android vitals; confirm target API level
      meets the current Play requirement (currently targets 36).
- [ ] New personal developer accounts may need a closed test with a minimum
      number of testers for a set period before production; verify the current
      policy.
- [ ] Do not promote beyond internal testing until device testing passes and the
      SMS declaration is approved.
