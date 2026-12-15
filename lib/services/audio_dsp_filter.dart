/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/audio_dsp_filter.dart
 * Exact Purpose: Real-time Audio DSP signal-processing pipeline for 16kHz PCM
 *   audio: 80Hz High-Pass Filter, Adaptive Noise Gate, Pre-Emphasis Filter,
 *   genuine 512-point Cooley-Tukey Radix-2 FFT, and 64-band Triangular Mel
 *   Filterbank matching wasl_brain.tflite (1, 64, 63, 1).
 * Connected Files & Dependencies: Consumed by ai_audio_engine.dart.
 * Key Classes: AudioDspFilter.
 * =============================================================================
 */

import 'dart:math' as math;
import 'dart:typed_data';

class AudioDspFilter {
  static const int sampleRate = 16000;
  static const int targetSamples = 16000;
  static const int nMels = 64;
  static const int nFft = 512;
  static const int hopLength = 256;
  static const int expectedFrames = 63;

  double _hpPrevInput = 0.0;
  double _hpPrevOutput = 0.0;
  static const double _hpAlpha = 0.9695;

  late final List<List<double>> _melFilterbank = _buildMelFilterbank();

  static double _hzToMel(double hz) => 2595.0 * (math.log(1.0 + hz / 700.0) / math.ln10);
  static double _melToHz(double mel) => 700.0 * (math.pow(10.0, mel / 2595.0) - 1.0);

  List<List<double>> _buildMelFilterbank() {
    const numBins = (nFft ~/ 2) + 1;
    final lowMel = _hzToMel(0.0);
    final highMel = _hzToMel(sampleRate / 2.0);
    final melPoints = List<double>.generate(
      nMels + 2,
      (i) => _melToHz(lowMel + (highMel - lowMel) * i / (nMels + 1)),
    );
    final binPoints = melPoints.map((hz) => ((nFft + 1) * hz / sampleRate).floor()).toList();
    return List<List<double>>.generate(nMels, (m) {
      final weights = List<double>.filled(numBins, 0.0);
      final left = binPoints[m];
      final center = binPoints[m + 1];
      final right = binPoints[m + 2];
      for (int k = left; k < center && k < numBins; k++) {
        if (center > left) weights[k] = (k - left) / (center - left);
      }
      for (int k = center; k <= right && k < numBins; k++) {
        if (right > center) weights[k] = (right - k) / (right - center);
      }
      return weights;
    });
  }

  /// In-place 512-point Cooley-Tukey Radix-2 FFT.
  void _fftRadix2(Float64List real, Float64List imag) {
    final n = real.length;
    int j = 0;
    for (int i = 0; i < n; i++) {
      if (i < j) {
        final tr = real[i];
        real[i] = real[j];
        real[j] = tr;
        final ti = imag[i];
        imag[i] = imag[j];
        imag[j] = ti;
      }
      int m = n >> 1;
      while (m >= 1 && j >= m) {
        j -= m;
        m >>= 1;
      }
      j += m;
    }

    for (int size = 2; size <= n; size <<= 1) {
      final half = size >> 1;
      final angleStep = -2.0 * math.pi / size;
      for (int start = 0; start < n; start += size) {
        for (int k = 0; k < half; k++) {
          final angle = k * angleStep;
          final wr = math.cos(angle);
          final wi = math.sin(angle);
          final idx1 = start + k;
          final idx2 = idx1 + half;
          final tr = wr * real[idx2] - wi * imag[idx2];
          final ti = wr * imag[idx2] + wi * real[idx2];
          real[idx2] = real[idx1] - tr;
          imag[idx2] = imag[idx1] - ti;
          real[idx1] += tr;
          imag[idx1] += ti;
        }
      }
    }
  }

  Float32List applyHighPassFilter(Float32List samples) {
    final out = Float32List(samples.length);
    for (int i = 0; i < samples.length; i++) {
      final x = samples[i];
      final y = _hpAlpha * (_hpPrevOutput + x - _hpPrevInput);
      _hpPrevInput = x;
      _hpPrevOutput = y;
      out[i] = y;
    }
    return out;
  }

  Float32List applyPreEmphasis(Float32List samples, {double coeff = 0.97}) {
    final out = Float32List(samples.length);
    if (samples.isEmpty) return out;
    out[0] = samples[0];
    for (int i = 1; i < samples.length; i++) {
      out[i] = samples[i] - coeff * samples[i - 1];
    }
    return out;
  }

  Float32List applyAdaptiveNoiseGate(Float32List samples, {double threshold = 0.012}) {
    final out = Float32List(samples.length);
    for (int i = 0; i < samples.length; i++) {
      final s = samples[i];
      out[i] = s.abs() < threshold ? s * 0.1 : s;
    }
    return out;
  }

  double computeDecibels(Float32List samples) {
    if (samples.isEmpty) return 30.0;
    double sumSq = 0.0;
    for (final s in samples) {
      sumSq += s * s;
    }
    final rms = math.sqrt(sumSq / samples.length);
    final db = 20.0 * (math.log(rms + 1e-6) / math.ln10) + 90.0;
    return db.clamp(25.0, 115.0);
  }

  /// Full DSP -> 512-pt Radix-2 FFT -> 64x63 normalized Log-Mel Spectrogram.
  List<List<double>> extractLogMelSpectrogram(Float32List rawPcm) {
    final hp = applyHighPassFilter(rawPcm);
    final gated = applyAdaptiveNoiseGate(hp);
    final pre = applyPreEmphasis(gated);

    final padded = Float32List(targetSamples);
    final copyLen = math.min(pre.length, targetSamples);
    for (int i = 0; i < copyLen; i++) {
      padded[i] = pre[i];
    }

    final melSpec = List.generate(nMels, (_) => List<double>.filled(expectedFrames, 0.0));
    final real = Float64List(nFft);
    final imag = Float64List(nFft);
    const numBins = (nFft ~/ 2) + 1;
    final powerSpec = Float64List(numBins);
    double maxVal = 1e-10;

    for (int f = 0; f < expectedFrames; f++) {
      final start = f * hopLength;
      for (int k = 0; k < nFft; k++) {
        final w = 0.54 - 0.46 * math.cos(2.0 * math.pi * k / (nFft - 1));
        real[k] = (start + k) < targetSamples ? padded[start + k] * w : 0.0;
        imag[k] = 0.0;
      }
      _fftRadix2(real, imag);
      for (int k = 0; k < numBins; k++) {
        powerSpec[k] = real[k] * real[k] + imag[k] * imag[k];
      }
      for (int m = 0; m < nMels; m++) {
        double e = 1e-9;
        final weights = _melFilterbank[m];
        for (int k = 0; k < numBins; k++) {
          if (weights[k] > 0.0) e += powerSpec[k] * weights[k];
        }
        melSpec[m][f] = e;
        if (e > maxVal) maxVal = e;
      }
    }

    double sum = 0.0;
    for (int m = 0; m < nMels; m++) {
      for (int f = 0; f < expectedFrames; f++) {
        final db = 10.0 * (math.log(melSpec[m][f] / maxVal) / math.ln10);
        melSpec[m][f] = db.clamp(-80.0, 0.0);
        sum += melSpec[m][f];
      }
    }
    final count = nMels * expectedFrames;
    final mean = sum / count;
    double varSum = 0.0;
    for (int m = 0; m < nMels; m++) {
      for (int f = 0; f < expectedFrames; f++) {
        final d = melSpec[m][f] - mean;
        varSum += d * d;
      }
    }
    final std = math.sqrt(varSum / count) + 1e-6;
    for (int m = 0; m < nMels; m++) {
      for (int f = 0; f < expectedFrames; f++) {
        melSpec[m][f] = (melSpec[m][f] - mean) / std;
      }
    }
    return melSpec;
  }

  List<double> extractCompactFingerprint(Float32List rawPcm) {
    final spec = extractLogMelSpectrogram(rawPcm);
    final fp = List<double>.filled(16, 0.0);
    for (int b = 0; b < 16; b++) {
      double acc = 0.0;
      for (int m = b * 4; m < (b + 1) * 4; m++) {
        for (int f = 0; f < expectedFrames; f++) {
          acc += spec[m][f];
        }
      }
      fp[b] = acc / (4 * expectedFrames);
    }
    return fp;
  }
}
