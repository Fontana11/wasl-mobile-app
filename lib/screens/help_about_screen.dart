/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/help_about_screen.dart
 * Exact Purpose: Structured Help Center (Login/Registration, Bluetooth Guide,
 *   FAQ, Control/Reset/Delete Device, Custom Sounds, Bedside Strobe) & About.
 * Connected Files & Dependencies: wasl_theme.dart.
 * Key Widgets: HelpAboutScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import '../theme/wasl_theme.dart';

class HelpAboutScreen extends StatelessWidget {
  const HelpAboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help Center & About • المساعدة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _HelpTile(
            title: '1. Log in and Registration',
            body: 'Use your Egyptian phone number or email with 6-digit OTP verification. Works both online and offline.',
          ),
          _HelpTile(
            title: '2. Bluetooth Connection Guide',
            body: 'Enable Bluetooth & GPS, open the Band tab, and tap Scan to pair with your Wasl Band or ESP32.',
          ),
          _HelpTile(
            title: '3. Frequently Asked Questions (FAQ)',
            body: 'Wasl runs wasl_brain.tflite on-device 24/7 with zero internet required for Tier 1/2/3 sound alerts.',
          ),
          _HelpTile(
            title: '4. About Wasl (وصل)',
            body: 'Version 1.1.0 • AI-Powered Acoustic-to-Haptic Smart Band & Emergency Companion for the Deaf and Hard of Hearing.',
          ),
        ],
      ),
    );
  }
}

class _HelpTile extends StatelessWidget {
  final String title;
  final String body;
  const _HelpTile({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: WaslTheme.glassCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: WaslColors.electricCyan)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(color: WaslColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}
