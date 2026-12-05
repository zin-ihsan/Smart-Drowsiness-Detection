import 'dart:async';

import '../model/dataset.dart';
import '../model/sensor_data.dart';
import 'ble_service.dart';
import 'hive_service.dart';

enum RecordingStatus {
  idle,
  recording,
  paused,
  stopped,
}

class RecordingService {
  final BleService bleService;

  RecordingService({
    required this.bleService,
  });

  RecordingStatus _status = RecordingStatus.idle;

  RecordingStatus get status => _status;

  Dataset? _activeDataset;

  Dataset? get activeDataset => _activeDataset;

  final List<SensorData> _records = [];

  List<SensorData> get records {
    return List.unmodifiable(_records);
  }

  StreamSubscription<String>? _bleSubscription;

  DateTime? _startedAt;
  DateTime? _finishedAt;

  DateTime? get startedAt => _startedAt;

  DateTime? get finishedAt => _finishedAt;

  int get sampleCount => _records.length;

  bool _isInitialized = false;
  bool _isDisposed = false;

  // ============================================================
  // INISIALISASI LISTENER BLE
  // ============================================================

  void initialize() {
    if (_isInitialized || _isDisposed) {
      return;
    }

    _bleSubscription = bleService.dataStream.listen(
      _handleBleData,
      onError: (_) {
        // Error stream BLE tidak menghentikan service recording
      },
    );

    _isInitialized = true;
  }

  // ============================================================
  // MEMPROSES DATA CSV DARI ESP32
  // ============================================================

  void _handleBleData(String line) {
    if (_isDisposed) {
      return;
    }

    // Data hanya disimpan ketika status sedang recording
    if (_status != RecordingStatus.recording) {
      return;
    }

    final sensorData = SensorData.fromBleCsv(line);

    if (sensorData == null) {
      return;
    }

    _records.add(sensorData);
  }

  // ============================================================
  // MEMULAI SESI PEREKAMAN BARU
  // ============================================================

  void startRecording({
    required String name,
    required String label,
    required String description,
  }) {
    if (_isDisposed) {
      return;
    }

    if (_status == RecordingStatus.recording) {
      return;
    }

    // Bersihkan data dari sesi sebelumnya
    _records.clear();

    final now = DateTime.now();

    _startedAt = now;
    _finishedAt = null;

    _activeDataset = Dataset(
      id: now.millisecondsSinceEpoch.toString(),
      name: name,
      label: label,
      description: description,
      createdAt: now,
      startedAt: _startedAt,
      finishedAt: null,
      initialLatitude: null,
      initialLongitude: null,
      records: _records,
    );

    _status = RecordingStatus.recording;
  }

  // ============================================================
  // MENJEDA PEREKAMAN
  // ============================================================

  void pauseRecording() {
    if (_isDisposed) {
      return;
    }

    if (_status != RecordingStatus.recording) {
      return;
    }

    _status = RecordingStatus.paused;
  }

  // ============================================================
  // MELANJUTKAN PEREKAMAN
  // ============================================================

  void resumeRecording() {
    if (_isDisposed) {
      return;
    }

    if (_status != RecordingStatus.paused) {
      return;
    }

    _status = RecordingStatus.recording;
  }

  // ============================================================
  // MENGHENTIKAN PEREKAMAN
  // ============================================================

  void stopRecording() {
    if (_isDisposed) {
      return;
    }

    if (_status != RecordingStatus.recording &&
        _status != RecordingStatus.paused) {
      return;
    }

    _finishedAt = DateTime.now();
    _status = RecordingStatus.stopped;
  }

  // ============================================================
  // MENYIMPAN DATASET AKTIF KE HIVE
  // ============================================================

  Future<void> saveCurrentDataset() async {
    if (_isDisposed) {
      return;
    }

    final dataset = _activeDataset;

    if (dataset == null) {
      return;
    }

    final datasetToSave = dataset.copyWith(
      startedAt: _startedAt,
      finishedAt: _finishedAt,
      records: List<SensorData>.from(_records),
    );

    await HiveService.saveDataset(datasetToSave);
  }

  // ============================================================
  // MENGHAPUS SESI AKTIF DARI MEMORI
  // ============================================================

  void clearCurrentSession() {
    if (_isDisposed) {
      return;
    }

    _records.clear();
    _activeDataset = null;
    _startedAt = null;
    _finishedAt = null;
    _status = RecordingStatus.idle;
  }

  // ============================================================
  // MENGHENTIKAN LISTENER BLE
  // ============================================================

  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }

    _isDisposed = true;

    await _bleSubscription?.cancel();

    _bleSubscription = null;
    _isInitialized = false;
  }
}