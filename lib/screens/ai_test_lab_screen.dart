/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/ai_test_lab_screen.dart
 * Exact Purpose: Live AI Sound Testing Lab for 2-phone acoustic testing:
 *   displays real-time 4-class neural network probability bars, live dB,
 *   Phone/Band/Dual-Fusion source toggles, and Force Trigger Hardware Tier.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   wasl_models.dart, wasl_theme.dart.
 * Key Widgets: AiTestLabScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/wasl_models.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class AiTestLabScreen extends StatelessWidget {
  const AiTestLabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final probs = state.liveProbabilities;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.isArabic ? 'مختبر اختبار الذكاء الاصطناعي' : 'AI Sound Testing Lab'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.aiEngine.isModelLoaded
                            ? 'TFLite Active: wasl_brain.tflite • Input ${state.aiEngine.inputShapeStr} -> Output ${state.aiEngine.outputShapeStr} • ${state.aiEngine.lastInferenceMs} ms'
                            : 'DSP Spectral Active (${state.aiEngine.lastInferenceMs} ms)',
                        style: const TextStyle(
                          color: WaslColors.electricCyan,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.ambientDb.toStringAsFixed(1)} dB • 16kHz PCM',
                        style: const TextStyle(color: WaslColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                  const Icon(Icons.psychology, color: WaslColors.electricCyan, size: 32),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Live 4-Class Probability Bars
            Container(
              padding: const EdgeInsets.all(16),
              decoration: WaslTheme.glassCard(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.isArabic ? 'احتمالات الشبكة العصبية المباشرة' : 'Live Neural Class Probabilities',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 14),
                  _ProbBar(
                    label: state.isArabic ? 'صوت عادي (الفئة 1)' : 'Tier 1 — Normal',
                    value: probs.length > 1 ? probs[1] : 0.0,
                    color: WaslColors.tier3Normal,
                  ),
                  _ProbBar(
                    label: state.isArabic ? 'تنبيه متوسط (الفئة 2)' : 'Tier 2 — Attention',
                    value: probs.length > 2 ? probs[2] : 0.0,
                    color: WaslColors.tier2Attention,
                  ),
                  _ProbBar(
                    label: state.isArabic ? 'خطر حرج (الفئة 3)' : 'Tier 3 — Danger',
                    value: probs.length > 3 ? probs[3] : 0.0,
                    color: WaslColors.tier1Danger,
                  ),
                  _ProbBar(
                    label: state.isArabic ? 'هدوء / خلفية' : 'Silence / Background',
                    value: probs.isNotEmpty ? probs[0] : 0.0,
                    color: WaslColors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Dual-Source Selector
            Container(
              padding: const EdgeInsets.all(16),
              decoration: WaslTheme.glassCard(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.isArabic ? 'مصدر الاستماع المزدوج' : 'Dual-Source Audio Fusion',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  SwitchListTile(
                    title: Text(state.isArabic ? 'مايك الهاتف (نشط)' : 'Phone Mic'),
                    value: state.phoneMicEnabled,
                    activeColor: WaslColors.electricCyan,
                    onChanged: state.togglePhoneMic,
                  ),
                  SwitchListTile(
                    title: Text(state.isArabic ? 'مايك السوار (BLE)' : 'Band Mic (BLE)'),
                    value: state.bandMicEnabled,
                    activeColor: WaslColors.royalViolet,
                    onChanged: state.toggleBandMic,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'AI Sensitivity: ${state.aiSensitivity < 0.35 ? "Low" : state.aiSensitivity > 0.65 ? "High" : "Balanced"}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    value: state.aiSensitivity,
                    min: 0.0,
                    max: 1.0,
                    divisions: 2,
                    activeColor: WaslColors.electricCyan,
                    onChanged: state.setAiSensitivity,
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await state.calibrateRoomSilence();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Room Silence calibrated at ${state.aiEngine.roomNoiseFloorDb.round()} dB'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.tune),
                    label: const Text('Calibrate Room Silence (3s)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Force Trigger Hardware Tier
            Text(
              state.isArabic ? 'اختبار اهتزاز السوار يدوياً' : 'Force Trigger Hardware Tier',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => state.simulateDetection(SoundTier.tier1Normal),
                    style: ElevatedButton.styleFrom(backgroundColor: WaslColors.tier3Normal),
                    child: const Text('T1', style: TextStyle(color: Colors.black)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => state.simulateDetection(SoundTier.tier2Attention),
                    style: ElevatedButton.styleFrom(backgroundColor: WaslColors.tier2Attention),
                    child: const Text('T2', style: TextStyle(color: Colors.black)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => state.simulateDetection(SoundTier.tier3Danger),
                    style: ElevatedButton.styleFrom(backgroundColor: WaslColors.tier1Danger),
                    child: const Text('T3', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProbBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _ProbBar({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final pct = (value * 100).clamp(0, 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Text('$pct%', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: WaslColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
