/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/main.dart
 * Exact Purpose: Application entry point initializing AppStateProvider,
 *   bilingual theme (Plus Jakarta Sans + Cairo), and Animated SplashScreen.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   wasl_theme.dart, splash_screen.dart.
 * Key Widgets: WaslApp.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/wasl_models.dart';
import 'screens/splash_screen.dart';
import 'services/app_state_provider.dart';
import 'services/health_activity_service.dart';
import 'theme/wasl_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppStateProvider();
  await appState.initialize();

  final healthService = HealthActivityService();
  await healthService.initialize();
  healthService.onFallDetected = () {
    appState.simulateDetection(SoundTier.tier1Danger);
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: healthService),
      ],
      child: const WaslApp(),
    ),
  );
}

class WaslApp extends StatelessWidget {
  const WaslApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.select<AppStateProvider, bool>((s) => s.isArabic);
    return MaterialApp(
      title: 'Wasl • وصل',
      debugShowCheckedModeBanner: false,
      theme: WaslTheme.buildTheme(isArabic: isArabic),
      home: const SplashScreen(),
    );
  }
}
