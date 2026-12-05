import 'dart:async';

import 'package:flutter/material.dart';

import '../model/sensor_data.dart';
import '../services/ble_service.dart';

class LiveMonitoringScreen extends StatefulWidget {
  final BleService bleService;

  const LiveMonitoringScreen({
    super.key,
    required this.bleService,
  });

  @override
  State<LiveMonitoringScreen> createState() {
    return _LiveMonitoringScreenState();
  }
}

class _LiveMonitoringScreenState extends State<LiveMonitoringScreen> {
  StreamSubscription<String>? _dataSubscription;

  SensorData? _latestData;
  int _packetCount = 0;
  String? _lastRawData;

  @override
  void initState() {
    super.initState();

    _dataSubscription = widget.bleService.dataStream.listen(
      _handleIncomingData,
    );
  }

  void _handleIncomingData(String line) {
    final data = SensorData.fromBleCsv(line);

    if (data == null) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _latestData = data;
      _packetCount++;
      _lastRawData = line;
    });
  }

  @override
  void dispose() {
    _dataSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _latestData;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Monitoring'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConnectionCard(),
            const SizedBox(height: 16),

            _buildPacketCard(),
            const SizedBox(height: 16),

            _buildSectionTitle('Dead Reckoning Position'),
            _buildDrPositionCard(data),
            const SizedBox(height: 20),

            _buildSectionTitle('Initial GPS'),
            _buildGpsCard(data),
            const SizedBox(height: 20),

            _buildSectionTitle('Accelerometer'),
            _buildVectorCard(
              title: 'Acceleration',
              x: data?.ax,
              y: data?.ay,
              z: data?.az,
              unit: 'm/s²',
            ),
            const SizedBox(height: 16),

            _buildSectionTitle('Gyroscope'),
            _buildVectorCard(
              title: 'Angular Velocity',
              x: data?.gx,
              y: data?.gy,
              z: data?.gz,
              unit: '°/s',
            ),
            const SizedBox(height: 16),

            _buildSectionTitle('Orientation'),
            _buildOrientationCard(data),
            const SizedBox(height: 16),

            _buildSectionTitle('Magnetometer'),
            _buildVectorCard(
              title: 'Magnetic Field',
              x: data?.mx,
              y: data?.my,
              z: data?.mz,
              unit: 'µT',
            ),
            const SizedBox(height: 16),

            _buildSectionTitle('Last Raw Packet'),
            _buildRawPacketCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionCard() {
    final device = widget.bleService.connectedDevice;

    final isConnected = device != null;

    return Card(
      child: ListTile(
        leading: Icon(
          isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
          color: isConnected ? Colors.green : Colors.red,
        ),
        title: Text(
          isConnected ? 'ESP32 Terhubung' : 'ESP32 Tidak Terhubung',
        ),
        subtitle: Text(
          isConnected
              ? device.platformName.isNotEmpty
                  ? device.platformName
                  : device.remoteId.str
              : 'Hubungkan perangkat terlebih dahulu',
        ),
      ),
    );
  }

  Widget _buildPacketCard() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.data_usage),
        title: const Text('Data Packet'),
        subtitle: Text('$_packetCount paket valid diterima'),
      ),
    );
  }

  Widget _buildDrPositionCard(SensorData? data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildValueRow(
              'Latitude',
              data?.drLatitude,
              digits: 8,
            ),
            _buildValueRow(
              'Longitude',
              data?.drLongitude,
              digits: 8,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGpsCard(SensorData? data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildValueRow(
              'Latitude Awal',
              data?.initialLatitude,
              digits: 8,
            ),
            _buildValueRow(
              'Longitude Awal',
              data?.initialLongitude,
              digits: 8,
            ),
            _buildTextRow(
              'GPS Valid',
              data == null
                  ? '-'
                  : data.gpsValid
                      ? 'Ya'
                      : 'Tidak',
            ),
            _buildTextRow(
              'Satelit',
              data?.satellites.toString() ?? '-',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrientationCard(SensorData? data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildValueRow('Roll', data?.roll),
            _buildValueRow('Pitch', data?.pitch),
            _buildValueRow('Yaw HWT906', data?.ddHeadingDeg),
          ],
        ),
      ),
    );
  }

  Widget _buildVectorCard({
    required String title,
    required double? x,
    required double? y,
    required double? z,
    required String unit,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildValueRow('X', x, unit: unit),
            _buildValueRow('Y', y, unit: unit),
            _buildValueRow('Z', z, unit: unit),
          ],
        ),
      ),
    );
  }

  Widget _buildRawPacketCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          _lastRawData ?? 'Belum ada data diterima',
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildValueRow(
    String label,
    double? value, {
    String unit = '',
    int digits = 3,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value == null
                ? '-'
                : '${value.toStringAsFixed(digits)} $unit',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}