import 'package:supabase_flutter/supabase_flutter.dart';

class AdministrativeRegion {
  const AdministrativeRegion({
    required this.id,
    required this.code,
    required this.name,
    required this.level,
    this.type,
    this.parentId,
  });

  final String id;
  final String code;
  final String name;
  final String level;
  final String? type;
  final String? parentId;

  factory AdministrativeRegion.fromMap(Map<String, dynamic> map) {
    final id = map['id']?.toString() ?? '';
    return AdministrativeRegion(
      id: id,
      code: map['code']?.toString() ?? id,
      name: map['name']?.toString() ?? '',
      // `public.regions` stores its hierarchy in `region_type`; Web uses the
      // same canonical column. Do not expect legacy `level`/`type` columns.
      level: map['region_type']?.toString() ?? '',
      type: map['region_type']?.toString(),
      parentId: map['parent_id']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdministrativeRegion &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

List<AdministrativeRegion> westSumatraProvinceOptions(
  Iterable<AdministrativeRegion> regions,
) => regions
    .where((item) => item.code == '13' && item.level == 'province')
    .toList(growable: false);

abstract interface class AdministrativeRegionSource {
  Future<List<AdministrativeRegion>> fetchProvinces();
  Future<List<AdministrativeRegion>> fetchChildren(String parentId);
}

class RegionRepository implements AdministrativeRegionSource {
  RegionRepository(this._client);

  final SupabaseClient _client;
  static const _pageSize = 1000;

  @override
  Future<List<AdministrativeRegion>> fetchProvinces() async {
    final rows = await _client
        .from('regions')
        .select('id, code, name, region_type, parent_id')
        .isFilter('parent_id', null)
        .order('name')
        .limit(_pageSize);
    return _mapRows(rows);
  }

  @override
  Future<List<AdministrativeRegion>> fetchChildren(String parentId) async {
    final rows = await _client
        .from('regions')
        .select('id, code, name, region_type, parent_id')
        .eq('parent_id', parentId)
        .order('name')
        .limit(_pageSize);
    return _mapRows(rows);
  }

  List<AdministrativeRegion> _mapRows(List<Map<String, dynamic>> rows) =>
      rows.map(AdministrativeRegion.fromMap).toList(growable: false);

  Future<List<AdministrativeRegion>> fetchByLevel({
    required String level,
    String? parentId,
    int limit = _pageSize,
  }) async {
    var query = _client
        .from('regions')
        .select('id, code, name, region_type, parent_id')
        .eq('region_type', level);

    if (parentId != null) {
      query = query.eq('parent_id', parentId);
    } else {
      query = query.isFilter('parent_id', null);
    }

    final rows = await query.order('name').limit(limit);
    return rows
        .map<AdministrativeRegion>(
          (row) => AdministrativeRegion.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
  }
}

extension CanonicalRegionPath on AdministrativeRegionSource {
  Future<List<AdministrativeRegion>> fetchWestSumatraPath(String code) async {
    final segments = code.split('.');
    if (segments.isEmpty || segments.first != '13' || segments.length > 4) {
      throw const FormatException('Kode wilayah bukan hierarki Sumatera Barat.');
    }
    final province = (await fetchProvinces())
        .where((item) => item.code == '13' && item.level == 'province')
        .firstOrNull;
    if (province == null) {
      throw StateError('Provinsi Sumatera Barat belum ada di direktori.');
    }
    final path = <AdministrativeRegion>[province];
    var parent = province;
    for (var depth = 2; depth <= segments.length; depth++) {
      final expected = segments.take(depth).join('.');
      final rows = await fetchChildren(parent.id);
      final child = rows
          .where((item) => item.code == expected && item.parentId == parent.id)
          .firstOrNull;
      if (child == null) {
        throw StateError('Kode wilayah $expected tidak ditemukan di direktori.');
      }
      path.add(child);
      parent = child;
    }
    return List.unmodifiable(path);
  }
}
