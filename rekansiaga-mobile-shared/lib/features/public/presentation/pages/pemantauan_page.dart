import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../reports/data/region_repository.dart';
import '../../../official_data/data/official_data_repository.dart';
import '../../../official_data/presentation/providers/official_data_provider.dart';
import '../../../reports/presentation/providers/submit_report_provider.dart';
import '../../../../core/motion/motion_tokens.dart';
import '../../data/watched_area_store.dart';
import '../../data/public_event_repository.dart';
import '../providers/public_event_provider.dart';
import '../widgets/watched_areas_panel.dart';

class PemantauanPage extends ConsumerStatefulWidget {
  const PemantauanPage({super.key, this.onOpenMap});

  final VoidCallback? onOpenMap;

  @override
  ConsumerState<PemantauanPage> createState() => _PemantauanPageState();
}

class _PemantauanPageState extends ConsumerState<PemantauanPage> {
  static const _forecastPreferenceKey = 'rekansiaga.forecast-region.v1';
  final _summaryKey = GlobalKey();
  final _forecastKey = GlobalKey();
  final _alertsKey = GlobalKey();
  final _earthquakeKey = GlobalKey();
  final _eventsKey = GlobalKey();
  final _watchedKey = GlobalKey();
  AdministrativeRegion? _province;
  AdministrativeRegion? _regency;
  AdministrativeRegion? _district;
  AdministrativeRegion? _village;
  bool _forecastRequested = false;
  String? _locationNotice;
  String _monitoringCode = '13.71';
  String _monitoringName = 'Seluruh Kota Padang';
  String _eventKind = '';
  String _eventStatus = '';
  String _eventSearch = '';
  String _eventSort = 'updated';
  int _eventPage = 1;
  final _eventSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_restoreForecastVillage());
  }

  @override
  void dispose() {
    _eventSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final earthquakes = ref.watch(officialEarthquakeFeedProvider);
    final warnings = ref.watch(officialWeatherAlertsProvider);
    final provinces = ref.watch(officialWestSumatraProvincesProvider);
    final westSumatra = provinces.asData?.value
        .where((item) => item.code == '13')
        .firstOrNull;
    final monitoringRegencies = ref.watch(
      officialRegionChildrenProvider(westSumatra?.id ?? ''),
    );
    final monitoringRegenciesByCode = <String, AdministrativeRegion>{
      for (final item in monitoringRegencies.asData?.value ?? const [])
        if (item.code != '13') item.code: item,
    };
    final monitoringRegency = monitoringRegencies.asData?.value
        .where(
          (item) =>
              _monitoringCode == item.code ||
              _monitoringCode.startsWith('${item.code}.'),
        )
        .firstOrNull;
    final monitoringDistricts = ref.watch(
      officialRegionChildrenProvider(monitoringRegency?.id ?? ''),
    );
    final regencies = ref.watch(
      officialRegionChildrenProvider(_province?.id ?? ''),
    );
    final districts = ref.watch(
      officialRegionChildrenProvider(_regency?.id ?? ''),
    );
    final villages = ref.watch(
      officialRegionChildrenProvider(_district?.id ?? ''),
    );
    final selectedAdm4 = _village?.code ?? '';
    final forecast = ref.watch(
      officialForecastProvider(_forecastRequested ? selectedAdm4 : ''),
    );
    final events = ref.watch(
      publicEventPageProvider((
        regionCode: _monitoringCode,
        kind: _eventKind,
        status: _eventStatus,
        search: _eventSearch,
        sort: _eventSort,
        page: _eventPage,
      )),
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    key: const ValueKey('monitoring-back-button'),
                    tooltip: 'Kembali',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/'),
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.surfaceContainerLow,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemantauan Kebencanaan',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Data resmi BMKG dipisahkan dari laporan masyarakat dan observasi uji.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang data resmi',
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _sectionJump('Ringkasan', _summaryKey),
                  _sectionJump('Prakiraan', _forecastKey),
                  _sectionJump('Peringatan resmi', _alertsKey),
                  _sectionJump('Gempa', _earthquakeKey),
                  _sectionJump('Kejadian', _eventsKey),
                  _sectionJump('RekanPantau', _watchedKey),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                key: _summaryKey,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ringkasan pemantauan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wilayah: $_monitoringName. Cakupan mengikuti data yang benar-benar diterbitkan sumber; data kosong atau tidak tersedia bukan jaminan aman.',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Status BMKG · Gempa: ${earthquakes.isLoading
                            ? 'memuat'
                            : earthquakes.hasError
                            ? 'tidak tersedia'
                            : earthquakes.hasValue
                            ? earthquakes.value!.freshness
                            : 'tidak diketahui'} · Peringatan: ${warnings.isLoading
                            ? 'memuat'
                            : warnings.hasError
                            ? 'tidak tersedia'
                            : warnings.hasValue
                            ? warnings.value!.freshness
                            : 'tidak diketahui'}',
                      ),
                      TextButton(
                        onPressed: () => _jumpTo(_forecastKey),
                        child: const Text('Lihat prakiraan'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              KeyedSubtree(
                key: _watchedKey,
                child: MotionReveal(
                  child: WatchedAreasPanel(
                    onSelectForForecast: _selectWatchedForecast,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wilayah pemantauan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Aktif: $_monitoringName. Cakupan administratif tidak berarti semua data cuaca tersedia.',
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _monitoringCode == '13'
                            ? '13'
                            : monitoringRegenciesByCode.containsKey(
                                monitoringRegency?.code,
                              )
                            ? monitoringRegency!.code
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Kabupaten / kota',
                        ),
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                            value: '13',
                            child: Text('Seluruh Sumatera Barat'),
                          ),
                          ...monitoringRegenciesByCode.values.map(
                            (item) => DropdownMenuItem(
                              value: item.code,
                              child: Text(
                                item.code == '13.71'
                                    ? 'Seluruh Kota Padang'
                                    : item.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: monitoringRegencies.hasValue
                            ? (code) {
                                final item = monitoringRegencies.value!
                                    .where((row) => row.code == code)
                                    .firstOrNull;
                                setState(() {
                                  _monitoringCode = code ?? '13.71';
                                  _monitoringName = code == '13'
                                      ? 'Seluruh Sumatera Barat'
                                      : item?.name ?? 'Seluruh Kota Padang';
                                });
                              }
                            : null,
                      ),
                      if (monitoringRegency != null) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue:
                              _monitoringCode == monitoringRegency.code
                              ? ''
                              : _monitoringCode,
                          decoration: const InputDecoration(
                            labelText: 'Kecamatan',
                          ),
                          isExpanded: true,
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text('Seluruh ${monitoringRegency.name}'),
                            ),
                            ..._uniqueRegionsByCode(
                              monitoringDistricts.asData?.value ?? const [],
                            ).map(
                              (item) => DropdownMenuItem(
                                value: item.code,
                                child: Text(item.name),
                              ),
                            ),
                          ],
                          onChanged: monitoringDistricts.hasValue
                              ? (code) {
                                  final item = monitoringDistricts.value!
                                      .where((row) => row.code == code)
                                      .firstOrNull;
                                  setState(() {
                                    _monitoringCode =
                                        item?.code ?? monitoringRegency.code;
                                    _monitoringName =
                                        item?.name ?? monitoringRegency.name;
                                  });
                                }
                              : null,
                        ),
                      ],
                      if (monitoringRegencies.hasError ||
                          monitoringDistricts.hasError)
                        const Text(
                          'Direktori wilayah belum dapat dimuat lengkap. Coba tarik halaman untuk memperbarui.',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Gempa bumi',
                key: _earthquakeKey,
                sourceUrl:
                    earthquakes.asData?.value.sourceUrl ??
                    'https://data.bmkg.go.id/gempabumi/',
                child: earthquakes.when(
                  loading: () =>
                      const _LoadingState(label: 'Memuat data BMKG…'),
                  error: (error, stack) => _ErrorState(
                    message: 'Data gempa belum tersedia. Status tidak diketahui; ini bukan pernyataan aman.',
                    onRetry: () =>
                        ref.invalidate(officialEarthquakeFeedProvider),
                  ),
                  data: (feed) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Episenter dalam kotak konteks Sumatera Barat, termasuk perairan sekitar. Ini tidak membuktikan dampak di $_monitoringName atau potensi tsunami.',
                      ),
                      const SizedBox(height: 8),
                      _FreshnessBadge(value: feed.freshness),
                      const SizedBox(height: 8),
                      Text('Pengambilan data: ${_utc(feed.fetchedAt)}'),
                      if (feed.items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Belum ada rekaman gempa pada respons BMKG. Ini bukan penilaian risiko atau jaminan aman.',
                          ),
                        ),
                      ...feed.items
                          .where(_regionalEarthquake)
                          .take(5)
                          .map((item) => _earthquakeTile(context, item)),
                      if (!feed.items.any(_regionalEarthquake))
                        Text(
                          'Tidak ada episenter dalam kotak konteks regional pada ${feed.items.length} rekaman feed yang diperiksa. Ini bukan penilaian aman.',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Peringatan dini cuaca',
                key: _alertsKey,
                sourceUrl:
                    warnings.asData?.value.sourceUrl ??
                    'https://www.bmkg.go.id/alerts/nowcast/id',
                child: warnings.when(
                  loading: () =>
                      const _LoadingState(label: 'Memuat feed dan CAP BMKG…'),
                  error: (error, stack) => _ErrorState(
                    message: 'Status peringatan tidak diketahui karena feed BMKG tidak tersedia. Periksa sumber resmi.',
                    onRetry: () =>
                        ref.invalidate(officialWeatherAlertsProvider),
                  ),
                  data: (feed) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar utama hanya memuat CAP yang menyebut $_monitoringName pada area. Pesan provinsi tanpa rincian setempat adalah konteks, bukan peringatan setempat.',
                      ),
                      const SizedBox(height: 8),
                      _FreshnessBadge(value: feed.freshness),
                      const SizedBox(height: 8),
                      Text('Pengambilan data: ${_utc(feed.fetchedAt)}'),
                      if (feed.freshness == 'stale')
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Data peringatan lama disembunyikan; status terkini tidak diketahui.',
                          ),
                        )
                      else if (feed.items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Tidak ada CAP Actual/Public yang berlaku pada respons saat ini. Ini bukan penilaian risiko atau jaminan aman.',
                          ),
                        ),
                      if (feed.omittedCount > 0)
                        Text(
                          '${feed.omittedCount} rujukan CAP lain tidak dimuat pada daftar ini.',
                        ),
                      if (feed.freshness == 'fresh' &&
                          feed.items.isEmpty &&
                          feed.listedCount > 0)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Feed mencantumkan rujukan, tetapi tidak ada CAP Actual/Public yang masih berlaku dan berhasil diverifikasi. Status terkini tidak diketahui.',
                          ),
                        ),
                      ...feed.items
                          .where(
                            (item) =>
                                feed.freshness == 'fresh' &&
                                item.lifecycle == 'active' &&
                                item.isCurrent &&
                                item.isCurrent &&
                                _capRelevance(
                                      item,
                                      _monitoringName,
                                      _monitoringCode,
                                      monitoringRegency?.name,
                                    ) ==
                                    'direct',
                          )
                          .map((item) => _alertTile(context, item)),
                      if (feed.freshness == 'fresh' &&
                          _monitoringCode != '13' &&
                          feed.items.any(
                            (item) =>
                                _capRelevance(
                                  item,
                                  _monitoringName,
                                  _monitoringCode,
                                  monitoringRegency?.name,
                                ) ==
                                'province_context',
                          ))
                        Text(
                          'Ada pesan CAP tingkat Sumatera Barat, tetapi cakupan $_monitoringName tidak dapat dipastikan dari area yang tersedia. Periksa sumber BMKG.',
                        ),
                      if (feed.freshness == 'fresh' &&
                          feed.items.isNotEmpty &&
                          !feed.items.any(
                            (item) =>
                                item.lifecycle == 'active' &&
                                item.isCurrent &&
                                _capRelevance(
                                      item,
                                      _monitoringName,
                                      _monitoringCode,
                                      monitoringRegency?.name,
                                    ) ==
                                    'direct',
                          ))
                        Text(
                          'Tidak ditemukan peringatan aktif yang secara tegas mencakup $_monitoringName dalam CAP yang berhasil diperiksa. Ini bukan jaminan aman.',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Prakiraan cuaca wilayah',
                key: _forecastKey,
                sourceUrl:
                    forecast.asData?.value?.sourceUrl ??
                    'https://data.bmkg.go.id/prakiraan-cuaca/',
                child: MotionReveal(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Wilayah prakiraan independen dari wilayah pemantauan dan lokasi GPS. BMKG menyediakan prakiraan hanya untuk desa/nagari ADM4 yang tepat; satu desa tidak mewakili kabupaten atau kota.',
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _checkDeviceLocation,
                        icon: const Icon(Icons.my_location),
                        label: const Text('Lokasi Saya'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _province = null;
                          _regency = null;
                          _district = null;
                          _village = null;
                          _forecastRequested = false;
                          _locationNotice =
                              'Pilih wilayah baru melalui direktori di bawah.';
                          unawaited(_persistForecastRegion(null));
                        }),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Pilih Wilayah Lain'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _jumpTo(_watchedKey),
                        icon: const Icon(Icons.bookmarks_outlined),
                        label: const Text('Pilih dari RekanPantau'),
                      ),
                      if (_locationNotice != null) Text(_locationNotice!),
                      const SizedBox(height: 12),
                      _regionDropdown(
                        label: 'Provinsi',
                        options: provinces,
                        value: _province,
                        onChanged: (value) => setState(() {
                          _province = value;
                          _regency = null;
                          _district = null;
                          _village = null;
                          _forecastRequested = false;
                          unawaited(_persistForecastRegion(value));
                        }),
                        onRetry: () => ref.invalidate(
                          officialWestSumatraProvincesProvider,
                        ),
                      ),
                      _regionDropdown(
                        label: 'Kabupaten / Kota',
                        options: regencies,
                        value: _regency,
                        enabled: _province != null,
                        onChanged: (value) => setState(() {
                          _regency = value;
                          _district = null;
                          _village = null;
                          _forecastRequested = false;
                          unawaited(_persistForecastRegion(value));
                        }),
                        onRetry: () => ref.invalidate(
                          officialRegionChildrenProvider(_province?.id ?? ''),
                        ),
                      ),
                      _regionDropdown(
                        label: 'Kecamatan',
                        options: districts,
                        value: _district,
                        enabled: _regency != null,
                        onChanged: (value) => setState(() {
                          _district = value;
                          _village = null;
                          _forecastRequested = false;
                          unawaited(_persistForecastRegion(value));
                        }),
                        onRetry: () => ref.invalidate(
                          officialRegionChildrenProvider(_regency?.id ?? ''),
                        ),
                      ),
                      _regionDropdown(
                        label: 'Desa / Kelurahan',
                        options: villages,
                        value: _village,
                        enabled: _district != null,
                        onChanged: (value) => setState(() {
                          _village = value;
                          _forecastRequested = false;
                          unawaited(_persistForecastRegion(value));
                        }),
                        onRetry: () => ref.invalidate(
                          officialRegionChildrenProvider(_district?.id ?? ''),
                        ),
                      ),
                      Text(
                        _village == null
                            ? 'Lokasi prakiraan: belum dipilih sampai desa/nagari.'
                            : 'Lokasi prakiraan: ${[_village!.name, _district?.name, _regency?.name, _province?.name].whereType<String>().join(', ')}',
                      ),
                      Text(
                        'Kode ADM4: ${selectedAdm4.isEmpty ? 'belum dipilih' : selectedAdm4}',
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const ValueKey(
                            'monitoring-load-forecast-button',
                          ),
                          onPressed:
                              _village != null &&
                                  RegExp(r'^\d{2}\.\d{2}\.\d{2}\.\d{4}$')
                                      .hasMatch(selectedAdm4)
                              ? () => setState(() => _forecastRequested = true)
                              : null,
                          child: const Text('Tampilkan prakiraan BMKG'),
                        ),
                      ),
                      if (_forecastRequested)
                        forecast.when(
                          loading: () => const _LoadingState(
                            label: 'Memuat prakiraan BMKG…',
                          ),
                          error: (error, stack) => _ErrorState(
                            message: 'Prakiraan tidak tersedia untuk kode ini. Status cuaca tidak diketahui.',
                            onRetry: () => ref.invalidate(
                              officialForecastProvider(selectedAdm4),
                            ),
                          ),
                          data: (data) =>
                              data == null || data.adm4 != selectedAdm4
                              ? const SizedBox.shrink()
                              : _forecastView(context, data),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Laporan Masyarakat',
                sourceUrl: 'https://rekan-siaga.id/pemantauan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daftar laporan individual per wilayah belum tersedia melalui reader publik di aplikasi. Status laporan pribadi hanya dapat dilihat pemilik menggunakan kredensial pelacakan.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () => context.push('/submit-report'),
                          child: const Text('Kirim laporan'),
                        ),
                        OutlinedButton(
                          onPressed: () => context.push('/my-reports'),
                          child: const Text('Lacak laporan saya'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              KeyedSubtree(
                key: _eventsKey,
                child: _publishedEventsSection(context, events),
              ),
              const SizedBox(height: 14),
              const SizedBox(height: 16),
              Text(
                'Data mengikuti penerbit dan waktu sumber. RekanSiaga tidak menghitung tingkat risiko dari panel ini dan informasi yang tidak tersedia tidak berarti lokasi aman.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('monitoring-open-map-button'),
                  onPressed: widget.onOpenMap ?? () => context.go('/?tab=2'),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Buka Peta'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _publishedEventsSection(
    BuildContext context,
    AsyncValue<PublicEventPage> events,
  ) {
    final query = (
      regionCode: _monitoringCode,
      kind: _eventKind,
      status: _eventStatus,
      search: _eventSearch,
      sort: _eventSort,
      page: _eventPage,
    );
    return _sectionCard(
      context,
      title: 'Kejadian terbit',
      sourceUrl: '',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar kejadian publik terkurasi RekanSiaga. Verifikasi kejadian berbeda dari status laporan warga dan bukan pengganti peringatan resmi.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _eventSearchController,
            maxLength: 120,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Cari kejadian',
              suffixIcon: IconButton(
                tooltip: 'Cari kejadian',
                onPressed: () => setState(() {
                  _eventSearch = _eventSearchController.text.trim();
                  _eventPage = 1;
                }),
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (value) => setState(() {
              _eventSearch = value.trim();
              _eventPage = 1;
            }),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _eventSort,
            decoration: const InputDecoration(labelText: 'Urutkan'),
            items: const [
              DropdownMenuItem(
                value: 'updated',
                child: Text('Pembaruan terbaru'),
              ),
              DropdownMenuItem(
                value: 'occurred',
                child: Text('Waktu kejadian terbaru'),
              ),
            ],
            onChanged: (value) => setState(() {
              _eventSort = value ?? 'updated';
              _eventPage = 1;
            }),
          ),
          const SizedBox(height: 8),
          events.when(
            loading: () =>
                const _LoadingState(label: 'Memuat kejadian publik…'),
            error: (error, stack) => _ErrorState(
              message: 'Feed kejadian publik belum dapat dimuat. Informasi resmi BMKG di atas tetap berasal dari sumbernya sendiri.',
              onRetry: () => ref.invalidate(publicEventPageProvider(query)),
            ),
            data: (feed) {
              final kinds = <String>{_eventKind, ...feed.kinds}..remove('');
              final pages = (feed.total / 12).ceil();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _eventKind,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jenis kejadian',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Semua jenis'),
                      ),
                      ...kinds.map(
                        (kind) =>
                            DropdownMenuItem(value: kind, child: Text(kind)),
                      ),
                    ],
                    onChanged: (value) => setState(() {
                      _eventKind = value ?? '';
                      _eventPage = 1;
                    }),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _eventStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Status kejadian',
                    ),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('Semua status')),
                      DropdownMenuItem(
                        value: 'unknown',
                        child: Text('Belum diketahui'),
                      ),
                      DropdownMenuItem(
                        value: 'ongoing',
                        child: Text('Berlangsung'),
                      ),
                      DropdownMenuItem(
                        value: 'resolved',
                        child: Text('Selesai'),
                      ),
                    ],
                    onChanged: (value) => setState(() {
                      _eventStatus = value ?? '';
                      _eventPage = 1;
                    }),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${feed.total} kejadian · ${feed.regionsCount} wilayah berbeda${feed.updatedAt == null ? '' : ' · diperbarui ${_utc(feed.updatedAt!)} UTC'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (feed.events.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Belum ada kejadian terbit yang cocok dengan filter ini. Daftar kosong bukan penilaian risiko atau jaminan aman.',
                      ),
                    )
                  else
                    ...feed.events.map(
                      (event) => _PublicEventCard(event: event),
                    ),
                  if (pages > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Halaman $_eventPage dari $pages'),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Halaman sebelumnya',
                                onPressed: _eventPage > 1
                                    ? () => setState(() => _eventPage--)
                                    : null,
                                icon: const Icon(Icons.chevron_left),
                              ),
                              IconButton(
                                tooltip: 'Halaman berikutnya',
                                onPressed: _eventPage < pages
                                    ? () => setState(() => _eventPage++)
                                    : null,
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(officialEarthquakeFeedProvider);
    ref.invalidate(officialWeatherAlertsProvider);
    ref.invalidate(
      publicEventPageProvider((
        regionCode: _monitoringCode,
        kind: _eventKind,
        status: _eventStatus,
        search: _eventSearch,
        sort: _eventSort,
        page: _eventPage,
      )),
    );
    if (_forecastRequested && _village != null) {
      ref.invalidate(officialForecastProvider(_village!.code));
    }
  }

  Widget _sectionJump(String label, GlobalKey key) =>
      ActionChip(label: Text(label), onPressed: () => _jumpTo(key));

  void _jumpTo(GlobalKey key) {
    final target = key.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _checkDeviceLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(
          () => _locationNotice = 'Layanan lokasi mati. Pilih wilayah manual; GPS tidak diperlukan.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(
          () => _locationNotice = 'Izin lokasi tidak tersedia. Pemilihan wilayah manual tetap berfungsi.',
        );
        return;
      }
      // Do not guess ADM4: no verified reverse-geocoding API is configured.
      await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (mounted) {
        setState(
          () => _locationNotice = 'Lokasi perangkat terdeteksi, tetapi belum dapat dicocokkan dengan desa atau nagari. Pilih wilayah secara manual.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _locationNotice =
              'Lokasi perangkat tidak tersedia. Pilih wilayah secara manual.',
        );
      }
    }
  }

  Future<void> _selectWatchedForecast(WatchedArea area) async {
    try {
      final path = await ref
          .read(administrativeRegionSourceProvider)
          .fetchWestSumatraPath(area.regionCode);
      if (!mounted) return;
      setState(() {
        _province = path.isNotEmpty ? path[0] : null;
        _regency = path.length > 1 ? path[1] : null;
        _district = path.length > 2 ? path[2] : null;
        _village = path.length > 3 ? path[3] : null;
        _forecastRequested = _village != null;
        _locationNotice = _village == null
            ? 'Favorit ${area.label} dipilih. Pilih kecamatan dan desa/nagari untuk meminta prakiraan ADM4.'
            : null;
      });
      await _persistForecastRegion(path.isEmpty ? null : path.last);
      _jumpTo(_forecastKey);
    } catch (_) {
      if (mounted) {
        setState(
          () => _locationNotice = 'Wilayah favorit tidak cocok dengan direktori canonical. Pilih secara manual.',
        );
      }
    }
  }

  Future<void> _restoreForecastVillage() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encoded = preferences.getString(_forecastPreferenceKey);
      if (encoded == null) return;
      final value = jsonDecode(encoded);
      if (value is! Map<String, dynamic>) throw const FormatException();
      final code =
          value['regionCode']?.toString() ?? value['adm4']?.toString() ?? '';
      final adm4 = value['adm4']?.toString() ?? '';
      final regionId = value['regionId']?.toString() ?? '';
      if (!_isWestSumatraRegionCode(code)) {
        throw const FormatException();
      }
      final path = await ref
          .read(administrativeRegionSourceProvider)
          .fetchWestSumatraPath(code);
      if (path.isEmpty || path.last.id != regionId) {
        await preferences.remove(_forecastPreferenceKey);
        return;
      }
      if (!mounted) return;
      setState(() {
        _province = path.isNotEmpty ? path[0] : null;
        _regency = path.length > 1 ? path[1] : null;
        _district = path.length > 2 ? path[2] : null;
        _village = path.length > 3 ? path[3] : null;
        _forecastRequested = _village != null && adm4 == code;
      });
    } catch (_) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_forecastPreferenceKey);
    }
  }

  Future<void> _persistForecastRegion(AdministrativeRegion? region) async {
    final preferences = await SharedPreferences.getInstance();
    if (region == null || !_isWestSumatraRegionCode(region.code)) {
      await preferences.remove(_forecastPreferenceKey);
      return;
    }
    final adm4 = region.level == 'village' ? region.code : '';
    await preferences.setString(
      _forecastPreferenceKey,
      jsonEncode({
        'regionId': region.id,
        'regionCode': region.code,
        'adm4': adm4,
      }),
    );
  }

  bool _isWestSumatraRegionCode(String code) =>
      RegExp(r'^(?:13|13\.\d{2}|13\.\d{2}\.\d{2}|13\.\d{2}\.\d{2}\.\d{4})$')
          .hasMatch(code);

  Widget _regionDropdown({
    required String label,
    required AsyncValue<List<AdministrativeRegion>> options,
    required AdministrativeRegion? value,
    required ValueChanged<AdministrativeRegion?> onChanged,
    required VoidCallback onRetry,
    bool enabled = true,
  }) {
    return options.when(
      loading: () => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: const LinearProgressIndicator(),
        ),
      ),
      error: (error, stack) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(child: Text('$label belum dapat dimuat.')),
            IconButton(
              tooltip: 'Coba muat $label lagi',
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
      data: (items) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<AdministrativeRegion>(
          key: ValueKey(
            '$label:${items.map((region) => region.code).join(',')}',
          ),
          initialValue: items.contains(value) ? value : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(growable: false),
          onChanged: enabled ? onChanged : null,
        ),
      ),
    );
  }

  List<AdministrativeRegion> _uniqueRegionsByCode(
    List<AdministrativeRegion> regions,
  ) {
    final seenCodes = <String>{};
    return regions
        .where((region) => seenCodes.add(region.code))
        .toList(growable: false);
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required String sourceUrl,
    required Widget child,
    Key? key,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      key: key,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            if (sourceUrl.isNotEmpty)
              TextButton.icon(
                onPressed: _safeBmkgUrl(sourceUrl)
                    ? () => launchUrl(
                        Uri.parse(sourceUrl),
                        mode: LaunchMode.externalApplication,
                      )
                    : null,
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Buka sumber BMKG'),
              ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _earthquakeTile(BuildContext context, OfficialEarthquake item) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.public, color: colorScheme.primary),
      title: Text('M ${item.magnitude.toStringAsFixed(1)} · ${item.area}'),
      subtitle: Text(
        '${_utc(item.occurredAt)} UTC · Kedalaman ${item.depth ?? 'tidak tersedia'}\n'
        'Koordinat ${item.latitude}, ${item.longitude}'
        '${item.officialStatement == null ? '' : '\nPernyataan BMKG: ${item.officialStatement}'}'
        '${item.felt == null ? '' : '\nDirasakan: ${item.felt}'}',
      ),
      isThreeLine: true,
    );
  }

  Widget _alertTile(BuildContext context, OfficialCapAlert item) {
    final colorScheme = Theme.of(context).colorScheme;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      leading: Icon(
        Icons.warning_amber_rounded,
        color: item.lifecycle == 'active'
            ? colorScheme.error
            : colorScheme.tertiary,
      ),
      title: Text(item.headline),
      subtitle: Text(
        '${item.senderName.isEmpty ? 'BMKG' : item.senderName} · ${item.status} · ${item.lifecycle == 'active' ? 'Aktif' : 'Terjadwal'} · dikirim ${_utc(item.sentAt)} UTC',
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.event.isNotEmpty) Text('Peristiwa: ${item.event}'),
              if (item.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(item.description),
              ],
              const SizedBox(height: 6),
              Text(
                'Message type: ${item.messageType} · Scope: ${item.scope} · TEST: ${item.isTest ? 'ya' : 'tidak'}',
              ),
              Text(
                'Severity ${item.severity} · Urgency ${item.urgency} · Certainty ${item.certainty}',
              ),
              Text(
                'Berlaku ${item.effectiveAt == null ? 'mulai tidak tersedia' : 'mulai ${_utc(item.effectiveAt!)} UTC'} sampai ${_utc(item.expiresAt)} UTC.',
              ),
              Text('Area CAP: ${item.areas.join('; ')}'),
              if (item.references != null)
                Text('Referensi CAP: ${item.references}'),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _safeBmkgUrl(item.sourceUrl)
                      ? () => launchUrl(
                          Uri.parse(item.sourceUrl),
                          mode: LaunchMode.externalApplication,
                        )
                      : null,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Buka peringatan resmi BMKG'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _forecastView(BuildContext context, OfficialForecast forecast) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FreshnessBadge(value: forecast.freshness),
          const SizedBox(height: 8),
          Text(
            '${forecast.village}, ${forecast.district}, ${forecast.regency}, ${forecast.province}',
          ),
          Text(
            'Diterima: ${_wib(forecast.fetchedAt)} WIB · '
            'Diterbitkan BMKG: ${forecast.issuedAt == null ? 'waktu tidak tersedia' : '${_wib(forecast.issuedAt!)} WIB'} · Zona waktu prakiraan: ${forecast.timezone}',
          ),
          Text(
            'Periode prakiraan yang diterima: ${forecast.items.length} waktu.',
          ),
          if (forecast.items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'BMKG tidak mengembalikan periode prakiraan untuk ADM4 ini. Status cuaca tidak diketahui.',
              ),
            ),
          ...forecast.items
              .take(8)
              .map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.description),
                  subtitle: Text(
                    '${item.localTime ?? _utc(item.time)} ${item.localTime == null ? 'UTC' : forecast.timezone} · '
                    '${item.temperatureC?.toString() ?? 'suhu tidak tersedia'}°C · '
                    'kelembapan ${item.humidityPercent?.toString() ?? 'tidak tersedia'}%'
                    '${item.windSpeedKmh == null ? '' : ' · angin ${item.windSpeedKmh} km/jam${item.windDirection == null ? '' : ' ${item.windDirection}'}'}'
                    '${item.cloudPercent == null ? '' : ' · awan ${item.cloudPercent}%'}'
                    '${item.visibility == null ? '' : ' · jarak pandang ${item.visibility}'}',
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _PublicEventCard extends StatelessWidget {
  const _PublicEventCard({required this.event});

  final PublicEvent event;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final verification = switch (event.verificationStatus) {
      'source_confirmed' => 'Dikonfirmasi sumber',
      'staff_verified' => 'Diverifikasi staf',
      _ => 'Belum dikonfirmasi',
    };
    final status = switch (event.eventStatus) {
      'ongoing' => 'Berlangsung',
      'resolved' => 'Selesai',
      _ => 'Belum diketahui',
    };
    return Card(
      margin: const EdgeInsets.only(top: 10),
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(event.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Chip(label: Text(event.kind)),
                Chip(label: Text(verification)),
                Chip(label: Text(status)),
              ],
            ),
            Text('${event.regionName} · ${_utc(event.updatedAt)} UTC'),
            if (event.occurredAt != null)
              Text('Waktu kejadian: ${_utc(event.occurredAt!)} UTC'),
            if (event.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(event.description),
            ],
            const SizedBox(height: 8),
            Text(
              'Sumber: ${event.sourceName} · ${event.sourceType == 'official_api'
                  ? 'sumber resmi'
                  : event.sourceType == 'manual'
                  ? 'publikasi staf'
                  : 'jenis sumber tidak tersedia'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (event.sourceUrl != null)
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(event.sourceUrl!),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Buka sumber'),
              ),
          ],
        ),
      ),
    );
  }
}

bool _regionalEarthquake(OfficialEarthquake item) =>
    item.latitude >= -3.8 &&
    item.latitude <= 1.4 &&
    item.longitude >= 97.5 &&
    item.longitude <= 102.6;

String _capRelevance(
  OfficialCapAlert item,
  String name,
  String code,
  String? parentName,
) {
  final areas = item.areas
      .map(
        (area) =>
            area.toLowerCase().split(',').map((part) => part.trim()).toList(),
      )
      .toList();
  final codeMatch = item.geocodes.any(
    (areaCode) => areaCode == code || areaCode.startsWith('$code.'),
  );
  if (codeMatch) return 'direct';
  if (code == '13') {
    return areas.any((area) => area.contains('sumatera barat'))
        ? 'direct'
        : 'none';
  }
  if (code.split('.').length == 3) {
    final district = name.toLowerCase();
    final parent = parentName?.toLowerCase() ?? '';
    if (parent.isNotEmpty &&
        areas.any(
          (area) =>
              area.contains(parent) &&
              (area.contains(district) || area.contains('kecamatan $district')),
        )) {
      return 'direct';
    }
  } else {
    final city = name.toLowerCase().replaceFirst(RegExp(r'^seluruh\s+'), '');
    if (areas.any((area) => area.contains(city))) {
      return 'direct';
    }
  }
  return areas.any((area) => area.contains('sumatera barat'))
      ? 'province_context'
      : 'none';
}

class _FreshnessBadge extends StatelessWidget {
  const _FreshnessBadge({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) {
    final fresh = value == 'fresh';
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      label: fresh
          ? 'Sumber BMKG berhasil diperbarui'
          : 'Data BMKG tersimpan, sumber belum diperbarui',
      child: Chip(
        avatar: Icon(
          fresh ? Icons.verified_outlined : Icons.schedule,
          size: 18,
          color: fresh ? colorScheme.primary : colorScheme.tertiary,
        ),
        label: Text(
          fresh ? 'Sumber berhasil diperbarui' : 'Cache lama; cek sumber',
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(label)),
    ],
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(message),
      TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Coba lagi'),
      ),
    ],
  );
}

String _utc(DateTime value) => value
    .toUtc()
    .toIso8601String()
    .replaceFirst('T', ' ')
    .replaceFirst('.000Z', 'Z');

String _wib(DateTime value) => value
    .toUtc()
    .add(const Duration(hours: 7))
    .toIso8601String()
    .replaceFirst('T', ' ')
    .replaceFirst(RegExp(r'\.\d{3}'), '')
    .replaceFirst(RegExp(r'Z$'), '');

bool _safeBmkgUrl(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https') return false;
  if (uri.host == 'data.bmkg.go.id') {
    return uri.path == '/gempabumi/' || uri.path == '/prakiraan-cuaca/';
  }
  return uri.host == 'www.bmkg.go.id' &&
      (uri.path == '/alerts/nowcast/id' ||
          uri.path.startsWith('/alerts/nowcast/id/'));
}
