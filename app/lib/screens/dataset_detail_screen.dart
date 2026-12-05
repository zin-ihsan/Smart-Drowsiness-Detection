import 'package:flutter/material.dart';

import '../model/dataset.dart';
import '../services/csv_service.dart';

class DatasetDetailScreen extends StatelessWidget {
  final Dataset dataset;

  const DatasetDetailScreen({
    super.key,
    required this.dataset,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Dataset'),
        actions: [
          IconButton(
            onPressed: () async {
              try {
                await CsvService.shareDataset(dataset);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Dataset berhasil diekspor.'),
                  ),
                );
              } catch (error) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal export: $error'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.file_download),
            tooltip: 'Export CSV',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMetadataCard(),
          const SizedBox(height: 20),
          _buildDataSection(),
        ],
      ),
    );
  }

  Widget _buildMetadataCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dataset.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('ID Dataset', dataset.id),
            _buildInfoRow('Label', dataset.label),
            _buildInfoRow(
              'Deskripsi',
              dataset.description.isEmpty
                  ? '-'
                  : dataset.description,
            ),
            _buildInfoRow(
              'Tanggal dibuat',
              _formatDate(dataset.createdAt),
            ),
            _buildInfoRow(
              'Mulai merekam',
              dataset.startedAt == null
                  ? '-'
                  : _formatDate(dataset.startedAt!),
            ),
            _buildInfoRow(
              'Selesai merekam',
              dataset.finishedAt == null
                  ? '-'
                  : _formatDate(dataset.finishedAt!),
            ),
            _buildInfoRow(
              'Jumlah sampel',
              dataset.sampleCount.toString(),
            ),
            _buildInfoRow(
              'GPS awal',
              _formatCoordinate(
                dataset.initialLatitude,
                dataset.initialLongitude,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataSection() {
    if (dataset.records.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(
            child: Text('Tidak ada data sensor.'),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Data Sensor',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Geser tabel ke samping untuk melihat seluruh kolom.',
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                columns: const [
                  DataColumn(label: Text('Timestamp')),
                  DataColumn(label: Text('AX')),
                  DataColumn(label: Text('AY')),
                  DataColumn(label: Text('AZ')),
                  DataColumn(label: Text('GX')),
                  DataColumn(label: Text('GY')),
                  DataColumn(label: Text('GZ')),
                  DataColumn(label: Text('Roll')),
                  DataColumn(label: Text('Pitch')),
                  DataColumn(label: Text('Yaw HWT')),
                  DataColumn(label: Text('MX')),
                  DataColumn(label: Text('MY')),
                  DataColumn(label: Text('MZ')),
                  DataColumn(label: Text('GPS Lat')),
                  DataColumn(label: Text('GPS Lon')),
                  DataColumn(label: Text('GPS Valid')),
                  DataColumn(label: Text('Satellites')),
                  DataColumn(label: Text('DR Lat')),
                  DataColumn(label: Text('DR Lon')),
                ],
                rows: dataset.records.map((record) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(record.timestampUs.toString()),
                      ),
                      DataCell(
                        Text(record.ax.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.ay.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.az.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.gx.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.gy.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.gz.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.roll.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.pitch.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.ddHeadingDeg.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.mx.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.my.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(record.mz.toStringAsFixed(3)),
                      ),
                      DataCell(
                        Text(
                          record.gpsLatitude?.toStringAsFixed(8) ?? '-',
                        ),
                      ),
                      DataCell(
                        Text(
                          record.gpsLongitude?.toStringAsFixed(8) ?? '-',
                        ),
                      ),
                      DataCell(
                        Text(record.gpsValid ? 'Ya' : 'Tidak'),
                      ),
                      DataCell(
                        Text(record.satellites.toString()),
                      ),
                      DataCell(
                        Text(
                          record.drLatitude?.toStringAsFixed(8) ?? '-',
                        ),
                      ),
                      DataCell(
                        Text(
                          record.drLongitude?.toStringAsFixed(8) ?? '-',
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade400,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _formatCoordinate(
    double? latitude,
    double? longitude,
  ) {
    if (latitude == null || longitude == null) {
      return '-';
    }

    return '${latitude.toStringAsFixed(8)}, '
        '${longitude.toStringAsFixed(8)}';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute:$second';
  }
}