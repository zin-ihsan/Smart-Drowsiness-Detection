import 'dart:async';

import 'package:flutter/material.dart';

import '../model/dataset.dart';
import '../services/ble_service.dart';
import '../services/recording_service.dart';

class RecordingScreen extends StatefulWidget {
  final BleService bleService;

  const RecordingScreen({
    super.key,
    required this.bleService,
  });

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  late final RecordingService _recordingService;

  Timer? _refreshTimer;

  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _labelController =
      TextEditingController();

  final TextEditingController _descriptionController =
      TextEditingController();

  RecordingStatus _status = RecordingStatus.idle;
  int _sampleCount = 0;

  @override
  void initState() {
    super.initState();

    _recordingService = RecordingService(
      bleService: widget.bleService,
    );

    _recordingService.initialize();

    // Memperbarui jumlah data secara berkala
    _refreshTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) {
        if (!mounted) return;

        setState(() {
          _status = _recordingService.status;
          _sampleCount = _recordingService.sampleCount;
        });
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();

    _nameController.dispose();
    _labelController.dispose();
    _descriptionController.dispose();

    _recordingService.dispose();

    super.dispose();
  }

  // ============================================================
  // MULAI RECORDING
  // ============================================================

  void _startRecording() {
    final name = _nameController.text.trim();
    final label = _labelController.text.trim();
    final description = _descriptionController.text.trim();

    if (name.isEmpty) {
      _showMessage('Nama dataset harus diisi');
      return;
    }

    if (widget.bleService.connectedDevice == null) {
      _showMessage('Hubungkan ESP32 terlebih dahulu');
      return;
    }

    _recordingService.startRecording(
      name: name,
      label: label,
      description: description,
    );

    _refreshStatus();

    _showMessage('Recording dimulai');
  }

  // ============================================================
  // PAUSE RECORDING
  // ============================================================

  void _pauseRecording() {
    _recordingService.pauseRecording();

    _refreshStatus();

    _showMessage('Recording dijeda');
  }

  // ============================================================
  // RESUME RECORDING
  // ============================================================

  void _resumeRecording() {
    _recordingService.resumeRecording();

    _refreshStatus();

    _showMessage('Recording dilanjutkan');
  }

  // ============================================================
  // STOP RECORDING
  // ============================================================

  void _stopRecording() {
    _recordingService.stopRecording();

    _refreshStatus();

    _showMessage('Recording dihentikan');
  }

  // ============================================================
  // SIMPAN DATASET
  // ============================================================

  Future<void> _saveDataset() async {
    if (_recordingService.activeDataset == null) {
      _showMessage('Belum ada dataset untuk disimpan');
      return;
    }

    if (_recordingService.status != RecordingStatus.stopped) {
      _showMessage('Hentikan recording terlebih dahulu');
      return;
    }

    try {
      await _recordingService.saveCurrentDataset();

      if (!mounted) return;

      _showMessage('Dataset berhasil disimpan');

      setState(() {
        _status = RecordingStatus.idle;
        _sampleCount = 0;
      });

      _recordingService.clearCurrentSession();

      _nameController.clear();
      _labelController.clear();
      _descriptionController.clear();
    } catch (error) {
      _showMessage('Gagal menyimpan dataset: $error');
    }
  }

  void _refreshStatus() {
    if (!mounted) return;

    setState(() {
      _status = _recordingService.status;
      _sampleCount = _recordingService.sampleCount;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // TAMPILAN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recording'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConnectionCard(),

            const SizedBox(height: 18),

            _buildStatusCard(),

            const SizedBox(height: 18),

            _buildDatasetForm(),

            const SizedBox(height: 18),

            _buildControlButtons(),

            const SizedBox(height: 18),

            _buildInformationCard(),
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
          isConnected
              ? Icons.bluetooth_connected
              : Icons.bluetooth_disabled,
          color: isConnected ? Colors.greenAccent : Colors.redAccent,
          size: 30,
        ),
        title: Text(
          isConnected
              ? 'ESP32 Terhubung'
              : 'ESP32 Belum Terhubung',
        ),
        subtitle: Text(
          isConnected
              ? device!.platformName.isNotEmpty
                  ? device.platformName
                  : device.remoteId.str
              : 'Hubungkan perangkat melalui menu Connect Device',
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final statusText = _getStatusText();
    final statusColor = _getStatusColor();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.fiber_manual_record,
                  color: statusColor,
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Status Recording',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatistic(
                  icon: Icons.data_usage,
                  label: 'Jumlah Data',
                  value: _sampleCount.toString(),
                ),
                _buildStatistic(
                  icon: Icons.sensors,
                  label: 'Sumber Data',
                  value: 'ESP32',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistic({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: Colors.cyanAccent,
          size: 28,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildDatasetForm() {
    final isIdle = _status == RecordingStatus.idle;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Dataset',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _nameController,
              enabled: isIdle,
              decoration: const InputDecoration(
                labelText: 'Nama Dataset',
                hintText: 'Contoh: Jalan_Lurus_01',
                prefixIcon: Icon(Icons.folder),
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _labelController,
              enabled: isIdle,
              decoration: const InputDecoration(
                labelText: 'Label',
                hintText: 'Contoh: jalan_lurus',
                prefixIcon: Icon(Icons.label),
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _descriptionController,
              enabled: isIdle,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Deskripsi aktivitas perekaman',
                prefixIcon: Icon(Icons.description),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButtons() {
    if (_status == RecordingStatus.idle) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _startRecording,
          icon: const Icon(Icons.fiber_manual_record),
          label: const Text('Mulai Recording'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );
    }

    if (_status == RecordingStatus.recording) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _pauseRecording,
              icon: const Icon(Icons.pause),
              label: const Text('Pause'),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _stopRecording,
              icon: const Icon(Icons.stop),
              label: const Text('Stop Recording'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (_status == RecordingStatus.paused) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _resumeRecording,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Lanjutkan Recording'),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _stopRecording,
              icon: const Icon(Icons.stop),
              label: const Text('Stop Recording'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (_status == RecordingStatus.stopped) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveDataset,
              icon: const Icon(Icons.save),
              label: const Text('Simpan Dataset'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                _recordingService.clearCurrentSession();
                _refreshStatus();
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Buang Sesi'),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildInformationCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: Colors.white54,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Data hanya akan disimpan ketika status recording '
                'sedang aktif. Data diterima dari ESP32 melalui BLE.',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusText() {
    switch (_status) {
      case RecordingStatus.idle:
        return 'Siap';
      case RecordingStatus.recording:
        return 'Merekam';
      case RecordingStatus.paused:
        return 'Dijeda';
      case RecordingStatus.stopped:
        return 'Berhenti';
    }
  }

  Color _getStatusColor() {
    switch (_status) {
      case RecordingStatus.idle:
        return Colors.white54;
      case RecordingStatus.recording:
        return Colors.redAccent;
      case RecordingStatus.paused:
        return Colors.orangeAccent;
      case RecordingStatus.stopped:
        return Colors.greenAccent;
    }
  }
}