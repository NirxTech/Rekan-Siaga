import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/reports/data/region_repository.dart';

class _RegionDirectory implements AdministrativeRegionSource {
  _RegionDirectory(this.rows);
  final List<AdministrativeRegion> rows;

  @override
  Future<List<AdministrativeRegion>> fetchProvinces() async => rows
      .where((item) => item.parentId == null)
      .toList(growable: false);

  @override
  Future<List<AdministrativeRegion>> fetchChildren(String parentId) async =>
      rows.where((item) => item.parentId == parentId).toList(growable: false);
}

const _westSumatraMunicipalities = <(String, String, String)>[
  ('13.06', 'Kabupaten Agam', 'regency'),
  ('13.10', 'Kabupaten Dharmasraya', 'regency'),
  ('13.09', 'Kabupaten Kepulauan Mentawai', 'regency'),
  ('13.07', 'Kabupaten Lima Puluh Kota', 'regency'),
  ('13.05', 'Kabupaten Padang Pariaman', 'regency'),
  ('13.08', 'Kabupaten Pasaman', 'regency'),
  ('13.12', 'Kabupaten Pasaman Barat', 'regency'),
  ('13.01', 'Kabupaten Pesisir Selatan', 'regency'),
  ('13.03', 'Kabupaten Sijunjung', 'regency'),
  ('13.02', 'Kabupaten Solok', 'regency'),
  ('13.11', 'Kabupaten Solok Selatan', 'regency'),
  ('13.04', 'Kabupaten Tanah Datar', 'regency'),
  ('13.75', 'Kota Bukittinggi', 'city'),
  ('13.71', 'Kota Padang', 'city'),
  ('13.74', 'Kota Padang Panjang', 'city'),
  ('13.77', 'Kota Pariaman', 'city'),
  ('13.76', 'Kota Payakumbuh', 'city'),
  ('13.73', 'Kota Sawahlunto', 'city'),
  ('13.72', 'Kota Solok', 'city'),
];

void main() {
  test('maps the shared public.regions contract without legacy columns', () {
    final region = AdministrativeRegion.fromMap({
      'id': 'region-id',
      'parent_id': 'parent-id',
      'code': '13.71.09.1007',
      'name': 'Kuranji',
      'region_type': 'village',
    });

    expect(region.id, 'region-id');
    expect(region.parentId, 'parent-id');
    expect(region.code, '13.71.09.1007');
    expect(region.name, 'Kuranji');
    expect(region.level, 'village');
    expect(region.type, 'village');
  });

  test('public province options expose only the canonical Sumatera Barat root', () {
    final options = westSumatraProvinceOptions([
      const AdministrativeRegion(
        id: 'sumbar', code: '13', name: 'Sumatera Barat', level: 'province',
      ),
      const AdministrativeRegion(
        id: 'other', code: '32', name: 'Provinsi lain fixture', level: 'province',
      ),
    ]);
    expect(options.map((item) => item.code), ['13']);
  });

  test('all 19 canonical municipality fixtures resolve four-level fixture paths', () async {
    const province = AdministrativeRegion(
      id: 'sumbar', code: '13', name: 'Sumatera Barat', level: 'province',
    );
    final rows = <AdministrativeRegion>[province];
    for (var index = 0; index < _westSumatraMunicipalities.length; index++) {
      final (code, name, level) = _westSumatraMunicipalities[index];
      final regionId = 'municipality-$code';
      final districtCode = '$code.01';
      final districtId = 'district-$code';
      rows.add(AdministrativeRegion(
        id: regionId, parentId: province.id, code: code, name: name, level: level,
      ));
      rows.add(AdministrativeRegion(
        id: districtId, parentId: regionId, code: districtCode,
        name: 'Kecamatan fixture $name', level: 'district',
      ));
      rows.add(AdministrativeRegion(
        id: 'village-$code', parentId: districtId,
        code: '$districtCode.1001', name: 'Nagari fixture $name', level: 'village',
      ));
    }
    rows.add(const AdministrativeRegion(
      id: 'other-province', code: '32', name: 'Provinsi fixture', level: 'province',
    ));
    rows.add(const AdministrativeRegion(
      id: 'foreign-region', parentId: 'other-province', code: '32.01',
      name: 'Wilayah di luar Sumbar', level: 'regency',
    ));
    final source = _RegionDirectory(rows);
    expect(_westSumatraMunicipalities, hasLength(19));
    for (final (code, _, _) in _westSumatraMunicipalities) {
      final path = await source.fetchWestSumatraPath('$code.01.1001');
      expect(path.map((item) => item.code), ['13', code, '$code.01', '$code.01.1001']);
    }
    await expectLater(source.fetchWestSumatraPath('32.01'), throwsFormatException);
  });
}
