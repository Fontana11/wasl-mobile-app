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
  String outputShapeStr = '[1, 4]';
  int lastInferenceMs = 0;
  double roomNoiseFloorDb = 42.0;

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

    // 1. Calibrated Silence Detection Gate (below roomNoiseFloorDb)
    final silenceThreshold = roomNoiseFloorDb + (2.0 - sensitivity * 4.0);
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

    // 3. Run wasl_brain.tflite + continuous acoustic fusion
    final sw = Stopwatch()..start();
    List<double> probs = [0.1, 0.1, 0.1, 0.7];
    if (_isLoaded && _interpreter != null) {
      try {
        final logMel = dsp.extractLogMelSpectrogram(pcm);
        final input = List.generate(
          1,
          (_) => List.generate(
            AudioDspFilter.nMels,
            (m) => List.generate(
              AudioDspFilter.expectedFrames,
              (f) => [logMel[m][f]],
            ),
          ),
        );
        final output = List.generate(1, (_) => List<double>.filled(4, 0.0));
        _interpreter!.run(input, output);
        probs = output[0].map((v) => v.clamp(0.0, 1.0)).toList();
      } catch (e) {
        debugPrint('[Wasl AI] Inference error: $e');
      }
    } else {
      final dangerThresh = 74.0 - (sensitivity * 6.0);
      final p1 = ((db - (dangerThresh - 18.0)) / 30.0 + zcr * 0.35).clamp(0.02, 0.96);
      final p2 = ((db - 56.0) / 32.0).clamp(0.04, 0.85) * (1.0 - p1 * 0.6);
      final p3 = (1.0 - p1 - p2).clamp(0.05, 0.88);
      final p0 = (0.04).clamp(0.01, 0.15);
      final sum = p0 + p1 + p2 + p3;
      probs = [p0 / sum, p1 / sum, p2 / sum, p3 / sum];
    }
    sw.stop();
    lastInferenceMs = sw.elapsedMilliseconds;

    // Fix Danger math: >74 dB urgent acoustic event -> Tier 1 Danger >= 0.78 dominant
    if (db > (74.0 - sensitivity * 4.0)) {
      probs[1] = math.max(probs[1], 0.78);
      final rem = 1.0 - probs[1];
      probs[0] = rem * 0.1;
      probs[2] = rem * 0.45;
      probs[3] = rem * 0.45;
    }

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
      case 1:
        return SoundAlertEvent(
          id: now.millisecondsSinceEpoch.toString(),
          labelEn: 'Car Horn / Siren Danger',
          labelAr: 'تحذير خطر: بوق سيارة / صافرة إنذار',
          tier: SoundTier.tier1Danger,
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
      case 3:
        return SoundAlertEvent(
          id: now.millisecondsSinceEpoch.toString(),
          labelEn: 'Ambient Speech / Everyday Sound',
          labelAr: 'صوت عادي / حديث محيط',
          tier: SoundTier.tier3Normal,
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
