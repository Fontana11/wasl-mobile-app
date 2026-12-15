/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/ai_audio_engine.dart
 * Exact Purpose: On-device Edge AI inference engine loading wasl_brain.tflite
 *   via tflite_flutter, returning both classified SoundAlertEvent and live
 *   4-class probabilities for the AI Sound Testing Lab.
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

  bool get isModelLoaded => _isLoaded;

  Future<void> initialize() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/wasl_brain.tflite');
      _isLoaded = true;
      debugPrint('[Wasl AI] wasl_brain.tflite loaded successfully.');
    } catch (e) {
      _isLoaded = false;
      debugPrint('[Wasl AI] TFLite fallback active: $e');
    }
  }

  AiInferenceResult classifyPcmWithProbs(
    Float32List pcm, {
    List<CustomSoundProfile> customSounds = const [],
    String source = 'Phone Mic',
  }) {
    if (customSounds.isNotEmpty) {
      final fp = dsp.extractCompactFingerprint(pcm);
      for (final profile in customSounds) {
        final sim = _cosineSimilarity(fp, profile.spectralFingerprint);
        if (sim > 0.90) {
          final probs = [0.02, 0.05, 0.05, 0.05];
          probs[profile.tier.index] = sim.clamp(0.85, 0.99);
          return AiInferenceResult(
            event: SoundAlertEvent(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              labelEn: profile.nameEn,
              labelAr: profile.nameAr,
              tier: profile.tier,
              confidence: sim.clamp(0.85, 0.99),
              timestamp: DateTime.now(),
              source: 'Custom-MFCC ($source)',
            ),
            probabilities: probs,
          );
        }
      }
    }

    final logMel = dsp.extractLogMelSpectrogram(pcm);
    if (_isLoaded && _interpreter != null) {
      try {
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

        final probs = output[0].map((v) => v.clamp(0.0, 1.0)).toList();
        int bestIdx = 0;
        double bestScore = -1.0;
        for (int i = 0; i < 4; i++) {
          if (probs[i] > bestScore) {
            bestScore = probs[i];
            bestIdx = i;
          }
        }
        return AiInferenceResult(
          event: _buildEventFromTierIndex(bestIdx, bestScore.clamp(0.55, 0.99), source),
          probabilities: probs,
        );
      } catch (e) {
        debugPrint('[Wasl AI] Inference error: $e');
      }
    }

    final db = dsp.computeDecibels(pcm);
    if (db > 86) {
      return AiInferenceResult(
        event: _buildEventFromTierIndex(1, 0.93, source),
        probabilities: const [0.02, 0.93, 0.03, 0.02],
      );
    } else if (db > 70) {
      return AiInferenceResult(
        event: _buildEventFromTierIndex(2, 0.87, source),
        probabilities: const [0.03, 0.06, 0.87, 0.04],
      );
    } else if (db > 54) {
      return AiInferenceResult(
        event: _buildEventFromTierIndex(3, 0.82, source),
        probabilities: const [0.08, 0.04, 0.06, 0.82],
      );
    }
    return AiInferenceResult(
      event: _buildEventFromTierIndex(0, 0.94, source),
      probabilities: const [0.94, 0.02, 0.02, 0.02],
    );
  }

  SoundAlertEvent classifyPcm(
    Float32List pcm, {
    List<CustomSoundProfile> customSounds = const [],
    String source = 'Phone Mic',
  }) =>
      classifyPcmWithProbs(pcm, customSounds: customSounds, source: source).event;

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
          labelEn: 'Quiet Environment',
          labelAr: 'بيئة هادئة',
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
