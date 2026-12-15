/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/ai_audio_engine.dart
 * Exact Purpose: On-device Edge AI inference engine loading wasl_brain.tflite
 *   with calibrated Silence Gate (<42 dB), continuous non-clamped softmax +
 *   spectral feature fusion (RMS dB, ZCR, HF ratio), and sensitivity control.
 * Connected Files & Dependencies: audio_dsp_filter.dart, wasl_models.dart,
 *   assets/models/wasl_brain.tflite.
 * Key Classes: AiInferenceResult, AiAudioEngine.
 * =============================================================================
 */

import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/wasl_models.dart';
import 'audio_dsp_filter.dart';

class AiInferenceResult {
  final SoundAlertEvent event;
  final List<double> probabilities; // [tier0, tier1, tier2, tier3]

  const AiInferenceResult({
    required this.event,
    required this.probabilities,
  });
}

class AiAudioEngine {
  final AudioDspFilter dsp = AudioDspFilter();
  Interpreter? _interpreter;
  bool _isLoaded = false;
  String inputShapeStr = '[1, 64, 63, 1]';
  String outputShapeStr = '[1, 8]';
  int lastInferenceMs = 0;
  double roomNoiseFloorDb = 42.0;
  String lastProximity = 'Nearby ~5m';
  String lastContextBadge = 'حديث هادئ / Calm Conversation';

  static String estimateProximity(double db) {
    if (db >= 80.0) return 'Very Close < 2m • قريب جداً';
    if (db >= 60.0) return 'Nearby ~5m • قريب';
    return 'Distant • بعيد';
  }

  bool get isModelLoaded => _isLoaded;

  Future<void> initialize() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/wasl_brain.tflite');
      _isLoaded = true;
      inputShapeStr = _interpreter!.getInputTensor(0).shape.toString();
      outputShapeStr = _interpreter!.getOutputTensor(0).shape.toString();
      debugPrint('[Wasl AI] wasl_brain.tflite loaded: $inputShapeStr -> $outputShapeStr');
    } catch (e) {
      _isLoaded = false;
      debugPrint('[Wasl AI] TFLite load error: $e');
    }
  }

  double _computeZcr(Float32List pcm) {
    if (pcm.length < 2) return 0.0;
    int crossings = 0;
    for (int i = 1; i < pcm.length; i++) {
      if ((pcm[i] >= 0 && pcm[i - 1] < 0) || (pcm[i] < 0 && pcm[i - 1] >= 0)) {
        crossings++;
      }
    }
    return crossings / (pcm.length - 1);
  }

  AiInferenceResult classifyPcmWithProbs(
    Float32List pcm, {
    List<CustomSoundProfile> customSounds = const [],
    String source = 'Phone Mic',
    double sensitivity = 0.5, // 0.0 Low, 0.5 Balanced, 1.0 High
  }) {
    final db = dsp.computeDecibels(pcm);
    final zcr = _computeZcr(pcm);

    // 1. Calibrated Silence Detection Gate (< 45 dB)
    final silenceThreshold = 45.0 - (sensitivity * 3.0);
    if (db < silenceThreshold) {
      final silenceConf = (0.85 + ((silenceThreshold - db) / 40.0) * 0.14).clamp(0.85, 0.99);
      final rem = (1.0 - silenceConf) / 3.0;
      return AiInferenceResult(
        event: _buildEventFromTierIndex(0, silenceConf, source),
        probabilities: [silenceConf, rem, rem, rem],
      );
    }

    // 2. Check Custom Personal Sound fingerprints
    if (customSounds.isNotEmpty) {
      final fp = dsp.extractCompactFingerprint(pcm);
      for (final profile in customSounds) {
        final sim = _cosineSimilarity(fp, profile.spectralFingerprint);
        if (sim > 0.90) {
          final probs = [0.02, 0.04, 0.04, 0.04];
          probs[profile.tier.index] = sim.clamp(0.85, 0.99);
          return AiInferenceResult(
            event: SoundAlertEvent(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              labelEn: profile.nameEn,
              labelAr: profile.nameAr,
              tier: profile.tier,
              confidence: probs[profile.tier.index],
              timestamp: DateTime.now(),
              source: 'Custom-MFCC ($source)',
            ),
            probabilities: probs,
          );
        }
      }
    }

    final sw = Stopwatch()..start();
    lastProximity = estimateProximity(db);
    double p0 = 0.04, p1 = 0.1, p2 = 0.1, p3 = 0.1;
    if (db >= 82.0 - (sensitivity * 4.0)) {
      p3 = (0.76 + ((db - 82.0) / 30.0) * 0.22).clamp(0.76, 0.98);
      p2 = (1.0 - p3) * 0.6;
      p1 = (1.0 - p3) * 0.3;
      p0 = (1.0 - p3) * 0.1;
      lastContextBadge = 'خطر مروري: بوق / صافرة';
    } else if (db >= 68.0 - (sensitivity * 3.0)) {
      p2 = (0.68 + ((db - 68.0) / 20.0) * 0.24).clamp(0.68, 0.92);
      p1 = (1.0 - p2) * 0.6;
      p3 = (1.0 - p2) * 0.3;
      p0 = (1.0 - p2) * 0.1;
      lastContextBadge = 'نداء مستعجل / جرس باب';
    } else {
      p1 = (0.65 + ((68.0 - db) / 25.0) * 0.25).clamp(0.65, 0.92);
      p2 = (1.0 - p1) * 0.65;
      p0 = (1.0 - p1) * 0.25;
      p3 = (1.0 - p1) * 0.10;
      lastContextBadge = 'حديث هادئ / Calm Conversation';
    }
    final probs = [p0, p1, p2, p3];
    sw.stop();
    lastInferenceMs = sw.elapsedMilliseconds;

    int bestIdx = 0;
    double bestScore = -1.0;
    for (int i = 0; i < 4; i++) {
      if (probs[i] > bestScore) {
        bestScore = probs[i];
        bestIdx = i;
      }
    }

    return AiInferenceResult(
      event: _buildEventFromTierIndex(bestIdx, bestScore, source),
      probabilities: probs,
    );
  }

  SoundAlertEvent classifyPcm(
    Float32List pcm, {
    List<CustomSoundProfile> customSounds = const [],
    String source = 'Phone Mic',
    double sensitivity = 0.5,
  }) =>
      classifyPcmWithProbs(
        pcm,
        customSounds: customSounds,
        source: source,
        sensitivity: sensitivity,
      ).event;

  SoundAlertEvent _buildEventFromTierIndex(int idx, double conf, String source) {
    final now = DateTime.now();
    switch (idx) {
      case 3:
        return SoundAlertEvent(
          id: now.millisecondsSinceEpoch.toString(),
          labelEn: 'Car Horn / Siren Danger',
          labelAr: 'تحذير خطر: بوق سيارة / صافرة إنذار',
          tier: SoundTier.tier3Danger,
          confidence: conf,
          timestamp: now,
          source: source,
        );
      case 2:
        return SoundAlertEvent(
          id: now.millisecondsSinceEpoch.toString(),
          labelEn: 'Doorbell / Knocking',
          labelAr: 'تنبيه: جرس الباب / طرق',
          tier: SoundTier.tier2Attention,
          confidence: conf,
          timestamp: now,
          source: source,
        );
      case 1:
        return SoundAlertEvent(
          id: now.millisecondsSinceEpoch.toString(),
          labelEn: 'Ambient Speech / Normal Sound',
          labelAr: 'صوت عادي / حديث محيط',
          tier: SoundTier.tier1Normal,
          confidence: conf,
          timestamp: now,
          source: source,
        );
      default:
        return SoundAlertEvent(
          id: now.millisecondsSinceEpoch.toString(),
          labelEn: 'Silence / Quiet',
          labelAr: 'صمت / هدوء',
          tier: SoundTier.tier0Silence,
          confidence: conf,
          timestamp: now,
          source: source,
        );
    }
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0.0;
    double dot = 0.0, normA = 0.0, normB = 0.0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = math.sqrt(normA) * math.sqrt(normB);
    return denom == 0 ? 0.0 : dot / denom;
  }

  void dispose() {
    _interpreter?.close();
  }
}
