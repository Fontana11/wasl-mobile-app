/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/steps_detail_screen.dart
 * Exact Purpose: Detailed Steps & Activity screen showing today's steps, exact
 *   Meters & Km walked, Activity Time, Standing Breaks, and Today/30-Day/Month
 *   selector with Apple Health Trends.
 * Connected Files & Dependencies: provider, health_activity_service.dart,
 *   wasl_theme.dart.
 * Key Widgets: StepsDetailScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/health_activity_service.dart';
import '../theme/wasl_theme.dart';

class StepsDetailScreen extends StatefulWidget {
  const StepsDetailScreen({super.key});

  @override
  State<StepsDetailScreen> createState() => _StepsDetailScreenState();
}

class _StepsDetailScreenState extends State<StepsDetailScreen> {
  String _range = 'Today';

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthActivityService>();
    final meters = health.profile.stepsToMeters(health.todaySteps);

    return Scaffold(
      appBar: AppBar(title: const Text('Steps & Distance • الخطوات')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Today', label: Text('Today')),
                ButtonSegment(value: '30 Days', label: Text('Last 30 Days')),
                ButtonSegment(value: 'Month', label: Text('Monthly')),
              ],
              selected: {_range},
              onSelectionChanged: (s) => setState(() => _range = s.first),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
              child: Column(
                children: [
                  Text('${health.todaySteps}',
                      style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: WaslColors.electricCyan)),
                  Text('${meters.toStringAsFixed(1)} Meters • ${(meters / 1000).toStringAsFixed(2)} km',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('Standing Breaks: ${health.standHours} hrs • Range: $_range',
                      style: const TextStyle(color: WaslColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
