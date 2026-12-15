/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/home_dashboard_screen.dart
 * Exact Purpose: State-driven WHOOP + Oura dashboard with zero fake metrics
 *   when disconnected, live Phone Mic dB meter, AI status pill linking to
 *   AiTestLabScreen, Focus Mode, Medical ID & Bedside Mode shortcuts.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   whoop_telemetry_ring.dart, ai_test_lab_screen.dart,
 *   emergency_id_modal.dart, bedside_mode_screen.dart.
 * Key Widgets: HomeDashboardScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/wasl_models.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';
import '../widgets/whoop_telemetry_ring.dart';
import 'ai_test_lab_screen.dart';
import 'bedside_mode_screen.dart';
import 'emergency_id_modal.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final s = AppStrings(state.isArabic);

    final batText = state.isBandConnected && state.batteryLevel != null
        ? '${state.batteryLevel}%'
        : '--%';
    final batProgress = state.isBandConnected && state.batteryLevel != null
        ? state.batteryLevel! / 100.0
        : 0.0;

    final obsText = state.isBandConnected && state.obstacleDistanceCm != null
        ? '${state.obstacleDistanceCm} cm'
        : (state.isArabic ? 'بانتظار السوار' : 'Waiting');
    final obsProgress = state.isBandConnected && state.obstacleDistanceCm != null
        ? (1.0 - (state.obstacleDistanceCm! / 250.0)).clamp(0.1, 1.0)
        : 0.0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.appName,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: WaslColors.textPrimary,
                      ),
                    ),
                    Text(
                      state.isBandConnected ? s.bandConnected : s.phoneMicGuard,
                      style: TextStyle(
                        fontSize: 12,
                        color: state.isBandConnected
                            ? WaslColors.electricCyan
                            : WaslColors.tier2Sky,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _HeaderChip(
                  icon: Icons.medical_information_outlined,
                  label: s.medicalIdBtn,
                  color: WaslColors.tier1Danger,
                  onTap: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const EmergencyIdModal(),
                  ),
                ),
                const SizedBox(width: 8),
                _HeaderChip(
                  icon: Icons.nightlight_round,
                  label: s.bedsideBtn,
                  color: WaslColors.royalViolet,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BedsideModeScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: state.toggleLanguage,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: WaslColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: WaslColors.borderHairline),
                    ),
                    child: Text(
                      state.isArabic ? 'EN' : 'عربي',
                      style: const TextStyle(
                        color: WaslColors.electricCyan,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Live AI Brain Status Pill -> Opens AI Sound Testing Lab
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiTestLabScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
                child: Row(
                  children: [
                    const Icon(Icons.psychology, color: WaslColors.electricCyan, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.aiEngine.isModelLoaded
                            ? 'Wasl AI: wasl_brain.tflite Active • Tap for Lab'
                            : 'Wasl AI: DSP Active • Tap for Test Lab',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: WaslColors.electricCyan,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: WaslColors.textSecondary, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Hero WHOOP Telemetry Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: WaslTheme.glassCard(
                borderColor: state.isGuardActive
                    ? WaslColors.borderGlow
                    : WaslColors.borderHairline,
                glowColor: state.isGuardActive ? WaslColors.electricCyan : null,
              ),
              child: Row(
                children: [
                  WhoopTelemetryRing(
                    progress: state.isGuardActive
                        ? ((state.ambientDb - 25) / 85).clamp(0.1, 1.0)
                        : 0.0,
                    color: state.isGuardActive
                        ? WaslColors.electricCyan
                        : WaslColors.textMuted,
                    centerChild: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${state.ambientDb.round()}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: WaslColors.textPrimary,
                          ),
                        ),
                        const Text(
                          'dB',
                          style: TextStyle(
                            fontSize: 11,
                            color: WaslColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.isGuardActive ? s.protectionActive : s.protectionPaused,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Phone Mic: ${state.phoneMicEnabled ? "Active" : "Off"} • Band: ${state.isBandConnected ? "Connected" : "Standby"}',
                          style: const TextStyle(fontSize: 11, color: WaslColors.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: state.toggleGuard,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isGuardActive
                                ? WaslColors.surfaceElevated
                                : WaslColors.electricCyan,
                            foregroundColor: state.isGuardActive
                                ? WaslColors.textPrimary
                                : WaslColors.obsidian,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(state.isGuardActive ? Icons.pause : Icons.play_arrow, size: 18),
                          label: Text(
                            state.isGuardActive
                                ? (state.isArabic ? 'إيقاف مؤقت' : 'Pause Guard')
                                : (state.isArabic ? 'تفعيل الحماية' : 'Activate'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3 Telemetry Mini-Rings (Zero fake metrics when disconnected)
            Row(
              children: [
                Expanded(
                  child: _MiniMetricCard(
                    title: s.batteryLevel,
                    value: batText,
                    progress: batProgress,
                    color: !state.isBandConnected
                        ? WaslColors.textMuted
                        : (state.batteryLevel ?? 100) <= 20
                            ? WaslColors.tier1Danger
                            : WaslColors.tier3Normal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniMetricCard(
                    title: s.obstacleRadar,
                    value: obsText,
                    progress: obsProgress,
                    color: !state.isBandConnected
                        ? WaslColors.textMuted
                        : (state.obstacleDistanceCm ?? 200) < 60
                            ? WaslColors.tier2Attention
                            : WaslColors.tier2Sky,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniMetricCard(
                    title: s.safeStreak,
                    value: '${state.safetyStreakDays} ${s.days}',
                    progress: (state.safetyStreakDays / 30).clamp(0.1, 1.0),
                    color: WaslColors.royalViolet,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Focus / Cinema Mode Toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: WaslTheme.glassCard(),
              child: Row(
                children: [
                  const Icon(Icons.movie_filter_outlined, color: WaslColors.royalViolet),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.focusMode, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(s.focusModeDesc,
                            style: const TextStyle(fontSize: 11, color: WaslColors.textSecondary)),
                      ],
                    ),
                  ),
                  Switch(
                    value: state.focusMode,
                    activeColor: WaslColors.electricCyan,
                    onChanged: (_) => state.toggleFocusMode(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            Text(
              s.recentAlerts,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (state.recentAlerts.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: WaslTheme.glassCard(),
                child: Text(
                  state.isArabic
                      ? 'لا توجد تنبيهات بعد — الحماية الصوتية تراقب محيطك الآن.'
                      : 'No alerts yet — Acoustic AI is actively monitoring.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: WaslColors.textSecondary),
                ),
              )
            else
              ...state.recentAlerts.take(6).map((alert) {
                final color = alert.tier == SoundTier.tier3Danger
                    ? WaslColors.tier1Danger
                    : alert.tier == SoundTier.tier2Attention
                        ? WaslColors.tier2Attention
                        : WaslColors.tier3Normal;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: WaslTheme.glassCard(borderColor: color.withOpacity(0.4)),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          state.isArabic ? alert.labelAr : alert.labelEn,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(alert.source,
                          style: const TextStyle(fontSize: 11, color: WaslColors.textSecondary)),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _HeaderChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.45)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _MiniMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final double progress;
  final Color color;

  const _MiniMetricCard({
    required this.title,
    required this.value,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: WaslTheme.glassCard(),
      child: Column(
        children: [
          WhoopTelemetryRing(
            size: 56,
            strokeWidth: 5,
            progress: progress,
            color: color,
            centerChild: Text(
              value.split(' ').first,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: WaslColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
