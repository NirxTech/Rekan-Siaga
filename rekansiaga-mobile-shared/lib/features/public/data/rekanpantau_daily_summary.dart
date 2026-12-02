// ignore_for_file: curly_braces_in_flow_control_structures

import 'rekanpantau_reader.dart';
import 'watched_area_store.dart';

enum DailySummaryCategory {
  forecast,
  officialAlert,
  regionalCap,
  earthquake,
  publishedEvent,
}

class DailySummarySection {
  const DailySummarySection({
    required this.category,
    required this.title,
    required this.text,
    required this.source,
    required this.sourceStatus,
    required this.freshness,
    required this.checkedAt,
    required this.sourceUrl,
    this.messageIds = const [],
  });
  final DailySummaryCategory category;
  final String title;
  final String text;
  final String source;
  final String sourceStatus;
  final String freshness;
  final String? checkedAt;
  final String? sourceUrl;
  final List<String> messageIds;
  Map<String, dynamic> toJson() => {
    'category': category.name.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => '_${match[0]!.toLowerCase()}',
    ),
    'title': title,
    'text': text,
    'source': source,
    'sourceStatus': sourceStatus,
    'freshness': freshness,
    'checkedAt': checkedAt,
    'sourceUrl': sourceUrl,
    'messageIds': messageIds,
  };
}

class WatchedAreaDailySummary {
  const WatchedAreaDailySummary({
    required this.areaId,
    required this.regionId,
    required this.label,
    required this.regionCode,
    required this.regionName,
    required this.locationOrigin,
    required this.checkedAt,
    required this.sections,
  });
  final String areaId,
      regionId,
      label,
      regionCode,
      regionName,
      locationOrigin,
      checkedAt;
  final List<DailySummarySection> sections;
  Map<String, dynamic> toJson() => {
    'areaId': areaId,
    'regionId': regionId,
    'label': label,
    'regionCode': regionCode,
    'regionName': regionName,
    'locationOrigin': locationOrigin,
    'checkedAt': checkedAt,
    'sections': sections.map((row) => row.toJson()).toList(),
  };
}

class RegionalDailySummary {
  const RegionalDailySummary({
    required this.checkedAt,
    required this.sections,
    required this.limitations,
  });
  final String checkedAt;
  final List<DailySummarySection> sections;
  final List<String> limitations;
  Map<String, dynamic> toJson() => {
    'checkedAt': checkedAt,
    'sections': sections.map((row) => row.toJson()).toList(),
    'limitations': limitations,
  };
}

class RekanPantauDailySummaryResult {
  const RekanPantauDailySummaryResult({
    required this.snapshotAt,
    required this.areas,
    required this.regional,
  });
  final String snapshotAt;
  final List<WatchedAreaDailySummary> areas;
  final RegionalDailySummary regional;
  Map<String, dynamic> toJson() => {
    'snapshotAt': snapshotAt,
    'areas': areas.map((row) => row.toJson()).toList(),
    'regional': regional.toJson(),
  };
}

bool _fresh(Map<String, dynamic> source) =>
    source['status'] == 'available' && source['freshness'] == 'fresh';
String _sourceMessage(Map<String, dynamic> source) {
  if (_fresh(source)) return 'Sumber berhasil dibaca pada snapshot ini.';
  if (source['status'] == 'stale' || source['freshness'] == 'stale')
    return 'Sumber stale; informasi terkini belum terkonfirmasi.';
  if (source['status'] == 'empty')
    return 'Feed berhasil dibaca tetapi tidak mengembalikan item yang cocok; ini bukan bukti bahwa kejadian tidak ada.';
  if (source['status'] == 'not_covered')
    return 'Sumber tidak mencakup tingkat wilayah yang dipilih.';
  if (source['status'] == 'partial')
    return 'Sebagian feed wilayah berhasil dibaca; ringkasan regional mungkin tidak lengkap.';
  return 'Sumber tidak tersedia atau statusnya tidak diketahui; informasi terkini belum terkonfirmasi.';
}

String _wib(String? value) {
  if (value == null) return 'tidak tersedia';
  final date = DateTime.tryParse(value)?.toUtc();
  if (date == null) return 'tidak tersedia';
  final local = date.add(const Duration(hours: 7));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)} WIB';
}

String formatSummaryWib(String? value) => _wib(value);

DailySummarySection _section(
  DailySummaryCategory category,
  String title,
  String text,
  Map<String, dynamic> source, [
  Iterable<String> ids = const [],
]) {
  final sortedIds = ids.toSet().toList()..sort();
  return DailySummarySection(
    category: category,
    title: title,
    text: text,
    source: source['source']?.toString() ?? 'unknown',
    sourceStatus: source['status']?.toString() ?? 'unavailable',
    freshness: source['freshness']?.toString() ?? 'unknown',
    checkedAt: source['fetchedAt']?.toString(),
    sourceUrl: source['sourceUrl']?.toString().isNotEmpty == true
        ? source['sourceUrl'].toString()
        : null,
    messageIds: sortedIds,
  );
}

List<Map<String, dynamic>> _items(Map<String, dynamic> source) =>
    (source['items'] is List ? source['items'] as List : const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
DateTime _date(String value) => DateTime.parse(value).toUtc();

WatchedAreaDailySummary _areaSummary(
  WatchedArea area,
  WatchedAreaReadout? readout,
  String snapshotAt,
) {
  final missing = {
    'status': 'unavailable',
    'freshness': 'unknown',
    'fetchedAt': snapshotAt,
    'sourceUrl': '',
    'source': 'unknown',
  };
  if (readout == null) {
    const text =
        'Snapshot tidak memuat wilayah pantauan ini; ringkasan belum dapat dibuat.';
    return WatchedAreaDailySummary(
      areaId: area.id,
      regionId: area.regionId,
      label: area.label,
      regionCode: area.regionCode,
      regionName: area.regionName,
      locationOrigin: area.locationOrigin,
      checkedAt: snapshotAt,
      sections: [
        _section(
          DailySummaryCategory.forecast,
          'Prakiraan BMKG',
          text,
          missing,
        ),
        _section(
          DailySummaryCategory.officialAlert,
          'Peringatan resmi aktif',
          text,
          missing,
        ),
        _section(
          DailySummaryCategory.regionalCap,
          'Konteks CAP regional',
          text,
          missing,
        ),
        _section(
          DailySummaryCategory.earthquake,
          'Gempa regional',
          text,
          missing,
        ),
        _section(
          DailySummaryCategory.publishedEvent,
          'Kejadian terbit',
          text,
          missing,
        ),
      ],
    );
  }
  final forecast = readout.forecast,
      warnings = readout.warnings,
      earthquakes = readout.earthquakes,
      events = readout.events;
  final forecastItems = _items(forecast);
  final location = forecast['location'] is Map
      ? Map<String, dynamic>.from(forecast['location'] as Map)
      : <String, dynamic>{};
  final forecastText =
      forecast['status'] == 'not_covered' ||
          forecast['coverage'] == 'ADM4_REQUIRED'
      ? 'Prakiraan spesifik untuk ${area.regionName} belum tersedia pada tingkat wilayah yang dipilih. Pilih desa/nagari yang memiliki pemetaan ADM4 untuk melihat prakiraan yang sesuai.'
      : !_fresh(forecast)
      ? 'Prakiraan BMKG belum dapat dipastikan. ${_sourceMessage(forecast)}'
      : forecastItems.isEmpty
      ? 'Feed prakiraan BMKG berhasil dibaca tetapi tidak mengembalikan waktu prakiraan untuk ADM4 ini.'
      : 'Prakiraan BMKG tersedia untuk ${location['village'] ?? area.regionName}, ${location['district'] ?? area.regionName}, ${location['regency'] ?? area.regionName}: ${forecastItems.length} waktu prakiraan; ${forecastItems.first['description']}, suhu ${forecastItems.first['temperatureC'] ?? 'tidak tersedia'}°C.';
  final activeWarnings = _fresh(warnings)
      ? _items(warnings)
            .where(
              (item) =>
                  item['lifecycle'] == 'active' &&
                  item['test'] != true &&
                  item['messageType'] != 'Cancel' &&
                  _date(item['expiresAt'] as String)
                      .isAfter(_date(snapshotAt)) &&
                  (item['effectiveAt'] == null ||
                      !_date(item['effectiveAt'] as String)
                          .isAfter(_date(snapshotAt))),
            )
            .toList()
      : <Map<String, dynamic>>[];
  final direct = activeWarnings
      .where((item) => item['relevance'] == 'DIRECT_MATCH')
      .toList();
  final contextual = activeWarnings
      .where(
        (item) => [
          'PARTIAL_INTERSECTION',
          'REGIONAL_CONTEXT',
          'UPSTREAM_RELEVANCE',
        ].contains(item['relevance']),
      )
      .toList();
  final directText = !_fresh(warnings)
      ? 'Status peringatan lokal belum terkonfirmasi. ${_sourceMessage(warnings)}'
      : direct.isNotEmpty
      ? direct
            .map(
              (item) =>
                  '${item['title']} (severity ${item['severity']}; urgency ${item['urgency']}; certainty ${item['certainty']}; cocok langsung).',
            )
            .join(' ')
      : 'Feed CAP berhasil dibaca; tidak ada peringatan aktif yang cocok langsung pada snapshot ini. Ketiadaan peringatan bukan pernyataan wilayah aman.';
  final regionalText = !_fresh(warnings)
      ? 'Konteks CAP regional belum terkonfirmasi. ${_sourceMessage(warnings)}'
      : contextual.isNotEmpty
      ? contextual
            .map(
              (item) =>
                  '${item['title']} (${item['relevance'] == 'REGIONAL_CONTEXT'
                      ? 'konteks regional'
                      : item['relevance'] == 'PARTIAL_INTERSECTION'
                      ? 'irisan sebagian'
                      : 'relevansi hulu'}; message ${item['id']}).',
            )
            .join(' ')
      : 'Feed CAP berhasil dibaca; tidak ada peringatan tingkat regional yang dikembalikan untuk wilayah ini.';
  final quakeItems = _fresh(earthquakes)
      ? _items(earthquakes)
      : <Map<String, dynamic>>[];
  final quakeText = !_fresh(earthquakes)
      ? 'Konteks gempa regional belum terkonfirmasi. ${_sourceMessage(earthquakes)}'
      : quakeItems.isNotEmpty
      ? 'Feed gempa regional mengembalikan ${quakeItems.length} item dalam cakupan Sumatera Barat. ${quakeItems.take(3).map((item) => 'M ${(item['magnitude'] as num).toDouble().toStringAsFixed(1)} ${item['area']} pada ${_wib(item['occurredAt'] as String?)}.').join(' ')} Ini konteks episentrum, bukan bukti dampak lokal.'
      : 'Feed gempa regional berhasil dibaca; tidak ada item dalam cakupan feed pada snapshot ini. Ini bukan penilaian aman.';
  final eventItems = _fresh(events)
      ? _items(events)
            .where(
              (item) => [
                'source_confirmed',
                'staff_verified',
              ].contains(item['verificationStatus']),
            )
            .toList()
      : <Map<String, dynamic>>[];
  final eventText =
      events['status'] == 'empty' && events['freshness'] == 'fresh'
      ? 'Feed kejadian terbit tidak mengembalikan item untuk wilayah ini; daftar kosong bukan bukti bahwa bencana tidak terjadi.'
      : !_fresh(events)
      ? 'Kejadian terbit belum dapat dipastikan. ${_sourceMessage(events)}'
      : eventItems.isNotEmpty
      ? 'Feed kejadian terbit mengembalikan ${eventItems.length} item untuk wilayah ini: ${eventItems.take(3).map((item) => '${item['title']} (${item['regionName']}; ${item['verificationStatus']}).').join(' ')}'
      : 'Feed kejadian terbit tidak mengembalikan item untuk wilayah ini; daftar kosong bukan bukti bahwa bencana tidak terjadi.';
  return WatchedAreaDailySummary(
    areaId: area.id,
    regionId: area.regionId,
    label: area.label,
    regionCode: area.regionCode,
    regionName: area.regionName,
    locationOrigin: area.locationOrigin,
    checkedAt: snapshotAt,
    sections: [
      _section(
        DailySummaryCategory.forecast,
        'Prakiraan BMKG',
        forecastText,
        forecast,
      ),
      _section(
        DailySummaryCategory.officialAlert,
        'Peringatan resmi aktif',
        directText,
        warnings,
        direct.map((item) => 'BMKG_CAP:${item['id']}'),
      ),
      _section(
        DailySummaryCategory.regionalCap,
        'Konteks CAP regional',
        regionalText,
        warnings,
        contextual.map((item) => 'BMKG_CAP:${item['id']}'),
      ),
      _section(
        DailySummaryCategory.earthquake,
        'Gempa regional',
        quakeText,
        earthquakes,
      ),
      _section(
        DailySummaryCategory.publishedEvent,
        'Kejadian terbit',
        eventText,
        events,
      ),
    ],
  );
}

Map<String, dynamic> _aggregateSource(
  List<Map<String, dynamic>> sources,
  String snapshotAt,
) {
  if (sources.isEmpty)
    return {
      'status': 'unavailable',
      'freshness': 'unknown',
      'fetchedAt': snapshotAt,
      'sourceUrl': '',
    };
  final first = Map<String, dynamic>.from(sources.first);
  if (sources.any(
    (source) => source['status'] == 'stale' || source['freshness'] == 'stale',
  ))
    return {...first, 'status': 'stale', 'freshness': 'stale'};
  final invalid = sources
      .where(
        (source) =>
            source['freshness'] != 'fresh' ||
            !['available', 'empty', 'not_covered'].contains(source['status']),
      )
      .length;
  if (invalid > 0)
    return {
      ...first,
      'status': invalid < sources.length ? 'partial' : 'unavailable',
      'freshness': 'unknown',
    };
  if (sources.every((source) => source['status'] == 'not_covered'))
    return {...first, 'status': 'not_covered', 'freshness': 'fresh'};
  if (sources.any((source) => source['status'] == 'not_covered'))
    return {...first, 'status': 'partial', 'freshness': 'fresh'};
  if (sources.any((source) => source['status'] == 'available'))
    return {...first, 'status': 'available', 'freshness': 'fresh'};
  return {...first, 'status': 'empty', 'freshness': 'fresh'};
}

RekanPantauDailySummaryResult buildRekanPantauDailySummary(
  RekanPantauSnapshot snapshot,
  List<WatchedArea> areas,
) {
  final readouts = {for (final row in snapshot.areas) row.areaId: row};
  final perArea = areas
      .map(
        (area) => _areaSummary(
          area,
          readouts[area.id],
          snapshot.snapshotAt.toIso8601String(),
        ),
      )
      .toList();
  final snapshotAt = snapshot.snapshotAt.toIso8601String();
  final warningGroups = <String, List<Map<String, dynamic>>>{};
  for (final readout in snapshot.areas) {
    if (!_fresh(readout.warnings)) continue;
    for (final item in _items(readout.warnings)) {
      if (item['lifecycle'] != 'active' ||
          item['test'] == true ||
          item['messageType'] == 'Cancel' ||
          !_date(item['expiresAt'] as String).isAfter(snapshot.snapshotAt) ||
          (item['effectiveAt'] != null &&
              _date(item['effectiveAt'] as String)
                  .isAfter(snapshot.snapshotAt)))
        continue;
      (warningGroups[item['id'] as String] ??= []).add({
        ...item,
        'areaId': readout.areaId,
      });
    }
  }
  final sortedWarningIds = warningGroups.keys.toList()..sort();
  final capSource = _aggregateSource(
    snapshot.areas.map((row) => row.warnings).toList(),
    snapshotAt,
  );
  final knownCapText = sortedWarningIds
      .map((id) {
        final items = warningGroups[id]!;
        final relevances =
            items.map((item) => item['relevance'] as String).toSet().toList()
              ..sort();
        final names =
            items
                .map(
                  (item) =>
                      areas
                          .where((area) => area.id == item['areaId'])
                          .firstOrNull
                          ?.regionName ??
                      item['areaId'] as String,
                )
                .toSet()
                .toList()
              ..sort();
        return '${items.first['title']} (message BMKG_CAP:$id; ${relevances.join(', ')}; terpantau pada ${names.join(', ')}).';
      })
      .join(' ');
  final capText = !_fresh(capSource)
      ? 'Daftar peringatan regional belum lengkap atau terkini belum terkonfirmasi. ${_sourceMessage(capSource)}${knownCapText.isNotEmpty ? ' Peringatan yang terkonfirmasi dalam snapshot: $knownCapText' : ''}'
      : sortedWarningIds.isNotEmpty
      ? knownCapText
      : 'Feed CAP berhasil dibaca untuk wilayah pantauan; tidak ada peringatan aktif yang dikembalikan. Ini bukan pernyataan bahwa Sumatera Barat aman.';
  final quakeSources = snapshot.areas.map((row) => row.earthquakes).toList();
  final quakeSource = _aggregateSource(quakeSources, snapshotAt);
  final quakeMap = <String, Map<String, dynamic>>{};
  for (final row in snapshot.areas) {
    if (_fresh(row.earthquakes))
      for (final item in _items(row.earthquakes)) {
        quakeMap[item['id'] as String] = item;
      }
  }
  final quakes = quakeMap.values.toList()
    ..sort(
      (a, b) =>
          _date(b['occurredAt'] as String)
              .compareTo(_date(a['occurredAt'] as String)),
    );
  final quakeText = !_fresh(quakeSource)
      ? 'Konteks gempa belum terkini terkonfirmasi. ${_sourceMessage(quakeSource)}'
      : quakes.isNotEmpty
      ? 'Feed mengembalikan ${quakes.length} gempa dalam cakupan regional: ${quakes.take(3).map((item) => 'M ${(item['magnitude'] as num).toDouble().toStringAsFixed(1)} ${item['area']} pada ${_wib(item['occurredAt'] as String?)}.').join(' ')} Konteks episentrum, bukan bukti dampak lokal.'
      : 'Feed gempa regional berhasil dibaca; tidak ada item dalam cakupan feed pada snapshot. Ini bukan penilaian aman.';
  final eventSources = snapshot.areas.map((row) => row.events).toList();
  final eventSource = _aggregateSource(eventSources, snapshotAt);
  final eventMap = <String, Map<String, dynamic>>{};
  for (final row in snapshot.areas) {
    if (_fresh(row.events))
      for (final item in _items(row.events).where(
        (item) => [
          'source_confirmed',
          'staff_verified',
        ].contains(item['verificationStatus']),
      )) {
        eventMap[item['id'] as String] = {...item, 'areaId': row.areaId};
      }
  }
  final events = eventMap.values.toList()
    ..sort(
      (a, b) =>
          _date(b['updatedAt'] as String)
              .compareTo(_date(a['updatedAt'] as String)),
    );
  final eventText =
      eventSource['status'] == 'empty' && eventSource['freshness'] == 'fresh'
      ? 'Feed kejadian terbit tidak mengembalikan item pada wilayah pantauan; daftar kosong bukan bukti tidak ada bencana.'
      : !_fresh(eventSource)
      ? 'Daftar kejadian belum terkini terkonfirmasi. ${_sourceMessage(eventSource)}'
      : events.isNotEmpty
      ? 'Feed kejadian terbit mengembalikan ${events.length} item pada wilayah pantauan: ${events.take(3).map((item) => '${item['title']} (${item['regionName']}; ${item['verificationStatus']}).').join(' ')}'
      : 'Feed kejadian terbit tidak mengembalikan item pada wilayah pantauan; daftar kosong bukan bukti tidak ada bencana.';
  final forecastSources = snapshot.areas.map((row) => row.forecast).toList();
  final forecastSource = _aggregateSource(forecastSources, snapshotAt);
  final forecastCount = snapshot.areas
      .where(
        (row) =>
            _fresh(row.forecast) &&
            row.forecast['coverage'] == 'ONE_ADM4' &&
            row.forecast['adm4'] == row.region['code'],
      )
      .length;
  final forecastText = forecastSource['freshness'] != 'fresh'
      ? 'Cakupan prakiraan belum terkini terkonfirmasi. ${_sourceMessage(forecastSource)}'
      : 'Prakiraan BMKG dengan cakupan ADM4 persis tersedia untuk $forecastCount dari ${snapshot.areas.length} wilayah pada snapshot. Ini bukan cakupan seluruh provinsi.';
  final regional = RegionalDailySummary(
    checkedAt: snapshotAt,
    limitations: const [
      'Ringkasan ini hanya mencakup wilayah pantauan yang ada pada snapshot, bukan sensus seluruh Sumatera Barat.',
      'Prakiraan BMKG hanya dipakai untuk kode ADM4 yang cocok persis; satu desa/nagari tidak mewakili seluruh kabupaten/kota.',
      'Gempa disajikan sebagai konteks episentrum regional, bukan dampak lokal.',
    ],
    sections: [
      _section(
        DailySummaryCategory.forecast,
        'Cakupan prakiraan',
        forecastText,
        forecastSource,
      ),
      _section(
        DailySummaryCategory.officialAlert,
        'Peringatan resmi aktif pada wilayah pantauan',
        capText,
        capSource,
        sortedWarningIds.map((id) => 'BMKG_CAP:$id'),
      ),
      _section(
        DailySummaryCategory.earthquake,
        'Gempa regional Sumatera Barat',
        quakeText,
        quakeSource,
      ),
      _section(
        DailySummaryCategory.publishedEvent,
        'Kejadian terbit di wilayah pantauan',
        eventText,
        eventSource,
      ),
    ],
  );
  return RekanPantauDailySummaryResult(
    snapshotAt: snapshotAt,
    areas: perArea,
    regional: regional,
  );
}
