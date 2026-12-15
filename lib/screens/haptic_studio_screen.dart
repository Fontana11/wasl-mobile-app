/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/haptic_studio_screen.dart
 * Exact Purpose: Interactive "Haptic DJ" Vibration Composer allowing users to
 *   test and compose custom vibration pulse patterns and send them to the band.
 * Connected Files & Dependencies: provider, vibration, app_state_provider.dart,
 *   wasl_theme.dart.
 * Key Widgets: HapticStudioScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class HapticStudioScreen extends StatefulWidget {
  const HapticStudioScreen({super.key});

  @override
  State<HapticStudioScreen> createState() => _HapticStudioScreenState();
}

class _HapticStudioScreenState extends State<HapticStudioScreen> {
  double _pulseMs = 250;
  double _gapMs = 150;
  int _repeats = 3;

  Future<void> _testPattern(AppStateProvider state) async {
    final pattern = <int>[0];
    for (int i = 0; i < _repeats; i++) {
      pattern.add(_pulseMs.round());
      pattern.add(_gapMs.round());
    }
    try {
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(pattern: pattern);
      }
    } catch (_) {}
    await state.bleService.sendCommand('HAPTIC:${_pulseMs.round()}:${_gapMs.round()}');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(state.isArabic ? 'استوديو الاهتزاز' : 'Haptic DJ Studio'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: WaslTheme.glassCard(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Pulse Duration: ${_pulseMs.round()} ms'),
              Slider(
                value: _pulseMs,
                min: 50,
                max: 600,
                activeColor: WaslColors.electricCyan,
                onChanged: (v) => setState(() => _pulseMs = v),
              ),
              Text('Gap Duration: ${_gapMs.round()} ms'),
              Slider(
                value: _gapMs,
                min: 50,
                max: 500,
                activeColor: WaslColors.royalViolet,
                onChanged: (v) => setState(() => _gapMs = v),
              ),
              Text('Repeats: $_repeats'),
              Slider(
                value: _repeats.toDouble(),
                min: 1,
                max: 6,
                divisions: 5,
                activeColor: WaslColors.tier2Attention,
                onChanged: (v) => setState(() => _repeats = v.round()),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _testPattern(state),
                style: ElevatedButton.styleFrom(
                  backgroundColor: WaslColors.electricCyan,
                  foregroundColor: WaslColors.obsidian,
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.vibration),
                label: Text(state.isArabic ? 'تجربة وإرسال للسوار' : 'Test & Send to Band'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
