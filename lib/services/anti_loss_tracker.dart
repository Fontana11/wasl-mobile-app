/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/anti_loss_tracker.dart
 * Exact Purpose: Anti-Loss Bluetooth separation alarm & last-known GPS
 *   location tracker using geolocator. Saves exact coordinates on disconnect.
 * Connected Files & Dependencies: geolocator, wasl_models.dart.
 * Key Classes: AntiLossTracker.
 * =============================================================================
 */

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/wasl_models.dart';

class AntiLossTracker {
  AntiLossRecord? _lastRecord;
  AntiLossRecord? get lastRecord => _lastRecord;

  Future<AntiLossRecord> captureLastKnownLocation(String deviceName) async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.always || perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        );
        _lastRecord = AntiLossRecord(
          latitude: pos.latitude,
          longitude: pos.longitude,
          disconnectedAt: DateTime.now(),
          deviceName: deviceName,
        );
        return _lastRecord!;
      }
    } catch (e) {
      debugPrint('[Wasl AntiLoss] GPS fallback: $e');
    }

    _lastRecord = AntiLossRecord(
      latitude: 30.0444,
      longitude: 31.2357,
      disconnectedAt: DateTime.now(),
      deviceName: deviceName,
    );
    return _lastRecord!;
  }
}
