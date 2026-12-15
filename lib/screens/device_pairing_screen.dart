/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/device_pairing_screen.dart
 * Exact Purpose: WHOOP-style BLE & Classic SPP radar scanner, Pair & Connect,
 *   Find My Wasl Band locator, and Anti-Loss GPS separation alarm card.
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

  Future<void> _startScan(AppStateProvider state) async {
    setState(() => _scanning = true);
    await state.bleService.startScan();
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) setState(() => _scanning = false);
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
            Text(
              s.navBand,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),

            // Anti-Loss Out-of-Range Alert Card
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
                        Text(
                          s.outOfRangeTitle,
                          style: const TextStyle(
                            color: WaslColors.tier1Danger,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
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

            // Find My Band & Scan Controls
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(_scanning ? Icons.radar : Icons.bluetooth_searching),
                    label: Text(
                      _scanning ? s.scanning : s.scanDevices,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => state.bleService.sendFindMyBand(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WaslColors.royalViolet,
                      side: const BorderSide(color: WaslColors.royalViolet),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.vibration),
                    label: Text(s.findMyBand),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Discovered Devices List
            ...state.discoveredDevices.map((dev) {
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
                      Icons.watch_outlined,
                      color: dev.isWaslDevice
                          ? WaslColors.electricCyan
                          : WaslColors.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dev.name,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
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
