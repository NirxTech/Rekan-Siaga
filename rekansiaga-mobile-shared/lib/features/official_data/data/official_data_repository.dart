import 'package:supabase_flutter/supabase_flutter.dart';

typedef OfficialDataGetter = Future<Map<String, Object?>> Function(
  String dataset, {
  Map<String, String>? parameters,
});

class OfficialEarthquake {
  const OfficialEarthquake({
    required this.id,
    required this.occurredAt,
    required this.magnitude,
    required this.area,
    required this.latitude,
    required this.longitude,
    this.depth,
    this.officialStatement,
    this.felt,
  });

  final String id;
  final DateTime occurredAt;
  final double magnitude;
  final String area;
  final double latitude;
  final double longitude;
  final String? depth;
  final String? officialStatement;
  final String? felt;
}

class OfficialCapAlert {
  const OfficialCapAlert({
    required this.id,
    required this.status,
    required this.messageType,
    required this.scope,
    required this.isTest,
    required this.senderName,
    required this.event,
    required this.headline,
    required this.description,
    required this.lifecycle,
    required this.severity,
    required this.urgency,
    required this.certainty,
    required this.references,
    required this.sentAt,
    required this.effectiveAt,
    required this.expiresAt,
    required this.areas,
    required this.geocodes,
    required this.sourceUrl,
  });

  final String id;
  final String status;
  final String messageType;
  final String scope;
  final bool isTest;
  final String senderName;
  final String event;
  final String headline;
  final String description;
  final String lifecycle;
  final String severity;
  final String urgency;
  final String certainty;
  final String? references;
  final DateTime sentAt;
  final DateTime? effectiveAt;
  final DateTime expiresAt;
  final List<String> areas;
  final List<String> geocodes;
  final String sourceUrl;

  bool get isCurrent =>
      expiresAt.isAfter(DateTime.now()) &&
      (lifecycle == 'active' || lifecycle == 'scheduled');
}

class OfficialForecastItem {
  const OfficialForecastItem({
    required this.time,
    required this.localTime,
    required this.description,
    this.temperatureC,
    this.humidityPercent,
    this.windSpeedKmh,
    this.windDirection,
    this.cloudPercent,
    this.visibility,
  });

  final DateTime time;
  final String? localTime;
  final String description;
  final num? temperatureC;
  final num? humidityPercent;
  final num? windSpeedKmh;
  final String? windDirection;
  final num? cloudPercent;
  final String? visibility;
}

class OfficialForecast {
  const OfficialForecast({
    this.sourceUrl = '',
    required this.village,
    required this.district,
    required this.regency,
    required this.province,
    required this.adm4,
    required this.fetchedAt,
    required this.issuedAt,
    required this.freshness,
    required this.timezone,
    required this.items,
  });

  final String sourceUrl;
  final String village;
  final String district;
  final String regency;
  final String province;
  final String adm4;
  final DateTime fetchedAt;
  final DateTime? issuedAt;
  final String freshness;
  final String timezone;
  final List<OfficialForecastItem> items;
}

class OfficialSourceFeed<T> {
  const OfficialSourceFeed({
    this.sourceUrl = '',
    required this.fetchedAt,
    required this.freshness,
    required this.items,
    this.listedCount = 0,
    this.omittedCount = 0,
  });

  final String sourceUrl;
  final DateTime fetchedAt;
  final String freshness;
  final List<T> items;
  final int listedCount;
  final int omittedCount;
}

abstract interface class OfficialDataRepository {
  Future<OfficialSourceFeed<OfficialEarthquake>> earthquakes();
  Future<OfficialSourceFeed<OfficialCapAlert>> weatherAlerts();
  Future<OfficialForecast> forecast(String adm4);
}

class SupabaseOfficialDataRepository implements OfficialDataRepository {
  SupabaseOfficialDataRepository(SupabaseClient client)
    : _client = client,
      _getter = null;

  SupabaseOfficialDataRepository.withGetter(OfficialDataGetter getter)
    : _client = null,
      _getter = getter;

  final SupabaseClient? _client;
  final OfficialDataGetter? _getter;

  Future<Map<String, Object?>> _get(
    String dataset, {
    Map<String, String>? parameters,
  }) async {
    final getter = _getter;
    if (getter != null) return getter(dataset, parameters: parameters);
    final result = await _client!.functions.invoke(
      'bmkg-official-data',
      method: HttpMethod.get,
      queryParameters: {'dataset': dataset, ...?parameters},
    );
    final value = result.data;
    if (value is! Map) {
      throw const FormatException('BMKG response is malformed');
    }
    return Map<String, Object?>.from(value);
  }

  @override
  Future<OfficialSourceFeed<OfficialEarthquake>> earthquakes() async {
    final data = await _get('earthquakes');
    final rows = _list(data['earthquakes']);
    return OfficialSourceFeed(
      sourceUrl: _string(data['sourceUrl']),
      fetchedAt: _date(data['fetchedAt']),
      freshness: _freshness(data['freshness']),
      items: rows.map(_earthquake).toList(growable: false),
    );
  }

  @override
  Future<OfficialSourceFeed<OfficialCapAlert>> weatherAlerts() async {
    final data = await _get('weather_alerts');
    final freshness = _freshness(data['freshness']);
    // Cached CAP warnings are never shown after the source feed becomes stale.
    final rows = freshness == 'fresh'
        ? _list(data['alerts'])
        : const <Object?>[];
    final alerts = rows
        .map(_alert)
        .where((alert) => alert.isCurrent)
        .toList(growable: false);
    return OfficialSourceFeed(
      sourceUrl: _string(data['sourceUrl']),
      fetchedAt: _date(data['fetchedAt']),
      freshness: freshness,
      items: alerts,
      listedCount: _int(data['listedCount']),
      omittedCount: _int(data['omittedCount']),
    );
  }

  @override
  Future<OfficialForecast> forecast(String adm4) async {
    if (!RegExp(r'^\d{2}\.\d{2}\.\d{2}\.\d{4}$').hasMatch(adm4)) {
      throw const FormatException(
        'Pilih desa/kelurahan dengan kode ADM4 yang valid.',
      );
    }
    final data = await _get('forecast', parameters: {'adm4': adm4});
    final location = _map(data['location']);
    if (location['adm4'] != adm4) {
      throw const FormatException('Kode wilayah dari BMKG tidak cocok.');
    }
    final rows = _list(data['forecasts']);
    return OfficialForecast(
      sourceUrl: _string(data['sourceUrl']),
      village: _string(location['village']),
      district: _string(location['district']),
      regency: _string(location['regency']),
      province: _string(location['province']),
      adm4: adm4,
      fetchedAt: _date(data['fetchedAt']),
      issuedAt: data['issuedAt'] == null ? null : _date(data['issuedAt']),
      freshness: _freshness(data['freshness']),
      timezone: _string(location['timezone']),
      items: rows.map(_forecastItem).toList(growable: false),
    );
  }

  OfficialEarthquake _earthquake(Object? value) {
    final row = _map(value);
    final latitude = _number(row['latitude'])?.toDouble();
    final longitude = _number(row['longitude'])?.toDouble();
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw const FormatException('Koordinat gempa dari BMKG tidak valid.');
    }
    return OfficialEarthquake(
      id: _string(row['id']),
      occurredAt: _date(row['occurredAt']),
      magnitude:
          _number(row['magnitude'])?.toDouble() ??
          (throw const FormatException('Magnitude BMKG tidak valid.')),
      area: _string(row['area']),
      latitude: latitude,
      longitude: longitude,
      depth: _nullableString(row['depth']),
      officialStatement: _nullableString(row['officialStatement']),
      felt: _nullableString(row['felt']),
    );
  }

  OfficialCapAlert _alert(Object? value) {
    final row = _map(value);
    final cap = _map(row['cap']);
    final status = _string(cap['status']);
    final scope = _string(cap['scope']);
    final test = cap['test'] == true;
    if (test ||
        status != 'Actual' ||
        scope != 'Public' ||
        cap['messageType'] == 'Cancel') {
      throw const FormatException('CAP nonpublik atau dibatalkan');
    }
    final areas = _list(cap['areas'])
        .map((area) => _string(_map(area)['description']))
        .where((area) => area.isNotEmpty)
        .toList(growable: false);
    final geocodes = _list(cap['areas'])
        .expand((area) => _list(_map(area)['geocode']))
        .map((entry) => _string(_map(entry)['value']))
        .where((code) => code.isNotEmpty)
        .toList(growable: false);
    return OfficialCapAlert(
      id: _string(cap['id']),
      status: status,
      messageType: _string(cap['messageType']),
      scope: scope,
      isTest: test,
      senderName: _string(cap['senderName']),
      event: _string(cap['event']),
      headline: _string(cap['headline']).isEmpty
          ? _string(row['title'])
          : _string(cap['headline']),
      description: _string(cap['description']).isEmpty
          ? _string(row['description'])
          : _string(cap['description']),
      lifecycle: _string(cap['lifecycle']),
      severity: _string(cap['severity']),
      urgency: _string(cap['urgency']),
      certainty: _string(cap['certainty']),
      references: _nullableString(cap['references']),
      sentAt: _date(cap['sent']),
      effectiveAt: cap['effective'] == null ? null : _date(cap['effective']),
      expiresAt: _date(cap['expires']),
      areas: areas,
      geocodes: geocodes,
      sourceUrl: _string(cap['sourceUrl']),
    );
  }

  OfficialForecastItem _forecastItem(Object? value) {
    final row = _map(value);
    return OfficialForecastItem(
      time: _date(row['time']),
      localTime: _nullableString(row['localTime']),
      description: _string(row['description']),
      temperatureC: _number(row['temperatureC']),
      humidityPercent: _number(row['humidityPercent']),
      windSpeedKmh: _number(row['windSpeedKmh']),
      windDirection: _nullableString(row['windDirection']),
      cloudPercent: _number(row['cloudPercent']),
      visibility: _nullableString(row['visibility']),
    );
  }
}

Map<String, Object?> _map(Object? value) {
  if (value is! Map) {
    throw const FormatException('BMKG response field is malformed');
  }
  return Map<String, Object?>.from(value);
}

List<Object?> _list(Object? value) {
  if (value is! List) {
    throw const FormatException('BMKG response list is malformed');
  }
  return value.cast<Object?>();
}

String _string(Object? value) => value is String ? value.trim() : '';
String? _nullableString(Object? value) =>
    _string(value).isEmpty ? null : _string(value);
int _int(Object? value) =>
    value is int ? value : int.tryParse(_string(value)) ?? 0;
num? _number(Object? value) =>
    value is num ? value : num.tryParse(_string(value));
DateTime _date(Object? value) {
  final parsed = DateTime.tryParse(_string(value));
  if (parsed == null) throw const FormatException('BMKG timestamp is invalid');
  return parsed.toUtc();
}

String _freshness(Object? value) {
  if (value != 'fresh' && value != 'stale') {
    throw const FormatException('BMKG freshness state is invalid');
  }
  return value.toString();
}

class UnavailableOfficialDataRepository implements OfficialDataRepository {
  const UnavailableOfficialDataRepository();
  Never _unavailable() => throw StateError('Data BMKG belum tersedia.');
  @override
  Future<OfficialSourceFeed<OfficialEarthquake>> earthquakes() async =>
      _unavailable();
  @override
  Future<OfficialSourceFeed<OfficialCapAlert>> weatherAlerts() async =>
      _unavailable();
  @override
  Future<OfficialForecast> forecast(String adm4) async => _unavailable();
}
