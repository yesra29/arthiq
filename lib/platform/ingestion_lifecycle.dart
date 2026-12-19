import 'package:material_ui/material_ui.dart';

/// Runs [onTrigger] on first build and whenever the app returns to the
/// foreground: the reliable fallback for background ingestion.
class IngestionLifecycle extends StatefulWidget {
  const IngestionLifecycle({
    super.key,
    required this.onTrigger,
    required this.child,
  });

  final Future<void> Function(String reason) onTrigger;
  final Widget child;

  @override
  State<IngestionLifecycle> createState() => _IngestionLifecycleState();
}

class _IngestionLifecycleState extends State<IngestionLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.onTrigger('start');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.onTrigger('resume');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
