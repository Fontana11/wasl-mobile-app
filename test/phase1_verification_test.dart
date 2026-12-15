/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/test/phase1_verification_test.dart
 * Exact Purpose: Automated Phase 1 verification suite proving 6-digit OTP,
 *   Egyptian SOS SMS payload, Bluetooth state gating (zero fake metrics),
 *   and 64x63 Log-Mel DSP + wasl_brain.tflite asset integrity.
 * Connected Files & Dependencies: auth_otp_service.dart,
 *   egypt_emergency_service.dart, app_state_provider.dart, audio_dsp_filter.dart.
 * =============================================================================
 */

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_flutter_app/services/app_state_provider.dart';
import 'package:wasl_flutter_app/services/audio_dsp_filter.dart';
import 'package:wasl_flutter_app/services/auth_otp_service.dart';
import 'package:wasl_flutter_app/services/egypt_emergency_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
    expect(auth.verifyOtp('000000'), code == '000000' ? isTrue : isFalse);
  });

  test('2. EgyptEmergencyService validates Egyptian numbers & builds GPS SOS SMS', () {
    expect(EgyptEmergencyService.isValidEgyptianNumber('+201012345678'), isTrue);
    expect(EgyptEmergencyService.isValidEgyptianNumber('01112345678'), isTrue);
    expect(EgyptEmergencyService.isValidEgyptianNumber('12345'), isFalse);

    final msg = EgyptEmergencyService.buildSosMessage(
      lat: 30.0444,
      lng: 31.2357,
      isArabic: false,
    );
    expect(msg, contains('https://maps.google.com/?q=30.0444,31.2357'));
  });

  test('3. AppStateProvider enforces zero fake metrics when disconnected', () {
    final state = AppStateProvider();
    expect(state.isBandConnected, isFalse);
    expect(state.batteryLevel, isNull);
    expect(state.obstacleDistanceCm, isNull);
  });

  test('4. AudioDspFilter produces 64x63 Log-Mel & wasl_brain.tflite exists', () {
    final dsp = AudioDspFilter();
    final pcm = Float32List(16000);
    final spec = dsp.extractLogMelSpectrogram(pcm);
    expect(spec.length, equals(64));
    expect(spec.first.length, equals(63));
    expect(File('assets/models/wasl_brain.tflite').existsSync(), isTrue);
  });
}
