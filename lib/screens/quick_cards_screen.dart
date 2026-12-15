/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/quick_cards_screen.dart
 * Exact Purpose: Quick Street Communication Flashcards with large high-contrast
 *   bilingual cards for transport, pharmacy, restaurant, and directions.
 * Connected Files & Dependencies: wasl_theme.dart.
 * Key Widgets: QuickCardsScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import '../theme/wasl_theme.dart';

class QuickCardsScreen extends StatelessWidget {
  const QuickCardsScreen({super.key});

  static const List<Map<String, String>> _cards = [
    {
      'ar': 'أنا من الصم — من فضلك اكتب لي هنا',
      'en': 'I am Deaf — Please write it down for me',
    },
    {
      'ar': 'لو سمحت، كم الحساب؟',
      'en': 'Excuse me, how much is the bill?',
    },
    {
      'ar': 'أين أقرب محطة مترو أو موقف؟',
      'en': 'Where is the nearest Metro / Bus station?',
    },
    {
      'ar': 'أحتاج مساعدة طبية من الصيدلية',
      'en': 'I need medical assistance from the pharmacy',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quick Street Cards • بطاقات التواصل')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _cards.length,
        itemBuilder: (context, idx) {
          final card = _cards[idx];
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(20),
            decoration: WaslTheme.glassCard(borderColor: WaslColors.electricCyan),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  card['ar']!,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: WaslColors.electricCyan,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  card['en']!,
                  style: const TextStyle(
                    fontSize: 15,
                    color: WaslColors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
