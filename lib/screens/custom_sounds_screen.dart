/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/custom_sounds_screen.dart
 * Exact Purpose: Real Custom Personal Sound Enrollment using `record` (.wav)
 *   and `audioplayers` for playback, delete/re-record, T1/T2 tier selection,
 *   and spectral fingerprint extraction.
 * Connected Files & Dependencies: provider, record, audioplayers,
 *   path_provider, app_state_provider.dart, wasl_models.dart, wasl_theme.dart.
 * Key Widgets: CustomSoundsScreen.
 * =============================================================================
 */

import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import '../l10n/app_localizations.dart';
import '../models/wasl_models.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class CustomSoundsScreen extends StatefulWidget {
  const CustomSoundsScreen({super.key});

  @override
  State<CustomSoundsScreen> createState() => _CustomSoundsScreenState();
}

class _CustomSoundsScreenState extends State<CustomSoundsScreen> {
  final _nameController = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final List<String> _samplePaths = [];
  bool _isRecording = false;
  SoundTier _selectedTier = SoundTier.tier2Attention;

  Future<void> _recordSample() async {
    if (_samplePaths.length >= 3) return;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/wasl_sample_${DateTime.now().millisecondsSinceEpoch}.wav';
    setState(() => _isRecording = true);
    try {
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
        path: path,
      );
      await Future.delayed(const Duration(milliseconds: 2500));
      await _recorder.stop();
      if (mounted) {
        setState(() {
          _samplePaths.add(path);
          _isRecording = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isRecording = false);
    }
  }

  Future<void> _saveSound(AppStateProvider state) async {
    if (_nameController.text.trim().isEmpty || _samplePaths.isEmpty) return;
    final bytes = await File(_samplePaths.first).readAsBytes();
    final pcm = Float32List(16000);
    for (int i = 0; i < pcm.length && (44 + i * 2 + 1) < bytes.length; i++) {
      final sample = (bytes[44 + i * 2] | (bytes[44 + i * 2 + 1] << 8)).toSigned(16);
      pcm[i] = sample / 32768.0;
    }
    final fp = state.aiEngine.dsp.extractCompactFingerprint(pcm);

    await state.addCustomSound(CustomSoundProfile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nameEn: _nameController.text.trim(),
      nameAr: _nameController.text.trim(),
      tier: _selectedTier,
      spectralFingerprint: fp,
      createdAt: DateTime.now(),
    ));
    _nameController.clear();
    setState(() => _samplePaths.clear());
  }

  @override
  void dispose() {
    _recorder.dispose();
    _player.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final s = AppStrings(state.isArabic);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.customSoundsTitle,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: state.isArabic
                          ? 'مثال: ماما بتناديني / جرس شقتي'
                          : 'e.g., Mom Calling / My Doorbell',
                      filled: true,
                      fillColor: WaslColors.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<SoundTier>(
                    segments: const [
                      ButtonSegment(value: SoundTier.tier3Danger, label: Text('T3 Danger')),
                      ButtonSegment(value: SoundTier.tier2Attention, label: Text('T2 Attention')),
                    ],
                    selected: {_selectedTier},
                    onSelectionChanged: (set) => setState(() => _selectedTier = set.first),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isRecording ? null : _recordSample,
                          icon: Icon(
                            _isRecording ? Icons.mic : Icons.fiber_manual_record,
                            color: WaslColors.tier1Danger,
                          ),
                          label: Text('${s.recordSample} (${_samplePaths.length}/3)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => _saveSound(state),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: WaslColors.electricCyan,
                          foregroundColor: WaslColors.obsidian,
                        ),
                        child: Text(s.enrollSound),
                      ),
                    ],
                  ),
                  if (_samplePaths.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...List.generate(_samplePaths.length, (i) {
                      return Row(
                        children: [
                          Text('Sample ${i + 1} (.wav)'),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.play_arrow, color: WaslColors.electricCyan),
                            onPressed: () => _player.play(DeviceFileSource(_samplePaths[i])),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: WaslColors.tier1Danger),
                            onPressed: () => setState(() => _samplePaths.removeAt(i)),
                          ),
                        ],
                      );
                    }),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...state.customSounds.map((sound) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: WaslTheme.glassCard(),
                  child: Row(
                    children: [
                      const Icon(Icons.graphic_eq, color: WaslColors.electricCyan),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          state.isArabic ? sound.nameAr : sound.nameEn,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(sound.tier == SoundTier.tier3Danger ? 'T3' : 'T2',
                          style: const TextStyle(fontSize: 12, color: WaslColors.textSecondary)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
