// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'features/home/home_page.dart';
import 'features/insights/insights_page.dart';
import 'features/lock/lock_gate.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/settings/settings_page.dart';
import 'features/splash/splash_page.dart';
import 'features/transactions/transactions_page.dart';
import 'platform/ingestion_lifecycle.dart';
import 'state/providers.dart';
import 'ui/theme.dart';

/// Application root. Requires [databaseProvider] and [queueApiProvider] to be
/// overridden by the enclosing `ProviderScope`.
class ArthiqApp extends ConsumerWidget {
  const ArthiqApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(gateSyncProvider);
    return ScreenUtilInit(
      designSize: Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) => MaterialApp(
        title: 'Arthiq',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: LockGate(
          child: IngestionLifecycle(
            onTrigger: (_) => ref.read(ingestionProvider.notifier).run(),
            child: const _Root(),
          ),
        ),
      ),
    );
  }
}

/// How long the brand splash stays up at minimum. Tests set it to zero.
final splashDurationProvider = Provider<Duration>(
  (_) => Duration(milliseconds: 2000),
);

/// Decides the first screen without any login: the local `onboarded` flag in
/// the on-device database tells a first launch from a returning user.
class _Root extends ConsumerStatefulWidget {
  const _Root();

  @override
  ConsumerState<_Root> createState() => _RootState();
}

class _RootState extends ConsumerState<_Root> {
  Timer? _timer;
  late bool _splashDone;

  @override
  void initState() {
    super.initState();
    final d = ref.read(splashDurationProvider);
    _splashDone = d == Duration.zero;
    if (!_splashDone) {
      _timer = Timer(d, () {
        if (mounted) setState(() => _splashDone = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final Widget child;
    if (!_splashDone) {
      child = SplashPage();
    } else {
      child = settings.when(
        loading: () => SplashPage(),
        error: (_, _) =>
            Scaffold(body: Center(child: Text('Could not open data'))),
        data: (s) => s.onboarded ? const _Shell() : OnboardingPage(),
      );
    }
    return AnimatedSwitcher(
      duration: Duration(milliseconds: 300),
      child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        onOpenTransactions: () => setState(() => _i = 1),
        onOpenSettings: () => setState(() => _i = 3),
      ),
      TransactionsPage(),
      InsightsPage(),
      SettingsPage(),
    ];
    return Scaffold(
      body: IndexedStack(index: _i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
