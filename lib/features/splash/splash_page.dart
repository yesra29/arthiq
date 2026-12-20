import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';

/// Full-screen brand splash: the Arthiq mark and wordmark on cream. It starts
/// from the same logo as the native Android splash, then animates in.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  late final Animation<double> _logo = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, 0.5, curve: Curves.easeOutBack),
  );
  late final Animation<double> _word = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.35, 0.8, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _tag = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.6, 1, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                // Starts at the native splash's size, pops slightly, settles.
                scale: 0.9 + 0.1 * _logo.value,
                child: const ArthiqLogo(size: 150),
              ),
              const SizedBox(height: 12),
              Opacity(
                opacity: _word.value.clamp(0, 1),
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - _word.value)),
                  child: const Text(
                    'Arthiq',
                    style: TextStyle(
                      color: forest,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Opacity(
                opacity: _tag.value.clamp(0, 1),
                child: const Text(
                  'Expenses tracked, automatically.',
                  style: TextStyle(color: mutedGreen, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
