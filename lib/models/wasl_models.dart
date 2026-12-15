/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/models/wasl_models.dart
 * Exact Purpose: Core immutable data models for sound classifications, custom
 *   enrolled sounds, Egyptian emergency contacts, BLE devices, and GPS logs.
 * Connected Files & Dependencies: Used across all services and UI screens.
 * Key Classes: SoundTier, SoundAlertEvent, CustomSoundProfile, EgyptContact,
 *   BleDeviceInfo, AntiLossRecord.
 * =============================================================================
 */

enum SoundTier { tier0Silence, tier1Danger, tier2Attention, tier3Normal }

enum AudioInputMode { wristbandStream, phoneMicGuard }

class SoundAlertEvent {
  final String id;
  final String labelEn;
  final String labelAr;
  final SoundTier tier;
  final double confidence;
  final DateTime timestamp;
  final String source; // 'AI-TFLite', 'Custom-MFCC', 'Wristband-BLE'

  const SoundAlertEvent({
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.tier,
    required this.confidence,
    required this.timestamp,
    required this.source,
  });
}

class CustomSoundProfile {
  final String id;
  final String nameEn;
  final String nameAr;
  final SoundTier tier;
  final List<double> spectralFingerprint;
  final DateTime createdAt;

  const CustomSoundProfile({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.tier,
    required this.spectralFingerprint,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'tier': tier.index,
        'spectralFingerprint': spectralFingerprint,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CustomSoundProfile.fromJson(Map<String, dynamic> json) {
    return CustomSoundProfile(
      id: json['id'] as String,
      nameEn: json['nameEn'] as String,
      nameAr: json['nameAr'] as String,
      tier: SoundTier.values[json['tier'] as int],
      spectralFingerprint: (json['spectralFingerprint'] as List)
          .map((e) => (e as num).toDouble())
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class EgyptContact {
  final String id;
  final String name;
  final String phone;
  final String relation;
  final bool isPrimary;

  const EgyptContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    this.isPrimary = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'relation': relation,
        'isPrimary': isPrimary,
      };

  factory EgyptContact.fromJson(Map<String, dynamic> json) {
    return EgyptContact(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      relation: json['relation'] as String,
      isPrimary: json['isPrimary'] as bool? ?? false,
    );
  }
}

class BleDeviceInfo {
  final String id;
  final String name;
  final int rssi;
  final bool isWaslDevice;

  const BleDeviceInfo({
    required this.id,
    required this.name,
    required this.rssi,
    required this.isWaslDevice,
  });
}

class AntiLossRecord {
  final double latitude;
  final double longitude;
  final DateTime disconnectedAt;
  final String deviceName;

  const AntiLossRecord({
    required this.latitude,
    required this.longitude,
    required this.disconnectedAt,
    required this.deviceName,
  });
}
