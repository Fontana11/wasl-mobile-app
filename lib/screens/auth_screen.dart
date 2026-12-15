/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/screens/auth_screen.dart
 * Exact Purpose: Account Sign Up / Sign In / Google Auth + 6-Digit OTP
 *   Verification screen with 60s resend timer, auto-advancing PIN boxes,
 *   and offline-first session persistence.
 * Connected Files & Dependencies: auth_otp_service.dart, wasl_theme.dart.
 * Key Widgets: AuthScreen.
 * =============================================================================
 */

import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_otp_service.dart';
import '../theme/wasl_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthOtpService _auth = AuthOtpService();
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpNodes = List.generate(6, (_) => FocusNode());

  bool _otpSent = false;
  int _resendSeconds = 0;
  String? _statusMsg;
  Timer? _timer;

  void _sendOtp() {
    if (_contactCtrl.text.trim().isEmpty) return;
    final code = _auth.generateOtp();
    setState(() {
      _otpSent = true;
      _resendSeconds = 60;
      _statusMsg = 'OTP sent (Demo code: $code)';
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _verifyOtp() async {
    final entered = _otpCtrls.map((c) => c.text).join();
    if (_auth.verifyOtp(entered)) {
      await _auth.saveSignedInUser(
        name: _nameCtrl.text.trim().isEmpty ? 'Wasl User' : _nameCtrl.text.trim(),
        emailOrPhone: _contactCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verified & Signed In to Wasl!')),
      );
      Navigator.pop(context);
    } else {
      setState(() => _statusMsg = 'Invalid or expired 6-digit OTP.');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    for (final c in _otpCtrls) {
      c.dispose();
    }
    for (final n in _otpNodes) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wasl Account • حساب وصل')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: WaslTheme.glassCard(borderColor: WaslColors.borderGlow),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name / الاسم'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _contactCtrl,
                decoration: const InputDecoration(
                    labelText: 'Egyptian Phone or Email / الهاتف أو البريد'),
              ),
              const SizedBox(height: 16),
              if (!_otpSent)
                ElevatedButton(
                  onPressed: _sendOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WaslColors.electricCyan,
                    foregroundColor: WaslColors.obsidian,
                  ),
                  child: const Text('Send 6-Digit OTP'),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (i) {
                    return SizedBox(
                      width: 44,
                      child: TextField(
                        controller: _otpCtrls[i],
                        focusNode: _otpNodes[i],
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(counterText: ''),
                        onChanged: (v) {
                          if (v.isNotEmpty && i < 5) {
                            _otpNodes[i + 1].requestFocus();
                          }
                        },
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WaslColors.electricCyan,
                    foregroundColor: WaslColors.obsidian,
                  ),
                  child: const Text('Verify OTP & Sign In'),
                ),
                TextButton(
                  onPressed: _resendSeconds == 0 ? _sendOtp : null,
                  child: Text(_resendSeconds > 0
                      ? 'Resend in ${_resendSeconds}s'
                      : 'Resend OTP'),
                ),
              ],
              if (_statusMsg != null) ...[
                const SizedBox(height: 10),
                Text(_statusMsg!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: WaslColors.electricCyan)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
