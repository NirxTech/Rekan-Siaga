import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekansiaga/features/public/data/rekanpantau_daily_summary.dart';
import 'package:rekansiaga/features/public/data/rekanpantau_notification_store.dart';
import 'package:rekansiaga/features/public/data/rekanpantau_reader.dart';
import 'package:rekansiaga/features/public/data/watched_area_store.dart';
import 'package:rekansiaga/features/public/presentation/widgets/rekanpantau_notification_center.dart';
import 'package:rekansiaga/features/public/presentation/widgets/rekanpantau_daily_summary.dart';

void main() {
  late Map<String, dynamic> fixture;
  late RekanPantauSnapshot snapshot;
  late List<WatchedArea> areas;
  late Map<String, dynamic> summaryFixture;
  late RekanPantauSnapshot summarySnapshot;
  late List<WatchedArea> summaryAreas;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final file = File(
      '../rekansiaga-web/tools/official_sources/tests/fixtures/rekanpantau-notifications-v1.json',
    );
    fixture = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final raw = fixture['snapshot'] as Map<String, dynamic>;
    snapshot = RekanPantauSnapshot(
      snapshotAt: DateTime.parse(raw['snapshotAt'] as String),
      areas: (raw['areas'] as List).map((row) {
        final item = Map<String, dynamic>.from(row as Map);
        return WatchedAreaReadout(
          areaId: item['areaId'] as String,
          region: const {},
          forecast: const {},
          warnings: Map<String, dynamic>.from(item['warnings'] as Map),
          earthquakes: const {},
          events: const {},
        );
      }).toList(),
    );
    areas = (fixture['watchedAreas'] as List).map((rawArea) {
      final row = Map<String, dynamic>.from(rawArea as Map);
      return WatchedArea(
        id: row['id'] as String,
        regionId:
            '30000000-0000-4000-8000-${(row['id'] as String).substring(24)}',
        regionCode: row['region_code'] as String,
        regionName: row['region_name'] as String,
        adminLevel: row['admin_level'] as String,
        label: row['label'] as String,
        locationOrigin: 'SAVED_AREA',
        createdAt: '2030-01-01T00:00:00.000Z',
        updatedAt: '2030-01-01T00:00:00.000Z',
      );
    }).toList();
    summaryFixture = jsonDecode(
      await File(
        '../rekansiaga-web/tools/official_sources/tests/fixtures/rekanpantau-daily-summary-v1.json',
      ).readAsString(),
    ) as Map<String, dynamic>;
    summarySnapshot = RekanPantauSnapshot.fromJson(
      Map<String, dynamic>.from(summaryFixture['snapshot'] as Map),
    );
    summaryAreas = (summaryFixture['watchedAreas'] as List)
        .map(
          (row) => WatchedArea.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  });

  test('shared TEST_ONLY fixture keeps Agam local CAP off Padang and deduplicates provincial context', () {
    expect(fixture['fixtureNotice'], contains('TEST_ONLY'));
    final rows = deriveRekanPantauNotifications(snapshot, areas);
    expect(
      rows
          .map(
            (row) => {
              'id': row['id'],
              'category': row['category'],
              'relevance': row['relevance'],
              'targetAreaIds': (row['targets'] as List)
                  .map((target) => target['areaId'])
                  .toList(),
            },
          )
          .toList(),
      fixture['expected'],
    );
    expect(rows, hasLength(2));
    final agam = rows.singleWhere((row) => row['messageId'] == 'agam-cap-1');
    final sumbar = rows.singleWhere(
      (row) => row['messageId'] == 'sumbar-cap-1',
    );
    expect(agam['category'], 'DIRECT');
    expect((agam['targets'] as List).map((target) => target['regionCode']), [
      '13.06',
    ]);
    expect(sumbar['category'], 'CONTEXT');
    expect(sumbar['targets'], hasLength(2));
    expect(rows.any((row) => row['messageId'] == 'agam-test-cap'), isFalse);
  });

  test(
    'local history persists unread, read, dismissed and reopened state',
    () async {
      final store = LocalRekanPantauNotificationStore();
      var rows = await store.sync(snapshot, areas);
      expect(
        rows.where(
          (row) => row.status == 'ACTIVE' && row.readVersion != row.version,
        ),
        hasLength(2),
      );
      rows = await store.markRead('BMKG_CAP:agam-cap-1');
      expect(
        rows.where(
          (row) => row.status == 'ACTIVE' && row.readVersion != row.version,
        ),
        hasLength(1),
      );
      await store.dismiss('BMKG_CAP:sumbar-cap-1');
      expect(
        (await store.list())
            .singleWhere((row) => row.id == 'BMKG_CAP:sumbar-cap-1')
            .dismissedVersion,
        isNotNull,
      );
      await store.reopen('BMKG_CAP:sumbar-cap-1');
      expect(
        (await store.list()).where(
          (row) => row.status == 'ACTIVE' && row.readVersion != row.version,
        ),
        hasLength(1),
      );
    },
  );

  test('revision creates unread version with previous history', () async {
    final store = LocalRekanPantauNotificationStore();
    var rows = await store.sync(snapshot, areas);
    for (final row in rows) {
      await store.markRead(row.id);
    }
    final raw = Map<String, dynamic>.from(fixture['snapshot'] as Map);
    final areaRows = (raw['areas'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    final agamWarnings = Map<String, dynamic>.from(
      areaRows[1]['warnings'] as Map,
    );
    final items = (agamWarnings['items'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    items.singleWhere((row) => row['id'] == 'agam-cap-1')
      ..['title'] = 'Peringatan Agam revisi'
      ..['sourceUpdatedAt'] = '2030-02-01T00:28:00.000Z';
    agamWarnings['items'] = items;
    areaRows[1]['warnings'] = agamWarnings;
    raw['areas'] = areaRows;
    final revised = RekanPantauSnapshot(
      snapshotAt: DateTime.parse(raw['snapshotAt'] as String),
      areas: areaRows
          .map(
            (row) => WatchedAreaReadout(
              areaId: row['areaId'] as String,
              region: const {},
              forecast: const {},
              warnings: Map<String, dynamic>.from(row['warnings'] as Map),
              earthquakes: const {},
              events: const {},
            ),
          )
          .toList(),
    );
    rows = await store.sync(revised, areas);
    final agam = rows.singleWhere((row) => row.id == 'BMKG_CAP:agam-cap-1');
    expect(agam.title, 'Peringatan Agam revisi');
    expect(agam.history, hasLength(1));
    expect(agam.readVersion, isNot(agam.version));
  });

  test('stale source leaves prior active records available', () async {
    final store = LocalRekanPantauNotificationStore();
    await store.sync(snapshot, areas);
    final staleAreas = snapshot.areas
        .map(
          (area) => WatchedAreaReadout(
            areaId: area.areaId,
            region: area.region,
            forecast: area.forecast,
            warnings: {
              ...area.warnings,
              'status': 'stale',
              'freshness': 'stale',
              'items': <dynamic>[],
            },
            earthquakes: area.earthquakes,
            events: area.events,
          ),
        )
        .toList();
    final stale = RekanPantauSnapshot(
      snapshotAt: snapshot.snapshotAt.add(const Duration(minutes: 5)),
      areas: staleAreas,
    );
    final rows = await store.sync(stale, areas);
    expect(rows.where((row) => row.status == 'ACTIVE'), hasLength(2));
    expect(rows.first.json['sourceState'], 'stale');
  });

  testWidgets(
    'in-app center exposes a direct Agam banner and regional context separately',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RekanPantauNotificationCenter(
              areas: areas,
              snapshot: snapshot,
              loading: false,
              unavailable: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Peringatan BMKG cocok langsung'), findsOneWidget);
      expect(find.textContaining('Peringatan Kabupaten Agam'), findsOneWidget);
      await tester.tap(find.textContaining('Pusat Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Pusat Notifikasi RekanPantau'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.textContaining('KONTEKS REGIONAL'), findsOneWidget);
    },
  );

  test('shared RP-5 golden fixture matches deterministic Web summary facts and order', () async {
    final summary = buildRekanPantauDailySummary(
      summarySnapshot,
      summaryAreas,
    ).toJson();
    final expected = jsonDecode(
      await File(
        '../rekansiaga-web/tools/official_sources/tests/fixtures/rekanpantau-daily-summary-v1.expected.json',
      ).readAsString(),
    );
    Map<String, dynamic> projectSection(Map<String, dynamic> row) => {
      'category': row['category'],
      'text': row['text'],
      'source': row['source'],
      'sourceStatus': row['sourceStatus'],
      'freshness': row['freshness'],
      'checkedAt': row['checkedAt'],
      'sourceUrl': row['sourceUrl'],
      'messageIds': row['messageIds'],
    };
    final projection = {
      'snapshotAt': summary['snapshotAt'],
      'areas': (summary['areas'] as List).map((raw) {
        final row = Map<String, dynamic>.from(raw as Map);
        return {
          'areaId': row['areaId'],
          'regionId': row['regionId'],
          'label': row['label'],
          'regionCode': row['regionCode'],
          'regionName': row['regionName'],
          'locationOrigin': row['locationOrigin'],
          'checkedAt': row['checkedAt'],
          'sections': (row['sections'] as List)
              .map(
                (value) =>
                    projectSection(Map<String, dynamic>.from(value as Map)),
              )
              .toList(),
        };
      }).toList(),
      'regional': {
        'checkedAt': (summary['regional'] as Map)['checkedAt'],
        'sections': ((summary['regional'] as Map)['sections'] as List)
            .map(
              (value) =>
                  projectSection(Map<String, dynamic>.from(value as Map)),
            )
            .toList(),
        'limitations': (summary['regional'] as Map)['limitations'],
      },
    };
    expect(projection, expected);
  });

  testWidgets(
    'daily-summary cards show separate watched areas and bounded regional summary',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RekanPantauDailySummary(
                areas: summaryAreas,
                snapshot: summarySnapshot,
                loading: false,
                unavailable: false,
                onRetry: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kabar Wilayah Pantauanmu'), findsOneWidget);
      expect(find.text('Rumah Padang'), findsOneWidget);
      expect(find.text('Keluarga Agam'), findsOneWidget);
      expect(find.text('Ringkasan Kebencanaan Hari Ini'), findsOneWidget);
      expect(find.textContaining('Peringatan Kabupaten Agam'), findsOneWidget);
      expect(find.textContaining('bukan bukti dampak lokal'), findsNothing);
    },
  );

  test(
    'summary keeps local CAP, ADM4, empty feeds, and stale facts scoped',
    () {
      final base = buildRekanPantauDailySummary(summarySnapshot, summaryAreas);
      final padang = base.areas.singleWhere(
        (row) => row.regionCode == '13.71.03.1003',
      );
      final agam = base.areas.singleWhere((row) => row.regionCode == '13.06');
      expect(padang.sections[1].messageIds, isEmpty);
      expect(padang.sections[2].messageIds, ['BMKG_CAP:sumbar-cap-1']);
      expect(agam.sections[1].messageIds, ['BMKG_CAP:agam-cap-1']);
      expect(agam.sections[0].text, contains('Pilih desa/nagari'));
      expect(
        padang.sections[4].text,
        contains('bukan bukti bahwa bencana tidak terjadi'),
      );
      final data = jsonDecode(
        jsonEncode(summaryFixture['snapshot']),
      ) as Map<String, dynamic>;
      final rows = (data['areas'] as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      final forecast = Map<String, dynamic>.from(rows[0]['forecast'] as Map);
      final forecastItems = (forecast['items'] as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      forecastItems[0]['description'] = 'Hujan Sedang';
      forecast['items'] = forecastItems;
      rows[0]['forecast'] = forecast;
      final warning = Map<String, dynamic>.from(rows[0]['warnings'] as Map);
      warning['status'] = 'stale';
      warning['freshness'] = 'stale';
      warning['items'] = <dynamic>[];
      rows[0]['warnings'] = warning;
      data['areas'] = rows;
      final changed = buildRekanPantauDailySummary(
        RekanPantauSnapshot.fromJson(data),
        summaryAreas,
      );
      final changedPadang = changed.areas.singleWhere(
        (row) => row.regionCode == '13.71.03.1003',
      );
      expect(changedPadang.sections.first.text, contains('Hujan Sedang'));
      expect(changedPadang.sections[1].text, contains('belum terkonfirmasi'));
      expect(changedPadang.sections[1].messageIds, isEmpty);
      expect(changed.regional.sections[1].text, contains('belum lengkap'));
      expect(
        buildRekanPantauDailySummary(summarySnapshot, summaryAreas).toJson(),
        buildRekanPantauDailySummary(summarySnapshot, summaryAreas).toJson(),
      );
    },
  );

  test('expired and TEST CAP plus non-public events never appear in public summary', () {
    final data = jsonDecode(
      jsonEncode(summaryFixture['snapshot']),
    ) as Map<String, dynamic>;
    data['snapshotAt'] = '2030-02-01T03:00:00.000Z';
    final rows = (data['areas'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    for (final row in rows) {
      final warnings = Map<String, dynamic>.from(row['warnings'] as Map);
      final warningItems = (warnings['items'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      warningItems.add({
        ...warningItems.first,
        'id': 'test-cap',
        'title': 'TEST hazard',
        'lifecycle': 'test',
        'test': true,
      });
      warnings['items'] = warningItems;
      row['warnings'] = warnings;
      final events = Map<String, dynamic>.from(row['events'] as Map);
      final eventItems = (events['items'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      eventItems.add({
        'id': 'test-event',
        'title': 'Private report',
        'regionName': 'Agam',
        'verificationStatus': 'test',
        'reporter_phone': 'private',
        'updatedAt': '2030-02-01T00:00:00Z',
      });
      events['items'] = eventItems;
      row['events'] = events;
    }
    data['areas'] = rows;
    final output = buildRekanPantauDailySummary(
      RekanPantauSnapshot.fromJson(data),
      summaryAreas,
    ).toJson().toString();
    expect(output, isNot(contains('TEST hazard')));
    expect(output, isNot(contains('Private report')));
    expect(output, isNot(contains('reporter_phone')));
    expect(output, isNot(contains('agam-cap-1')));
    final noAlertsData = jsonDecode(
      jsonEncode(summaryFixture['snapshot']),
    ) as Map<String, dynamic>;
    final noAlertRows = (noAlertsData['areas'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    for (final row in noAlertRows) {
      final warnings = Map<String, dynamic>.from(row['warnings'] as Map)
        ..['items'] = <dynamic>[];
      row['warnings'] = warnings;
    }
    noAlertsData['areas'] = noAlertRows;
    final noAlerts = buildRekanPantauDailySummary(
      RekanPantauSnapshot.fromJson(noAlertsData),
      summaryAreas,
    );
    expect(
      noAlerts.areas.first.sections[1].text,
      contains('bukan pernyataan wilayah aman'),
    );
  });
}
