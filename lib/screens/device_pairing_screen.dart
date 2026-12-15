/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/device_pairing_screen.dart
 * Exact Purpose: Real BLE scanner showing all nearby devices with RSSI bars,
 *   connection-gated "Find My Wasl Band" siren + Proximity Finder Modal, and
 *   Anti-Loss GPS separation card.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   wasl_theme.dart, app_localizations.dart.
 * Key Widgets: DevicePairingScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class DevicePairingScreen extends StatefulWidget {
  const DevicePairingScreen({super.key});

  @override
  State<DevicePairingScreen> createState() => _DevicePairingScreenState();
}

class _DevicePairingScreenState extends State<DevicePairingScreen> {
  bool _scanning = false;
  bool _showNamedOnly = true;

  Future<void> _startScan(AppStateProvider state) async {
    setState(() => _scanning = true);
    await state.bleService.startScan();
    await Future.delayed(const Duration(seconds: 4));
    if (mounted) setState(() => _scanning = false);
  }

  void _openProximityFinder(BuildContext context, AppStateProvider state) {
    state.bleService.sendFindSiren();
    showModalBottomSheet(
      context: context,
      backgroundColor: WaslColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Consumer<AppStateProvider>(
          builder: (_, s, __) {
            final rssi = s.currentRssi;
            final distLabel = rssi > -55
                ? (s.isArabic ? 'قريب جداً (< 1 متر)' : 'Very Close (< 1m)')
                : rssi > -72
                    ? (s.isArabic ? 'قريب (~3 متر)' : 'Near (~3m)')
                    : (s.isArabic ? 'بعيد (> 6 متر)' : 'Far (> 6m)');
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sensors, size: 48, color: WaslColors.electricCyan),
                  const SizedBox(height: 12),
                  Text(distLabel,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('RSSI: $rssi dBm',
                      style: const TextStyle(color: WaslColors.textSecondary)),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      s.bleService.stopFindSiren();
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WaslColors.tier1Danger,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.stop),
                    label: Text(s.isArabic ? 'إيقاف الصافرة' : 'Stop Siren'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final s = AppStrings(state.isArabic);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.navBand, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),

            if (state.isOutOfRangeAlert && state.lastAntiLossRecord != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: WaslTheme.glassCard(
                  borderColor: WaslColors.tier1Danger,
                  glowColor: WaslColors.tier1Danger,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_off, color: WaslColors.tier1Danger),
                        const SizedBox(width: 8),
                        Text(s.outOfRangeTitle,
                            style: const TextStyle(
                                color: WaslColors.tier1Danger, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${s.lastKnownGps}: ${state.lastAntiLossRecord!.latitude.toStringAsFixed(4)}, ${state.lastAntiLossRecord!.longitude.toStringAsFixed(4)}',
                      style: const TextStyle(fontSize: 12, color: WaslColors.textSecondary),
                    ),
                  ],
                ),
              ),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: _scanning ? null : () => _startScan(state),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WaslColors.electricCyan,
                      foregroundColor: WaslColors.obsidian,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: Icon(_scanning ? Icons.radar : Icons.bluetooth_searching),
                    label: Text(_scanning ? s.scanning : s.scanDevices,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: state.isBandConnected
                        ? () => _openProximityFinder(context, state)
                        : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WaslColors.royalViolet,
                      side: BorderSide(
                        color: state.isBandConnected
                            ? WaslColors.royalViolet
                            : WaslColors.borderHairline,
                      ),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.vibration),
                    label: Text(state.isBandConnected
                        ? s.findMyBand
                        : (state.isArabic
                            ? 'لا يوجد سوار متصل — قم بالاقتران أولاً'
                            : 'No band connected — pair your band first')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: Text(
                state.isArabic ? 'إظهار الأجهزة المسماة فقط' : 'Show Named Devices Only',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              value: _showNamedOnly,
              activeColor: WaslColors.electricCyan,
              onChanged: (v) => setState(() => _showNamedOnly = v),
            ),
            const SizedBox(height: 8),

            if (state.discoveredDevices.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: WaslTheme.glassCard(),
                child: Text(
                  state.isArabic
                      ? 'اضغط بحث لاكتشاف أجهزة البلوتوث القريبة.'
                      : 'Tap Scan to discover all nearby Bluetooth devices.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: WaslColors.textSecondary),
                ),
              )
            else
              ...state.discoveredDevices
                  .where((d) => !_showNamedOnly || !d.name.startsWith('Unknown'))
                  .map((dev) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: WaslTheme.glassCard(
                    borderColor: dev.isWaslDevice
                        ? WaslColors.electricCyan.withOpacity(0.5)
                        : WaslColors.borderHairline,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        dev.isWaslDevice ? Icons.watch : Icons.bluetooth,
                        color: dev.isWaslDevice
                            ? WaslColors.electricCyan
                            : WaslColors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(dev.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${dev.id} • ${dev.rssi} dBm',
                                style: const TextStyle(
                                    fontSize: 11, color: WaslColors.textSecondary)),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => state.bleService.connectToDevice(dev),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: WaslColors.surfaceElevated,
                          foregroundColor: WaslColors.electricCyan,
                        ),
                        child: Text(s.pairConnect),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
