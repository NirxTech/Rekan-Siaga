import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

const watchedAreaStorageKey = 'rekansiaga.watched-areas.v1';
const maxWatchedAreas = 5;

const _areaLevels = {'province', 'regency_city', 'district', 'village'};
const _areaOrigins = {'MANUAL', 'DEVICE', 'SAVED_AREA'};

class WatchedArea {
  const WatchedArea({
    required this.id,
    required this.regionId,
    required this.regionCode,
    required this.regionName,
    required this.adminLevel,
    required this.label,
    required this.locationOrigin,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String regionId;
  final String regionCode;
  final String regionName;
  final String adminLevel;
  final String label;
  final String locationOrigin;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'region_id': regionId,
    'region_code': regionCode,
    'region_name': regionName,
    'admin_level': adminLevel,
    'label': label,
    'location_origin': locationOrigin,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory WatchedArea.fromJson(Map<String, dynamic> json) {
    final area = WatchedArea(
      id: json['id']?.toString() ?? '',
      regionId: json['region_id']?.toString() ?? '',
      regionCode: json['region_code']?.toString() ?? '',
      regionName: json['region_name']?.toString() ?? '',
      adminLevel: json['admin_level']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      locationOrigin: json['location_origin']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
    );
    if (!area.isValid) {
      throw const FormatException(
        'Data wilayah pantauan tidak valid; data tersimpan tidak ditimpa.',
      );
    }
    return area;
  }

  bool get isValid {
    final pattern = switch (adminLevel) {
      'province' => RegExp(r'^\d{2}$'),
      'regency_city' => RegExp(r'^\d{2}\.\d{2}$'),
      'district' => RegExp(r'^\d{2}\.\d{2}\.\d{2}$'),
      'village' => RegExp(r'^\d{2}\.\d{2}\.\d{2}\.\d{4}$'),
      _ => null,
    };
    return id.isNotEmpty &&
        RegExp(r'^[0-9a-f-]{36}$', caseSensitive: false).hasMatch(regionId) &&
        pattern != null &&
        pattern.hasMatch(regionCode) &&
        (regionCode == '13' || regionCode.startsWith('13.')) &&
        regionName.trim().isNotEmpty &&
        label.trim().isNotEmpty &&
        label.trim().length <= 60 &&
        _areaLevels.contains(adminLevel) &&
        _areaOrigins.contains(locationOrigin) &&
        DateTime.tryParse(createdAt) != null &&
        DateTime.tryParse(updatedAt) != null;
  }
}

class WatchedAreaInput {
  const WatchedAreaInput({
    required this.regionId,
    required this.regionCode,
    required this.regionName,
    required this.adminLevel,
    required this.label,
    required this.locationOrigin,
  });

  final String regionId;
  final String regionCode;
  final String regionName;
  final String adminLevel;
  final String label;
  final String locationOrigin;

  bool get isValid {
    final now = DateTime.now().toUtc().toIso8601String();
    return WatchedArea(
      id: 'input',
      regionId: regionId,
      regionCode: regionCode,
      regionName: regionName,
      adminLevel: adminLevel,
      label: label,
      locationOrigin: locationOrigin,
      createdAt: now,
      updatedAt: now,
    ).isValid;
  }

  Map<String, Object?> toJson() => {
    'region_id': regionId,
    'region_code': regionCode,
    'region_name': regionName,
    'admin_level': adminLevel,
    'label': label.trim(),
    'location_origin': locationOrigin,
  };
}

abstract interface class WatchedAreaStore {
  Future<List<WatchedArea>> list();
  Future<List<WatchedArea>> add(WatchedAreaInput input);
  Future<List<WatchedArea>> update(String id, WatchedAreaInput input);
  Future<List<WatchedArea>> remove(String id);
}

class SharedPreferencesWatchedAreaStore implements WatchedAreaStore {
  SharedPreferencesWatchedAreaStore({DateTime Function()? clock, String Function()? createId})
    : _clock = clock ?? DateTime.now,
      _createId = createId ?? _uuidV4;

  final DateTime Function() _clock;
  final String Function() _createId;

  Future<SharedPreferences> get _preferences => SharedPreferences.getInstance();

  @override
  Future<List<WatchedArea>> list() async {
    final raw = (await _preferences).getString(watchedAreaStorageKey);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List || decoded.length > maxWatchedAreas) {
      throw const FormatException(
        'Daftar wilayah pantauan tidak valid; data tersimpan tidak ditimpa.',
      );
    }
    final rows = decoded
        .map((row) => WatchedArea.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
    if (rows.map((row) => row.regionCode).toSet().length != rows.length) {
      throw const FormatException(
        'Daftar wilayah pantauan memiliki kode wilayah duplikat.',
      );
    }
    return rows;
  }

  @override
  Future<List<WatchedArea>> add(WatchedAreaInput input) async {
    _validate(input);
    final rows = await list();
    if (rows.any((row) => row.regionCode == input.regionCode)) {
      throw StateError('Wilayah ini sudah ada di daftar pantauan.');
    }
    if (rows.length >= maxWatchedAreas) {
      throw StateError('Maksimal $maxWatchedAreas wilayah pada perangkat ini.');
    }
    final timestamp = _clock().toUtc().toIso8601String();
    return _write([
      WatchedArea.fromJson({
        ...input.toJson(),
        'id': _createId(),
        'created_at': timestamp,
        'updated_at': timestamp,
      }),
      ...rows,
    ]);
  }

  @override
  Future<List<WatchedArea>> update(String id, WatchedAreaInput input) async {
    _validate(input);
    final rows = await list();
    final current = rows.where((row) => row.id == id).firstOrNull;
    if (current == null) throw StateError('Wilayah pantauan tidak ditemukan.');
    if (rows.any((row) => row.id != id && row.regionCode == input.regionCode)) {
      throw StateError('Wilayah ini sudah ada di daftar pantauan.');
    }
    final timestamp = _clock().toUtc().toIso8601String();
    return _write(rows.map((row) => row.id == id
        ? WatchedArea.fromJson({
            ...input.toJson(),
            'id': id,
            'created_at': row.createdAt,
            'updated_at': timestamp,
          })
        : row).toList(growable: false));
  }

  @override
  Future<List<WatchedArea>> remove(String id) async {
    final rows = await list();
    if (!rows.any((row) => row.id == id)) return rows;
    return _write(rows.where((row) => row.id != id).toList(growable: false));
  }

  void _validate(WatchedAreaInput input) {
    if (!input.isValid) {
      throw const FormatException(
        'Pilih wilayah canonical Sumatera Barat dan label maksimal 60 karakter.',
      );
    }
  }

  Future<List<WatchedArea>> _write(List<WatchedArea> rows) async {
    final saved = await (await _preferences).setString(
      watchedAreaStorageKey,
      jsonEncode(rows.map((row) => row.toJson()).toList(growable: false)),
    );
    if (!saved) throw StateError('Penyimpanan lokal menolak perubahan.');
    return rows;
  }
}

String _uuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
