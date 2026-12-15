/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/lecture_mode_screen.dart
 * Exact Purpose: Lecture & Café Focus Mode filtering out noisy chatter,
 *   displaying large high-contrast live status, and alerting only on custom
 *   name calls or Tier 1 Danger sounds.
 * Connected Files & Dependencies: provider, app_state_provider.dart, wasl_theme.dart.
 * Key Widgets: LectureModeScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class LectureModeScreen extends StatelessWidget {
  const LectureModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Lecture & Café Mode • وضع المحاضرة')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
              child: Column(
                children: [
                  const Icon(Icons.school, size: 48, color: WaslColors.electricCyan),
                  const SizedBox(height: 12),
                  Text(
                    state.focusMode ? 'Lecture Focus ACTIVE' : 'Lecture Focus OFF',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Filters out room chatter. Alerts ONLY on your enrolled Custom Name or Tier 1 Danger.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: WaslColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Lecture & Café Filter'),
                    value: state.focusMode,
                    activeColor: WaslColors.electricCyan,
                    onChanged: (_) => state.toggleFocusMode(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
