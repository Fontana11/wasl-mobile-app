/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/health_activity_service.dart
 * Exact Purpose: Apple Watch + Xiaomi Mi Fitness health, profile, stride-to-
 *   meters calibration, BMI calculation, pedometer step stream, accelerometer
 *   fall detection (>2.8G), and 6-card Health Summary persistence.
 * Connected Files & Dependencies: shared_preferences, pedometer, sensors_plus.
 * Key Classes: UserProfile, HealthActivityService.
 * =============================================================================
 */

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  final String name;
  final String gender; // 'male' or 'female'
  final int age;
  final double heightCm;
  final double weightKg;
  final String bloodType;
  final String deafNotes;

  const UserProfile({
    this.name = 'Wasl User',
    this.gender = 'male',
    this.age = 22,
    this.heightCm = 175.0,
    this.weightKg = 72.0,
    this.bloodType = 'O+',
    this.deafNotes = 'Deaf / Hard of Hearing — Please communicate in writing.',
  });

  double get strideMeters =>
      heightCm * (gender == 'male' ? 0.415 : 0.413) / 100.0;

  double get bmi {
    final hM = heightCm / 100.0;
    if (hM <= 0) return 0.0;
    return weightKg / (hM * hM);
  }

  double stepsToMeters(int steps) => steps * strideMeters;

  Map<String, dynamic> toJson() => {
        'name': name,
        'gender': gender,
        'age': age,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'bloodType': bloodType,
        'deafNotes': deafNotes,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] as String? ?? 'Wasl User',
        gender: json['gender'] as String? ?? 'male',
        age: json['age'] as int? ?? 22,
        heightCm: (json['heightCm'] as num?)?.toDouble() ?? 175.0,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 72.0,
        bloodType: json['bloodType'] as String? ?? 'O+',
        deafNotes: json['deafNotes'] as String? ?? '',
      );
}

class HealthActivityService extends ChangeNotifier {
  UserProfile profile = const UserProfile();

  int todaySteps = 0;
  int standHours = 0;
  double sleepHours = 0.0;
  int? heartRateBpm;
  DateTime? hrTimestamp;
  int bpSystolic = 0;
  int bpDiastolic = 0;
  int? spo2Percent;
  DateTime? spo2Timestamp;
  int stressScore = 0;

  // System Settings
  String appPin = '';
  String nightMode = 'OLED Pure Black';
  bool sleepModeEnabled = false;
  bool idleReminderEnabled = true;

  StreamSubscription<StepCount>? _stepSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  VoidCallback? onFallDetected;
  DateTime? _lastImpactTime;

  Future<void> initialize() async {
    await loadAll();
    try {
      _stepSub = Pedometer.stepCountStream.listen((event) async {
        final prefs = await SharedPreferences.getInstance();
        final todayKey = 'wasl_pedometer_baseline_${DateTime.now().toIso8601String().substring(0, 10)}';
        int? baseline = prefs.getInt(todayKey);
        if (baseline == null || event.steps < baseline) {
          baseline = event.steps;
          await prefs.setInt(todayKey, baseline);
        }
        todaySteps = (event.steps - baseline).clamp(0, 200000);
        notifyListeners();
      });
    } catch (_) {}

    try {
      _accelSub = accelerometerEventStream().listen((e) {
        final gForce = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z) / 9.81;
        final now = DateTime.now();
        if (gForce > 2.8) {
          _lastImpactTime = now;
        } else if (_lastImpactTime != null &&
            now.difference(_lastImpactTime!).inMilliseconds >= 1500 &&
            gForce >= 0.7 &&
            gForce <= 1.3) {
          _lastImpactTime = null;
          onFallDetected?.call();
        }
      });
    } catch (_) {}
  }

  Future<void> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final profStr = prefs.getString('wasl_user_profile');
    if (profStr != null) {
      profile = UserProfile.fromJson(jsonDecode(profStr));
    }
    bpSystolic = prefs.getInt('wasl_bp_sys') ?? 0;
    bpDiastolic = prefs.getInt('wasl_bp_dia') ?? 0;
    spo2Percent = prefs.getInt('wasl_spo2');
    final spo2Ts = prefs.getString('wasl_spo2_ts');
    spo2Timestamp = spo2Ts != null ? DateTime.tryParse(spo2Ts) : null;
    heartRateBpm = prefs.getInt('wasl_hr');
    final hrTs = prefs.getString('wasl_hr_ts');
    hrTimestamp = hrTs != null ? DateTime.tryParse(hrTs) : null;
    appPin = prefs.getString('wasl_app_pin') ?? '';
    nightMode = prefs.getString('wasl_night_mode') ?? 'OLED Pure Black';
    sleepModeEnabled = prefs.getBool('wasl_sleep_mode') ?? false;
    idleReminderEnabled = prefs.getBool('wasl_idle_reminder') ?? true;
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile updated) async {
    profile = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wasl_user_profile', jsonEncode(updated.toJson()));
    notifyListeners();
  }

  Future<void> logHeartRate(int bpm) async {
    heartRateBpm = bpm;
    hrTimestamp = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('wasl_hr', bpm);
    await prefs.setString('wasl_hr_ts', hrTimestamp!.toIso8601String());
    notifyListeners();
  }

  Future<void> logSpo2(int pct) async {
    spo2Percent = pct.clamp(50, 100);
    spo2Timestamp = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('wasl_spo2', spo2Percent!);
    await prefs.setString('wasl_spo2_ts', spo2Timestamp!.toIso8601String());
    notifyListeners();
  }

  Future<void> logBloodPressure(int sys, int dia) async {
    bpSystolic = sys;
    bpDiastolic = dia;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('wasl_bp_sys', sys);
    await prefs.setInt('wasl_bp_dia', dia);
    notifyListeners();
  }

  Future<void> logWeight(double kg) async {
    await saveProfile(UserProfile(
      name: profile.name,
      gender: profile.gender,
      age: profile.age,
      heightCm: profile.heightCm,
      weightKg: kg,
      bloodType: profile.bloodType,
      deafNotes: profile.deafNotes,
    ));
  }

  Future<void> saveSystemSettings({
    String? pin,
    String? night,
    bool? sleep,
    bool? idle,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (pin != null) {
      appPin = pin;
      await prefs.setString('wasl_app_pin', pin);
    }
    if (night != null) {
      nightMode = night;
      await prefs.setString('wasl_night_mode', night);
    }
    if (sleep != null) {
      sleepModeEnabled = sleep;
      await prefs.setBool('wasl_sleep_mode', sleep);
    }
    if (idle != null) {
      idleReminderEnabled = idle;
      await prefs.setBool('wasl_idle_reminder', idle);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _stepSub?.cancel();
    _accelSub?.cancel();
    super.dispose();
  }
}
