/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/main.dart
 * Exact Purpose: Crash-proof application entry point with 4-second timeout
 *   guards around AppStateProvider & HealthActivityService initialization.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   health_activity_service.dart, wasl_theme.dart, splash_screen.dart.
 * Key Widgets: WaslApp.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/splash_screen.dart';
import 'services/app_state_provider.dart';
import 'services/health_activity_service.dart';
import 'theme/wasl_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppStateProvider();
  try {
    await appState.initialize().timeout(const Duration(seconds: 4));
  } catch (e) {
    debugPrint('[Wasl Boot] AppState init timeout/error: $e');
  }

  final healthService = HealthActivityService();
  try {
    await healthService.initialize().timeout(const Duration(seconds: 4));
    healthService.onFallDetected = () {
      appState.triggerAutoSos();
    };
  } catch (e) {
    debugPrint('[Wasl Boot] HealthService init timeout/error: $e');
  }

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
      title: 'Wasl',
      debugShowCheckedModeBanner: false,
      theme: WaslTheme.buildTheme(isArabic: isArabic),
      home: const SplashScreen(),
    );
  }
}
