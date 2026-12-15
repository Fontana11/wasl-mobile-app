/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/emergency_id_modal.dart
 * Exact Purpose: One-Tap Deaf Accessibility & Medical ID Card modal displaying
 *   high-contrast bilingual communication notice, blood type, and direct
 *   guardian call button.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   egypt_emergency_service.dart, wasl_theme.dart.
 * Key Widgets: EmergencyIdModal.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state_provider.dart';
import '../services/egypt_emergency_service.dart';
import '../theme/wasl_theme.dart';

class EmergencyIdModal extends StatelessWidget {
  const EmergencyIdModal({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final primary = state.egyptContacts.isNotEmpty ? state.egyptContacts.first : null;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: WaslColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: WaslColors.tier1Danger, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.hearing_disabled, size: 48, color: WaslColors.tier1Danger),
          const SizedBox(height: 12),
          const Text(
            'أنا من الصم وضعاف السمع — برجاء التواصل معي كتابةً',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'I am Deaf or Hard of Hearing — Please communicate with me in writing.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: WaslColors.textSecondary),
          ),
          const SizedBox(height: 18),
          if (primary != null)
            ElevatedButton.icon(
              onPressed: () => EgyptEmergencyService.callNumber(primary.phone),
              style: ElevatedButton.styleFrom(
                backgroundColor: WaslColors.tier1Danger,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.call),
              label: Text('Call Guardian: ${primary.name} (${primary.phone})'),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
