import 'sensor_data.dart';

class Dataset {
  final String id;
  final String name;
  final String label;
  final String description;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  final double? initialLatitude;
  final double? initialLongitude;

  final List<SensorData> records;

  Dataset({
    required this.id,
    required this.name,
    required this.label,
    required this.description,
    required this.createdAt,
    required this.startedAt,
    required this.finishedAt,
    required this.initialLatitude,
    required this.initialLongitude,
    required this.records,
  });

  int get sampleCount {
    return records.length;
  }

  Duration? get duration {
    if (startedAt == null || finishedAt == null) {
      return null;
    }

    return finishedAt!.difference(startedAt!);
  }

  // ============================================================
  // MENGUBAH DATASET MENJADI MAP UNTUK HIVE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'label': label,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'startedAt': startedAt?.toIso8601String(),
      'finishedAt': finishedAt?.toIso8601String(),
      'initialLatitude': initialLatitude,
      'initialLongitude': initialLongitude,
      'records': records.map((record) => record.toMap()).toList(),
    };
  }

  // ============================================================
  // MEMBUAT DATASET DARI MAP HIVE
  // ============================================================

  factory Dataset.fromMap(Map<dynamic, dynamic> map) {
    final rawRecords = map['records'] as List<dynamic>? ?? [];

    return Dataset(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      label: map['label'] as String? ?? '',
      description: map['description'] as String? ?? '',
      createdAt: DateTime.tryParse(
            map['createdAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
      startedAt: map['startedAt'] != null
          ? DateTime.tryParse(map['startedAt'].toString())
          : null,
      finishedAt: map['finishedAt'] != null
          ? DateTime.tryParse(map['finishedAt'].toString())
          : null,
      initialLatitude: (map['initialLatitude'] as num?)?.toDouble(),
      initialLongitude: (map['initialLongitude'] as num?)?.toDouble(),
      records: rawRecords
          .map(
            (record) => SensorData.fromMap(
              Map<dynamic, dynamic>.from(record as Map),
            ),
          )
          .toList(),
    );
  }

  // ============================================================
  // MENYALIN DATASET DENGAN PERUBAHAN TERTENTU
  // ============================================================

  Dataset copyWith({
    String? id,
    String? name,
    String? label,
    String? description,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? finishedAt,
    double? initialLatitude,
    double? initialLongitude,
    List<SensorData>? records,
  }) {
    return Dataset(
      id: id ?? this.id,
      name: name ?? this.name,
      label: label ?? this.label,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      initialLatitude: initialLatitude ?? this.initialLatitude,
      initialLongitude: initialLongitude ?? this.initialLongitude,
      records: records ?? this.records,
    );
  }
}