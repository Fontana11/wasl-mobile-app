/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/devices_hub_screen.dart
 * Exact Purpose: Huawei AI Life-inspired Device Hub for Wasl Band:
 *   Control Device (vibration, LED, sensitivity, Find Siren), Update Plugin
 *   with Mobile Data toggle, Reset Device, Delete Device, and Egypt Region.
 * Connected Files & Dependencies: provider, app_state_provider.dart, wasl_theme.dart.
 * Key Widgets: DevicesHubScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class DevicesHubScreen extends StatefulWidget {
  const DevicesHubScreen({super.key});

  @override
  State<DevicesHubScreen> createState() => _DevicesHubScreenState();
}

class _DevicesHubScreenState extends State<DevicesHubScreen> {
  double _vibStrength = 80;
  bool _updateOnMobileData = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final devName = state.isBandConnected
        ? state.bleService.connectedDeviceName
        : 'No Band Connected';

    return Scaffold(
      appBar: AppBar(title: const Text('Device Hub • إدارة السوار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
            child: Row(
              children: [
                const Icon(Icons.watch, size: 36, color: WaslColors.electricCyan),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(devName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      const Text('Region: Egypt 🇪🇬', style: TextStyle(color: WaslColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: WaslTheme.glassCard(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Control Device • Vibration Strength: ${_vibStrength.round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: _vibStrength,
                  min: 20,
                  max: 100,
                  activeColor: WaslColors.electricCyan,
                  onChanged: (v) {
                    setState(() => _vibStrength = v);
                    state.bleService.sendCommand('VIB:${v.round()}');
                  },
                ),
                SwitchListTile(
                  title: const Text('Update Plugin with Mobile Data'),
                  value: _updateOnMobileData,
                  activeColor: WaslColors.electricCyan,
                  onChanged: (v) => setState(() => _updateOnMobileData = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.restart_alt, color: WaslColors.tier2Attention),
            title: const Text('Reset Device'),
            onTap: () {
              state.bleService.sendCommand('RESET');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reset command sent to Wasl Band.')),
              );
            },
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.delete_outline, color: WaslColors.tier1Danger),
            title: const Text('Delete Device'),
            onTap: () => state.bleService.disconnect(),
          ),
        ],
      ),
    );
  }
}
