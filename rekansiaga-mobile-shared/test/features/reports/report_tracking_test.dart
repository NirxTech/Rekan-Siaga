import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/reports/data/report_tracking.dart';
import 'package:rekansiaga/features/reports/presentation/pages/my_reports_page.dart';

void main() {
  test('saved report records reject corrupt or credential-free local data', () {
    expect(decodeSavedReportRecord('{broken'), isNull);
    expect(decodeSavedReportRecord('[]'), isNull);
    expect(decodeSavedReportRecord('{"title":"Laporan"}'), isNull);
    expect(
      decodeSavedReportRecord('{"credential":7,"access_token":"legacy-token"}'),
      isNull,
    );
    expect(
      decodeSavedReportRecord(
        '{"credential":"","access_token":"legacy-token"}',
      ),
      isNotNull,
    );
    expect(
      decodeSavedReportRecord(
        '{"title":"Laporan","credential":"RK2-test"}',
      )?['title'],
      'Laporan',
    );
  });

  test('parses the shared Gateway status and ordered history contract', () {
    final result = ReportTrackingSnapshot.fromJson({
      'status': 'under_review',
      'created_at': '2026-11-14T01:00:00Z',
      'updated_at': '2026-11-14T02:00:00+00:00',
      'history': [
        {'status': 'unverified', 'changed_at': '2026-11-14T01:00:00Z'},
        {'status': 'under_review', 'changed_at': '2026-11-14T02:00:00Z'},
      ],
    });

    expect(result.status, 'under_review');
    expect(result.createdAt.toUtc(), DateTime.utc(2026, 11, 14, 1));
    expect(result.updatedAt.toUtc(), DateTime.utc(2026, 11, 14, 2));
    expect(result.history.map((event) => event.status), [
      'unverified',
      'under_review',
    ]);
  });

  test(
    'rejects unknown status, missing history, and malformed history time',
    () {
      final base = {
        'status': 'unverified',
        'created_at': '2026-11-14T01:00:00Z',
        'updated_at': '2026-11-14T02:00:00Z',
        'history': <Map<String, String>>[],
      };
      expect(
        () => ReportTrackingSnapshot.fromJson({...base, 'status': 'safe'}),
        throwsFormatException,
      );
      expect(
        () => ReportTrackingSnapshot.fromJson({...base, 'history': null}),
        throwsFormatException,
      );
      expect(
        () => ReportTrackingSnapshot.fromJson({
          ...base,
          'history': [
            {'status': 'verified', 'changed_at': 'unknown'},
          ],
        }),
        throwsFormatException,
      );
    },
  );
}
