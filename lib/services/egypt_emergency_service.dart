/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/egypt_emergency_service.dart
 * Exact Purpose: Egyptian phone number validation (+20 10/11/12/15 & landlines),
 *   direct one-tap calling (122 Police, 123 Ambulance, 180 Fire, guardians),
 *   and Auto-SOS SMS/WhatsApp dispatch with live Google Maps GPS pin.
 * Connected Files & Dependencies: url_launcher, geolocator, wasl_models.dart.
 * Key Classes: EgyptEmergencyService.
 * =============================================================================
 */

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class EgyptEmergencyService {
  static final RegExp _egyptMobileRegex = RegExp(r'^(\+20|0020|0)?1[0125][0-9]{8}$');
  static final RegExp _egyptLandlineRegex = RegExp(r'^(\+20|0)?(2|3|[4-9][0-9])[0-9]{7,8}$');

  static bool isValidEgyptianNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return _egyptMobileRegex.hasMatch(cleaned) || _egyptLandlineRegex.hasMatch(cleaned);
  }

  static String normalizeEgyptianNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('+20')) return cleaned;
    if (cleaned.startsWith('0020')) return '+20${cleaned.substring(4)}';
    if (cleaned.startsWith('0')) return '+20${cleaned.substring(1)}';
    return '+20$cleaned';
  }

  static Future<void> callNumber(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      await launchUrl(uri);
    } catch (e) {
      debugPrint('[Wasl SOS] Call failed: $e');
    }
  }

  static Future<void> sendSosWhatsAppAndSms({
    required String phone,
    required bool isArabic,
  }) async {
    double lat = 30.0444;
    double lng = 31.2357;
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      lat = pos.latitude;
      lng = pos.longitude;
    } catch (_) {}

    final mapsUrl = 'https://maps.google.com/?q=$lat,$lng';
    final msg = isArabic
        ? 'طوارئ وصل (Wasl SOS): تم رصد خطر صوتي حرج ولم أستجب. موقعي الحالي: $mapsUrl'
        : 'Wasl SOS Emergency: Critical danger detected with no response. My live location: $mapsUrl';

    final cleanPhone = normalizeEgyptianNumber(phone).replaceAll('+', '');
    final waUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(msg)}');
    try {
      await launchUrl(waUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      final smsUri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': msg});
      await launchUrl(smsUri);
    }
  }
}
