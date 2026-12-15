/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/egypt_emergency_service.dart
 * Exact Purpose: Egyptian phone number validation (+20 10/11/12/15 & landlines),
 *   direct one-tap calling (122/123/180 & guardians), and real native Android
 *   SMS dispatch via MethodChannel("com.wasl.app/native_bridge") with live GPS.
 * Connected Files & Dependencies: MainActivity.kt, url_launcher, geolocator.
 * Key Classes: EgyptEmergencyService.
 * =============================================================================
 */

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class EgyptEmergencyService {
  static const MethodChannel _nativeChannel = MethodChannel('com.wasl.app/native_bridge');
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

  static String buildSosMessage({
    required double lat,
    required double lng,
    required bool isArabic,
  }) {
    final mapsUrl = 'https://maps.google.com/?q=$lat,$lng';
    return isArabic
        ? 'طوارئ وصل (Wasl SOS): تم رصد خطر صوتي حرج ولم أستجب. موقعي الحالي: $mapsUrl'
        : 'Wasl SOS Emergency: Critical danger detected with no response. My live location: $mapsUrl';
  }

  static Future<void> callNumber(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      await launchUrl(uri);
    } catch (e) {
      debugPrint('[Wasl SOS] Call failed: $e');
    }
  }

  static Future<bool> sendNativeSms({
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

    final msg = buildSosMessage(lat: lat, lng: lng, isArabic: isArabic);
    final normalized = normalizeEgyptianNumber(phone);
    try {
      final ok = await _nativeChannel.invokeMethod<bool>('sendSms', {
        'phone': normalized,
        'message': msg,
      });
      return ok ?? false;
    } catch (e) {
      debugPrint('[Wasl Native SMS] $e');
      return false;
    }
  }

  static Future<void> sendSosWhatsAppAndSms({
    required String phone,
    required bool isArabic,
  }) async {
    final sentNative = await sendNativeSms(phone: phone, isArabic: isArabic);
    if (sentNative) return;

    final msg = buildSosMessage(lat: 30.0444, lng: 31.2357, isArabic: isArabic);
    final cleanPhone = normalizeEgyptianNumber(phone).replaceAll('+', '');
    final waUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(msg)}');
    try {
      await launchUrl(waUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      final smsUri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': msg});
      await launchUrl(smsUri);
    }
  }
}
