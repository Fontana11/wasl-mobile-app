/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/street_copilot_screen.dart
 * Exact Purpose: Safe Street Crossing Co-Pilot boosting vehicle-horn & siren
 *   sensitivity (Tier 3 Danger) and fusing ultrasonic obstacle distance.
 * Connected Files & Dependencies: provider, app_state_provider.dart, wasl_theme.dart.
 * Key Widgets: StreetCopilotScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class StreetCopilotScreen extends StatelessWidget {
  const StreetCopilotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Street Crossing Co-Pilot • عبور الشارع')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: WaslTheme.glassCard(borderColor: WaslColors.tier1Danger),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.traffic, size: 56, color: WaslColors.tier1Danger),
              const SizedBox(height: 12),
              Text(
                'Proximity: ${state.aiEngine.lastProximity}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                state.isBandConnected && state.obstacleDistanceCm != null
                    ? 'Ultrasonic Obstacle: ${state.obstacleDistanceCm} cm'
                    : 'Ultrasonic Radar: Waiting for Band Connection',
                style: const TextStyle(color: WaslColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  state.setAiSensitivity(1.0);
                  state.bleService.sendCommand('MODE:STREET');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Street Co-Pilot High Sensitivity Active!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: WaslColors.tier1Danger,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.shield),
                label: const Text('Activate Street Crossing Mode'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
