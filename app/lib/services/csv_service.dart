import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../model/dataset.dart';
import '../model/sensor_data.dart';

class CsvService {
  // ============================================================
  // MEMBUAT ISI CSV DARI SEBUAH DATASET
  // ============================================================

  static String datasetToCsv(Dataset dataset) {
    final buffer = StringBuffer();

    // Metadata dataset
    buffer.writeln('# Dead Reckoning Recorder Dataset');
    buffer.writeln('# Dataset ID: ${dataset.id}');
    buffer.writeln('# Dataset Name: ${dataset.name}');
    buffer.writeln('# Label: ${dataset.label}');
    buffer.writeln('# Description: ${dataset.description}');
    buffer.writeln(
      '# Created At: ${dataset.createdAt.toIso8601String()}',
    );
    buffer.writeln(
      '# Started At: ${dataset.startedAt?.toIso8601String() ?? ''}',
    );
    buffer.writeln(
      '# Finished At: ${dataset.finishedAt?.toIso8601String() ?? ''}',
    );
    buffer.writeln(
      '# Initial Latitude: ${dataset.initialLatitude ?? ''}',
    );
    buffer.writeln(
      '# Initial Longitude: ${dataset.initialLongitude ?? ''}',
    );
    buffer.writeln('# Sample Count: ${dataset.sampleCount}');
    buffer.writeln();

    // Header sensor
    // Header ini otomatis berisi 21 kolom dari SensorData
    buffer.writeln(SensorData.csvHeader());

    // Isi data sensor
    for (final record in dataset.records) {
      buffer.writeln(record.toCsvRow());
    }

    return buffer.toString();
  }

  // ============================================================
  // MEMBUAT FILE CSV DI PENYIMPANAN SEMENTARA
  // ============================================================

  static Future<File> createCsvFile(Dataset dataset) async {
    final directory = await getTemporaryDirectory();

    final safeName = _sanitizeFileName(dataset.name);
    final fileName = '${safeName}_${dataset.id}.csv';

    final file = File('${directory.path}/$fileName');

    final csvContent = datasetToCsv(dataset);

    await file.writeAsString(
      csvContent,
      flush: true,
    );

    return file;
  }

  // ============================================================
  // MEMBAGIKAN DATASET DALAM BENTUK FILE CSV
  // ============================================================

  static Future<void> shareDataset(Dataset dataset) async {
    final file = await createCsvFile(dataset);

    await Share.shareXFiles(
      [
        XFile(file.path),
      ],
      subject: 'Dataset ${dataset.name}',
      text: 'Dataset Dead Reckoning Recorder',
    );
  }

  // ============================================================
  // MEMBERSIHKAN NAMA FILE DARI KARAKTER YANG TIDAK VALID
  // ============================================================

  static String _sanitizeFileName(String name) {
    final sanitized = name
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '_');

    if (sanitized.isEmpty) {
      return 'dataset';
    }

    return sanitized;
  }
}