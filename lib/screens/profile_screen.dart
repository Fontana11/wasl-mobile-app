/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/profile_screen.dart
 * Exact Purpose: User Profile Creator calibrating stride length (meters),
 *   BMI calculation, Health Summary, and Deaf Emergency Medical ID Card.
 * Connected Files & Dependencies: provider, health_activity_service.dart,
 *   wasl_theme.dart.
 * Key Widgets: ProfileScreen.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/health_activity_service.dart';
import '../theme/wasl_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _notesCtrl;
  String _gender = 'male';
  String _bloodType = 'O+';

  @override
  void initState() {
    super.initState();
    final p = context.read<HealthActivityService>().profile;
    _nameCtrl = TextEditingController(text: p.name);
    _ageCtrl = TextEditingController(text: '${p.age}');
    _heightCtrl = TextEditingController(text: '${p.heightCm.round()}');
    _weightCtrl = TextEditingController(text: '${p.weightKg.round()}');
    _notesCtrl = TextEditingController(text: p.deafNotes);
    _gender = p.gender;
    _bloodType = p.bloodType;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthActivityService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Calibration • الملف الشخصي')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name • الاسم')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _gender,
                decoration: const InputDecoration(labelText: 'Gender • النوع'),
                items: const [
                  DropdownMenuItem(value: 'male', child: Text('Male • ذكر')),
                  DropdownMenuItem(value: 'female', child: Text('Female • أنثى')),
                ],
                onChanged: (v) => setState(() => _gender = v ?? 'male'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: _ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age • السن'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: _heightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Height (cm) • الطول'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: _weightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weight (kg) • الوزن'))),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _bloodType,
                decoration: const InputDecoration(labelText: 'Blood Type • فصيلة الدم'),
                items: const ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-']
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (v) => setState(() => _bloodType = v ?? 'O+'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Deaf / Medical Notes • ملاحظات طبية'),
              ),
              const SizedBox(height: 16),
              Text(
                'Calibrated Stride: ${(health.profile.strideMeters * 100).toStringAsFixed(1)} cm • BMI: ${health.profile.bmi.toStringAsFixed(1)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: WaslColors.electricCyan, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  await health.saveProfile(UserProfile(
                    name: _nameCtrl.text.trim(),
                    gender: _gender,
                    age: int.tryParse(_ageCtrl.text) ?? 22,
                    heightCm: double.tryParse(_heightCtrl.text) ?? 175.0,
                    weightKg: double.tryParse(_weightCtrl.text) ?? 72.0,
                    bloodType: _bloodType,
                    deafNotes: _notesCtrl.text.trim(),
                  ));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile saved & stride calibrated!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: WaslColors.electricCyan,
                  foregroundColor: WaslColors.obsidian,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Save Profile • حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
