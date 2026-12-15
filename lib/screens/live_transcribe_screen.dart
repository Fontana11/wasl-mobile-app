/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/live_transcribe_screen.dart
 * Exact Purpose: Two-Way Live Transcribe + Instant Voice Synthesizer:
 *   Top 65% displays large-font (20-44pt) bilingual captions + Voice Tone badge;
 *   Bottom 35% speaks instant replies aloud via flutter_tts.
 * Connected Files & Dependencies: provider, flutter_tts, app_state_provider.dart,
 *   wasl_theme.dart.
 * Key Widgets: LiveTranscribeScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../theme/wasl_theme.dart';

class LiveTranscribeScreen extends StatefulWidget {
  const LiveTranscribeScreen({super.key});

  @override
  State<LiveTranscribeScreen> createState() => _LiveTranscribeScreenState();
}

class _LiveTranscribeScreenState extends State<LiveTranscribeScreen> {
  final FlutterTts _tts = FlutterTts();
  final _replyCtrl = TextEditingController();
  double _fontSize = 28.0;

  Future<void> _speak(String text) async {
    if (text.trim().isEmpty) return;
    await _tts.speak(text);
  }

  @override
  void dispose() {
    _tts.stop();
    _replyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Two-Way Live Transcribe • ترجمة فورية')),
      body: Column(
        children: [
          Expanded(
            flex: 65,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        label: Text(state.aiEngine.lastContextBadge,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        backgroundColor: WaslColors.electricCyan.withOpacity(0.15),
                      ),
                      Text('${state.ambientDb.round()} dB',
                          style: const TextStyle(color: WaslColors.electricCyan, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Center(
                      child: Text(
                        state.recentAlerts.isNotEmpty
                            ? (state.isArabic
                                ? state.recentAlerts.first.labelAr
                                : state.recentAlerts.first.labelEn)
                            : 'Listening for speech & environmental sounds...',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: _fontSize, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  Slider(
                    value: _fontSize,
                    min: 20,
                    max: 44,
                    activeColor: WaslColors.electricCyan,
                    onChanged: (v) => setState(() => _fontSize = v),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 35,
            child: Container(
              padding: const EdgeInsets.all(16),
              color: WaslColors.surface,
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    children: ['أنا من الصم', 'اكتب لي من فضلك', 'شكراً لك']
                        .map((chip) => ActionChip(
                              label: Text(chip),
                              onPressed: () => _speak(chip),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _replyCtrl,
                          decoration: const InputDecoration(hintText: 'Type to speak aloud...'),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up, color: WaslColors.electricCyan),
                        onPressed: () => _speak(_replyCtrl.text),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
