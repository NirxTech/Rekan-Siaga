import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rekansiaga/features/public/data/device_location_access.dart';
import 'package:rekansiaga/features/public/data/rekanpantau_reader.dart';
import 'package:rekansiaga/features/public/data/watched_area_store.dart';
import 'package:rekansiaga/features/reports/data/region_repository.dart';

void main() {
  late Map<String, dynamic> fixture;

  setUpAll(() async {
    fixture = jsonDecode(
      await File(
        '../rekansiaga-web/tools/official_sources/tests/fixtures/watched-area-contract.json',
      ).readAsString(),
    ) as Map<String, dynamic>;
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Flutter uses the same watched-area JSON fields as the shared fixture', () {
    final sample = WatchedArea.fromJson(
      Map<String, dynamic>.from(fixture['area'] as Map),
    );
    expect(sample.toJson().keys.toSet(), (fixture['area'] as Map).keys.toSet());
    expect(sample.regionCode, '13.71.03.1003');
    expect(sample.locationOrigin, 'MANUAL');
  });

  test('Flutter parses the shared TEST_ONLY multi-region snapshot contract', () async {
    final shared = jsonDecode(await File(
      '../rekansiaga-web/tools/official_sources/tests/fixtures/rekanpantau-snapshot-v1.json',
    ).readAsString()) as Map<String, dynamic>;
    expect(shared['fixtureNotice'], startsWith('TEST_ONLY'));
    final snapshot = RekanPantauSnapshot.fromJson(
      Map<String, dynamic>.from(shared['snapshot'] as Map),
    );
    expect(snapshot.snapshotAt, DateTime.utc(2030, 2, 1, 0, 30));
    expect(snapshot.areas.single.region['code'], '13.06');
    expect(snapshot.areas.single.forecast['status'], 'not_covered');
    expect((snapshot.areas.single.warnings['items'] as List).single['relevance'], 'DIRECT_MATCH');
    expect((snapshot.areas.single.events['items'] as List).single['publishedAt'], isNull);
  });

  final liveSnapshotPath = Platform.environment['REKANPANTAU_LIVE_SNAPSHOT_PATH'];
  if (liveSnapshotPath != null && liveSnapshotPath.isNotEmpty) {
    test('Flutter parses the same captured live snapshot without changing facts or ordering', () async {
      final raw = jsonDecode(await File(liveSnapshotPath).readAsString()) as Map<String, dynamic>;
      final snapshot = RekanPantauSnapshot.fromJson(raw);
      expect(snapshot.areas.map((area) => area.region['code']).toList(), ['13.71.03.1003', '13.06']);
      expect(snapshot.snapshotAt, DateTime.parse(raw['snapshotAt'] as String).toUtc());
      for (var index = 0; index < snapshot.areas.length; index++) {
        final area = snapshot.areas[index];
        final expected = Map<String, dynamic>.from((raw['areas'] as List)[index] as Map);
        expect(area.areaId, expected['areaId']);
        expect(area.region, expected['region']);
        expect(area.forecast, expected['forecast']);
        expect(area.warnings, expected['warnings']);
        expect(area.earthquakes, expected['earthquakes']);
        expect(area.events, expected['events']);
      }
    });
  }

  test('local storage supports create, persist, edit, and delete', () async {
    final store = SharedPreferencesWatchedAreaStore(
      clock: () => DateTime.utc(2026, 11, 23),
      createId: () => '30000000-0000-4000-8000-000000000001',
    );
    final added = await store.add(_inputFrom(fixture['area'] as Map));
    expect(added.single.regionCode, '13.71.03.1003');
    expect((await SharedPreferencesWatchedAreaStore().list()).single.label, 'Rumah Orang Tua');

    final edited = await store.update(
      added.single.id,
      WatchedAreaInput(
        regionId: added.single.regionId,
        regionCode: added.single.regionCode,
        regionName: added.single.regionName,
        adminLevel: added.single.adminLevel,
        label: 'Kampung Keluarga',
        locationOrigin: 'SAVED_AREA',
      ),
    );
    expect(edited.single.createdAt, added.single.createdAt);
    expect(edited.single.label, 'Kampung Keluarga');
    expect(await store.remove(added.single.id), isEmpty);
  });

  test('duplicate regions and codes outside West Sumatra are rejected', () async {
    var id = 0;
    final store = SharedPreferencesWatchedAreaStore(
      createId: () => '30000000-0000-4000-8000-${(++id).toString().padLeft(12, '0')}',
    );
    final input = _inputFrom(fixture['area'] as Map);
    await store.add(input);
    await expectLater(store.add(input), throwsA(isA<StateError>()));
    await expectLater(
      store.add(WatchedAreaInput(
        regionId: input.regionId,
        regionCode: '12.34',
        regionName: 'Wilayah luar pilot',
        adminLevel: 'regency_city',
        label: 'Luar Sumbar',
        locationOrigin: 'MANUAL',
      )),
      throwsA(isA<FormatException>()),
    );
  });

  test('all 19 municipalities and 11 Padang districts satisfy canonical code levels', () {
    final municipalities = (fixture['sumbar_municipality_codes'] as List).cast<String>();
    final districts = (fixture['padang_district_codes'] as List).cast<String>();
    expect(municipalities, hasLength(19));
    expect(municipalities.toSet(), hasLength(19));
    expect(districts, hasLength(11));
    for (var i = 0; i < municipalities.length; i++) {
      expect(_input(code: municipalities[i], level: 'regency_city', index: i).isValid, isTrue);
    }
    for (var i = 0; i < districts.length; i++) {
      expect(_input(code: districts[i], level: 'district', index: i + 30).isValid, isTrue);
    }
  });

  test('permission denial falls back without requesting or storing coordinates', () async {
    var requested = 0;
    var readPosition = 0;
    final result = await requestDeviceLocationAccess(
      serviceEnabled: () async => true,
      checkPermission: () async => LocationPermission.denied,
      requestPermission: () async {
        requested++;
        return LocationPermission.denied;
      },
      readPosition: () async { readPosition++; },
    );
    expect(result, DeviceLocationAccessResult.denied);
    expect(requested, 1);
    expect(readPosition, 0);
  });

  test('canonical region path rejects unverified codes and returns exact hierarchy', () async {
    final source = _RegionSource();
    final path = await source.fetchWestSumatraPath('13.71.03.1003');
    expect(path.map((row) => row.code), ['13', '13.71', '13.71.03', '13.71.03.1003']);
    await expectLater(source.fetchWestSumatraPath('12.34'), throwsA(isA<FormatException>()));
  });
}

WatchedAreaInput _inputFrom(Map<dynamic, dynamic> row) => WatchedAreaInput(
  regionId: row['region_id'] as String,
  regionCode: row['region_code'] as String,
  regionName: row['region_name'] as String,
  adminLevel: row['admin_level'] as String,
  label: row['label'] as String,
  locationOrigin: row['location_origin'] as String,
);

WatchedAreaInput _input({required String code, required String level, required int index}) =>
    WatchedAreaInput(
      regionId: '40000000-0000-4000-8000-${index.toString().padLeft(12, '0')}',
      regionCode: code,
      regionName: 'Wilayah $code',
      adminLevel: level,
      label: 'Pantauan $code',
      locationOrigin: 'SAVED_AREA',
    );

class _RegionSource implements AdministrativeRegionSource {
  final rows = <AdministrativeRegion>[
    const AdministrativeRegion(id: 'province', code: '13', name: 'Sumatera Barat', level: 'province'),
    const AdministrativeRegion(id: 'city', code: '13.71', name: 'Kota Padang', level: 'city', parentId: 'province'),
    const AdministrativeRegion(id: 'district', code: '13.71.03', name: 'Padang Barat', level: 'district', parentId: 'city'),
    const AdministrativeRegion(id: 'village', code: '13.71.03.1003', name: 'Ujung Gurun', level: 'village', parentId: 'district'),
  ];

  @override
  Future<List<AdministrativeRegion>> fetchProvinces() async => [rows.first];

  @override
  Future<List<AdministrativeRegion>> fetchChildren(String parentId) async =>
      rows.where((row) => row.parentId == parentId).toList();
}
