/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/quick_cards_screen.dart
 * Exact Purpose: Expanded Quick Street Communication Flashcards across 6
 *   categories with "+ Add Custom Card" persistence and flutter_tts Speaker
 *   button on every card.
 * Connected Files & Dependencies: flutter_tts, shared_preferences, wasl_theme.dart.
 * Key Widgets: QuickCardsScreen.
 * =============================================================================
 */

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/wasl_theme.dart';

class QuickCardsScreen extends StatefulWidget {
  const QuickCardsScreen({super.key});

  @override
  State<QuickCardsScreen> createState() => _QuickCardsScreenState();
}

class _QuickCardsScreenState extends State<QuickCardsScreen> {
  final FlutterTts _tts = FlutterTts();
  String _selectedCat = 'All';
  List<Map<String, String>> _customCards = [];

  static const List<String> _categories = [
    'All',
    'Transport',
    'Medical',
    'Food',
    'University',
    'Urgent',
    'Polite',
  ];

  static const List<Map<String, String>> _builtInCards = [
    {'cat': 'Polite', 'ar': 'أنا من الصم وضعاف السمع — من فضلك اكتب لي هنا', 'en': 'I am Deaf or Hard of Hearing — Please write it down'},
    {'cat': 'Transport', 'ar': 'نزلني هنا من فضلك', 'en': 'Please drop me off here'},
    {'cat': 'Transport', 'ar': 'أين أقرب محطة مترو أو موقف ميكروباص؟', 'en': 'Where is the nearest Metro or Microbus stop?'},
    {'cat': 'Medical', 'ar': 'أحتاج دواء من الصيدلية — ما هي الجرعة؟', 'en': 'I need medicine — what is the dosage?'},
    {'cat': 'Food', 'ar': 'لو سمحت، ممكن الحساب؟', 'en': 'Excuse me, may I have the bill?'},
    {'cat': 'University', 'ar': 'أحتاج مساعدة في شؤون الطلاب — اكتب لي الخطوات', 'en': 'I need student affairs help — please write the steps'},
    {'cat': 'Urgent', 'ar': 'أحتاج مساعدة فوراً — اتصل بهذا الرقم', 'en': 'I need help urgently — please call this number'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCustomCards();
  }

  Future<void> _loadCustomCards() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('wasl_quick_cards');
    if (raw != null && mounted) {
      final list = jsonDecode(raw) as List;
      setState(() {
        _customCards = list.map((e) => Map<String, String>.from(e)).toList();
      });
    }
  }

  Future<void> _addCustomCard() async {
    final arCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: WaslColors.surface,
        title: const Text('Add Custom Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: arCtrl, decoration: const InputDecoration(hintText: 'Arabic text')),
            const SizedBox(height: 8),
            TextField(controller: enCtrl, decoration: const InputDecoration(hintText: 'English text')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (arCtrl.text.isNotEmpty || enCtrl.text.isNotEmpty) {
                _customCards.add({'cat': 'Polite', 'ar': arCtrl.text, 'en': enCtrl.text});
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('wasl_quick_cards', jsonEncode(_customCards));
                if (mounted) setState(() {});
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _speak(String text) async {
    await _tts.speak(text);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = [..._customCards, ..._builtInCards];
    final filtered = _selectedCat == 'All'
        ? all
        : all.where((c) => c['cat'] == _selectedCat).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Street Cards • بطاقات التواصل'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCustomCard),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final active = cat == _selectedCat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: active,
                    selectedColor: WaslColors.electricCyan,
                    labelStyle: TextStyle(
                      color: active ? WaslColors.obsidian : WaslColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _selectedCat = cat),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final card = filtered[idx];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: WaslTheme.glassCard(borderColor: WaslColors.electricCyan),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        card['ar']!,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: WaslColors.electricCyan,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(card['en']!, style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          icon: const Icon(Icons.volume_up, color: WaslColors.royalViolet),
                          onPressed: () => _speak(card['ar']!),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
