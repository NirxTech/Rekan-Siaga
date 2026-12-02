import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/official_data/data/official_data_repository.dart';

void main() {
  test('Flutter reads the same synthetic BMKG Edge fixture as Web', () async {
    final bytes = await File(
      '../rekansiaga-web/tools/official_sources/tests/fixtures/shared-edge-contract.json',
    ).readAsBytes();
    final fixture = Map<String, Object?>.from(
      jsonDecode(utf8.decode(bytes)) as Map,
    );
    final repository = SupabaseOfficialDataRepository.withGetter((
      dataset, {
      parameters,
    }) async {
      final key = switch (dataset) {
        'forecast' => 'forecast',
        'earthquakes' => 'earthquakes',
        'weather_alerts' => 'weatherAlerts',
        _ => throw StateError('Unexpected dataset'),
      };
      return Map<String, Object?>.from(fixture[key] as Map);
    });

    final forecast = await repository.forecast('13.71.09.1007');
    expect(forecast.sourceUrl, 'https://data.bmkg.go.id/prakiraan-cuaca/');
    expect(forecast.adm4, '13.71.09.1007');
    expect(forecast.issuedAt, DateTime.utc(2099, 1, 1));
    expect(forecast.fetchedAt, DateTime.utc(2099, 1, 1, 0, 10));
    expect(forecast.items.single.time, DateTime.utc(2099, 1, 1, 3));
    expect(forecast.items.single.windSpeedKmh, 8);
    expect(forecast.items.single.windDirection, 'Barat');
    expect(forecast.items.single.cloudPercent, 70);
    expect(forecast.items.single.visibility, 'Baik');

    final quakes = await repository.earthquakes();
    expect(
      quakes.sourceUrl,
      'https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json',
    );
    expect(quakes.items.single.area, 'Contoh nasional sintetis');

    final alerts = await repository.weatherAlerts();
    expect(alerts.sourceUrl, 'https://www.bmkg.go.id/alerts/nowcast/id');
    expect(alerts.items.single.lifecycle, 'active');
    expect(alerts.items.single.status, 'Actual');
    expect(alerts.items.single.messageType, 'Alert');
    expect(alerts.items.single.scope, 'Public');
    expect(alerts.items.single.senderName, 'BMKG');
    expect(alerts.items.single.effectiveAt, DateTime.utc(2099, 1, 1));
    expect(alerts.items.single.expiresAt, DateTime.utc(2099, 1, 3));
    expect(alerts.items.single.areas, ['Kota Padang']);
    expect(alerts.items.single.geocodes, ['13.71']);
  });

  test('Flutter hides stale CAP records from the shared fixture', () async {
    final fixture = jsonDecode(
      await File(
        '../rekansiaga-web/tools/official_sources/tests/fixtures/shared-edge-contract.json',
      ).readAsString(),
    ) as Map<String, dynamic>;
    final stale = Map<String, Object?>.from(fixture['weatherAlerts'] as Map);
    stale['freshness'] = 'stale';
    final repository = SupabaseOfficialDataRepository.withGetter(
      (dataset, {parameters}) async => stale,
    );
    final alerts = await repository.weatherAlerts();
    expect(alerts.freshness, 'stale');
    expect(alerts.items, isEmpty);
  });
}
