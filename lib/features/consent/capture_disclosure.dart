import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';
import '../../ui/theme.dart';

/// Prominent in-app disclosures shown immediately before Android asks for a
/// sensitive permission. They are not dismissible by tapping away or pressing
/// back: only an explicit "Agree and continue" counts as consent.
Future<bool> _show(
  BuildContext context, {
  required Key key,
  required IconData icon,
  required String title,
  required List<String> points,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        key: key,
        icon: Icon(icon, color: forest, size: 32.r),
        title: Text(title, textAlign: TextAlign.center),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in points)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 2.h, right: 8.w),
                        child: Icon(
                          Icons.check_circle,
                          size: 16.r,
                          color: forest,
                        ),
                      ),
                      Expanded(child: Text(p)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('disclosure-decline'),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            key: const Key('disclosure-agree'),
            style: FilledButton.styleFrom(minimumSize: Size(0, 44.h)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Agree and continue'),
          ),
        ],
      ),
    ),
  );
  return ok == true;
}

/// Shown right before the SMS permission request.
Future<bool> confirmSmsDisclosure(BuildContext context) => _show(
  context,
  key: const Key('sms-disclosure'),
  icon: Icons.sms_outlined,
  title: 'Arthiq reads your bank SMS',
  points: const [
    'Arthiq reads incoming SMS and, if you choose, your last 3 months of SMS, '
        'to find bank and card transaction messages. This works even when the '
        'app is closed.',
    'Only messages from recognised bank senders that contain a transaction '
        'are kept. Everything else is discarded immediately.',
    'One-time passwords (OTPs) and personal messages are never stored.',
    'All of this stays on your phone. Nothing is uploaded, shared or sold, and '
        'there is no account or server.',
    'This is used only to build your spending record, which is Arthiq\'s main '
        'purpose. You can turn it off any time in Android settings.',
  ],
);

/// Shown right before opening Android's notification access screen.
Future<bool> confirmNotificationDisclosure(BuildContext context) => _show(
  context,
  key: const Key('notification-disclosure'),
  icon: Icons.notifications_active_outlined,
  title: 'Arthiq reads payment notifications',
  points: const [
    'Arthiq reads notifications, even when the app is closed, but only from '
        'the payment and bank apps on its allow-list.',
    'Notifications from all other apps are ignored without being read. Only '
        'payment alerts that contain a transaction are kept.',
    'All of this stays on your phone. Nothing is uploaded, shared or sold.',
    'You can turn it off any time in Android notification access settings.',
  ],
);

/// Disclosure, then Android's notification-access screen.
Future<void> enableNotificationAccess(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!await confirmNotificationDisclosure(context)) return;
  await ref.read(queueApiProvider).openNotificationAccessSettings();
  ref.invalidate(captureStatusProvider);
}

/// Disclosure, then the SMS permission prompt. Returns whether it was granted.
Future<bool> enableSmsCapture(BuildContext context, WidgetRef ref) async {
  if (!await confirmSmsDisclosure(context)) return false;
  final granted = await ref.read(queueApiProvider).requestSmsPermission();
  ref.invalidate(captureStatusProvider);
  return granted;
}
