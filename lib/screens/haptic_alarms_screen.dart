/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/haptic_alarms_screen.dart
 * Exact Purpose: Silent Haptic Alarms & Reminders for Deaf/Hard-of-Hearing
 *   users (Wake-Up, Medication, Prayer Times, Study Breaks) with custom
 *   wristband vibration & LED flash patterns.
 * Connected Files & Dependencies: provider, shared_preferences,
 *   app_state_provider.dart, wasl_theme.dart.
 * Key Widgets: HapticAlarmsScreen.
 * =============================================================================
 */

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class HapticAlarmsScreen extends StatefulWidget {
  const HapticAlarmsScreen({super.key});

  @override
  State<HapticAlarmsScreen> createState() => _HapticAlarmsScreenState();
}

class _HapticAlarmsScreenState extends State<HapticAlarmsScreen> {
  List<Map<String, dynamic>> _alarms = [
    {'title': 'Wake-Up • الاستيقاظ', 'time': '07:00 AM', 'enabled': true},
    {'title': 'Medication • الدواء', 'time': '02:00 PM', 'enabled': false},
    {'title': 'Prayer Time • الصلاة', 'time': '05:15 PM', 'enabled': true},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('wasl_haptic_alarms');
    if (raw != null && mounted) {
      setState(() {
        _alarms = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
      });
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wasl_haptic_alarms', jsonEncode(_alarms));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Silent Haptic Alarms • المنبه الصامت')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _alarms.length,
        itemBuilder: (_, i) {
          final alarm = _alarms[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: WaslTheme.glassCard(),
            child: SwitchListTile(
              title: Text(alarm['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${alarm['time']} • Wristband Haptic + LED'),
              value: alarm['enabled'] as bool,
              activeColor: WaslColors.electricCyan,
              onChanged: (v) {
                setState(() => alarm['enabled'] = v);
                _save();
                if (v) state.bleService.sendCommand('ALARM_PULSE');
              },
            ),
          );
        },
      ),
    );
  }
}
