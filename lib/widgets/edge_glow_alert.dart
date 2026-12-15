/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/widgets/edge_glow_alert.dart
 * Exact Purpose: Apple-Style Screen Edge Glow (Tier 1 Danger) and floating
 *   Dynamic Island-style Top Alert Pill (Tier 2/3) with double-tap dismiss.
 * Connected Files & Dependencies: wasl_models.dart, wasl_theme.dart.
 * Key Widgets: EdgeGlowAlert.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import '../models/wasl_models.dart';
import '../theme/wasl_theme.dart';

class EdgeGlowAlert extends StatelessWidget {
  final SoundAlertEvent? latestAlert;
  final bool isArabic;
  final VoidCallback onDismiss;

  const EdgeGlowAlert({
    super.key,
    required this.latestAlert,
    required this.isArabic,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (latestAlert == null || latestAlert!.tier == SoundTier.tier0Silence) {
      return const SizedBox.shrink();
    }

    final isDanger = latestAlert!.tier == SoundTier.tier1Danger;
    final color = isDanger ? WaslColors.tier1Danger : WaslColors.tier2Attention;

    return Stack(
      children: [
        if (isDanger)
          IgnorePointer(
            ignoring: true,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 4),
              ),
            ),
          ),
        Align(
          alignment: Alignment.topCenter,
          child: SafeArea(
            child: GestureDetector(
              onDoubleTap: onDismiss,
              child: Container(
                margin: const EdgeInsets.only(top: 8, left: 24, right: 24),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: WaslColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isDanger ? Icons.warning_amber : Icons.notifications_active,
                        color: color, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isArabic ? latestAlert!.labelAr : latestAlert!.labelEn,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
