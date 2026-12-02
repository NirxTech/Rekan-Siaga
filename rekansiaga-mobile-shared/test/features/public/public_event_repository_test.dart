import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/public/data/public_event_repository.dart';

void main() {
  test(
    'uses the public event feed contract and maps its safe fields',
    () async {
      Map<String, Object?>? requested;
      final repository = PublicEventRepository.withGetter((parameters) async {
        requested = parameters;
        return {
          'total': 1,
          'regions_count': 1,
          'updated_at': '2026-11-22T03:00:00Z',
          'kinds': ['Banjir'],
          'items': [
            {
              'id': 'event-1',
              'title': 'Genangan terpantau',
              'description': 'Informasi publik terkurasi.',
              'disaster_type': 'Banjir',
              'occurred_at': '2026-11-22T02:30:00Z',
              'source_updated_at': '2026-11-22T03:00:00Z',
              'updated_at': '2026-11-22T02:45:00Z',
              'event_status': 'ongoing',
              'verification_status': 'source_confirmed',
              'event_updates': [
                {'recorded_at': '2026-11-22T03:00:00Z'},
              ],
              'regions': {'name': 'Kuranji'},
              'data_sources': {
                'name': 'BMKG',
                'source_type': 'official_api',
                'official_url': 'https://www.bmkg.go.id/',
              },
              'event_locations': const [],
            },
          ],
        };
      });

      final page = await repository.fetchPage(
        const PublicEventPageRequest(
          regionCode: '13.71',
          kind: 'Banjir',
          status: 'ongoing',
          search: 'genangan',
          sort: 'occurred',
          page: 2,
        ),
      );

      expect(requested, {
        'p_region_code': '13.71',
        'p_kind': 'Banjir',
        'p_status': 'ongoing',
        'p_search': 'genangan',
        'p_sort': 'occurred',
        'p_page': 2,
        'p_page_size': 12,
      });
      expect(page.total, 1);
      expect(page.events.single.verificationStatus, 'source_confirmed');
      expect(page.events.single.updatedAt, DateTime.utc(2026, 11, 22, 3));
      expect(page.events.single.sourceUrl, 'https://www.bmkg.go.id/');
    },
  );

  test('rejects an unbounded page request before calling the feed', () async {
    var requested = false;
    final repository = PublicEventRepository.withGetter((_) async {
      requested = true;
      return const {};
    });

    await expectLater(
      repository.fetchPage(
        const PublicEventPageRequest(
          regionCode: '',
          kind: '',
          status: '',
          search: '',
          page: 1,
          pageSize: 1000,
        ),
      ),
      throwsArgumentError,
    );
    expect(requested, isFalse);
  });
}
