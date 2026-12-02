// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:rekansiaga/core/routing/app_router.dart';
import 'package:rekansiaga/features/reports/data/region_repository.dart';
import 'package:rekansiaga/features/reports/presentation/providers/submit_report_provider.dart';
import 'package:rekansiaga/features/official_data/data/official_data_repository.dart';
import 'package:rekansiaga/features/official_data/presentation/providers/official_data_provider.dart';
import 'package:rekansiaga/main.dart';

void main() {
  final originalGeolocatorPlatform = GeolocatorPlatform.instance;

  setUp(() {
    GeolocatorPlatform.instance = _FakeGeolocatorPlatform();
  });

  tearDown(() {
    GeolocatorPlatform.instance = originalGeolocatorPlatform;
  });

  testWidgets('app opens on the public home page', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MyApp(
          router: createAppRouter(),
          welcomeFrameReady: Future<void>.value(),
          welcomeLogoReady: Future<void>.value(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, mari bersiap.'), findsOneWidget);
    expect(
      find.text(
        'Informasi yang jelas membantu Anda memahami langkah berikutnya.',
      ),
      findsOneWidget,
    );
    expect(find.text('68%'), findsNothing);
    expect(find.text('Risiko rendah'), findsNothing);
    expect(find.text('Aman'), findsNothing);
    expect(find.text('Panduan Siaga'), findsOneWidget);
    expect(find.text('Pusat darurat'), findsOneWidget);
    expect(find.text('Laporan saya'), findsOneWidget);
    expect(find.text('Akses staf'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Informasi risiko wilayah'), findsOneWidget);
    expect(
      find.text('Penilaian risiko terverifikasi belum tersedia'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Informasi yang tidak tersedia tidak berarti lokasi aman.',
      ),
      findsOneWidget,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Berita Terbaru'), findsOneWidget);
    expect(
      find.textContaining('BNPB Pastikan Dukungan Operasional'),
      findsNothing,
    );
    expect(find.text('Akses cepat'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.text('Masuk Staf'), findsNothing);
    expect(find.textContaining('RekanVision Capture Lab'), findsNothing);
    final newsSeeAllButton = find.widgetWithText(TextButton, 'Lihat semua');
    await tester.ensureVisible(newsSeeAllButton);
    await tester.pumpAndSettle();
    expect(newsSeeAllButton, findsOneWidget);
    expect(tester.getSize(newsSeeAllButton).height, greaterThanOrEqualTo(48));
    expect(
      find.text('You have pushed the button this many times:'),
      findsNothing,
    );
  });

  testWidgets('root route remains on the public main page', (
    WidgetTester tester,
  ) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    router.go(AppRoutes.root);
    await tester.pumpAndSettle();

    expect(find.text('Halo, mari bersiap.'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.root);
    router.dispose();
  });

  testWidgets('map deep link selects the map destination', (tester) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    router.go('/?tab=2');
    await tester.pump();
    await tester.pump();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    router.dispose();
  });

  testWidgets('monitoring deep link back returns to the public home', (
    tester,
  ) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    router.go(AppRoutes.monitoring);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('monitoring-back-button')));
    await tester.pump();
    await tester.pump();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.root);
    router.dispose();
  });

  testWidgets('accessibility settings do not claim unsupported high contrast', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MyApp(
          router: createAppRouter(),
          welcomeFrameReady: Future<void>.value(),
          welcomeLogoReady: Future<void>.value(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aksesibilitas & Bantuan Khusus'));
    await tester.pumpAndSettle();

    expect(find.text('Ukuran Teks'), findsOneWidget);
    expect(find.text('Sangat Besar'), findsOneWidget);
    expect(find.text('Kontras Tinggi'), findsNothing);
  });

  testWidgets('SOS header opens the emergency page and back returns home', (
    tester,
  ) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Darurat'));
    await tester.pumpAndSettle();

    expect(find.text('Pusat Darurat'), findsOneWidget);
    expect(find.text('Ambulans / Medis'), findsOneWidget);
    expect(find.text('119'), findsOneWidget);
    expect(find.text('Kepolisian'), findsOneWidget);
    expect(find.text('110'), findsOneWidget);
    expect(find.text('Pemadam Kebakaran'), findsOneWidget);
    expect(find.text('113'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, mari bersiap.'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.root);
    router.dispose();
  });

  for (final internalPath in [
    '/staff-login',
    '/staff-dashboard',
    '/staff-sentinel',
    '/profile',
    '/report-detail/report-1',
    '/admin/sentinel',
    '/rekanvision-lab',
  ]) {
    testWidgets(
      'legacy internal route $internalPath returns to the public app',
      (tester) async {
        final router = createAppRouter();
        await tester.pumpWidget(
          ProviderScope(child: MaterialApp.router(routerConfig: router)),
        );
        await tester.pumpAndSettle();

        router.go(internalPath);
        await tester.pumpAndSettle();

        expect(find.text('Halo, mari bersiap.'), findsOneWidget);
        expect(find.text('Akses staf'), findsNothing);
        expect(find.text('Masuk Staf'), findsNothing);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.root);
        router.dispose();
      },
    );
  }

  testWidgets('public navigation shows all five tabs', (tester) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          administrativeRegionSourceProvider.overrideWithValue(
            _FakeAdministrativeRegionSource(),
          ),
          officialDataRepositoryProvider.overrideWithValue(
            _FakeOfficialDataRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Informasi'), findsOneWidget);
    expect(find.text('Peta'), findsOneWidget);
    expect(find.text('Lapor'), findsOneWidget);
    expect(find.text('Donasi'), findsOneWidget);

    final bottomNavigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(bottomNavigationBar.destinations, hasLength(5));

    await tester.tap(find.text('Informasi'));
    await tester.pumpAndSettle();
    expect(find.text('Pemantauan Kebencanaan'), findsOneWidget);
    expect(find.text('Analisis Risiko Lokasi Saya'), findsNothing);
    final monitoringLink = find.byKey(
      const ValueKey('information-open-monitoring-button'),
    );
    await tester.ensureVisible(monitoringLink);
    await tester.tap(monitoringLink);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pemantauan Kebencanaan'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('monitoring-back-button')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('monitoring-back-button')));
    await tester.pump();
    expect(find.text('Pemantauan Kebencanaan'), findsOneWidget);

    await tester.tap(find.text('Peta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Peta Bencana'), findsOneWidget);
    expect(find.text('Menunggu data kejadian publik resmi'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(CircleLayer), findsNothing);
    expect(find.byType(MarkerLayer), findsNothing);
    expect(find.byIcon(Icons.warning_amber), findsNothing);
    expect(find.byTooltip('Lokasi saya'), findsOneWidget);

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.initialCenter, const LatLng(-2.548926, 118.0148634));
    expect(map.options.initialZoom, 14.0);
    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(
      tileLayer.urlTemplate,
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    );
    expect(
      tileLayer.tileProvider.headers['User-Agent'],
      'flutter_map (com.example.rekansiaga)',
    );
    await tester.tap(find.byTooltip('Lokasi saya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('user-location-marker')), findsOneWidget);

    await tester.tap(find.text('Donasi'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Berikan bantuan Anda dengan aman dan terpercaya untuk mendukung penanganan bencana.',
      ),
      findsOneWidget,
    );
    expect(find.text('Jumlah Donasi'), findsOneWidget);
    expect(find.text('Metode Pembayaran'), findsOneWidget);
    expect(find.text('Transfer Bank'), findsOneWidget);
    expect(find.text('E-Wallet'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('donation-amount-250000')));
    await tester.pumpAndSettle();
    final eWalletOption = find.byKey(const ValueKey('payment-method-eWallet'));
    await tester.ensureVisible(eWalletOption);
    await tester.pumpAndSettle();
    await tester.tap(eWalletOption);
    await tester.pumpAndSettle();
    await tester.tap(find.text('DANA').last);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    final agreementCheckbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(agreementCheckbox.value, isFalse);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.ensureVisible(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Simulasi donasi belum terhubung ke pembayaran.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Lapor'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan Kejadian'), findsOneWidget);
    router.dispose();
  });

  testWidgets('monitoring map action opens the map tab', (tester) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          administrativeRegionSourceProvider.overrideWithValue(
            _FakeAdministrativeRegionSource(),
          ),
          officialDataRepositoryProvider.overrideWithValue(
            _FakeOfficialDataRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Informasi'));
    await tester.pumpAndSettle();
    final openMonitoring = find.byKey(
      const ValueKey('information-open-monitoring-button'),
    );
    await tester.ensureVisible(openMonitoring);
    expect(openMonitoring.hitTestable(), findsOneWidget);
    await tester.tap(openMonitoring);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      router.routerDelegate.currentConfiguration.matches.last.matchedLocation,
      '/pemantauan',
    );
    expect(find.text('Pemantauan Kebencanaan'), findsOneWidget);

    final openMap = find.byKey(const ValueKey('monitoring-open-map-button'));
    await tester.scrollUntilVisible(
      openMap,
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(openMap, findsOneWidget);
    await tester.ensureVisible(openMap);
    await tester.tap(openMap);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Peta Bencana'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    router.dispose();
  });

  testWidgets('public submit-report route can be opened without staff login', (
    tester,
  ) async {
    final router = createAppRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          administrativeRegionSourceProvider.overrideWithValue(
            _FakeAdministrativeRegionSource(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    router.go(AppRoutes.submitReport);
    await tester.pumpAndSettle();

    expect(find.text('Laporan Kejadian'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.submitReport,
    );
    router.dispose();
  });
}

class _FakeAdministrativeRegionSource implements AdministrativeRegionSource {
  @override
  Future<List<AdministrativeRegion>> fetchProvinces() async => const [];

  @override
  Future<List<AdministrativeRegion>> fetchChildren(String parentId) async =>
      const [];
}

class _FakeOfficialDataRepository implements OfficialDataRepository {
  final _now = DateTime.utc(2030, 2, 1);

  @override
  Future<OfficialSourceFeed<OfficialEarthquake>> earthquakes() async =>
      OfficialSourceFeed(fetchedAt: _now, freshness: 'fresh', items: const []);

  @override
  Future<OfficialSourceFeed<OfficialCapAlert>> weatherAlerts() async =>
      OfficialSourceFeed(fetchedAt: _now, freshness: 'fresh', items: const []);

  @override
  Future<OfficialForecast> forecast(String adm4) async => OfficialForecast(
    village: 'Kelurahan Uji',
    district: 'Kecamatan Uji',
    regency: 'Kota Uji',
    province: 'Sumatera Barat',
    adm4: adm4,
    fetchedAt: _now,
    issuedAt: _now,
    freshness: 'fresh',
    timezone: 'Asia/Jakarta',
    items: const [],
  );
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
    longitude: 100.3204,
    latitude: -0.8198,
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
