/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/permissions_manager_screen.dart
 * Exact Purpose: Granular Android Permissions Manager wiring all 10 runtime
 *   permissions (SMS, Audio, Phone, Contacts, Location, Device Info/BLE,
 *   Calendar, Notifications, DND, Activity) with live Granted/Off switches.
 * Connected Files & Dependencies: permission_handler, wasl_theme.dart.
 * Key Widgets: PermissionsManagerScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/wasl_theme.dart';

class PermissionsManagerScreen extends StatefulWidget {
  const PermissionsManagerScreen({super.key});

  @override
  State<PermissionsManagerScreen> createState() => _PermissionsManagerScreenState();
}

class _PermissionsManagerScreenState extends State<PermissionsManagerScreen> {
  final List<MapEntry<String, Permission>> _perms = const [
    MapEntry('1. Send SMS Messages (SOS)', Permission.sms),
    MapEntry('2. Music & Audio (16kHz Mic)', Permission.microphone),
    MapEntry('3. Phone (Direct Calls)', Permission.phone),
    MapEntry('4. Access Contacts', Permission.contacts),
    MapEntry('5. Access Location (GPS)', Permission.locationWhenInUse),
    MapEntry('6. Access Device Info (BLE)', Permission.bluetoothConnect),
    MapEntry('7. Access Calendar', Permission.calendarFullAccess),
    MapEntry('8. Access Notifications', Permission.notification),
    MapEntry('9. Do Not Disturb (DND)', Permission.accessNotificationPolicy),
    MapEntry('10. Activity Recognition', Permission.activityRecognition),
  ];

  final Map<Permission, bool> _status = {};

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    for (final entry in _perms) {
      final granted = await entry.value.isGranted;
      if (mounted) setState(() => _status[entry.value] = granted);
    }
  }

  Future<void> _request(Permission perm) async {
    await perm.request();
    await _refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Permissions • الأذونات')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _perms.length,
        itemBuilder: (_, i) {
          final entry = _perms[i];
          final granted = _status[entry.value] ?? false;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: WaslTheme.glassCard(),
            child: SwitchListTile(
              title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(granted ? 'Granted' : 'Off',
                  style: TextStyle(color: granted ? WaslColors.tier3Normal : WaslColors.textMuted)),
              value: granted,
              activeColor: WaslColors.electricCyan,
              onChanged: (_) => _request(entry.value),
            ),
          );
        },
      ),
    );
  }
}
