import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../official_data/presentation/providers/official_data_provider.dart';
import '../../../reports/data/region_repository.dart';
import '../../../reports/presentation/providers/submit_report_provider.dart';

class WatchedAreaRegionSelection {
  const WatchedAreaRegionSelection({
    required this.regionId,
    required this.regionCode,
    required this.regionName,
    required this.adminLevel,
  });

  final String regionId;
  final String regionCode;
  final String regionName;
  final String adminLevel;
}

class WatchedAreaRegionPicker extends ConsumerStatefulWidget {
  const WatchedAreaRegionPicker({
    super.key,
    this.initialCode,
    required this.onChanged,
  });

  final String? initialCode;
  final ValueChanged<WatchedAreaRegionSelection?> onChanged;

  @override
  ConsumerState<WatchedAreaRegionPicker> createState() =>
      _WatchedAreaRegionPickerState();
}

class _WatchedAreaRegionPickerState
    extends ConsumerState<WatchedAreaRegionPicker> {
  List<AdministrativeRegion> _path = const [];
  bool _loadingPath = false;
  String? _pathError;

  @override
  void initState() {
    super.initState();
    _hydrate(widget.initialCode);
  }

  @override
  void didUpdateWidget(covariant WatchedAreaRegionPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCode != widget.initialCode) {
      _hydrate(widget.initialCode);
    }
  }

  Future<void> _hydrate(String? code) async {
    if (code == null || code.isEmpty) {
      setState(() {
        _path = const [];
        _pathError = null;
        _loadingPath = false;
      });
      return;
    }
    setState(() {
      _loadingPath = true;
      _pathError = null;
    });
    try {
      final path = await ref
          .read(administrativeRegionSourceProvider)
          .fetchWestSumatraPath(code);
      if (!mounted) return;
      setState(() {
        _path = path;
        _loadingPath = false;
      });
      _emit(path);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _path = const [];
        _loadingPath = false;
        _pathError = 'Kode wilayah tersimpan tidak ditemukan di direktori.';
      });
      widget.onChanged(null);
    }
  }

  void _emit(List<AdministrativeRegion> path) {
    if (path.isEmpty) {
      widget.onChanged(null);
      return;
    }
    final selected = path.last;
    final names = path.map((item) => item.code == '13.71' ? 'Kota Padang' : item.name);
    widget.onChanged(WatchedAreaRegionSelection(
      regionId: selected.id,
      regionCode: selected.code,
      regionName: names.join(', '),
      adminLevel: switch (selected.level) {
        'province' => 'province',
        'regency' || 'city' => 'regency_city',
        'district' => 'district',
        'village' => 'village',
        _ => '',
      },
    ));
  }

  List<AdministrativeRegion> _uniqueByCode(List<AdministrativeRegion> rows) {
    final seen = <String>{};
    return rows.where((row) => seen.add(row.code)).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final province = ref
        .watch(officialWestSumatraProvincesProvider)
        .asData
        ?.value
        .firstOrNull;
    final municipalities = ref.watch(
      officialRegionChildrenProvider(province?.id ?? ''),
    );
    final regency = _path.length > 1 ? _path[1] : null;
    final districts = ref.watch(
      officialRegionChildrenProvider(regency?.id ?? ''),
    );
    final district = _path.length > 2 ? _path[2] : null;
    final villages = ref.watch(
      officialRegionChildrenProvider(district?.id ?? ''),
    );
    final canonicalCities = _uniqueByCode(municipalities.asData?.value ?? const [])
        .where((item) => item.code != '13')
        .toList(growable: false);

    return Column(
      children: [
        if (_loadingPath) const LinearProgressIndicator(),
        DropdownButtonFormField<String>(
          key: ValueKey('watched-regency-${_path.map((row) => row.code).join('-')}'),
          initialValue: _path.length > 1 ? _path[1].code : _path.length == 1 ? '13' : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Kabupaten / kota'),
          items: [
            if (province != null)
              const DropdownMenuItem(value: '13', child: Text('Seluruh Sumatera Barat')),
            ...canonicalCities.map((item) => DropdownMenuItem(
              value: item.code,
              child: Text(item.code == '13.71' ? 'Kota Padang' : item.name, overflow: TextOverflow.ellipsis),
            )),
          ],
          onChanged: _loadingPath || municipalities.isLoading
              ? null
              : (code) {
                  if (code == '13' && province != null) {
                    setState(() => _path = [province]);
                    _emit([province]);
                    return;
                  }
                  final item = canonicalCities.where((row) => row.code == code).firstOrNull;
                  final next = item == null ? const <AdministrativeRegion>[] : [province!, item];
                  setState(() => _path = next);
                  _emit(next);
                },
        ),
        if (regency != null)
          DropdownButtonFormField<String>(
            key: ValueKey('watched-district-${_path.map((row) => row.code).join('-')}'),
            initialValue: _path.length > 2 ? _path[2].code : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kecamatan (opsional)'),
            items: [
              DropdownMenuItem(value: regency.code, child: Text('Seluruh ${regency.name}')),
              ..._uniqueByCode(districts.asData?.value ?? const []).map((item) => DropdownMenuItem(value: item.code, child: Text(item.name))),
            ],
            onChanged: districts.isLoading ? null : (code) {
              final item = districts.asData?.value.where((row) => row.code == code).firstOrNull;
              final next = item == null ? _path.take(2).toList() : [..._path.take(2), item];
              setState(() => _path = next);
              _emit(next);
            },
          ),
        if (district != null)
          DropdownButtonFormField<String>(
            key: ValueKey('watched-village-${_path.map((row) => row.code).join('-')}'),
            initialValue: _path.length > 3 ? _path[3].code : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Desa / kelurahan / nagari (opsional)'),
            items: [
              DropdownMenuItem(value: district.code, child: Text('Seluruh ${district.name}')),
              ..._uniqueByCode(villages.asData?.value ?? const []).map((item) => DropdownMenuItem(value: item.code, child: Text(item.name, overflow: TextOverflow.ellipsis))),
            ],
            onChanged: villages.isLoading ? null : (code) {
              final item = villages.asData?.value.where((row) => row.code == code).firstOrNull;
              final next = item == null ? _path.take(3).toList() : [..._path.take(3), item];
              setState(() => _path = next);
              _emit(next);
            },
          ),
        if (_pathError != null) Align(alignment: Alignment.centerLeft, child: Text(_pathError!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        if (municipalities.hasError || districts.hasError || villages.hasError)
          const Align(alignment: Alignment.centerLeft, child: Text('Direktori wilayah gagal dimuat; wilayah belum dapat disimpan.')),
      ],
    );
  }
}
