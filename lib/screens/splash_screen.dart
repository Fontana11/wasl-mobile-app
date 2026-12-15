/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/splash_screen.dart
 * Exact Purpose: Animated Launch Splash Screen featuring the glowing Wasl
 *   (وصل) SVG logo, concentric expanding acoustic-to-haptic ripple rings,
 *   and smooth transition into the main navigation shell.
 * Connected Files & Dependencies: flutter_svg, wasl_theme.dart, main_shell.dart.
 * Key Widgets: SplashScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import '../theme/wasl_theme.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    Future.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, __, ___) => const MainShell(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WaslColors.obsidian,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, __) {
            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(280, 280),
                  painter: _RipplePainter(_controller.value),
                ),
                Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: WaslColors.surface,
                    border: Border.all(color: WaslColors.electricCyan, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: WaslColors.electricCyan.withOpacity(0.35),
                        blurRadius: 32,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(14),
                  child: ClipOval(
                    child: Image.asset('assets/images/wasl_app_icon.png', fit: BoxFit.cover),
                  ),
                ),
                const Positioned(
                  bottom: 12,
                  child: Text(
                    'WASL • وصل',
                    style: TextStyle(
                      color: WaslColors.electricCyan,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3.0,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final double progress;
  _RipplePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 3; i++) {
      final p = (progress + i / 3) % 1.0;
      final radius = 54 + p * 85;
      final paint = Paint()
        ..color = (i.isEven ? WaslColors.electricCyan : WaslColors.royalViolet)
            .withOpacity((1.0 - p) * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter old) => old.progress != progress;
}
