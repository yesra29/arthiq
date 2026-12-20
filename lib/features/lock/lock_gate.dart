// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';

import '../../state/providers.dart';

/// Authenticates the user on start and whenever the app returns from the
/// background, when the app lock is enabled.
abstract interface class Authenticator {
  /// True when the phone has a screen lock (PIN, pattern, password) or
  /// biometrics set up, so that authentication can actually be asked for.
  Future<bool> isAvailable();
  Future<bool> authenticate();
}

class DeviceAuthenticator implements Authenticator {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate() async {
    try {
      if (!await isAvailable()) return false;
      return await _auth.authenticate(localizedReason: 'Unlock Arthiq');
    } catch (_) {
      return false;
    }
  }
}

final authenticatorProvider = Provider<Authenticator>(
  (ref) => DeviceAuthenticator(),
);

class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  bool _locked = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system auth dialog itself pauses the app, so only lock on `hidden`
    // when no prompt is showing.
    if (state == AppLifecycleState.paused && !_busy) {
      setState(() => _locked = true);
    }
  }

  Future<void> _unlock() async {
    if (_busy) return;
    _busy = true;
    final auth = ref.read(authenticatorProvider);
    // If the phone's screen lock was removed since App lock was turned on,
    // there is nothing to authenticate with: do not lock the user out.
    final ok = !await auth.isAvailable() || await auth.authenticate();
    _busy = false;
    if (mounted && ok) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    if (settings == null) return Scaffold();
    if (!settings.lockEnabled) {
      _locked = false; // turning the lock on does not lock the current session
      return widget.child;
    }
    if (!_locked) return widget.child;
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    return Scaffold(
      backgroundColor: forest,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(32.w),
          child: Column(
            children: [
              Spacer(),
              ArthiqLogo(size: 96.r),
              SizedBox(height: 16.h),
              Text(
                'Arthiq',
                style: TextStyle(
                  color: cream,
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Locked to keep your finances private',
                style: TextStyle(color: cream.withValues(alpha: 0.7)),
              ),
              Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: sunshine,
                  foregroundColor: forest,
                  minimumSize: Size(double.infinity, 56),
                ),
                onPressed: _unlock,
                icon: Icon(Icons.fingerprint),
                label: Text('Unlock'),
              ),
              SizedBox(height: 8.h),
              Text(
                'Uses your fingerprint, face or phone screen lock.',
                style: TextStyle(
                  color: cream.withValues(alpha: 0.6),
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
