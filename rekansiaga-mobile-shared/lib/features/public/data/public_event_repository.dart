import 'package:supabase_flutter/supabase_flutter.dart';

typedef PublicEventGetter = Future<Object?> Function(
  Map<String, Object?> parameters,
);

class PublicEventPageRequest {
  const PublicEventPageRequest({
    required this.regionCode,
    required this.kind,
    required this.status,
    required this.search,
    required this.page,
    this.pageSize = 12,
    this.sort = 'updated',
  });

  final String regionCode;
  final String kind;
  final String status;
  final String search;
  final int page;
  final int pageSize;
  final String sort;
}

class PublicEvent {
  const PublicEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    required this.updatedAt,
    required this.eventStatus,
    required this.verificationStatus,
    required this.regionName,
    required this.sourceName,
    required this.sourceType,
    this.occurredAt,
    this.sourceUpdatedAt,
    this.sourceUrl,
  });

  final String id;
  final String title;
  final String description;
  final String kind;
  final DateTime updatedAt;
  final DateTime? occurredAt;
  final DateTime? sourceUpdatedAt;
  final String eventStatus;
  final String verificationStatus;
  final String regionName;
  final String sourceName;
  final String sourceType;
  final String? sourceUrl;
}

class PublicEventPage {
  const PublicEventPage({
    required this.events,
    required this.kinds,
    required this.total,
    required this.regionsCount,
    required this.updatedAt,
  });

  final List<PublicEvent> events;
  final List<String> kinds;
  final int total;
  final int regionsCount;
  final DateTime? updatedAt;
}

class PublicEventRepository {
  PublicEventRepository(SupabaseClient client)
    : _client = client,
      _getter = null;

  PublicEventRepository.withGetter(PublicEventGetter getter)
    : _client = null,
      _getter = getter;

  final SupabaseClient? _client;
  final PublicEventGetter? _getter;

  Future<PublicEventPage> fetchPage(PublicEventPageRequest request) async {
    if (request.page < 1 || request.pageSize < 1 || request.pageSize > 100) {
      throw ArgumentError('Ukuran halaman kejadian tidak valid.');
    }
    if (request.search.length > 120) {
      throw ArgumentError('Pencarian kejadian terlalu panjang.');
    }
    if (request.sort != 'updated' && request.sort != 'occurred') {
      throw ArgumentError('Urutan kejadian tidak valid.');
    }

    final parameters = <String, Object?>{
      'p_region_code': request.regionCode,
      'p_kind': request.kind,
      'p_status': request.status,
      'p_search': request.search.trim(),
      'p_sort': request.sort,
      'p_page': request.page,
      'p_page_size': request.pageSize,
    };
    final getter = _getter;
    final raw = getter != null
        ? await getter(parameters)
        : await _client!.rpc('public_event_feed_v1', params: parameters);
    final data = _object(raw);
    final items = _list(data['items']).map(_event).toList(growable: false);
    return PublicEventPage(
      events: items,
      kinds: _list(data['kinds'])
          .map(_string)
          .where((value) => value.isNotEmpty)
          .toList(growable: false),
      total: _int(data['total']),
      regionsCount: _int(data['regions_count']),
      updatedAt: data['updated_at'] == null ? null : _date(data['updated_at']),
    );
  }

  PublicEvent _event(Object? value) {
    final row = _object(value);
    final region = row['regions'] == null
        ? const <String, Object?>{}
        : _object(row['regions']);
    final source = row['data_sources'] == null
        ? const <String, Object?>{}
        : _object(row['data_sources']);
    final updates = _list(row['event_updates'])
        .map(_object)
        .map((item) => item['recorded_at'])
        .whereType<String>()
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .toList();
    final baseUpdatedAt = _date(row['updated_at']);
    final latestUpdatedAt = [
      baseUpdatedAt,
      if (row['source_updated_at'] is String) _date(row['source_updated_at']),
      ...updates.map((value) => value.toUtc()),
    ].reduce((left, right) => left.isAfter(right) ? left : right);
    final candidateUrl = _nullableString(source['official_url']);
    final sourceUri = candidateUrl == null ? null : Uri.tryParse(candidateUrl);
    final sourceUrl =
        sourceUri != null &&
            (sourceUri.scheme == 'http' || sourceUri.scheme == 'https')
        ? candidateUrl
        : null;

    return PublicEvent(
      id: _string(row['id']),
      title: _string(row['title']),
      description: _string(row['description']),
      kind: _string(row['disaster_type']),
      updatedAt: latestUpdatedAt,
      occurredAt: row['occurred_at'] == null ? null : _date(row['occurred_at']),
      sourceUpdatedAt: row['source_updated_at'] == null
          ? null
          : _date(row['source_updated_at']),
      eventStatus: _string(row['event_status']),
      verificationStatus: _string(row['verification_status']),
      regionName: _string(region['name']).isEmpty
          ? 'Wilayah belum tersedia'
          : _string(region['name']),
      sourceName: _string(source['name']).isEmpty
          ? 'Sumber belum tersedia'
          : _string(source['name']),
      sourceType: _string(source['source_type']),
      sourceUrl: sourceUrl,
    );
  }
}

Map<String, Object?> _object(Object? value) {
  if (value is! Map) throw const FormatException('Feed kejadian tidak valid.');
  return Map<String, Object?>.from(value);
}

List<Object?> _list(Object? value) {
  if (value == null) return const [];
  if (value is! List) {
    throw const FormatException('Daftar feed kejadian tidak valid.');
  }
  return value.cast<Object?>();
}

String _string(Object? value) => value is String ? value.trim() : '';
String? _nullableString(Object? value) =>
    _string(value).isEmpty ? null : _string(value);
int _int(Object? value) =>
    value is int ? value : int.tryParse(_string(value)) ?? 0;

DateTime _date(Object? value) {
  final parsed = DateTime.tryParse(_string(value));
  if (parsed == null) {
    throw const FormatException('Waktu feed kejadian tidak valid.');
  }
  return parsed.toUtc();
}
