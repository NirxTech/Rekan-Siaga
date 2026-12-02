import 'package:supabase_flutter/supabase_flutter.dart';

const _sourceStatuses = {
  'available',
  'empty',
  'stale',
  'unavailable',
  'not_covered',
};
const _freshnessValues = {'fresh', 'stale', 'unknown'};

class RekanPantauSnapshot {
  const RekanPantauSnapshot({required this.snapshotAt, required this.areas});

  final DateTime snapshotAt;
  final List<WatchedAreaReadout> areas;

  factory RekanPantauSnapshot.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1 || json['areas'] is! List) {
      throw const FormatException('Kontrak reader RekanPantau tidak valid.');
    }
    final rows = (json['areas'] as List)
        .map((row) => WatchedAreaReadout.fromJson(_map(row)))
        .toList(growable: false);
    if (rows.length > 5 || rows.map((row) => row.areaId).toSet().length != rows.length) {
      throw const FormatException('Daftar snapshot RekanPantau tidak valid.');
    }
    return RekanPantauSnapshot(
      snapshotAt: _date(json['snapshotAt']),
      areas: rows,
    );
  }
}

class WatchedAreaReadout {
  const WatchedAreaReadout({
    required this.areaId,
    required this.region,
    required this.forecast,
    required this.warnings,
    required this.earthquakes,
    required this.events,
  });

  final String areaId;
  final Map<String, dynamic> region;
  final Map<String, dynamic> forecast;
  final Map<String, dynamic> warnings;
  final Map<String, dynamic> earthquakes;
  final Map<String, dynamic> events;

  factory WatchedAreaReadout.fromJson(Map<String, dynamic> json) {
    final region = _map(json['region']);
    final path = region['path'];
    if (json['areaId'] is! String || region['id'] is! String ||
        region['code'] is! String || region['adminLevel'] is! String ||
        path is! List || path.length > 4) {
      throw const FormatException('Identitas wilayah pada snapshot tidak valid.');
    }
    final forecast = _source(json['forecast']);
    final warnings = _source(json['warnings']);
    final earthquakes = _source(json['earthquakes']);
    final events = _source(json['events']);
    for (final item in [forecast, warnings, earthquakes, events]) {
      if (item['items'] is! List) {
        throw const FormatException('Daftar data sumber pada snapshot tidak valid.');
      }
    }
    if (forecast['coverage'] != 'ONE_ADM4' &&
        forecast['coverage'] != 'ADM4_REQUIRED') {
      throw const FormatException('Cakupan prakiraan pada snapshot tidak valid.');
    }
    if (earthquakes['coverage'] != 'SUMBAR_CONTEXT_BOUNDING_BOX') {
      throw const FormatException('Cakupan gempa pada snapshot tidak valid.');
    }
    return WatchedAreaReadout(
      areaId: json['areaId'] as String,
      region: region,
      forecast: forecast,
      warnings: warnings,
      earthquakes: earthquakes,
      events: events,
    );
  }
}

class RekanPantauReaderRepository {
  const RekanPantauReaderRepository(this._client);

  final SupabaseClient _client;

  Future<RekanPantauSnapshot> fetch(List<Map<String, Object?>> areas) async {
    if (areas.isEmpty || areas.length > 5) {
      throw ArgumentError('Reader memerlukan satu sampai lima wilayah.');
    }
    final response = await _client.functions.invoke(
      'rekanpantau-reader',
      method: HttpMethod.post,
      body: {
        'areas': areas.map((area) => {
          'id': area['id'],
          'region_id': area['region_id'],
          'region_code': area['region_code'],
          'admin_level': area['admin_level'],
        }).toList(growable: false),
      },
    );
    if (response.data is! Map) {
      throw const FormatException('Reader RekanPantau tidak mengembalikan snapshot.');
    }
    return RekanPantauSnapshot.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}

Map<String, dynamic> _source(Object? value) {
  final source = _map(value);
  if (!_sourceStatuses.contains(source['status']) ||
      !_freshnessValues.contains(source['freshness']) ||
      source['source'] is! String || source['sourceUrl'] is! String ||
      source['fetchedAt'] is! String ||
      DateTime.tryParse(source['fetchedAt'] as String) == null) {
    throw const FormatException('Status sumber pada snapshot tidak valid.');
  }
  return source;
}

Map<String, dynamic> _map(Object? value) {
  if (value is! Map) throw const FormatException('Snapshot RekanPantau malformed.');
  return Map<String, dynamic>.from(value);
}

DateTime _date(Object? value) {
  final date = value is String ? DateTime.tryParse(value) : null;
  if (date == null) throw const FormatException('Waktu snapshot tidak valid.');
  return date.toUtc();
}
