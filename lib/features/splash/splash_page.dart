// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';

/// Full-screen brand splash: the Arthiq mark and wordmark on cream. Matches
/// the native Android splash so the hand-over is seamless.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ArthiqLogo(size: 150.r),
            SizedBox(height: 12.h),
            Text(
              'arthiq',
              style: TextStyle(
                color: forest,
                fontSize: 34.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
