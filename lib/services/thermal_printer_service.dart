import 'package:flutter/services.dart';

import 'esc_pos_encoder.dart';

class BluetoothPrinterDevice {
  const BluetoothPrinterDevice({
    required this.name,
    required this.address,
  });

  final String name;
  final String address;
}

class BluetoothPrinterStatus {
  const BluetoothPrinterStatus({
    required this.supported,
    required this.permissionGranted,
    required this.bluetoothEnabled,
  });

  final bool supported;
  final bool permissionGranted;
  final bool bluetoothEnabled;

  bool get isReady => supported && permissionGranted && bluetoothEnabled;
}

class ThermalPrinterService {
  ThermalPrinterService({MethodChannel? channel})
      : _channel = channel ?? _defaultChannel;

  static const MethodChannel _defaultChannel = MethodChannel(
    'com.digitalapps.bonumkm/thermal_printer',
  );

  final MethodChannel _channel;

  Future<BluetoothPrinterStatus> checkPermissionAndBluetooth() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'checkPermissionAndBluetooth',
      );
      return BluetoothPrinterStatus(
        supported: (raw?['supported'] as bool?) ?? false,
        permissionGranted: (raw?['permissionGranted'] as bool?) ?? false,
        bluetoothEnabled: (raw?['bluetoothEnabled'] as bool?) ?? false,
      );
    } on MissingPluginException {
      return const BluetoothPrinterStatus(
        supported: false,
        permissionGranted: false,
        bluetoothEnabled: false,
      );
    } on PlatformException {
      return const BluetoothPrinterStatus(
        supported: false,
        permissionGranted: false,
        bluetoothEnabled: false,
      );
    }
  }

  Future<List<BluetoothPrinterDevice>> getBondedDevices() async {
    try {
      final rawList = await _channel.invokeListMethod<dynamic>(
        'getBondedDevices',
      );
      if (rawList == null) return const <BluetoothPrinterDevice>[];
      final devices = <BluetoothPrinterDevice>[];
      for (final item in rawList) {
        if (item is Map) {
          final address = (item['address'] ?? '').toString().trim();
          if (address.isEmpty) continue;
          final name = (item['name'] ?? 'Printer Bluetooth').toString().trim();
          devices.add(
            BluetoothPrinterDevice(
              name: name.isEmpty ? 'Printer Bluetooth' : name,
              address: address,
            ),
          );
        }
      }
      return devices;
    } on MissingPluginException {
      throw StateError('Printer Bluetooth hanya tersedia di perangkat Android.');
    } on PlatformException catch (e) {
      throw StateError(
        e.message ?? 'Gagal membaca daftar printer Bluetooth terpasang.',
      );
    }
  }

  Future<void> printRawBytes({
    required String macAddress,
    required Uint8List bytes,
  }) async {
    try {
      await _channel.invokeMethod<bool>(
        'printRawBytes',
        <String, Object?>{
          'macAddress': macAddress,
          'bytes': bytes,
        },
      );
    } on MissingPluginException {
      throw StateError('Printer Bluetooth hanya tersedia di perangkat Android.');
    } on PlatformException catch (e) {
      throw StateError(e.message ?? 'Gagal mencetak ke printer Bluetooth.');
    }
  }

  Future<void> testPrint({
    required String macAddress,
    required String businessName,
    int paperWidthMm = 58,
  }) async {
    final bytes = EscPosEncoder.encodeTestPage(
      businessName: businessName,
      paperWidthMm: paperWidthMm,
    );
    try {
      await _channel.invokeMethod<bool>(
        'testPrint',
        <String, Object?>{
          'macAddress': macAddress,
          'bytes': bytes,
        },
      );
    } on MissingPluginException {
      throw StateError('Printer Bluetooth hanya tersedia di perangkat Android.');
    } on PlatformException catch (e) {
      throw StateError(e.message ?? 'Tes cetak gagal.');
    }
  }
}
