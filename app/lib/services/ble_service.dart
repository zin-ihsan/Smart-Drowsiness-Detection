import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleService {
  // ============================================================
  // UUID BLE ESP32
  // ============================================================

  static const String serviceUuid =
      '80081f56-4cd9-4ddf-b6a7-9e6a4c390d09';

  static const String txUuid =
      '0bf25e6c-e637-4525-bfb8-1e90b6319e5b';

  static const String rxUuid =
      'bde7e756-dafc-4f89-9142-9c3fc2035031';

  // ============================================================
  // CONTROLLER DATA BLE
  // ============================================================

  final StreamController<String> _dataController =
      StreamController<String>.broadcast();

  Stream<String> get dataStream => _dataController.stream;

  // ============================================================
  // PERANGKAT BLE
  // ============================================================

  BluetoothDevice? _connectedDevice;

  BluetoothDevice? get connectedDevice => _connectedDevice;

  // Characteristic untuk mengirim perintah ke ESP32
  BluetoothCharacteristic? _writeCharacteristic;

  // ============================================================
  // SUBSCRIPTION DAN BUFFER
  // ============================================================

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  String _dataBuffer = '';

  bool _isDisposed = false;

  // ============================================================
  // CONNECT DEVICE
  // ============================================================

  Future<void> connectToDevice(
    BluetoothDevice newDevice,
  ) async {
    if (_isDisposed) {
      throw Exception('BleService sudah di-dispose');
    }

    await disconnect();

    _connectedDevice = newDevice;

    try {
      // Memutuskan koneksi lama jika masih ada
      try {
        await newDevice.disconnect();
      } catch (_) {
        // Error diabaikan
      }

      await Future.delayed(
        const Duration(milliseconds: 500),
      );

      // Menghubungkan ke perangkat
      await newDevice.connect(
        timeout: const Duration(seconds: 10),
      );

      // Meminta MTU yang lebih besar jika didukung
      try {
        await Future.delayed(
          const Duration(milliseconds: 300),
        );

        await newDevice.requestMtu(128);
      } catch (_) {
        // Tidak semua platform mendukung request MTU
      }

      // Mencari service dan characteristic
      await discover();
    } catch (error) {
      _connectedDevice = null;
      _writeCharacteristic = null;
      rethrow;
    }
  }

  // ============================================================
  // DISCOVER SERVICES DAN CHARACTERISTICS
  // ============================================================

  Future<void> discover() async {
    final device = _connectedDevice;

    if (device == null) {
      return;
    }

    // Membersihkan subscription sebelumnya
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }

    _subscriptions.clear();

    _writeCharacteristic = null;
    _dataBuffer = '';

    final services = await device.discoverServices();

    for (final service in services) {
      final currentServiceUuid =
          service.uuid.toString().toLowerCase();

      // Hanya menggunakan service ESP32 yang ditentukan
      if (currentServiceUuid != serviceUuid) {
        continue;
      }

      for (final characteristic in service.characteristics) {
        final currentCharacteristicUuid =
            characteristic.uuid.toString().toLowerCase();

        // ======================================================
        // RX: MENGIRIM PERINTAH KE ESP32
        // ======================================================

        if (currentCharacteristicUuid == rxUuid &&
            (characteristic.properties.write ||
                characteristic.properties.writeWithoutResponse)) {
          _writeCharacteristic = characteristic;
        }

        // ======================================================
        // TX: MENERIMA DATA DARI ESP32
        // ======================================================

        if (currentCharacteristicUuid == txUuid &&
            characteristic.properties.notify) {
          try {
            await characteristic.setNotifyValue(true);

            final subscription =
                characteristic.lastValueStream.listen(
              _handleIncomingBytes,
            );

            _subscriptions.add(subscription);
          } catch (_) {
            // Gagal mengaktifkan notifikasi diabaikan
          }
        }
      }
    }
  }

  // ============================================================
  // MEMPROSES DATA MASUK DARI BLE
  // ============================================================

  void _handleIncomingBytes(List<int> bytes) {
    if (_isDisposed || _dataController.isClosed) {
      return;
    }

    if (bytes.isEmpty) {
      return;
    }

    final incomingText = String.fromCharCodes(bytes);

    _dataBuffer += incomingText;

    // Data ESP32 dipisahkan menggunakan newline
    while (_dataBuffer.contains('\n')) {
      final newlineIndex = _dataBuffer.indexOf('\n');

      String line = _dataBuffer.substring(
        0,
        newlineIndex,
      );

      // Menghapus data yang sudah diproses
      _dataBuffer = _dataBuffer.substring(
        newlineIndex + 1,
      );

      // Membersihkan carriage return dan spasi
      line = line.trim();

      if (line.isNotEmpty) {
        _dataController.add(line);
      }
    }
  }

  // ============================================================
  // MENGIRIM PERINTAH UMUM KE ESP32
  // ============================================================

  Future<bool> sendCommand(String command) async {
    final characteristic = _writeCharacteristic;

    if (characteristic == null) {
      return false;
    }

    try {
      final commandWithNewline = '$command\n';
      final bytes = commandWithNewline.codeUnits;

      await characteristic.write(
        bytes,
        withoutResponse:
            characteristic.properties.writeWithoutResponse,
      );

      return true;
    } catch (_) {
      return false;
    }
  }

  // ============================================================
  // RESET INITIAL GPS
  // ============================================================

  Future<bool> resetInitialGps() async {
    return await sendCommand('RESET_GPS');
  }

  // ============================================================
  // MEMBACA RSSI
  // ============================================================

  Future<int> readRssi() async {
    final device = _connectedDevice;

    if (device == null) {
      return 0;
    }

    try {
      return await device.readRssi();
    } catch (_) {
      return 0;
    }
  }

  // ============================================================
  // DISCONNECT DEVICE
  // ============================================================

  Future<void> disconnect() async {
    // Membatalkan seluruh subscription
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }

    _subscriptions.clear();

    final device = _connectedDevice;

    if (device != null) {
      try {
        await device.disconnect();
      } catch (_) {
        // Error disconnect diabaikan
      }
    }

    _connectedDevice = null;
    _writeCharacteristic = null;
    _dataBuffer = '';
  }

  // ============================================================
  // DISPOSE SERVICE
  // ============================================================

  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }

    _isDisposed = true;

    await disconnect();
    await _dataController.close();
  }
}