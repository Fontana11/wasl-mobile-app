/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/ai_audio_engine.dart
 * Exact Purpose: On-device Edge AI inference engine loading wasl_brain.tflite
 *   via tflite_flutter, running 64x63 Log-Mel classification across Tier 0..3
 *   plus local Custom Personal Sound spectral matching.
 * Connected Files & Dependencies: audio_dsp_filter.dart, wasl_models.dart,
 *   assets/models/wasl_brain.tflite.
 * Key Classes: AiAudioEngine.
 * =============================================================================
 */

import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/wasl_models.dart';
import 'audio_dsp_filter.dart';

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

  /// Classifies a 1-second 16kHz PCM buffer into SoundTier + confidence.
  SoundAlertEvent classifyPcm(
    Float32List pcm, {
    List<CustomSoundProfile> customSounds = const [],
    String source = 'AI-TFLite',
  }) {
    // 1. Check Custom Personal Sound fingerprints first
    if (customSounds.isNotEmpty) {
      final fp = dsp.extractCompactFingerprint(pcm);
      for (final profile in customSounds) {
        final sim = _cosineSimilarity(fp, profile.spectralFingerprint);
        if (sim > 0.90) {
          return SoundAlertEvent(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            labelEn: profile.nameEn,
            labelAr: profile.nameAr,
            tier: profile.tier,
            confidence: sim.clamp(0.85, 0.99),
            timestamp: DateTime.now(),
            source: 'Custom-MFCC',
          );
        }
      }
    }

    // 2. Run wasl_brain.tflite inference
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

        int bestIdx = 0;
        double bestScore = -1.0;
        for (int i = 0; i < 4; i++) {
          if (output[0][i] > bestScore) {
            bestScore = output[0][i];
            bestIdx = i;
          }
        }
        return _buildEventFromTierIndex(bestIdx, bestScore.clamp(0.65, 0.99), source);
      } catch (e) {
        debugPrint('[Wasl AI] Inference error: $e');
      }
    }

    // 3. Energy-based fallback if TFLite unavailable in emulator
    final db = dsp.computeDecibels(pcm);
    if (db > 88) {
      return _buildEventFromTierIndex(1, 0.93, source);
    } else if (db > 72) {
      return _buildEventFromTierIndex(2, 0.87, source);
    } else if (db > 55) {
      return _buildEventFromTierIndex(3, 0.82, source);
    }
    return _buildEventFromTierIndex(0, 0.95, source);
  }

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
