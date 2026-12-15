/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/acoustic_timeline_screen.dart
 * Exact Purpose: Apple Health-Style Acoustic Timeline & Daily Hearing Dose
 *   displaying chronological sound events with AI class, dB, and proximity.
 * Connected Files & Dependencies: provider, app_state_provider.dart, wasl_theme.dart.
 * Key Widgets: AcousticTimelineScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class AcousticTimelineScreen extends StatelessWidget {
  const AcousticTimelineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Acoustic Timeline • السجل الصوتي')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: state.recentAlerts.length,
        itemBuilder: (_, i) {
          final alert = state.recentAlerts[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: WaslTheme.glassCard(),
            child: Row(
              children: [
                const Icon(Icons.graphic_eq, color: WaslColors.electricCyan),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.isArabic ? alert.labelAr : alert.labelEn,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${alert.source} • ${(alert.confidence * 100).round()}%',
                          style: const TextStyle(fontSize: 11, color: WaslColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
