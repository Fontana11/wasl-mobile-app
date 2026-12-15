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
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wasl_flutter_app/main.dart';
import 'package:wasl_flutter_app/models/wasl_models.dart';
import 'package:wasl_flutter_app/services/ai_audio_engine.dart';
import 'package:wasl_flutter_app/services/app_state_provider.dart';
import 'package:wasl_flutter_app/services/audio_dsp_filter.dart';
import 'package:wasl_flutter_app/services/auth_otp_service.dart';
import 'package:wasl_flutter_app/services/bluetooth_service.dart';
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

  test('7. Silence Gate, Normal Speech (Tier 1) & Loud Siren/Horn (Tier 3 Danger)', () {
    final engine = AiAudioEngine();
    final quietPcm = Float32List(16000); // < 45 dB -> Silence
    final quietRes = engine.classifyPcmWithProbs(quietPcm);
    expect(quietRes.event.tier, equals(SoundTier.tier0Silence));
    expect(quietRes.event.confidence, greaterThanOrEqualTo(0.85));

    // Normal speech (~58 dB) -> Tier 1 Normal (NOT Danger)
    final speechPcm = Float32List.fromList(List.generate(16000, (i) => (i % 2 == 0 ? 0.025 : -0.025)));
    final speechRes = engine.classifyPcmWithProbs(speechPcm);
    expect(speechRes.event.tier, equals(SoundTier.tier1Normal));

    // Loud siren/horn (>82 dB) -> Tier 3 Danger
    final loudPcm = Float32List.fromList(List.generate(16000, (i) => (i % 2 == 0 ? 0.9 : -0.9)));
    final loudRes = engine.classifyPcmWithProbs(loudPcm);
    expect(loudRes.event.tier, equals(SoundTier.tier3Danger));
  });

  test('8. Bluetooth SIG Company Identifier Decoder resolves Apple, Xiaomi & Espressif', () {
    expect(WaslBluetoothService.decodeManufacturerName({0x004C: [1, 2]}, 'AA:BB:CC:11:22'),
        equals('Apple Device (11:22)'));
    expect(WaslBluetoothService.decodeManufacturerName({0x038F: [1, 2]}, 'AA:BB:CC:33:44'),
        equals('Xiaomi / Mi Band (33:44)'));
    expect(WaslBluetoothService.decodeManufacturerName({0x02E5: [1, 2]}, 'AA:BB:CC:55:66'),
        equals('Espressif / Wasl ESP32 (55:66)'));
  });

  test('9. HealthActivityService defaults HR & SpO2 to null until logged', () async {
    final health = HealthActivityService();
    expect(health.heartRateBpm, isNull);
    expect(health.spo2Percent, isNull);
    await health.logHeartRate(76);
    await health.logSpo2(99);
    expect(health.heartRateBpm, equals(76));
    expect(health.spo2Percent, equals(99));
  });

  test('10. Launcher icon, dark #05070A splash, zero-default biometrics & empty contacts', () {
    expect(File('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml').existsSync(), isTrue);
    final launchXml = File('android/app/src/main/res/drawable/launch_background.xml').readAsStringSync();
    expect(launchXml, contains('#05070A'));

    final health = HealthActivityService();
    expect(health.standHours, equals(0));
    expect(health.sleepHours, equals(0.0));
    expect(health.bpSystolic, equals(0));
    expect(health.stressScore, equals(0));

    final state = AppStateProvider();
    expect(state.egyptContacts, isEmpty);
  });

  testWidgets('11. WaslApp boots cleanly without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppStateProvider()),
          ChangeNotifierProvider(create: (_) => HealthActivityService()),
        ],
        child: const WaslApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
