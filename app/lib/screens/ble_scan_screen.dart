import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../services/ble_service.dart';

class BleScanScreen extends StatefulWidget {
  final BleService bleService;

  const BleScanScreen({
    super.key,
    required this.bleService,
  });

  @override
  State<BleScanScreen> createState() => _BleScanScreenState();
}

class _BleScanScreenState extends State<BleScanScreen> {
  final List<ScanResult> devices = [];

  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<BluetoothAdapterState>? _adapterStateSubscription;

  bool isScanning = false;
  bool isConnecting = false;

  BluetoothDevice? connectedDevice;

  @override
  void initState() {
    super.initState();

    connectedDevice = widget.bleService.connectedDevice;

    _scanSubscription = FlutterBluePlus.scanResults.listen(
      (results) {
        if (!mounted) return;

        for (final result in results) {
          final alreadyExists = devices.any(
            (item) =>
                item.device.remoteId == result.device.remoteId,
          );

          if (!alreadyExists) {
            setState(() {
              devices.add(result);
            });
          }
        }
      },
    );

    _adapterStateSubscription =
        FlutterBluePlus.adapterState.listen((state) {
      if (!mounted) return;

      if (state != BluetoothAdapterState.on && isScanning) {
        setState(() {
          isScanning = false;
        });
      }
    });
  }

  Future<void> startScan() async {
    if (isScanning) return;

    final adapterState =
        await FlutterBluePlus.adapterState.first;

    if (adapterState != BluetoothAdapterState.on) {
      showMessage('Bluetooth belum aktif.');
      return;
    }

    if (mounted) {
      setState(() {
        devices.clear();
        isScanning = true;
      });
    }

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 8),
      );
    } catch (error) {
      if (mounted) {
        showMessage('Gagal melakukan scanning: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          isScanning = false;
        });
      }
    }
  }

  Future<void> connectDevice(BluetoothDevice device) async {
    if (isConnecting) return;

    if (connectedDevice?.remoteId == device.remoteId) {
      showMessage('Perangkat ini sudah terhubung.');
      return;
    }

    if (mounted) {
      setState(() {
        isConnecting = true;
      });
    }

    try {
      await widget.bleService.connectToDevice(device);

      if (!mounted) return;

      setState(() {
        connectedDevice = device;
      });

      showMessage(
        'Berhasil terhubung ke ${getDeviceName(device)}',
      );
    } catch (error) {
      if (mounted) {
        showMessage('Gagal terhubung: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          isConnecting = false;
        });
      }
    }
  }

  Future<void> disconnectDevice() async {
    if (isConnecting) return;

    try {
      await widget.bleService.disconnect();

      if (!mounted) return;

      setState(() {
        connectedDevice = null;
      });

      showMessage('Perangkat terputus.');
    } catch (error) {
      if (mounted) {
        showMessage('Gagal memutuskan koneksi: $error');
      }
    }
  }

  String getDeviceName(BluetoothDevice device) {
    final platformName = device.platformName;

    if (platformName.isNotEmpty) {
      return platformName;
    }

    final advName = device.advName;

    if (advName.isNotEmpty) {
      return advName;
    }

    return 'Unknown BLE Device';
  }

  String getSignalDescription(int rssi) {
    if (rssi >= -55) return 'Sangat kuat';
    if (rssi >= -65) return 'Kuat';
    if (rssi >= -75) return 'Sedang';
    if (rssi >= -85) return 'Lemah';
    return 'Sangat lemah';
  }

  IconData getSignalIcon(int rssi) {
    if (rssi >= -55) return Icons.signal_cellular_4_bar;
    if (rssi >= -65) return Icons.network_cell;
    if (rssi >= -75) return Icons.network_cell;
    if (rssi >= -85) return Icons.network_cell;
    return Icons.signal_cellular_0_bar;
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _adapterStateSubscription?.cancel();

    // BleService tidak dihancurkan di sini karena digunakan
    // bersama oleh HomeScreen dan halaman lainnya.

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect Device'),
        backgroundColor: const Color(0xFF151C26),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildConnectionStatus(),
            const SizedBox(height: 20),
            _buildScanButton(),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Perangkat Ditemukan',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: devices.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada perangkat.\n'
                        'Tekan tombol Scan BLE Device.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: devices.length,
                      itemBuilder: (context, index) {
                        return _buildDeviceCard(devices[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStatus() {
    final isConnected = connectedDevice != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF151C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isConnected
              ? Colors.greenAccent
              : Colors.grey.shade700,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isConnected
                ? Icons.bluetooth_connected
                : Icons.bluetooth_disabled,
            color: isConnected
                ? Colors.greenAccent
                : Colors.grey,
            size: 35,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status BLE',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isConnected
                      ? getDeviceName(connectedDevice!)
                      : 'Belum terhubung',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (isConnected)
            IconButton(
              onPressed: disconnectDevice,
              icon: const Icon(
                Icons.link_off,
                color: Colors.redAccent,
              ),
              tooltip: 'Disconnect',
            ),
        ],
      ),
    );
  }

  Widget _buildScanButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: isScanning ? null : startScan,
        icon: Icon(
          isScanning
              ? Icons.sync
              : Icons.bluetooth_searching,
        ),
        label: Text(
          isScanning ? 'Scanning...' : 'Scan BLE Device',
        ),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          backgroundColor: const Color(0xFF00D9FF),
          foregroundColor: Colors.black,
        ),
      ),
    );
  }

  Widget _buildDeviceCard(ScanResult result) {
    final device = result.device;

    final isConnected =
        connectedDevice?.remoteId == device.remoteId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF151C26),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: const Icon(
          Icons.bluetooth,
          color: Color(0xFF00D9FF),
          size: 30,
        ),
        title: Text(
          getDeviceName(device),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              device.remoteId.toString(),
              style: const TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  getSignalIcon(result.rssi),
                  size: 15,
                  color: Colors.grey,
                ),
                const SizedBox(width: 5),
                Text(
                  '${result.rssi} dBm '
                  '(${getSignalDescription(result.rssi)})',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: isConnected
            ? const Icon(
                Icons.check_circle,
                color: Colors.greenAccent,
              )
            : ElevatedButton(
                onPressed: isConnecting
                    ? null
                    : () => connectDevice(device),
                child: const Text('Connect'),
              ),
      ),
    );
  }
}