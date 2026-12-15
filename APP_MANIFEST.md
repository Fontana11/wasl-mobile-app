<!--
==============================================================================
File Name & Relative Path: wasl_flutter_app/APP_MANIFEST.md
Exact Purpose: Universal AI-Handoff & Repository Manifest for Wasl (وصل)
  Flutter Android App. Maps every file, Audio DSP pipeline, TFLite AI engine,
  BLE protocol, Anti-Loss GPS, Egyptian SOS, and build/release artifacts.
Connected Files & Dependencies: AI_HANDOFF_STATE.json, pubspec.yaml, lib/*.
==============================================================================
-->

# Wasl (وصل) — Flutter Mobile App Manifest

## 1. Architecture Overview
- **Framework**: Flutter (Dart 3.3+, Material 3, OLED Obsidian `#05070A` + Electric Cyan `#00F5D4` + Royal Violet `#7C3AED`).
- **Bilingual**: Instant `عربي (RTL)` / `EN (LTR)` switching with `Cairo` & `Plus Jakarta Sans`.
- **Edge AI**: `assets/models/wasl_brain.tflite` (64x63 Log-Mel Spectrogram, 16kHz PCM, 4 tiers: `tier0_silence`, `tier1_danger`, `tier2_attention`, `tier3_normal`).
- **Audio DSP**: `lib/services/audio_dsp_filter.dart` (80Hz High-Pass Filter, Adaptive Noise Gate, Pre-Emphasis Filter, 64-band Log-Mel).
- **Hardware / BLE**: `lib/services/bluetooth_service.dart` (`flutter_blue_plus`, `BAT:XX`, `DIST:XX`, `T1`/`T2`/`T3`/`T0`, `FIND`).
- **24/7 Background & Anti-Loss**: `lib/services/background_guard_service.dart` + `lib/services/anti_loss_tracker.dart` (`geolocator` last-known GPS).
- **Egyptian Emergency & SOS**: `lib/services/egypt_emergency_service.dart` (`+20 10/11/12/15` & landlines, `122`/`123`/`180`, Auto-SOS WhatsApp/SMS with Google Maps pin).

## 2. File Map
- `pubspec.yaml` — Dependencies & bundled assets (`wasl_brain.tflite`, `logo.svg`).
- `lib/main.dart` — App entry point & `AppStateProvider` initialization.
- `lib/theme/wasl_theme.dart` — OLED Obsidian theme & glassmorphic decorations.
- `lib/l10n/app_localizations.dart` — Bilingual Arabic/English strings.
- `lib/models/wasl_models.dart` — Immutable data models.
- `lib/services/audio_dsp_filter.dart` — 16kHz DSP & Log-Mel extractor.
- `lib/services/ai_audio_engine.dart` — TFLite inference & Custom MFCC matcher.
- `lib/services/bluetooth_service.dart` — BLE scanner & ESP32/Wasl-Band protocol.
- `lib/services/anti_loss_tracker.dart` — Separation alarm & GPS tracker.
- `lib/services/egypt_emergency_service.dart` — Egyptian calling & SOS.
- `lib/services/background_guard_service.dart` — Foreground service, notifications, haptics, torch.
- `lib/services/app_state_provider.dart` — Central state & offline-first persistence.
- `lib/widgets/whoop_telemetry_ring.dart` — WHOOP-style circular telemetry ring.
- `lib/screens/splash_screen.dart` — Animated ripple splash screen.
- `lib/screens/main_shell.dart` — 5-tab shell + Auto-SOS countdown overlay.
- `lib/screens/home_dashboard_screen.dart` — Main biometric telemetry dashboard.
- `lib/screens/device_pairing_screen.dart` — BLE radar scanner & Find My Band.
- `lib/screens/custom_sounds_screen.dart` — Personal sound enrollment.
- `lib/screens/sos_emergency_screen.dart` — Egyptian emergency & guardians.
- `lib/screens/emergency_id_modal.dart` — Deaf Accessibility & Medical ID card.
- `lib/screens/bedside_mode_screen.dart` — Nightstand clock & camera LED strobe.
- `lib/screens/haptic_studio_screen.dart` — Haptic DJ vibration composer.
- `lib/screens/quick_cards_screen.dart` — Bilingual street communication cards.
