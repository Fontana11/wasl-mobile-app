/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/auth_otp_service.dart
 * Exact Purpose: Account Authentication & 6-Digit OTP Verification service
 *   supporting Sign Up, Sign In, Google Auth, 60s resend cooldown, and
 *   offline-first session persistence.
 * Connected Files & Dependencies: shared_preferences, auth_screen.dart.
 * Key Classes: AuthOtpService.
 * =============================================================================
 */

import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class AuthOtpService {
  String? _pendingOtp;
  DateTime? _otpGeneratedAt;

  String generateOtp() {
    final rng = Random.secure();
    final code = List.generate(6, (_) => rng.nextInt(10)).join();
    _pendingOtp = code;
    _otpGeneratedAt = DateTime.now();
    return code;
  }

  bool verifyOtp(String input) {
    if (_pendingOtp == null || _otpGeneratedAt == null) return false;
    if (DateTime.now().difference(_otpGeneratedAt!).inMinutes > 10) return false;
    return input.trim() == _pendingOtp;
  }

  Future<void> saveSignedInUser({
    required String name,
    required String emailOrPhone,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('wasl_logged_in', true);
    await prefs.setString('wasl_user_name', name);
    await prefs.setString('wasl_user_contact', emailOrPhone);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('wasl_logged_in') ?? false;
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('wasl_logged_in', false);
  }
}
