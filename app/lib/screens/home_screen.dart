import 'dart:async';

import 'package:flutter/material.dart';

import '../services/ble_service.dart';
import 'ble_scan_screen.dart';
import 'live_monitoring_screen.dart';
import 'recording_screen.dart';
import 'dataset_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final BleService _bleService;

  StreamSubscription<String>? _bleResponseSubscription;

  @override
  void initState() {
    super.initState();

    _bleService = BleService();

    _listenToBleResponses();
  }

  void _listenToBleResponses() {
    _bleResponseSubscription = _bleService.dataStream.listen((data) {
      final message = data.trim();

      if (!mounted) return;

      if (message == 'GPS_RESET_OK') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Initial GPS berhasil di-reset'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (message == 'GPS_RESET_FAILED') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Reset gagal: GPS belum valid atau satelit kurang dari 5',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _bleResponseSubscription?.cancel();
    _bleService.dispose();
    super.dispose();
  }

  void _openBleScan() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BleScanScreen(
          bleService: _bleService,
        ),
      ),
    );
  }

  void _openLiveMonitoring() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LiveMonitoringScreen(
          bleService: _bleService,
        ),
      ),
    );
  }

  void _openRecording() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecordingScreen(
          bleService: _bleService,
        ),
      ),
    );
  }

  void _openDataset() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DatasetScreen(),
      ),
    );
  }

  Future<void> _resetInitialGps() async {
    if (_bleService.connectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada perangkat ESP32 yang terhubung'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final commandSent = await _bleService.resetInitialGps();

    if (!mounted) return;

    if (commandSent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Perintah reset GPS dikirim. Menunggu respons ESP32...',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim perintah reset GPS'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101114),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF101114),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dead Reckoning',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Recorder',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white54,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderCard(),

              const SizedBox(height: 24),

              const Text(
                'Menu Utama',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              _buildMenuCard(
                icon: Icons.bluetooth,
                title: 'Connect Device',
                description:
                    'Hubungkan aplikasi dengan XIAO ESP32-S3 melalui BLE',
                iconColor: Colors.blueAccent,
                onTap: _openBleScan,
              ),

              _buildMenuCard(
                icon: Icons.monitor_heart,
                title: 'Live Monitoring',
                description:
                    'Pantau data HWT906, GPS awal, dan posisi Dead Reckoning',
                iconColor: Colors.greenAccent,
                onTap: _openLiveMonitoring,
              ),

              _buildMenuCard(
                icon: Icons.fiber_manual_record,
                title: 'Recording',
                description:
                    'Rekam data sensor dan hasil Dead Reckoning menjadi dataset',
                iconColor: Colors.redAccent,
                onTap: _openRecording,
              ),

              _buildMenuCard(
                icon: Icons.gps_fixed,
                title: 'Reset Initial GPS',
                description:
                    'Jadikan posisi GPS saat ini sebagai titik awal Dead Reckoning',
                iconColor: Colors.cyanAccent,
                onTap: _resetInitialGps,
              ),

              _buildMenuCard(
                icon: Icons.folder_copy,
                title: 'Dataset',
                description:
                    'Lihat, ekspor, dan hapus dataset hasil perekaman',
                iconColor: Colors.orangeAccent,
                onTap: _openDataset,
              ),

              const SizedBox(height: 24),

              _buildInfoCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF252A35),
            Color(0xFF171A21),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.explore,
              size: 36,
              color: Colors.blueAccent,
            ),
          ),

          const SizedBox(width: 16),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dead Reckoning System',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'HWT906 + GPS + ESP32-S3',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'BLE Data Recorder',
                  style: TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String description,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: const Color(0xFF1A1D24),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: iconColor.withOpacity(0.12),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white10,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 28,
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white38,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF181B21),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white10,
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            color: Colors.white54,
            size: 22,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Pastikan ESP32-S3 sudah menyala dan BLE aktif sebelum '
              'membuka menu Live Monitoring, Recording, atau Reset Initial GPS.',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}