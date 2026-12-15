/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/background_guard_service.dart
 * Exact Purpose: 24/7 Android Foreground Service & high-priority local
 *   notifications + phone haptic rhythms + camera torch strobe dispatcher.
 * Connected Files & Dependencies: flutter_background_service,
 *   flutter_local_notifications, vibration, torch_light, wasl_models.dart.
 * Key Classes: BackgroundGuardService.
 * =============================================================================
 */

import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:torch_light/torch_light.dart';
import 'package:vibration/vibration.dart';
import '../models/wasl_models.dart';

@pragma('vm:entry-point')
void onStart(ServiceInstance service) {
  service.on('stopService').listen((_) {
    service.stopSelf();
  });
}

class BackgroundGuardService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(const AndroidNotificationChannel(
      'wasl_guard_channel',
      'Wasl Smart Guard',
      importance: Importance.low,
    ));
    await androidPlugin?.createNotificationChannel(const AndroidNotificationChannel(
      'wasl_heads_up_v2',
      'Wasl Live Sound Alerts',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    ));

    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true,
        autoStartOnBoot: true,
        isForegroundMode: true,
        notificationChannelId: 'wasl_guard_channel',
        initialNotificationTitle: 'Wasl • وصل',
        initialNotificationContent: '24/7 Acoustic & BLE Protection Running',
      ),
      iosConfiguration: IosConfiguration(autoStart: false),
    );
    await service.startService();
  }

  static Future<void> triggerMultiSensoryAlert(
    SoundAlertEvent event, {
    required bool isArabic,
    bool strobeTorch = false,
  }) async {
    final title = isArabic ? event.labelAr : event.labelEn;
    final conf = '${(event.confidence * 100).round()}%';

    final androidDetails = AndroidNotificationDetails(
      'wasl_heads_up_v2',
      'Wasl Live Sound Alerts',
      importance: Importance.max,
      priority: Priority.max,
      visibility: NotificationVisibility.public,
      ticker: title,
      category: AndroidNotificationCategory.message,
      playSound: true,
      enableVibration: true,
    );
    await _notifications.show(
      event.tier.index,
      title,
      '${event.source} • $conf',
      NotificationDetails(android: androidDetails),
    );

    try {
      final hasVib = await Vibration.hasVibrator() ?? false;
      if (hasVib) {
        if (event.tier == SoundTier.tier3Danger) {
          Vibration.vibrate(pattern: [0, 400, 100, 400, 100, 500]);
        } else if (event.tier == SoundTier.tier2Attention) {
          Vibration.vibrate(pattern: [0, 250, 150, 250]);
        } else if (event.tier == SoundTier.tier1Normal) {
          Vibration.vibrate(duration: 120);
        }
      }
    } catch (e) {
      debugPrint('[Wasl Haptic] $e');
    }

    if (strobeTorch &&
        (event.tier == SoundTier.tier3Danger || event.tier == SoundTier.tier2Attention)) {
      try {
        for (int i = 0; i < 3; i++) {
          await TorchLight.enableTorch();
          await Future.delayed(const Duration(milliseconds: 120));
          await TorchLight.disableTorch();
          await Future.delayed(const Duration(milliseconds: 120));
        }
      } catch (_) {}
    }
  }
}
