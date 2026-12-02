import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/public/data/rekanpantau_reader.dart';

void main() {
  final path = Platform.environment['REKANPANTAU_LIVE_SNAPSHOT_PATH'];

  test(
    'Flutter preserves the same live Padang and Agam reader snapshot fields and order',
    () async {
      final raw =
          jsonDecode(await File(path!).readAsString()) as Map<String, dynamic>;
      final snapshot = RekanPantauSnapshot.fromJson(raw);
      final expectedAreas = (raw['areas'] as List).cast<Map<String, dynamic>>();

      expect(snapshot.areas.map((area) => area.region['code']).toList(), [
        '13.71.03.1003',
        '13.06',
      ]);
      expect(
        snapshot.snapshotAt,
        DateTime.parse(raw['snapshotAt'] as String).toUtc(),
      );
      expect(snapshot.areas, hasLength(expectedAreas.length));

      for (var index = 0; index < expectedAreas.length; index++) {
        final expected = expectedAreas[index];
        final actual = snapshot.areas[index];
        expect(actual.areaId, expected['areaId']);
        expect(actual.region, expected['region']);
        expect(actual.forecast, expected['forecast']);
        expect(actual.warnings, expected['warnings']);
        expect(actual.earthquakes, expected['earthquakes']);
        expect(actual.events, expected['events']);
      }
    },
    skip: path == null
        ? 'Set REKANPANTAU_LIVE_SNAPSHOT_PATH to the captured read-only Development response.'
        : false,
  );
}
