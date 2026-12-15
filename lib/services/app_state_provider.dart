/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/app_state_provider.dart
 * Exact Purpose: Central ChangeNotifier state provider unifying real-time
 *   Phone Mic dB & AI loop, Wristband BLE stream, 2.5s smart deduplication,
 *   connection-gated battery/obstacle telemetry, persisted daily safety streak,
 *   Egyptian contacts, and custom sounds.
 * Connected Files & Dependencies: provider, shared_preferences, record,
 *   permission_handler, http, ai_audio_engine.dart, bluetooth_service.dart,
 *   anti_loss_tracker.dart, background_guard_service.dart, wasl_models.dart.
 * Key Classes: AppStateProvider.
 * =============================================================================
 */

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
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
  final AudioRecorder _micRecorder = AudioRecorder();

  bool isArabic = false;
  bool isGuardActive = true;
  bool isBandConnected = false;
  bool focusMode = false;
  bool bedsideStrobe = false;

  // Dual-source simultaneous listening toggles & AI sensitivity
  bool phoneMicEnabled = true;
  bool bandMicEnabled = true;
  double aiSensitivity = 0.5;

  // Connection-gated telemetry (null when disconnected — zero fake metrics)
  int? batteryLevel;
  int? obstacleDistanceCm;
  int currentRssi = -60;

  // Real-time Phone Mic dB & live AI probabilities [T0, T1, T2, T3]
  double ambientDb = 35.0;
  List<double> liveProbabilities = [0.92, 0.03, 0.03, 0.02];
  int safetyStreakDays = 1;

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

  StreamSubscription<Uint8List>? _micStreamSub;
  final List<double> _pcmAccum = [];
  DateTime? _lastAlertTime;
  SoundTier? _lastAlertTier;

  Future<void> initialize() async {
    await aiEngine.initialize();
    await BackgroundGuardService.initialize();
    await _loadLocalData();
    await _updateDailyStreak();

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
    bleService.rssiStream.listen((rssi) {
      currentRssi = rssi;
      notifyListeners();
    });
    bleService.connectionStream.listen((connected) async {
      final wasConnected = isBandConnected;
      isBandConnected = connected;
      if (!connected) {
        batteryLevel = null;
        obstacleDistanceCm = null;
      }
      if (wasConnected && !connected) {
        isOutOfRangeAlert = true;
        lastAntiLossRecord = await antiLossTracker
            .captureLastKnownLocation(bleService.connectedDeviceName);
      } else if (connected) {
        isOutOfRangeAlert = false;
      }
      notifyListeners();
    });

    bleService.audioPacketStream.listen((packet) {
      if (!bandMicEnabled || !isGuardActive) return;
      final values = packet
          .split(',')
          .map((e) => double.tryParse(e) ?? 0.0)
          .toList();
      if (values.isNotEmpty) {
        final pcm = Float32List.fromList(values);
        processAudioFrame(pcm, source: 'Band Mic');
      }
    });

    await _startRealMicAmplitudeLoop();
  }

  Future<void> _startRealMicAmplitudeLoop() async {
    try {
      final micPerm = await Permission.microphone.request();
      if (!micPerm.isGranted) return;
      final stream = await _micRecorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _micStreamSub = stream.listen((chunk) {
        if (!isGuardActive || !phoneMicEnabled) return;
        for (int i = 0; i + 1 < chunk.length; i += 2) {
          final sample = (chunk[i] | (chunk[i + 1] << 8)).toSigned(16);
          _pcmAccum.add(sample / 32768.0);
        }
        if (_pcmAccum.length >= 8000) {
          final frame = Float32List.fromList(_pcmAccum.sublist(0, 8000));
          _pcmAccum.removeRange(0, 8000);
          processAudioFrame(frame, source: 'Phone Mic');
        }
      });
    } catch (e) {
      debugPrint('[Wasl Mic Stream] $e');
    }
  }

  Future<void> _updateDailyStreak() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastDay = prefs.getString('wasl_last_active_day');
    int streak = prefs.getInt('wasl_streak') ?? 1;
    if (lastDay != null && lastDay != today) {
      final diff = DateTime.parse(today).difference(DateTime.parse(lastDay)).inDays;
      streak = diff == 1 ? streak + 1 : 1;
    }
    await prefs.setString('wasl_last_active_day', today);
    await prefs.setInt('wasl_streak', streak);
    safetyStreakDays = streak;
  }

  Future<void> _loadLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    isArabic = prefs.getBool('wasl_is_arabic') ?? false;
    safetyStreakDays = prefs.getInt('wasl_streak') ?? 1;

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

  void togglePhoneMic(bool val) {
    phoneMicEnabled = val;
    notifyListeners();
  }

  void toggleBandMic(bool val) {
    bandMicEnabled = val;
    notifyListeners();
  }

  void setAiSensitivity(double val) {
    aiSensitivity = val.clamp(0.0, 1.0);
    notifyListeners();
  }

  void setBedsideStrobe(bool value) {
    bedsideStrobe = value;
    notifyListeners();
  }

  Future<void> processAudioFrame(Float32List pcm, {String source = 'Phone Mic'}) async {
    if (!isGuardActive) return;
    ambientDb = aiEngine.dsp.computeDecibels(pcm);
    final res = aiEngine.classifyPcmWithProbs(
      pcm,
      customSounds: customSounds,
      source: source,
      sensitivity: aiSensitivity,
    );
    liveProbabilities = res.probabilities;
    if (res.event.tier == SoundTier.tier0Silence) return;
    await _dispatchWithDeduplication(res.event);
  }

  Future<void> calibrateRoomSilence() async {
    aiEngine.roomNoiseFloorDb = (ambientDb + 4.0).clamp(36.0, 58.0);
    notifyListeners();
  }

  Future<void> _dispatchWithDeduplication(SoundAlertEvent event) async {
    // NEVER send push notifications or vibrate for Silence or Tier 3 Normal
    if (event.tier == SoundTier.tier0Silence || event.tier == SoundTier.tier3Normal) {
      return;
    }
    if (focusMode && event.tier == SoundTier.tier2Attention) {
      return;
    }
    // Require >= 0.72 confidence and 12-second cooldown per tier
    if (event.confidence < 0.72) return;

    final now = DateTime.now();
    if (_lastAlertTime != null &&
        _lastAlertTier == event.tier &&
        now.difference(_lastAlertTime!).inSeconds < 12) {
      return; // 12s strict anti-spam cooldown
    }
    _lastAlertTime = now;
    _lastAlertTier = event.tier;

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

  Future<void> simulateDetection(SoundTier tier) async {
    final now = DateTime.now();
    final event = SoundAlertEvent(
      id: now.millisecondsSinceEpoch.toString(),
      labelEn: tier == SoundTier.tier1Danger
          ? 'Car Horn / Siren Danger'
          : tier == SoundTier.tier2Attention
              ? 'Doorbell / Knocking'
              : 'Ambient Speech',
      labelAr: tier == SoundTier.tier1Danger
          ? 'تحذير خطر: بوق سيارة / صافرة'
          : tier == SoundTier.tier2Attention
              ? 'تنبيه: جرس الباب / طرق'
              : 'صوت عادي / حديث محيط',
      tier: tier,
      confidence: tier == SoundTier.tier1Danger ? 0.96 : 0.91,
      timestamp: now,
      source: 'Hardware Test',
    );
    _lastAlertTime = null;
    await _dispatchWithDeduplication(event);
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
    _micStreamSub?.cancel();
    _micRecorder.dispose();
    aiEngine.dispose();
    bleService.dispose();
    super.dispose();
  }
}
