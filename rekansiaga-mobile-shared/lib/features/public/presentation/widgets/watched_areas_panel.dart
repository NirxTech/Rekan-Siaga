// ignore_for_file: curly_braces_in_flow_control_structures

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/device_location_access.dart';
import '../../data/rekanpantau_reader.dart';
import '../../data/watched_area_store.dart';
import 'rekanpantau_daily_summary.dart';
import 'rekanpantau_notification_center.dart';
import 'watched_area_region_picker.dart';
import '../../../../core/motion/motion_tokens.dart';

class WatchedAreasPanel extends ConsumerStatefulWidget {
  const WatchedAreasPanel({super.key, this.onSelectForForecast});

  final ValueChanged<WatchedArea>? onSelectForForecast;

  @override
  ConsumerState<WatchedAreasPanel> createState() => _WatchedAreasPanelState();
}

class _WatchedAreasPanelState extends ConsumerState<WatchedAreasPanel> {
  final _store = SharedPreferencesWatchedAreaStore();
  final _labelController = TextEditingController();
  List<WatchedArea> _areas = const [];
  WatchedArea? _editing;
  bool _showEditor = false;
  WatchedAreaRegionSelection? _region;
  bool _loading = true;
  bool _saving = false;
  bool _locationBusy = false;
  String? _error;
  String? _readerError;
  RekanPantauSnapshot? _snapshot;
  bool _readerLoading = false;
  String? _detailAreaId;
  String? _notice;
  String _origin = 'SAVED_AREA';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await _store.list();
      if (!mounted) return;
      setState(() {
        _areas = rows;
        _error = null;
        _loading = false;
      });
      unawaited(_loadReader(rows));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Wilayah tersimpan tidak dapat dibaca. Data lama tidak diubah.';
        _loading = false;
      });
    }
  }

  Future<void> _loadReader(List<WatchedArea> areas) async {
    if (areas.isEmpty) {
      if (mounted)
        setState(() {
          _snapshot = null;
          _readerError = null;
          _readerLoading = false;
        });
      return;
    }
    setState(() {
      _snapshot = null;
      _readerError = null;
      _readerLoading = true;
    });
    try {
      final payload = areas
          .map(
            (area) => <String, Object?>{
              'id': area.id,
              'region_id': area.regionId,
              'region_code': area.regionCode,
              'admin_level': area.adminLevel,
            },
          )
          .toList(growable: false);
      final snapshot = await RekanPantauReaderRepository(
        Supabase.instance.client,
      ).fetch(payload);
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _readerLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _readerError = 'Reader wilayah belum tersedia dari backend bersama.';
        _readerLoading = false;
      });
    }
  }

  void _beginEdit([WatchedArea? area]) {
    setState(() {
      _editing = area;
      _showEditor = true;
      _labelController.text = area?.label ?? '';
      _region = area == null
          ? null
          : WatchedAreaRegionSelection(
              regionId: area.regionId,
              regionCode: area.regionCode,
              regionName: area.regionName,
              adminLevel: area.adminLevel,
            );
      _origin = area?.locationOrigin ?? 'SAVED_AREA';
      _notice = null;
      _error = null;
    });
  }

  Future<void> _requestDeviceLocation() async {
    setState(() {
      _locationBusy = true;
      _notice = 'Meminta izin lokasi perangkat…';
    });
    final result = await requestDeviceLocationAccess(
      serviceEnabled: Geolocator.isLocationServiceEnabled,
      checkPermission: Geolocator.checkPermission,
      requestPermission: Geolocator.requestPermission,
      readPosition: () async {
        // Use the device location only for an explicit permission check.
        // Coordinates are deliberately discarded; no reverse-geocoding API is wired.
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 10),
          ),
        );
      },
    );
    if (!mounted) return;
    setState(() {
      _locationBusy = false;
      if (result == DeviceLocationAccessResult.granted) {
        _origin = 'DEVICE';
        _notice = 'Izin diberikan. Pilih wilayah canonical yang sesuai di bawah; koordinat GPS tidak disimpan.';
      } else {
        _origin = 'MANUAL';
        _notice = switch (result) {
          DeviceLocationAccessResult.denied =>
            'Izin lokasi ditolak. Wilayah tetap dapat dipilih secara manual.',
          DeviceLocationAccessResult.deniedForever => 'Izin lokasi ditolak permanen. Aktifkan dari pengaturan perangkat atau pilih wilayah manual.',
          DeviceLocationAccessResult.serviceDisabled =>
            'Layanan lokasi mati. Wilayah tetap dapat dipilih secara manual.',
          _ => 'Lokasi perangkat tidak tersedia. Wilayah tetap dapat dipilih secara manual.',
        };
      }
    });
  }

  Future<void> _save() async {
    final selected = _region;
    final label = _labelController.text.trim();
    if (selected == null || label.isEmpty) {
      setState(
        () => _notice = 'Isi label dan pilih wilayah canonical Sumatera Barat.',
      );
      return;
    }
    final input = WatchedAreaInput(
      regionId: selected.regionId,
      regionCode: selected.regionCode,
      regionName: selected.regionName,
      adminLevel: selected.adminLevel,
      label: label,
      locationOrigin: _origin,
    );
    setState(() => _saving = true);
    try {
      final rows = _editing == null
          ? await _store.add(input)
          : await _store.update(_editing!.id, input);
      if (!mounted) return;
      setState(() {
        _areas = rows;
        _editing = null;
        _showEditor = false;
        _region = null;
        _saving = false;
        _notice = 'Wilayah disimpan di perangkat ini. Tidak disinkronkan ke perangkat lain.';
        _error = null;
      });
      _labelController.clear();
      unawaited(_loadReader(rows));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _remove(WatchedArea area) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus wilayah pantauan?'),
        content: Text('“${area.label}” akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final rows = await _store.remove(area.id);
      if (!mounted) return;
      setState(() {
        _areas = rows;
        _notice = 'Wilayah dihapus dari perangkat ini.';
        _error = null;
      });
      unawaited(_loadReader(rows));
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'Wilayah tidak dapat dihapus dari penyimpanan lokal.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bookmark_outline, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wilayah Pantauan Saya',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Simpan wilayah penting, termasuk tempat tinggal keluarga. Tersimpan lokal pada perangkat ini.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!_showEditor)
                  IconButton.filledTonal(
                    tooltip: 'Tambah wilayah pantauan',
                    onPressed: _loading || _areas.length >= maxWatchedAreas
                        ? null
                        : () => _beginEdit(),
                    icon: const Icon(Icons.add),
                  ),
              ],
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(),
              ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: colors.error)),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba muat ulang'),
              ),
            ],
            if (_notice != null) ...[
              const SizedBox(height: 8),
              Text(_notice!, style: Theme.of(context).textTheme.bodySmall),
            ],
            if (!_loading &&
                _areas.isEmpty &&
                _editing == null &&
                _error == null) ...[
              const SizedBox(height: 16),
              const Text(
                'Belum ada wilayah. Tambahkan rumah, tempat kerja, atau wilayah keluarga yang ingin dipantau.',
              ),
            ],
            MotionExpansion(
              open: _showEditor,
              child: _showEditor ? _editor(context) : const SizedBox.shrink(),
            ),
            if (_areas.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._areas.map((area) {
                final readout = _snapshot?.areas
                    .where((row) => row.areaId == area.id)
                    .firstOrNull;
                return Card(
                  color: colors.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.place_outlined, color: colors.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    area.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(area.regionName),
                                  Text(
                                    'Kode ${area.regionCode} · ${_levelLabel(area.adminLevel)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Kelola ${area.label}',
                              onSelected: (value) => value == 'edit'
                                  ? _beginEdit(area)
                                  : unawaited(_remove(area)),
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Ubah'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (widget.onSelectForForecast != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => widget.onSelectForForecast!(area),
                              icon: const Icon(Icons.cloud_outlined),
                              label: const Text('Gunakan untuk prakiraan'),
                            ),
                          ),
                        const SizedBox(height: 8),
                        if (_readerLoading) const LinearProgressIndicator(),
                        if (_readerError != null) ...[
                          Text(
                            'Koneksi atau reader backend tidak tersedia. Data live tidak ditampilkan; periksa koneksi lalu coba lagi.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          TextButton.icon(
                            onPressed: _readerLoading
                                ? null
                                : () => unawaited(_loadReader(_areas)),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                        if (readout != null) ...[
                          Text(
                            'Prakiraan: ${_forecastSummary(readout.forecast)}',
                          ),
                          Text(
                            'Peringatan BMKG: ${_sourceStatus(readout.warnings)} · ${_items(readout.warnings).length} cocok',
                          ),
                          Text(
                            'Gempa konteks Sumatera Barat: ${_sourceStatus(readout.earthquakes)} · ${_items(readout.earthquakes).length} dalam cakupan feed',
                          ),
                          Text(
                            'Kejadian terbit: ${_sourceStatus(readout.events)} · ${_items(readout.events).length} cocok',
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => setState(
                                () => _detailAreaId = _detailAreaId == area.id
                                    ? null
                                    : area.id,
                              ),
                              icon: Icon(
                                _detailAreaId == area.id
                                    ? Icons.expand_less
                                    : Icons.open_in_new,
                              ),
                              label: Text(
                                _detailAreaId == area.id
                                    ? 'Tutup detail'
                                    : 'Lihat Detail',
                              ),
                            ),
                          ),
                          if (_detailAreaId == area.id)
                            _details(context, readout),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              RekanPantauDailySummary(
                areas: _areas,
                snapshot: _snapshot,
                loading: _readerLoading,
                unavailable: _readerError != null,
                onRetry: () => unawaited(_loadReader(_areas)),
              ),
              RekanPantauNotificationCenter(
                areas: _areas,
                snapshot: _snapshot,
                loading: _readerLoading,
                unavailable: _readerError != null,
              ),
            ],
            if (_areas.length >= maxWatchedAreas)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Batas lokal $maxWatchedAreas wilayah tercapai. Hapus satu wilayah untuk menambahkan yang lain.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 6),
            if (_snapshot != null)
              Text(
                'Snapshot backend bersama dibuat ${_wib(_snapshot!.snapshotAt.toIso8601String())}. Ketiadaan data tidak berarti wilayah aman.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }

  Widget _editor(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _editing == null ? 'Tambah wilayah' : 'Ubah wilayah',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _labelController,
            maxLength: 60,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Nama / label pribadi',
              hintText: 'Contoh: Rumah Orang Tua',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _saving || _locationBusy
                    ? null
                    : () {
                        setState(() {
                          _origin = 'SAVED_AREA';
                          _notice = null;
                        });
                      },
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pilih manual'),
              ),
              OutlinedButton.icon(
                onPressed: _saving || _locationBusy
                    ? null
                    : _requestDeviceLocation,
                icon: const Icon(Icons.my_location),
                label: Text(
                  _locationBusy
                      ? 'Memeriksa lokasi…'
                      : 'Gunakan lokasi perangkat',
                ),
              ),
            ],
          ),
          if (_origin == 'DEVICE')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Pilih wilayah administrasi yang sesuai secara manual. Koordinat tidak disimpan dan tidak ada API reverse-geocoding terverifikasi.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 8),
          WatchedAreaRegionPicker(
            key: ValueKey(
              'watched-region-${_editing?.id ?? 'new'}-${_editing?.regionCode ?? ''}',
            ),
            initialCode: _editing?.regionCode,
            onChanged: (selection) => setState(() => _region = selection),
          ),
          if (_region != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Kode canonical ${_region!.regionCode} · ${_region!.regionName}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_error!, style: TextStyle(color: colors.error)),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed:
                    _saving ||
                        _region == null ||
                        _labelController.text.trim().isEmpty
                    ? null
                    : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Simpan'),
              ),
              TextButton(
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _editing = null;
                        _showEditor = false;
                        _region = null;
                        _notice = null;
                        _error = null;
                      }),
                child: const Text('Batal'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _sourceStatus(Map<String, dynamic> source) =>
      switch (source['status']) {
        'available' => 'tersedia',
        'empty' => 'tidak ada data cocok pada feed yang dibaca',
        'stale' => 'sumber stale',
        'not_covered' => 'tidak tercakup pada tingkat ini',
        _ => 'sumber tidak tersedia',
      };

  List<Map<String, dynamic>> _items(Map<String, dynamic> source) {
    final rows = source['items'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .toList(growable: false);
  }

  String _forecastSummary(Map<String, dynamic> source) {
    if (source['status'] == 'not_covered')
      return 'BMKG memerlukan kode ADM4; tidak memakai titik pengganti.';
    final rows = _items(source);
    if (source['status'] != 'available' || rows.isEmpty)
      return _sourceStatus(source);
    return '${rows.first['description'] ?? 'Deskripsi tidak tersedia'} · ${rows.first['temperatureC'] ?? '—'}°C';
  }

  String _wib(String? value) {
    final parsed = value == null ? null : DateTime.tryParse(value)?.toUtc();
    if (parsed == null) return 'tidak tersedia';
    final local = parsed.add(const Duration(hours: 7));
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)} WIB';
  }

  Widget _sourceLine(String title, Map<String, dynamic> source) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      '$title: ${_sourceStatus(source)} · ${source['source']} · diambil ${_wib(source['fetchedAt'] as String?)}${source['freshness'] == 'stale' ? ' · stale' : ''}',
    ),
  );

  Widget _details(BuildContext context, WatchedAreaReadout readout) {
    final forecast = readout.forecast;
    final warnings = readout.warnings;
    final earthquakes = readout.earthquakes;
    final events = readout.events;
    final forecastItems = _items(forecast);
    final warningItems = _items(warnings);
    final quakeItems = _items(earthquakes);
    final eventItems = _items(events);
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sourceLine('Prakiraan BMKG', forecast),
          if (forecast['coverage'] == 'ONE_ADM4')
            Text(
              'Cakupan satu ADM4 ${forecast['adm4']}; diterbitkan ${_wib(forecast['issuedAt'] as String?)}.',
            ),
          if (forecastItems.isEmpty && forecast['status'] == 'not_covered')
            const Text(
              'Prakiraan BMKG tersedia per desa/kelurahan. Satu titik tidak digunakan untuk mewakili area lebih luas.',
            ),
          ...forecastItems.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                '${_wib(item['time'] as String?)} · ${item['description']} · ${item['temperatureC'] ?? '—'}°C · kelembapan ${item['humidityPercent'] ?? '—'}%',
              ),
            ),
          ),
          _openSource(forecast['sourceUrl'] as String?),
          const Divider(),
          _sourceLine('Peringatan BMKG', warnings),
          ...warningItems.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] as String? ?? 'Peringatan BMKG',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(item['description'] as String? ?? ''),
                  Text(
                    'Cakupan ${((item['areaDescriptions'] as List?) ?? const []).join('; ')} · ${item['relevance']}',
                  ),
                  Text(
                    'Status CAP ${item['lifecycle']} · severity ${item['severity']} · urgency ${item['urgency']} · certainty ${item['certainty']}.',
                  ),
                  Text(
                    'Penerbit ${item['publisher']} · dikirim ${_wib(item['sentAt'] as String?)} · efektif ${_wib(item['effectiveAt'] as String?)} · kedaluwarsa ${_wib(item['expiresAt'] as String?)}',
                  ),
                  _openSource(item['sourceUrl'] as String?),
                ],
              ),
            ),
          ),
          const Divider(),
          _sourceLine('Gempa konteks Sumatera Barat', earthquakes),
          Text(
            earthquakes['coverageNote'] as String? ??
                'Konteks regional, bukan penilaian dampak lokal.',
          ),
          ...quakeItems.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'M ${item['magnitude']} · ${item['area']} · terjadi ${_wib(item['occurredAt'] as String?)} · ${item['depth'] ?? 'kedalaman tidak tersedia'}',
              ),
            ),
          ),
          _openSource(earthquakes['sourceUrl'] as String?),
          const Divider(),
          _sourceLine('Kejadian terbit', events),
          ...eventItems.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] as String? ?? 'Kejadian',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    '${item['disasterType']} · ${item['regionName']} · ${item['eventStatus']} · ${item['verificationStatus']}',
                  ),
                  Text(item['description'] as String? ?? ''),
                  Text(
                    'Waktu kejadian ${_wib(item['occurredAt'] as String?)} · diterbitkan ${item['publishedAt'] == null ? 'tidak disediakan oleh feed' : _wib(item['publishedAt'] as String?)} · diperbarui ${_wib(item['updatedAt'] as String?)} · ${item['publisher']}',
                  ),
                  _openSource(item['sourceUrl'] as String?),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _openSource(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    if (uri == null || !{'http', 'https'}.contains(uri.scheme))
      return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () async {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      icon: const Icon(Icons.open_in_new, size: 16),
      label: const Text('Buka sumber asli'),
    );
  }

  String _levelLabel(String level) => switch (level) {
    'province' => 'Provinsi',
    'regency_city' => 'Kabupaten / kota',
    'district' => 'Kecamatan',
    'village' => 'Desa / kelurahan / nagari',
    _ => 'Tingkat wilayah tidak diketahui',
  };
}
