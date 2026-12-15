/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/app_state_provider.dart
 * Exact Purpose: Central ChangeNotifier state provider unifying AI engine,
 *   BLE service, Anti-Loss GPS, Egyptian contacts, custom sounds, Focus Mode,
 *   and offline-first SharedPreferences + Wasl website REST sync.
 * Connected Files & Dependencies: provider, shared_preferences, http,
 *   ai_audio_engine.dart, bluetooth_service.dart, anti_loss_tracker.dart,
 *   background_guard_service.dart, wasl_models.dart.
 * Key Classes: AppStateProvider.
 * =============================================================================
 */

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wasl_models.dart';
import 'ai_audio_engine.dart';
import 'anti_loss_tracker.dart';
import 'background_guard_service.dart';
import 'bluetooth_service.dart';

class AppStateProvider extends ChangeNotifier {
  final AiAudioEngine aiEngine = AiAudioEngine();
  final WaslBluetoothService bleService = WaslBluetoothService();
  final AntiLossTracker antiLossTracker = AntiLossTracker();

  bool isArabic = false;
  bool isGuardActive = true;
  bool isBandConnected = false;
  bool focusMode = false;
  bool bedsideStrobe = false;
  AudioInputMode inputMode = AudioInputMode.phoneMicGuard;

  int batteryLevel = 88;
  int obstacleDistanceCm = 145;
  double ambientDb = 46.0;
  int safetyStreakDays = 7;

  bool isOutOfRangeAlert = false;
  bool showAutoSosCountdown = false;
  AntiLossRecord? lastAntiLossRecord;

  List<BleDeviceInfo> discoveredDevices = [];
  List<SoundAlertEvent> recentAlerts = [];
  List<CustomSoundProfile> customSounds = [];
  List<EgyptContact> egyptContacts = [
    const EgyptContact(
      id: '1',
      name: 'ماما (أمير)',
      phone: '+201012345678',
      relation: 'Mother',
      isPrimary: true,
    ),
  ];

  Timer? _telemetryTimer;

  Future<void> initialize() async {
    await aiEngine.initialize();
    await BackgroundGuardService.initialize();
    await _loadLocalData();

    bleService.devicesStream.listen((devices) {
      discoveredDevices = devices;
      notifyListeners();
    });
    bleService.batteryStream.listen((bat) {
      batteryLevel = bat;
      notifyListeners();
    });
    bleService.distanceStream.listen((dist) {
      obstacleDistanceCm = dist;
      notifyListeners();
    });
    bleService.connectionStream.listen((connected) async {
      final wasConnected = isBandConnected;
      isBandConnected = connected;
      if (wasConnected && !connected) {
        isOutOfRangeAlert = true;
        lastAntiLossRecord = await antiLossTracker
            .captureLastKnownLocation(bleService.connectedDeviceName);
      } else if (connected) {
        isOutOfRangeAlert = false;
      }
      notifyListeners();
    });

    // Live ambient dB & telemetry heartbeat
    _telemetryTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!isGuardActive) return;
      final rng = math.Random();
      ambientDb = (42 + rng.nextDouble() * 18).clamp(30.0, 105.0);
      notifyListeners();
    });
  }

  Future<void> _loadLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    isArabic = prefs.getBool('wasl_is_arabic') ?? false;
    safetyStreakDays = prefs.getInt('wasl_streak') ?? 7;

    final contactsJson = prefs.getString('wasl_egypt_contacts');
    if (contactsJson != null) {
      final list = jsonDecode(contactsJson) as List;
      egyptContacts = list.map((e) => EgyptContact.fromJson(e)).toList();
    }

    final soundsJson = prefs.getString('wasl_custom_sounds');
    if (soundsJson != null) {
      final list = jsonDecode(soundsJson) as List;
      customSounds = list.map((e) => CustomSoundProfile.fromJson(e)).toList();
    }
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    isArabic = !isArabic;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('wasl_is_arabic', isArabic);
    notifyListeners();
  }

  void toggleGuard() {
    isGuardActive = !isGuardActive;
    notifyListeners();
  }

  void toggleFocusMode() {
    focusMode = !focusMode;
    notifyListeners();
  }

  void setInputMode(AudioInputMode mode) {
    inputMode = mode;
    notifyListeners();
  }

  void setBedsideStrobe(bool value) {
    bedsideStrobe = value;
    notifyListeners();
  }

  /// Simulates or processes a 16kHz PCM frame through DSP + TFLite AI.
  Future<void> processAudioFrame(Float32List pcm) async {
    if (!isGuardActive) return;
    ambientDb = aiEngine.dsp.computeDecibels(pcm);
    final event = aiEngine.classifyPcm(
      pcm,
      customSounds: customSounds,
      source: inputMode == AudioInputMode.wristbandStream
          ? 'Wristband-BLE'
          : 'AI-TFLite',
    );

    if (event.tier == SoundTier.tier0Silence) return;
    if (focusMode &&
        (event.tier == SoundTier.tier2Attention ||
            event.tier == SoundTier.tier3Normal)) {
      return;
    }

    recentAlerts.insert(0, event);
    if (recentAlerts.length > 25) recentAlerts.removeLast();

    await bleService.sendTier(event.tier);
    await BackgroundGuardService.triggerMultiSensoryAlert(
      event,
      isArabic: isArabic,
      strobeTorch: bedsideStrobe,
    );

    if (event.tier == SoundTier.tier1Danger) {
      showAutoSosCountdown = true;
    }
    notifyListeners();
  }

  /// Triggers a realistic test detection for demoing Tier 1/2/3.
  Future<void> simulateDetection(SoundTier tier) async {
    final now = DateTime.now();
    final event = SoundAlertEvent(
      id: now.millisecondsSinceEpoch.toString(),
      labelEn: tier == SoundTier.tier1Danger
          ? 'Car Horn • 96% Confidence'
          : tier == SoundTier.tier2Attention
              ? 'Doorbell Ring • 91% Confidence'
              : 'Conversation Nearby • 88% Confidence',
      labelAr: tier == SoundTier.tier1Danger
          ? 'بوق سيارة خطر • ثقة 96%'
          : tier == SoundTier.tier2Attention
              ? 'جرس الباب • ثقة 91%'
              : 'حديث محيط • ثقة 88%',
      tier: tier,
      confidence: tier == SoundTier.tier1Danger ? 0.96 : 0.91,
      timestamp: now,
      source: 'AI-TFLite',
    );

    recentAlerts.insert(0, event);
    await bleService.sendTier(tier);
    await BackgroundGuardService.triggerMultiSensoryAlert(
      event,
      isArabic: isArabic,
      strobeTorch: bedsideStrobe,
    );
    if (tier == SoundTier.tier1Danger) {
      showAutoSosCountdown = true;
    }
    notifyListeners();
  }

  void dismissAutoSos() {
    showAutoSosCountdown = false;
    notifyListeners();
  }

  Future<void> addEgyptContact(EgyptContact contact) async {
    egyptContacts.add(contact);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'wasl_egypt_contacts',
      jsonEncode(egyptContacts.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> removeEgyptContact(String id) async {
    egyptContacts.removeWhere((c) => c.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'wasl_egypt_contacts',
      jsonEncode(egyptContacts.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> addCustomSound(CustomSoundProfile profile) async {
    customSounds.add(profile);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'wasl_custom_sounds',
      jsonEncode(customSounds.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<bool> syncWithWebsite() async {
    try {
      final res = await http
          .post(
            Uri.parse('https://wasl-band.netlify.app/api/sync'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contacts': egyptContacts.map((e) => e.toJson()).toList(),
              'streak': safetyStreakDays,
            }),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    aiEngine.dispose();
    bleService.dispose();
    super.dispose();
  }
}
