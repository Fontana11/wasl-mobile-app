/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/main_shell.dart
 * Exact Purpose: Root 5-tab navigation shell (Home, Band, Sounds, SOS, Tools)
 *   plus the full-screen 10-second Auto-SOS Countdown overlay.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   home_dashboard_screen.dart, device_pairing_screen.dart,
 *   custom_sounds_screen.dart, sos_emergency_screen.dart,
 *   haptic_studio_screen.dart, quick_cards_screen.dart.
 * Key Widgets: MainShell.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';
import 'auth_screen.dart';
import 'custom_sounds_screen.dart';
import 'device_pairing_screen.dart';
import 'devices_hub_screen.dart';
import 'haptic_studio_screen.dart';
import 'health_hub_screen.dart';
import 'help_about_screen.dart';
import 'home_dashboard_screen.dart';
import 'permissions_manager_screen.dart';
import 'profile_screen.dart';
import 'quick_cards_screen.dart';
import 'settings_categories_screen.dart';
import 'sos_emergency_screen.dart';
import 'system_settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final s = AppStrings(state.isArabic);

    final pages = [
      const HomeDashboardScreen(),
      const HealthHubScreen(),
      const DevicePairingScreen(),
      const SosEmergencyScreen(),
      const SettingsCategoriesScreen(),
    ];

    return Directionality(
      textDirection: state.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Stack(
          children: [
            pages[_index],
            if (state.showAutoSosCountdown)
              Container(
                color: WaslColors.tier1Danger.withOpacity(0.95),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        size: 72, color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      s.autoSosTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: state.dismissAutoSos,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: WaslColors.tier1Danger,
                        minimumSize: const Size.fromHeight(64),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        s.imSafeCancel,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: WaslColors.surface,
          indicatorColor: WaslColors.electricCyan.withOpacity(0.18),
          selectedIndex: _index,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            setState(() => _index = i);
          },
          destinations: [
            NavigationDestination(icon: const Icon(Icons.dashboard_outlined), label: s.navHome),
            const NavigationDestination(icon: Icon(Icons.favorite_outline), label: 'Health'),
            NavigationDestination(icon: const Icon(Icons.watch_outlined), label: s.navBand),
            NavigationDestination(icon: const Icon(Icons.sos), label: s.navSos),
            NavigationDestination(icon: const Icon(Icons.grid_view_rounded), label: s.navTools),
          ],
        ),
      ),
    );
  }
}

class _ToolsTab extends StatelessWidget {
  final AppStateProvider state;
  final AppStrings strings;

  const _ToolsTab({required this.state, required this.strings});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(strings.navTools,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.vibration, color: WaslColors.electricCyan),
            title: Text(strings.hapticStudio),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HapticStudioScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.chat_bubble_outline, color: WaslColors.royalViolet),
            title: Text(strings.quickCards),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QuickCardsScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.graphic_eq, color: WaslColors.electricCyan),
            title: Text(strings.customSoundsTitle),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const Scaffold(body: CustomSoundsScreen())),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.account_circle_outlined, color: WaslColors.electricCyan),
            title: const Text('Profile & Calibration • الملف الشخصي'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.settings_outlined, color: WaslColors.royalViolet),
            title: const Text('System Settings • النظام'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SystemSettingsScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.person_outline, color: WaslColors.electricCyan),
            title: const Text('Wasl Account & 6-Digit OTP'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AuthScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.devices_other, color: WaslColors.royalViolet),
            title: const Text('Device Hub (Control / Reset / Delete)'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DevicesHubScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.security, color: WaslColors.tier2Attention),
            title: const Text('10 Granular Permissions'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PermissionsManagerScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.help_outline, color: WaslColors.tier2Sky),
            title: const Text('Help Center & About'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HelpAboutScreen()),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: WaslColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.cloud_sync, color: WaslColors.tier3Normal),
            title: Text(strings.syncWebsite),
            onTap: () async {
              final ok = await state.syncWithWebsite();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Synced with Wasl Website!' : 'Offline mode active — saved locally.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
