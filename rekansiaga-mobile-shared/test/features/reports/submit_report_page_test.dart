import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:rekansiaga/features/reports/domain/entities/report.dart';
import 'package:rekansiaga/features/reports/domain/entities/report_submission.dart';
import 'package:rekansiaga/features/reports/domain/entities/submitted_report.dart';
import 'package:rekansiaga/features/reports/domain/repositories/report_submission_repository.dart';
import 'package:rekansiaga/features/reports/data/region_repository.dart';
import 'package:rekansiaga/features/reports/data/repositories/report_submission_repository_impl.dart';
import 'package:rekansiaga/features/reports/presentation/pages/submit_report_page.dart';
import 'package:rekansiaga/features/reports/presentation/providers/submit_report_provider.dart';
import 'package:rekansiaga/features/reports/presentation/widgets/turnstile_challenge.dart';

void main() {
  final originalGeolocatorPlatform = GeolocatorPlatform.instance;

  setUp(() {
    GeolocatorPlatform.instance = _FakeGeolocatorPlatform();
  });

  tearDown(() {
    GeolocatorPlatform.instance = originalGeolocatorPlatform;
  });

  testWidgets('validates required fields and submits report', (tester) async {
    final repository = _FakeReportSubmissionRepository();
    final router = _createRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportSubmissionRepositoryProvider.overrideWithValue(repository),
          administrativeRegionSourceProvider.overrideWithValue(
            _FakeAdministrativeRegionSource(),
          ),
          turnstileChallengeBuilderProvider.overrideWithValue(
            ({required action, required onToken}) => TextButton(
              onPressed: () => onToken('test-turnstile-token-1234567890'),
              child: const Text('Verifikasi uji'),
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka form laporan'));
    await tester.pumpAndSettle();
    await _selectRequiredRegions(tester);
    await _selectDisasterType(tester);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('report-location-visual-field')),
          )
          .controller
          ?.text,
      '-6.2, 106.8',
    );
    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Judul wajib diisi.'), findsOneWidget);
    expect(find.text('Deskripsi wajib diisi.'), findsOneWidget);
    expect(repository.submission, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('report-title-field')),
      ' Banjir ',
    );
    await _performVerification(tester);
    await tester.enterText(
      find.byKey(const ValueKey('report-description-field')),
      ' Kondisi banjir cukup parah ',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('report-privacy-consent')),
    );
    await tester.tap(find.byKey(const ValueKey('report-privacy-consent')));
    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(repository.submission?.title, 'Banjir');
    expect(repository.submission?.reportType, 'Banjir');
    expect(repository.submission?.description, 'Kondisi banjir cukup parah');
    expect(repository.submission?.latitude, -6.2);
    expect(repository.submission?.longitude, 106.8);
    expect(repository.submission?.coordinatesWkt, 'POINT(106.8 -6.2)');
    expect(repository.status, ReportStatus.submitted);
    expect(repository.trackingCode, isEmpty);
    expect(find.text('RK2.TEST-CREDENTIAL'), findsOneWidget);
    expect(find.byType(SubmitReportPage), findsOneWidget);
    expect(find.text('Laporan berhasil dikirim'), findsOneWidget);
    router.dispose();
  });

  testWidgets('shows loading and error for failed submissions', (tester) async {
    final completer = Completer<SubmittedReport>();
    final repository = _FakeReportSubmissionRepository(
      result: completer.future,
    );
    final router = _createRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportSubmissionRepositoryProvider.overrideWithValue(repository),
          administrativeRegionSourceProvider.overrideWithValue(
            _FakeAdministrativeRegionSource(),
          ),
          turnstileChallengeBuilderProvider.overrideWithValue(
            ({required action, required onToken}) => TextButton(
              onPressed: () => onToken('test-turnstile-token-1234567890'),
              child: const Text('Verifikasi uji'),
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka form laporan'));
    await tester.pumpAndSettle();
    await _selectRequiredRegions(tester);
    await tester.enterText(
      find.byKey(const ValueKey('report-title-field')),
      'Banjir',
    );
    await _selectDisasterType(tester);
    await tester.enterText(
      find.byKey(const ValueKey('report-description-field')),
      'Air semakin meningkat',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('report-privacy-consent')),
    );
    await tester.tap(find.byKey(const ValueKey('report-privacy-consent')));
    await _performVerification(tester);
    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.completeError(
      const ReportSubmissionException(
        'Koneksi terputus; jangan kirim ulang.',
        uncertain: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('jangan kirim ulang'), findsOneWidget);
    expect(find.byType(SubmitReportPage), findsOneWidget);
    router.dispose();
  });
}

Future<void> _performVerification(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Mulai verifikasi keamanan'));
  await tester.tap(find.text('Mulai verifikasi keamanan'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Verifikasi uji'));
  await tester.tap(find.widgetWithText(TextButton, 'Verifikasi uji'));
  await tester.pumpAndSettle();
}

GoRouter _createRouter() {
  return GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => context.push('/submit-report'),
              child: const Text('Buka form laporan'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/submit-report',
        builder: (context, state) => const SubmitReportPage(),
      ),
    ],
  );
}

Future<void> _selectRequiredRegions(WidgetTester tester) async {
  final labels = [
    'Provinsi Contoh',
    'Kota Contoh',
    'Kecamatan Contoh',
    'Desa Contoh',
  ];
  for (var index = 0; index < labels.length; index++) {
    final dropdown = find
        .byType(DropdownButtonFormField<AdministrativeRegion>)
        .at(index);
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(labels[index]).last);
    await tester.pumpAndSettle();
  }
}

Future<void> _selectDisasterType(WidgetTester tester) async {
  final dropdown = find.byKey(const ValueKey('report-type-field'));
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Banjir').last);
  await tester.pumpAndSettle();
}

class _FakeReportSubmissionRepository implements ReportSubmissionRepository {
  _FakeReportSubmissionRepository({this.result});

  final Future<SubmittedReport>? result;
  ReportSubmission? submission;
  ReportStatus? status;
  String? trackingCode;

  @override
  Future<SubmittedReport> submitReport({
    required ReportSubmission submission,
    required String trackingCode,
    required ReportStatus status,
  }) {
    this.submission = submission;
    this.trackingCode = trackingCode;
    this.status = status;
    return result ??
        Future.value(
          SubmittedReport(
            id: 'report-id',
            trackingCode: 'RS-0123456789ABCDEF',
            trackingCredential: 'RK2.TEST-CREDENTIAL',
            credentialSaved: true,
            title: submission.title,
            description: submission.description,
            reportType: submission.reportType,
            status: status,
          ),
        );
  }
}

class _FakeAdministrativeRegionSource implements AdministrativeRegionSource {
  @override
  Future<List<AdministrativeRegion>> fetchProvinces() async => const [
    AdministrativeRegion(
      id: 'province',
      code: 'P',
      name: 'Provinsi Contoh',
      level: 'PROVINSI',
    ),
  ];

  @override
  Future<List<AdministrativeRegion>> fetchChildren(String parentId) async {
    final region = switch (parentId) {
      'province' => const AdministrativeRegion(
        id: 'city',
        code: 'C',
        name: 'Kota Contoh',
        level: 'KOTA',
        parentId: 'province',
      ),
      'city' => const AdministrativeRegion(
        id: 'district',
        code: 'D',
        name: 'Kecamatan Contoh',
        level: 'KECAMATAN',
        parentId: 'city',
      ),
      'district' => const AdministrativeRegion(
        id: 'village',
        code: 'V',
        name: 'Desa Contoh',
        level: 'DESA',
        parentId: 'district',
      ),
      _ => null,
    };
    return region == null ? const [] : [region];
  }
}

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    longitude: 106.8,
    latitude: -6.2,
    timestamp: DateTime(2026),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}
