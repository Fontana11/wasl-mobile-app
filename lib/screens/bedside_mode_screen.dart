/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/bedside_mode_screen.dart
 * Exact Purpose: Bedside / Sleep Nightstand Strobe Mode for overnight charging:
 *   displays a dim OLED clock and enables Camera LED Flashlight strobe alerts.
 * Connected Files & Dependencies: provider, app_state_provider.dart, wasl_theme.dart.
 * Key Widgets: BedsideModeScreen.
 * =============================================================================
 */

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class BedsideModeScreen extends StatefulWidget {
  const BedsideModeScreen({super.key});

  @override
  State<BedsideModeScreen> createState() => _BedsideModeScreenState();
}

class _BedsideModeScreenState extends State<BedsideModeScreen> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(state.isArabic ? 'الوضع الليلي' : 'Bedside Nightstand'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormat('HH:mm').format(_now),
              style: const TextStyle(
                fontSize: 72,
                fontWeight: FontWeight.w200,
                color: WaslColors.electricCyan,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: Text(
                state.isArabic
                    ? 'تفعيل فلاش الكاميرا عند الخطر'
                    : 'Camera LED Strobe on Tier 1/2',
                textAlign: TextAlign.center,
              ),
              value: state.bedsideStrobe,
              activeColor: WaslColors.electricCyan,
              onChanged: state.setBedsideStrobe,
            ),
          ],
        ),
      ),
    );
  }
}
