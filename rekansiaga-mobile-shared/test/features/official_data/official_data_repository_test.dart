import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/official_data/data/official_data_repository.dart';

void main() {
  group('SupabaseOfficialDataRepository contract', () {
    test(
      'requests forecast with exact ADM4 and preserves official times',
      () async {
        String? requestedDataset;
        Map<String, String>? requestedParameters;
        final repository = SupabaseOfficialDataRepository.withGetter((
          dataset, {
          parameters,
        }) async {
          requestedDataset = dataset;
          requestedParameters = parameters;
          return _forecastPayload('11.01.01.2001');
        });

        final forecast = await repository.forecast('11.01.01.2001');

        expect(requestedDataset, 'forecast');
        expect(requestedParameters, {'adm4': '11.01.01.2001'});
        expect(forecast.adm4, '11.01.01.2001');
        expect(forecast.issuedAt, DateTime.utc(2030, 1, 1));
        expect(forecast.items.single.time, DateTime.utc(2030, 1, 1, 3));
      },
    );

    test('rejects malformed ADM4 before making a request', () async {
      var requested = false;
      final repository = SupabaseOfficialDataRepository.withGetter((
        dataset, {
        parameters,
      }) async {
        requested = true;
        return _forecastPayload('11.01.01.2001');
      });

      await expectLater(
        repository.forecast('1101012001'),
        throwsFormatException,
      );
      expect(requested, isFalse);
    });

    test('rejects a source response for a different ADM4', () async {
      final repository = SupabaseOfficialDataRepository.withGetter(
        (dataset, {parameters}) async => _forecastPayload('11.01.01.2002'),
      );

      await expectLater(
        repository.forecast('11.01.01.2001'),
        throwsFormatException,
      );
    });

    test(
      'preserves official earthquake statement and coordinate order',
      () async {
        final repository = SupabaseOfficialDataRepository.withGetter(
          (dataset, {parameters}) async => {
            'fetchedAt': '2030-01-01T00:10:00Z',
            'freshness': 'fresh',
            'earthquakes': [
              {
                'id': 'bmkg-1',
                'occurredAt': '2030-01-01T00:00:00Z',
                'magnitude': 5.2,
                'area': 'Sumatera Barat',
                'latitude': -0.95,
                'longitude': 100.35,
                'officialStatement': 'Tidak berpotensi tsunami menurut BMKG',
              },
            ],
          },
        );

        final feed = await repository.earthquakes();
        final event = feed.items.single;

        expect(event.latitude, -0.95);
        expect(event.longitude, 100.35);
        expect(
          event.officialStatement,
          'Tidak berpotensi tsunami menurut BMKG',
        );
      },
    );

    test(
      'rejects invalid earthquake coordinates instead of mapping them',
      () async {
        final repository = SupabaseOfficialDataRepository.withGetter(
          (dataset, {parameters}) async => {
            'fetchedAt': '2030-01-01T00:10:00Z',
            'freshness': 'fresh',
            'earthquakes': [
              {
                'id': 'bmkg-1',
                'occurredAt': '2030-01-01T00:00:00Z',
                'magnitude': 5.2,
                'area': 'Sumatera Barat',
                'latitude': 95,
                'longitude': 100.35,
              },
            ],
          },
        );

        await expectLater(repository.earthquakes(), throwsFormatException);
      },
    );

    test(
      'never renders cached CAP warnings when feed freshness is stale',
      () async {
        final repository = SupabaseOfficialDataRepository.withGetter(
          (dataset, {parameters}) async => {
            'fetchedAt': '2030-01-01T00:10:00Z',
            'freshness': 'stale',
            'listedCount': 1,
            'omittedCount': 0,
            'alerts': [_capAlert(expires: '2030-01-03T00:00:00Z')],
          },
        );

        final feed = await repository.weatherAlerts();

        expect(feed.freshness, 'stale');
        expect(feed.listedCount, 1);
        expect(feed.items, isEmpty);
      },
    );

    test(
      'keeps only current CAP alerts and preserves official status fields',
      () async {
        final repository = SupabaseOfficialDataRepository.withGetter(
          (dataset, {parameters}) async => {
            'fetchedAt': '2030-01-01T00:10:00Z',
            'freshness': 'fresh',
            'listedCount': 2,
            'omittedCount': 0,
            'alerts': [
              _capAlert(expires: '2030-01-03T00:00:00Z'),
              _capAlert(id: 'expired', expires: '2025-12-31T00:00:00Z'),
            ],
          },
        );

        final feed = await repository.weatherAlerts();

        expect(feed.items, hasLength(1));
        expect(feed.items.single.id, 'urn:bmkg:alert:2030:1');
        expect(feed.items.single.lifecycle, 'active');
        expect(feed.items.single.severity, 'Severe');
        expect(feed.items.single.certainty, 'Likely');
        expect(feed.items.single.areas, ['Kota Padang']);
        expect(feed.items.single.geocodes, ['13.71']);
        expect(feed.items.single.senderName, 'BMKG');
      },
    );

    test(
      'rejects non-public CAP data if it crosses the Edge contract',
      () async {
        final repository = SupabaseOfficialDataRepository.withGetter(
          (dataset, {parameters}) async => {
            'fetchedAt': '2030-01-01T00:10:00Z',
            'freshness': 'fresh',
            'listedCount': 1,
            'omittedCount': 0,
            'alerts': [_capAlert(scope: 'Private')],
          },
        );

        await expectLater(repository.weatherAlerts(), throwsFormatException);
      },
    );
  });
}

Map<String, Object?> _forecastPayload(String adm4) => {
  'fetchedAt': '2030-01-01T00:10:00Z',
  'issuedAt': '2030-01-01T00:00:00Z',
  'freshness': 'fresh',
  'location': {
    'adm4': adm4,
    'village': 'Purus',
    'district': 'Padang Barat',
    'regency': 'Kota Padang',
    'province': 'Sumatera Barat',
    'timezone': 'WIB',
  },
  'forecasts': [
    {
      'time': '2030-01-01T03:00:00Z',
      'localTime': '10:00',
      'description': 'Hujan ringan',
      'temperatureC': 27,
      'humidityPercent': 82,
    },
  ],
};

Map<String, Object?> _capAlert({
  String id = 'urn:bmkg:alert:2030:1',
  String scope = 'Public',
  String expires = '2030-01-03T00:00:00Z',
}) => {
  'title': 'Peringatan dini cuaca BMKG',
  'description': 'Hujan lebat berpotensi terjadi.',
  'cap': {
    'id': id,
    'status': 'Actual',
    'scope': scope,
    'test': false,
    'messageType': 'Alert',
    'headline': 'Hujan lebat',
    'description': 'Hujan lebat berpotensi terjadi.',
    'lifecycle': 'active',
    'severity': 'Severe',
    'urgency': 'Expected',
    'certainty': 'Likely',
    'references': null,
    'sent': '2030-01-01T00:00:00Z',
    'effective': '2030-01-01T00:00:00Z',
    'senderName': 'BMKG',
    'event': 'Contoh cuaca',
    'expires': expires,
    'areas': [
      {
        'description': 'Kota Padang',
        'geocode': [
          {'name': 'ADM2', 'value': '13.71'},
        ],
      },
    ],
    'sourceUrl': 'https://www.bmkg.go.id/alerts/nowcast/id',
  },
};
