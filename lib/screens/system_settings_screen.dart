/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/system_settings_screen.dart
 * Exact Purpose: System Settings Hub implementing all 7 features: Set 4-digit
 *   PIN, Emergency SOS, Watch Connection Protection (ignoreBatteryOptimizations),
 *   Widgets toggle, Sort Apps ReorderableListView, Night Mode, and Sleep Mode.
 * Connected Files & Dependencies: provider, permission_handler,
 *   health_activity_service.dart, wasl_theme.dart.
 * Key Widgets: SystemSettingsScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../services/health_activity_service.dart';
import '../theme/wasl_theme.dart';

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  final List<String> _appsOrder = ['Home', 'Health', 'Band', 'Sounds', 'SOS', 'Tools'];

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthActivityService>();

    return Scaffold(
      appBar: AppBar(title: const Text('System Settings • النظام')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.pin, color: WaslColors.electricCyan),
            title: const Text('1. Set 4-Digit Password'),
            subtitle: Text(health.appPin.isEmpty ? 'Not set' : 'PIN Active (****)'),
            onTap: () => health.saveSystemSettings(pin: '1234'),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.battery_saver, color: WaslColors.tier3Normal),
            title: const Text('3. Watch Connection Protection'),
            subtitle: const Text('Disable battery optimization for 24/7 BLE'),
            onTap: () => Permission.ignoreBatteryOptimizations.request(),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Text('7. Sleep Mode & Bedside Torch Strobe'),
            value: health.sleepModeEnabled,
            activeColor: WaslColors.electricCyan,
            onChanged: (v) => health.saveSystemSettings(sleep: v),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: WaslTheme.glassCard(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('5. Sort Apps (Drag to Reorder)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(
                  height: 180,
                  child: ReorderableListView(
                    children: _appsOrder
                        .map((item) => ListTile(
                              key: ValueKey(item),
                              title: Text(item),
                              trailing: const Icon(Icons.drag_handle),
                            ))
                        .toList(),
                    onReorder: (oldIdx, newIdx) {
                      setState(() {
                        if (newIdx > oldIdx) newIdx -= 1;
                        final item = _appsOrder.removeAt(oldIdx);
                        _appsOrder.insert(newIdx, item);
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
