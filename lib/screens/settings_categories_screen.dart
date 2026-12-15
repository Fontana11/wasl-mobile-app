/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/settings_categories_screen.dart
 * Exact Purpose: Categorized Settings & Tools Hub (Apple Settings + Mi Fitness
 *   structure) organizing all features into 6 clean expandable categories.
 * Connected Files & Dependencies: all Wasl screens, wasl_theme.dart.
 * Key Widgets: SettingsCategoriesScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import '../theme/wasl_theme.dart';
import 'acoustic_timeline_screen.dart';
import 'ai_test_lab_screen.dart';
import 'auth_screen.dart';
import 'custom_sounds_screen.dart';
import 'devices_hub_screen.dart';
import 'haptic_alarms_screen.dart';
import 'haptic_studio_screen.dart';
import 'help_about_screen.dart';
import 'lecture_mode_screen.dart';
import 'live_transcribe_screen.dart';
import 'permissions_manager_screen.dart';
import 'profile_screen.dart';
import 'quick_cards_screen.dart';
import 'street_copilot_screen.dart';
import 'system_settings_screen.dart';

class SettingsCategoriesScreen extends StatelessWidget {
  const SettingsCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Tools & Settings • الإعدادات',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _CategoryGroup(
            title: '1. Devices & Connectivity • الأجهزة والاتصال',
            icon: Icons.watch,
            color: WaslColors.electricCyan,
            items: [
              _NavItem('Device Hub (Control / Reset / Delete)', () => const DevicesHubScreen()),
            ],
          ),
          _CategoryGroup(
            title: '2. AI & Acoustic Engine • الذكاء الاصطناعي',
            icon: Icons.psychology,
            color: WaslColors.royalViolet,
            items: [
              _NavItem('AI Live Sound Testing Lab', () => const AiTestLabScreen()),
              _NavItem('Two-Way Live Transcribe + TTS', () => const LiveTranscribeScreen()),
              _NavItem('Safe Street Crossing Co-Pilot', () => const StreetCopilotScreen()),
              _NavItem('Acoustic Timeline & Hearing Dose', () => const AcousticTimelineScreen()),
              _NavItem('Custom Personal Sounds', () => const Scaffold(body: CustomSoundsScreen())),
              _NavItem('Lecture & Café Focus Mode', () => const LectureModeScreen()),
              _NavItem('Haptic DJ Studio', () => const HapticStudioScreen()),
            ],
          ),
          _CategoryGroup(
            title: '3. Health & Silent Alarms • الصحة والتنبيهات',
            icon: Icons.favorite,
            color: WaslColors.tier1Danger,
            items: [
              _NavItem('Silent Haptic Alarms & Reminders', () => const HapticAlarmsScreen()),
            ],
          ),
          _CategoryGroup(
            title: '4. Emergency & Privacy • الطوارئ والخصوصية',
            icon: Icons.security,
            color: WaslColors.tier2Attention,
            items: [
              _NavItem('Quick Street Flashcards (TTS)', () => const QuickCardsScreen()),
              _NavItem('All 10 Granular App Permissions', () => const PermissionsManagerScreen()),
            ],
          ),
          _CategoryGroup(
            title: '5. System & Appearance • النظام والمظهر',
            icon: Icons.settings,
            color: WaslColors.tier2Sky,
            items: [
              _NavItem('User Profile & Calibration', () => const ProfileScreen()),
              _NavItem('Wasl Account & 6-Digit OTP', () => const AuthScreen()),
              _NavItem('System Settings (PIN / Sleep / Sort)', () => const SystemSettingsScreen()),
            ],
          ),
          _CategoryGroup(
            title: '6. Help & Support • المساعدة والدعم',
            icon: Icons.help_outline,
            color: WaslColors.tier3Normal,
            items: [
              _NavItem('Help Center & About Wasl', () => const HelpAboutScreen()),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final String title;
  final Widget Function() builder;
  const _NavItem(this.title, this.builder);
}

class _CategoryGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<_NavItem> items;

  const _CategoryGroup({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: WaslTheme.glassCard(),
      child: ExpansionTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        children: items
            .map((item) => ListTile(
                  title: Text(item.title, style: const TextStyle(fontSize: 13)),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => item.builder()),
                  ),
                ))
            .toList(),
      ),
    );
  }
}
