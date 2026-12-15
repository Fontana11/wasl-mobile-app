/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/health_hub_screen.dart
 * Exact Purpose: Apple Watch + Xiaomi Mi Fitness Health Hub featuring 3
 *   Concentric Activity Rings, 6-Card Health Summary (Sleep, HR, BP, SpO2,
 *   Weight/BMI, Stress/Breathing), and Apple Watch Noise Safe Dose Monitor.
 * Connected Files & Dependencies: provider, health_activity_service.dart,
 *   app_state_provider.dart, whoop_telemetry_ring.dart, steps_detail_screen.dart.
 * Key Widgets: HealthHubScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../services/health_activity_service.dart';
import '../theme/wasl_theme.dart';
import '../widgets/whoop_telemetry_ring.dart';
import 'steps_detail_screen.dart';

class HealthHubScreen extends StatelessWidget {
  const HealthHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthActivityService>();
    final appState = context.watch<AppStateProvider>();
    final meters = health.profile.stepsToMeters(health.todaySteps);
    final isSafeNoise = appState.ambientDb < 75;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Health & Fitness • الصحة',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),

            // Apple Fitness 3 Concentric Rings Card
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StepsDetailScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        WhoopTelemetryRing(
                          size: 112,
                          strokeWidth: 8,
                          progress: (health.todaySteps / 8000).clamp(0.05, 1.0),
                          color: WaslColors.tier1Danger,
                          centerChild: const SizedBox(),
                        ),
                        WhoopTelemetryRing(
                          size: 86,
                          strokeWidth: 8,
                          progress: (health.standHours / 12).clamp(0.1, 1.0),
                          color: WaslColors.tier3Normal,
                          centerChild: const SizedBox(),
                        ),
                        WhoopTelemetryRing(
                          size: 60,
                          strokeWidth: 8,
                          progress: appState.isGuardActive ? 0.9 : 0.2,
                          color: WaslColors.electricCyan,
                          centerChild: const Icon(Icons.directions_walk, size: 18, color: WaslColors.electricCyan),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${health.todaySteps} Steps',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text('${meters.toStringAsFixed(0)} m (${(meters / 1000).toStringAsFixed(2)} km)',
                              style: const TextStyle(color: WaslColors.electricCyan, fontSize: 13)),
                          Text('Stand: ${health.standHours}/12 hrs • Tap for Details',
                              style: const TextStyle(color: WaslColors.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Apple Watch Noise Safe Dose Monitor
            Container(
              padding: const EdgeInsets.all(14),
              decoration: WaslTheme.glassCard(
                borderColor: isSafeNoise ? WaslColors.tier3Normal : WaslColors.tier1Danger,
              ),
              child: Row(
                children: [
                  Icon(Icons.hearing, color: isSafeNoise ? WaslColors.tier3Normal : WaslColors.tier1Danger),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Noise Dose: ${appState.ambientDb.round()} dB • ${isSafeNoise ? "Safe (<75 dB)" : "Loud Exposure!"}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 6-Card Health Summary Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.35,
              children: [
                _HealthCard(
                  icon: Icons.bedtime,
                  title: 'Sleep • النوم',
                  value: '${health.sleepHours} hrs',
                  color: WaslColors.royalViolet,
                ),
                _HealthCard(
                  icon: Icons.favorite,
                  title: 'Heart Rate • النبض',
                  value: health.heartRateBpm != null
                      ? '${health.heartRateBpm} BPM'
                      : '-- (No Data)',
                  color: WaslColors.tier1Danger,
                  onTap: () => health.logHeartRate(74),
                ),
                _HealthCard(
                  icon: Icons.bloodtype,
                  title: 'Blood Pressure',
                  value: '${health.bpSystolic}/${health.bpDiastolic} mmHg',
                  color: WaslColors.tier2Attention,
                  onTap: () => health.logBloodPressure(120, 78),
                ),
                _HealthCard(
                  icon: Icons.air,
                  title: 'SpO2 • أكسجين الدم',
                  value: health.spo2Percent != null
                      ? '${health.spo2Percent}%'
                      : '-- (No Data)',
                  color: WaslColors.tier2Sky,
                  onTap: () => health.logSpo2(98),
                ),
                _HealthCard(
                  icon: Icons.monitor_weight,
                  title: 'Weight & BMI',
                  value: '${health.profile.weightKg.round()} kg • BMI ${health.profile.bmi.toStringAsFixed(1)}',
                  color: WaslColors.tier3Normal,
                ),
                _HealthCard(
                  icon: Icons.self_improvement,
                  title: 'Stress • التوتر',
                  value: '${health.stressScore}/100 Calm',
                  color: WaslColors.electricCyan,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  const _HealthCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: WaslTheme.glassCard(borderColor: color.withOpacity(0.35)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 22),
            Text(title, style: const TextStyle(fontSize: 12, color: WaslColors.textSecondary)),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
