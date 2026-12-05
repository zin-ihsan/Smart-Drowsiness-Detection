import 'package:hive_flutter/hive_flutter.dart';

import '../model/dataset.dart';

class HiveService {
  static const String datasetBoxName = 'datasets';

  /// Inisialisasi Hive
  static Future<void> init() async {
    await Hive.initFlutter();

    await Hive.openBox(datasetBoxName);
  }

  /// Mengambil box dataset
  static Box get _datasetBox {
    return Hive.box(datasetBoxName);
  }

  /// Menyimpan dataset baru
  static Future<void> saveDataset(Dataset dataset) async {
    await _datasetBox.put(dataset.id, dataset.toMap());
  }

  /// Mengambil semua dataset
  static List<Dataset> getAllDatasets() {
    final datasets = <Dataset>[];

    for (final value in _datasetBox.values) {
      try {
        final map = Map<dynamic, dynamic>.from(value as Map);

        datasets.add(Dataset.fromMap(map));
      } catch (error) {
        print('Gagal membaca dataset: $error');
      }
    }

    // Dataset terbaru ditampilkan terlebih dahulu
    datasets.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return datasets;
  }

  /// Mengambil dataset berdasarkan ID
  static Dataset? getDataset(String id) {
    final data = _datasetBox.get(id);

    if (data == null) {
      return null;
    }

    try {
      return Dataset.fromMap(Map<dynamic, dynamic>.from(data as Map));
    } catch (error) {
      print('Gagal membaca dataset: $error');
      return null;
    }
  }

  /// Menghapus dataset berdasarkan ID
  static Future<void> deleteDataset(String id) async {
    await _datasetBox.delete(id);
  }

  /// Menghapus seluruh dataset
  static Future<void> deleteAllDatasets() async {
    await _datasetBox.clear();
  }

  /// Menghitung jumlah dataset
  static int get datasetCount {
    return _datasetBox.length;
  }
}
