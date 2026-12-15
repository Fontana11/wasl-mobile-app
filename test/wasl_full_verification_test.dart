/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/test/wasl_full_verification_test.dart
 * Exact Purpose: Full end-to-end verification suite for Wasl Phase 1 & Phase 2:
 *   OTP, Egyptian SOS SMS, stride-to-meters math, BMI calculation, Health
 *   Summary logging, System settings persistence, BLE state gating, and
 *   64x63 Log-Mel DSP + wasl_brain.tflite asset presence.
 * Connected Files & Dependencies: auth_otp_service.dart,
 *   egypt_emergency_service.dart, health_activity_service.dart,
 *   app_state_provider.dart, audio_dsp_filter.dart.
 * =============================================================================
 */

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wasl_flutter_app/services/app_state_provider.dart';
import 'package:wasl_flutter_app/services/audio_dsp_filter.dart';
import 'package:wasl_flutter_app/services/auth_otp_service.dart';
import 'package:wasl_flutter_app/services/egypt_emergency_service.dart';
import 'package:wasl_flutter_app/services/health_activity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('com.llfbandit.record/messages'),
    (_) async => null,
  );

  test('1. AuthOtpService generates and verifies 6-digit OTP', () {
    final auth = AuthOtpService();
    final code = auth.generateOtp();
    expect(code.length, equals(6));
    expect(auth.verifyOtp(code), isTrue);
  });

  test('2. EgyptEmergencyService validates Egyptian numbers & builds GPS SOS SMS', () {
    expect(EgyptEmergencyService.isValidEgyptianNumber('+201012345678'), isTrue);
    final msg = EgyptEmergencyService.buildSosMessage(lat: 30.0444, lng: 31.2357, isArabic: false);
    expect(msg, contains('https://maps.google.com/?q=30.0444,31.2357'));
  });

  test('3. Stride-to-meters & BMI calibration math', () {
    const profile = UserProfile(heightCm: 180, weightKg: 81, gender: 'male');
    expect(profile.strideMeters, closeTo(0.747, 0.001));
    expect(profile.stepsToMeters(1000), closeTo(747.0, 0.5));
    expect(profile.bmi, closeTo(25.0, 0.1));
  });

  test('4. Health Summary logging & System settings persistence', () async {
    final health = HealthActivityService();
    await health.logBloodPressure(122, 80);
    await health.logWeight(75.0);
    await health.saveSystemSettings(pin: '4321', sleep: true);
    expect(health.bpSystolic, equals(122));
    expect(health.profile.weightKg, equals(75.0));
    expect(health.appPin, equals('4321'));
    expect(health.sleepModeEnabled, isTrue);
  });

  test('5. AppStateProvider enforces zero fake metrics when disconnected', () {
    final state = AppStateProvider();
    expect(state.isBandConnected, isFalse);
    expect(state.batteryLevel, isNull);
    expect(state.obstacleDistanceCm, isNull);
  });

  test('6. AudioDspFilter produces 64x63 Log-Mel & wasl_brain.tflite exists', () {
    final dsp = AudioDspFilter();
    final spec = dsp.extractLogMelSpectrogram(Float32List(16000));
    expect(spec.length, equals(64));
    expect(spec.first.length, equals(63));
    expect(File('assets/models/wasl_brain.tflite').existsSync(), isTrue);
  });
}
