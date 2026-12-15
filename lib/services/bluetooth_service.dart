/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/services/bluetooth_service.dart
 * Exact Purpose: Real-time BLE scanner (all nearby devices with runtime
 *   permissions, zero mock lists), ESP32/Wasl-Band packet parser (BAT:XX,
 *   DIST:XX, AUD:...), tier command dispatcher (T1/T2/T3/T0), and
 *   FIND_SIREN / STOP_FIND proximity locator.
 * Connected Files & Dependencies: flutter_blue_plus, permission_handler,
 *   wasl_models.dart.
 * Key Classes: WaslBluetoothService.
 * =============================================================================
 */

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/wasl_models.dart';

class WaslBluetoothService {
  BluetoothDevice? _connectedDevice;
  String _connectedDeviceName = 'Wasl';
  BluetoothCharacteristic? _txChar;
  StreamSubscription<List<ScanResult>>? _scanSub;
  Timer? _rssiTimer;

  final _devicesController = StreamController<List<BleDeviceInfo>>.broadcast();
  final _batteryController = StreamController<int>.broadcast();
  final _distanceController = StreamController<int>.broadcast();
  final _rssiController = StreamController<int>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();
  final _audioPacketController = StreamController<String>.broadcast();

  Stream<List<BleDeviceInfo>> get devicesStream => _devicesController.stream;
  Stream<int> get batteryStream => _batteryController.stream;
  Stream<int> get distanceStream => _distanceController.stream;
  Stream<int> get rssiStream => _rssiController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<String> get audioPacketStream => _audioPacketController.stream;

  bool get isConnected => _connectedDevice != null;
  String get connectedDeviceName => _connectedDeviceName;

  Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
    return statuses.values.every((s) => s.isGranted || s.isLimited);
  }

  /// Decodes Bluetooth SIG Company Identifiers from manufacturerData.
  static String? decodeManufacturerName(Map<int, List<int>> mfgData, String mac) {
    if (mfgData.isEmpty) return null;
    final shortMac = mac.length >= 5 ? mac.substring(mac.length - 5) : mac;
    final id = mfgData.keys.first;
    switch (id) {
      case 0x004C:
        return 'Apple Device ($shortMac)';
      case 0x038F:
        return 'Xiaomi / Mi Band ($shortMac)';
      case 0x0075:
        return 'Samsung Device ($shortMac)';
      case 0x02E5:
        return 'Espressif / Wasl ESP32 ($shortMac)';
      case 0x0006:
        return 'Microsoft ($shortMac)';
      case 0x00E0:
        return 'Google ($shortMac)';
      default:
        return null;
    }
  }

  /// Scans ALL real nearby BLE & bonded devices with multi-source name resolution.
  Future<void> startScan() async {
    await requestPermissions();
    try {
      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        await FlutterBluePlus.turnOn();
      }
    } catch (_) {}

    final found = <String, BleDeviceInfo>{};
    try {
      final bonded = await FlutterBluePlus.bondedDevices;
      for (final d in bonded) {
        final mac = d.remoteId.str;
        final name = d.platformName.isNotEmpty ? d.platformName : 'Bonded ($mac)';
        found[mac] = BleDeviceInfo(
          id: mac,
          name: name,
          rssi: -50,
          isWaslDevice: name.toUpperCase().contains('WASL') || name.toUpperCase().contains('ESP32'),
        );
      }
    } catch (_) {}
    _devicesController.add(found.values.toList());

    await _scanSub?.cancel();
    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        final mac = r.device.remoteId.str;
        final advName = r.advertisementData.advName;
        final platName = r.device.platformName;
        final decodedMfg = decodeManufacturerName(r.advertisementData.manufacturerData, mac);
        final name = advName.isNotEmpty
            ? advName
            : (platName.isNotEmpty
                ? platName
                : (decodedMfg ?? 'Unknown Device ($mac)'));
        final isWasl = name.toUpperCase().contains('WASL') ||
            name.toUpperCase().contains('ESP32') ||
            name.toUpperCase().contains('HC-05') ||
            name.toUpperCase().contains('HC-06');

        found[mac] = BleDeviceInfo(
          id: mac,
          name: name,
          rssi: r.rssi,
          isWaslDevice: isWasl,
        );
      }
      final sorted = found.values.toList()
        ..sort((a, b) {
          final aNamed = !a.name.startsWith('Unknown');
          final bNamed = !b.name.startsWith('Unknown');
          if (aNamed != bNamed) return aNamed ? -1 : 1;
          return b.rssi.compareTo(a.rssi);
        });
      _devicesController.add(sorted);
    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
  }

  Future<bool> connectToDevice(BleDeviceInfo info) async {
    try {
      final device = BluetoothDevice.fromId(info.id);
      await device.connect(timeout: const Duration(seconds: 10));
      _connectedDevice = device;
      _connectedDeviceName = info.name;
      _connectionController.add(true);

      device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _connectedDevice = null;
          _txChar = null;
          _rssiTimer?.cancel();
          _connectionController.add(false);
        }
      });

      final services = await device.discoverServices();
      for (final s in services) {
        for (final c in s.characteristics) {
          if (c.properties.write || c.properties.writeWithoutResponse) {
            _txChar = c;
          }
          if (c.properties.notify) {
            await c.setNotifyValue(true);
            c.onValueReceived.listen(_handleIncomingPacket);
          }
        }
      }

      _rssiTimer?.cancel();
      _rssiTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
        if (_connectedDevice == null) return;
        try {
          final rssi = await _connectedDevice!.readRssi();
          _rssiController.add(rssi);
        } catch (_) {}
      });

      return true;
    } catch (e) {
      debugPrint('[Wasl BLE] Connect error: $e');
      _connectedDevice = null;
      _connectionController.add(false);
      return false;
    }
  }

  void _handleIncomingPacket(List<int> bytes) {
    final msg = utf8.decode(bytes, allowMalformed: true).trim();
    if (msg.startsWith('BAT:')) {
      final bat = int.tryParse(msg.substring(4));
      if (bat != null) _batteryController.add(bat.clamp(0, 100));
    } else if (msg.startsWith('DIST:')) {
      final dist = int.tryParse(msg.substring(5));
      if (dist != null) _distanceController.add(dist);
    } else if (msg.startsWith('AUD:')) {
      _audioPacketController.add(msg.substring(4));
    }
  }

  Future<void> sendCommand(String cmd) async {
    if (_txChar == null) return;
    try {
      await _txChar!.write(utf8.encode('$cmd\n'), withoutResponse: true);
    } catch (e) {
      debugPrint('[Wasl BLE] Write failed: $e');
    }
  }

  Future<void> sendTier(SoundTier tier) async {
    switch (tier) {
      case SoundTier.tier1Normal:
        await sendCommand('T1');
        break;
      case SoundTier.tier2Attention:
        await sendCommand('T2');
        break;
      case SoundTier.tier3Danger:
        await sendCommand('T3');
        break;
      case SoundTier.tier0Silence:
        await sendCommand('T0');
        break;
    }
  }

  Future<void> sendFindSiren() async => sendCommand('FIND_SIREN');
  Future<void> stopFindSiren() async => sendCommand('STOP_FIND');

  Future<void> disconnect() async {
    _rssiTimer?.cancel();
    await _connectedDevice?.disconnect();
    _connectedDevice = null;
    _txChar = null;
    _connectionController.add(false);
  }

  void dispose() {
    _rssiTimer?.cancel();
    _scanSub?.cancel();
    _devicesController.close();
    _batteryController.close();
    _distanceController.close();
    _rssiController.close();
    _connectionController.close();
    _audioPacketController.close();
  }
}
