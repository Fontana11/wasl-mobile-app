/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/sos_emergency_screen.dart
 * Exact Purpose: Egyptian Official Emergency Cards (122 Police, 123 Ambulance,
 *   180 Fire), Egyptian mobile/landline guardian manager with validation &
 *   one-tap calling, and Auto-SOS WhatsApp/SMS with live GPS pin.
 * Connected Files & Dependencies: provider, app_state_provider.dart,
 *   egypt_emergency_service.dart, wasl_models.dart, wasl_theme.dart.
 * Key Widgets: SosEmergencyScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/wasl_models.dart';
import '../services/app_state_provider.dart';
import '../services/egypt_emergency_service.dart';
import '../theme/wasl_theme.dart';

class SosEmergencyScreen extends StatefulWidget {
  const SosEmergencyScreen({super.key});

  @override
  State<SosEmergencyScreen> createState() => _SosEmergencyScreenState();
}

class _SosEmergencyScreenState extends State<SosEmergencyScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String? _errorText;

  void _addContact(AppStateProvider state) {
    final phone = _phoneCtrl.text.trim();
    if (!EgyptEmergencyService.isValidEgyptianNumber(phone)) {
      setState(() {
        _errorText = state.isArabic
            ? 'أدخل رقم مصري صحيح (+20 10/11/12/15 أو أرضي)'
            : 'Enter a valid Egyptian number (+20 10/11/12/15 or landline)';
      });
      return;
    }
    setState(() => _errorText = null);
    state.addEgyptContact(EgyptContact(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim().isEmpty ? 'Guardian' : _nameCtrl.text.trim(),
      phone: EgyptEmergencyService.normalizeEgyptianNumber(phone),
      relation: 'Family',
    ));
    _nameCtrl.clear();
    _phoneCtrl.clear();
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
            Text(s.egyptEmergency,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _OfficialCard(
                    title: s.police122,
                    color: WaslColors.tier1Danger,
                    onTap: () => EgyptEmergencyService.callNumber('122'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _OfficialCard(
                    title: s.ambulance123,
                    color: WaslColors.tier2Attention,
                    onTap: () => EgyptEmergencyService.callNumber('123'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _OfficialCard(
                    title: s.fire180,
                    color: WaslColors.tier2Sky,
                    onTap: () => EgyptEmergencyService.callNumber('180'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(s.guardiansTitle,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: WaslTheme.glassCard(),
              child: Column(
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      hintText: state.isArabic ? 'الاسم (مثال: أبي)' : 'Name (e.g. Dad)',
                      filled: true,
                      fillColor: WaslColors.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: '+20 10 1234 5678',
                      errorText: _errorText,
                      filled: true,
                      fillColor: WaslColors.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => _addContact(state),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WaslColors.electricCyan,
                      foregroundColor: WaslColors.obsidian,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    icon: const Icon(Icons.person_add),
                    label: Text(s.addGuardian),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: state.egyptContacts.isEmpty
                        ? null
                        : () async {
                            final ok = await EgyptEmergencyService.sendNativeSms(
                              phone: state.egyptContacts.first.phone,
                              isArabic: state.isArabic,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'Test SOS SMS sent!'
                                    : 'SMS permission required or emulator.'),
                              ),
                            );
                          },
                    icon: const Icon(Icons.sms),
                    label: const Text('Send Test SOS SMS'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...state.egyptContacts.map((c) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: WaslTheme.glassCard(),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_in_talk, color: WaslColors.tier3Normal),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(c.phone,
                                style: const TextStyle(
                                    fontSize: 12, color: WaslColors.textSecondary)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.call, color: WaslColors.electricCyan),
                        onPressed: () => EgyptEmergencyService.callNumber(c.phone),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share_location,
                            color: WaslColors.tier2Attention),
                        onPressed: () => EgyptEmergencyService.sendSosWhatsAppAndSms(
                          phone: c.phone,
                          isArabic: state.isArabic,
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _OfficialCard extends StatelessWidget {
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _OfficialCard({
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: WaslTheme.glassCard(borderColor: color.withOpacity(0.5)),
        child: Column(
          children: [
            Icon(Icons.emergency, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
