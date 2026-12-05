class SensorData {
  final int timestampUs;

  // Data accelerometer
  final double ax;
  final double ay;
  final double az;

  // Data gyroscope
  final double gx;
  final double gy;
  final double gz;

  // Data orientasi
  // Nilai dari yaw HWT906
  final double ddHeadingDeg;

  // Data magnetometer
  final double mx;
  final double my;
  final double mz;

  // GPS awal
  final double? initialLatitude;
  final double? initialLongitude;

  // GPS aktual
  final double? gpsLatitude;
  final double? gpsLongitude;

  final bool gpsValid;
  final int satellites;

  // Hasil Dead Reckoning
  final double? drLatitude;
  final double? drLongitude;

  SensorData({
    required this.timestampUs,
    required this.ax,
    required this.ay,
    required this.az,
    required this.gx,
    required this.gy,
    required this.gz,
    required this.roll,
    required this.pitch,
    required this.ddHeadingDeg,
    required this.mx,
    required this.my,
    required this.mz,
    required this.initialLatitude,
    required this.initialLongitude,
    required this.gpsLatitude,
    required this.gpsLongitude,
    required this.gpsValid,
    required this.satellites,
    required this.drLatitude,
    required this.drLongitude,
  });

  final double roll;
  final double pitch;

  // ============================================================
  // MEMBACA SATU BARIS CSV DARI ESP32
  // ============================================================

  static SensorData? fromBleCsv(String line) {
    try {
      final trimmedLine = line.trim();

      if (trimmedLine.isEmpty) {
        return null;
      }

      // Abaikan header CSV
      if (trimmedLine.toLowerCase().startsWith('timestamp')) {
        return null;
      }

      final parts = trimmedLine.split(',');

      // Format ESP32 terdiri dari 21 kolom
      if (parts.length != 21) {
        print(
          'Data BLE tidak valid: '
          'ditemukan ${parts.length} kolom, '
          'seharusnya 21 kolom.',
        );
        return null;
      }

      double parseDouble(String value) {
        return double.parse(value.trim());
      }

      double? parseNullableDouble(String value) {
        final cleanedValue = value.trim().toLowerCase();

        if (cleanedValue.isEmpty ||
            cleanedValue == 'null' ||
            cleanedValue == 'nan') {
          return null;
        }

        return double.parse(cleanedValue);
      }

      bool parseBool(String value) {
        final cleanedValue = value.trim().toLowerCase();

        return cleanedValue == '1' ||
            cleanedValue == 'true' ||
            cleanedValue == 'valid';
      }

      int parseInt(String value) {
        return int.parse(value.trim());
      }

      return SensorData(
        // 0
        timestampUs: parseInt(parts[0]),

        // Accelerometer: 1-3
        ax: parseDouble(parts[1]),
        ay: parseDouble(parts[2]),
        az: parseDouble(parts[3]),

        // Gyroscope: 4-6
        gx: parseDouble(parts[4]),
        gy: parseDouble(parts[5]),
        gz: parseDouble(parts[6]),

        // Orientasi: 7-9
        roll: parseDouble(parts[7]),
        pitch: parseDouble(parts[8]),
        ddHeadingDeg: parseDouble(parts[9]),

        // Magnetometer: 10-12
        mx: parseDouble(parts[10]),
        my: parseDouble(parts[11]),
        mz: parseDouble(parts[12]),

        // GPS awal: 13-14
        initialLatitude: parseNullableDouble(parts[13]),
        initialLongitude: parseNullableDouble(parts[14]),

        // GPS aktual: 15-16
        gpsLatitude: parseNullableDouble(parts[15]),
        gpsLongitude: parseNullableDouble(parts[16]),

        // Status GPS: 17-18
        gpsValid: parseBool(parts[17]),
        satellites: parseInt(parts[18]),

        // Dead Reckoning: 19-20
        drLatitude: parseNullableDouble(parts[19]),
        drLongitude: parseNullableDouble(parts[20]),
      );
    } catch (error) {
      print('Gagal membaca data BLE: $line');
      print('Error: $error');
      return null;
    }
  }

  // ============================================================
  // MENGUBAH DATA MENJADI MAP UNTUK HIVE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'timestampUs': timestampUs,
      'ax': ax,
      'ay': ay,
      'az': az,
      'gx': gx,
      'gy': gy,
      'gz': gz,
      'roll': roll,
      'pitch': pitch,
      'ddHeadingDeg': ddHeadingDeg,
      'mx': mx,
      'my': my,
      'mz': mz,
      'initialLatitude': initialLatitude,
      'initialLongitude': initialLongitude,
      'gpsLatitude': gpsLatitude,
      'gpsLongitude': gpsLongitude,
      'gpsValid': gpsValid,
      'satellites': satellites,
      'drLatitude': drLatitude,
      'drLongitude': drLongitude,
    };
  }

  // ============================================================
  // MEMBUAT SENSOR DATA DARI HIVE
  // ============================================================

  factory SensorData.fromMap(Map<dynamic, dynamic> map) {
    double toDouble(dynamic value) {
      if (value is num) {
        return value.toDouble();
      }

      return double.tryParse(value.toString()) ?? 0.0;
    }

    double? toNullableDouble(dynamic value) {
      if (value == null) {
        return null;
      }

      if (value is num) {
        return value.toDouble();
      }

      return double.tryParse(value.toString());
    }

    bool toBool(dynamic value) {
      if (value is bool) {
        return value;
      }

      if (value is num) {
        return value != 0;
      }

      return value.toString().toLowerCase() == 'true' ||
          value.toString() == '1';
    }

    int toInt(dynamic value) {
      if (value is num) {
        return value.toInt();
      }

      return int.tryParse(value.toString()) ?? 0;
    }

    return SensorData(
      timestampUs: toInt(map['timestampUs']),
      ax: toDouble(map['ax']),
      ay: toDouble(map['ay']),
      az: toDouble(map['az']),
      gx: toDouble(map['gx']),
      gy: toDouble(map['gy']),
      gz: toDouble(map['gz']),
      roll: toDouble(map['roll']),
      pitch: toDouble(map['pitch']),
      ddHeadingDeg: toDouble(map['ddHeadingDeg']),
      mx: toDouble(map['mx']),
      my: toDouble(map['my']),
      mz: toDouble(map['mz']),
      initialLatitude: toNullableDouble(map['initialLatitude']),
      initialLongitude: toNullableDouble(map['initialLongitude']),
      gpsLatitude: toNullableDouble(map['gpsLatitude']),
      gpsLongitude: toNullableDouble(map['gpsLongitude']),
      gpsValid: toBool(map['gpsValid']),
      satellites: toInt(map['satellites']),
      drLatitude: toNullableDouble(map['drLatitude']),
      drLongitude: toNullableDouble(map['drLongitude']),
    );
  }

  // ============================================================
  // HEADER CSV
  // ============================================================

  static String csvHeader() {
    return [
      'timestamp_us',
      'accel_x',
      'accel_y',
      'accel_z',
      'gyro_x',
      'gyro_y',
      'gyro_z',
      'roll',
      'pitch',
      'dd_heading_deg',
      'mag_x',
      'mag_y',
      'mag_z',
      'initial_latitude',
      'initial_longitude',
      'gps_latitude',
      'gps_longitude',
      'gps_valid',
      'satellites',
      'dr_latitude',
      'dr_longitude',
    ].join(',');
  }

  // ============================================================
  // MENGUBAH DATA MENJADI SATU BARIS CSV
  // ============================================================

  String toCsvRow() {
    String valueOrEmpty(dynamic value) {
      return value?.toString() ?? '';
    }

    return [
      timestampUs,
      ax,
      ay,
      az,
      gx,
      gy,
      gz,
      roll,
      pitch,
      ddHeadingDeg,
      mx,
      my,
      mz,
      valueOrEmpty(initialLatitude),
      valueOrEmpty(initialLongitude),
      valueOrEmpty(gpsLatitude),
      valueOrEmpty(gpsLongitude),
      gpsValid ? '1' : '0',
      satellites,
      valueOrEmpty(drLatitude),
      valueOrEmpty(drLongitude),
    ].join(',');
  }

  @override
  String toString() {
    return 'SensorData('
        'timestampUs: $timestampUs, '
        'ax: $ax, '
        'ay: $ay, '
        'az: $az, '
        'ddHeadingDeg: $ddHeadingDeg, '
        'gpsLatitude: $gpsLatitude, '
        'gpsLongitude: $gpsLongitude, '
        'drLatitude: $drLatitude, '
        'drLongitude: $drLongitude'
        ')';
  }
}