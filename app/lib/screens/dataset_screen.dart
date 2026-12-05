import 'package:flutter/material.dart';

import '../model/dataset.dart';
import '../services/csv_service.dart';
import '../services/hive_service.dart';
import 'dataset_detail_screen.dart';

class DatasetScreen extends StatefulWidget {
  const DatasetScreen({
    super.key,
  });

  @override
  State<DatasetScreen> createState() => _DatasetScreenState();
}

class _DatasetScreenState extends State<DatasetScreen> {
  List<Dataset> _datasets = [];

  @override
  void initState() {
    super.initState();
    _loadDatasets();
  }

  void _loadDatasets() {
    setState(() {
      _datasets = HiveService.getAllDatasets();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dataset'),
        actions: [
          IconButton(
            onPressed: _loadDatasets,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _datasets.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: () async {
                _loadDatasets();
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _datasets.length,
                itemBuilder: (context, index) {
                  final dataset = _datasets[index];

                  return _buildDatasetCard(dataset);
                },
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_open,
              size: 72,
            ),
            SizedBox(height: 16),
            Text(
              'Belum ada dataset',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Dataset yang sudah direkam akan muncul di sini.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDatasetCard(Dataset dataset) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.insert_drive_file,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    dataset.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildInfoRow(
              'Label',
              dataset.label,
            ),

            _buildInfoRow(
              'Jumlah sampel',
              '${dataset.sampleCount}',
            ),

            _buildInfoRow(
              'Tanggal',
              _formatDate(dataset.createdAt),
            ),

            if (dataset.description.isNotEmpty)
              _buildInfoRow(
                'Deskripsi',
                dataset.description,
              ),

            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: () => _exportDataset(dataset),
                  icon: const Icon(Icons.file_download),
                  tooltip: 'Export CSV',
                ),
                IconButton(
                  onPressed: () => _deleteDataset(dataset),
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus',
                ),
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DatasetDetailScreen(
                          dataset: dataset,
                        ),
                      ),
                    );

                    _loadDatasets();
                  },
                  icon: const Icon(Icons.arrow_forward_ios),
                  tooltip: 'Detail',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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

  Future<void> _exportDataset(Dataset dataset) async {
    try {
      await CsvService.shareDataset(dataset);

      if (!mounted) return;

      _showMessage('File CSV siap dibagikan.');
    } catch (error) {
      if (!mounted) return;

      _showMessage('Gagal export CSV: $error');
    }
  }

  Future<void> _deleteDataset(Dataset dataset) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Dataset?'),
          content: Text(
            'Dataset "${dataset.name}" akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await HiveService.deleteDataset(dataset.id);

    _loadDatasets();

    if (!mounted) return;

    _showMessage('Dataset berhasil dihapus.');
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }
}