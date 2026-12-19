import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/home/home_page.dart';
import 'features/insights/insights_page.dart';
import 'features/lock/lock_gate.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/settings/settings_page.dart';
import 'features/transactions/transactions_page.dart';
import 'platform/ingestion_lifecycle.dart';
import 'state/providers.dart';

/// Application root. Requires [databaseProvider] and [queueApiProvider] to be
/// overridden by the enclosing `ProviderScope`.
class ArthiqApp extends ConsumerWidget {
  const ArthiqApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(gateSyncProvider);
    return MaterialApp(
      title: 'Arthiq',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),
      home: LockGate(
        child: IngestionLifecycle(
          onTrigger: (_) => ref.read(ingestionProvider.notifier).run(),
          child: const _Root(),
        ),
      ),
    );
  }
}

class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return settings.when(
      loading: () => const Scaffold(),
      error: (_, _) =>
          const Scaffold(body: Center(child: Text('Could not open data'))),
      data: (s) => s.onboarded ? const _Shell() : const OnboardingPage(),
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
    const pages = [
      HomePage(),
      TransactionsPage(),
      InsightsPage(),
      SettingsPage(),
    ];
    return Scaffold(
      body: IndexedStack(index: _i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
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
