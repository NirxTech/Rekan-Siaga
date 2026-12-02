import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/routing/app_router.dart';
import '../../../dashboard/presentation/providers/active_reports_provider.dart';
import '../../data/region_repository.dart';
import '../providers/submit_report_provider.dart';
import '../widgets/turnstile_challenge.dart';

class SubmitReportPage extends ConsumerStatefulWidget {
  const SubmitReportPage({this.onSubmitted, super.key});

  final VoidCallback? onSubmitted;

  @override
  ConsumerState<SubmitReportPage> createState() => _SubmitReportPageState();
}

class _SubmitReportPageState extends ConsumerState<SubmitReportPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _koordinatController = TextEditingController();
  final _reporterNameController = TextEditingController();
  final _reporterAddressController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  XFile? _fotoBukti;
  Uint8List? _fotoPreviewBytes;
  String? _captchaToken;
  bool _showChallenge = false;
  int _challengeVersion = 0;
  bool _privacyAccepted = false;
  String? _selectedReportType;
  List<AdministrativeRegion> _provinces = [];
  List<AdministrativeRegion> _regencies = [];
  List<AdministrativeRegion> _districts = [];
  List<AdministrativeRegion> _villages = [];
  List<AdministrativeRegion> provinsiList = [];
  bool isLoadingProvinsi = true;
  bool _isLoadingRegencies = false;
  bool _isLoadingDistricts = false;
  bool _isLoadingVillages = false;
  AdministrativeRegion? _province;
  AdministrativeRegion? _regency;
  AdministrativeRegion? _district;
  AdministrativeRegion? _village;

  static const List<String> _disasterTypes = [
    'Banjir',
    'Gempa Bumi',
    'Tanah Longsor',
    'Kebakaran Hutan/Lahan',
    'Angin Puting Beliung',
    'Gunung Meletus',
    'Tsunami',
    'Lainnya',
  ];

  double? _latitude;
  double? _longitude;
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProvinces());
    if (!kIsWeb) unawaited(_isiKoordinatOtomatis());
  }

  Future<void> _loadProvinces() async {
    try {
      final regions = await ref
          .read(administrativeRegionSourceProvider)
          .fetchProvinces();
      if (!mounted) return;

      setState(() {
        provinsiList = westSumatraProvinceOptions(regions);
        _provinces = provinsiList;
        isLoadingProvinsi = false;
      });
    } catch (e, stackTrace) {
      debugPrint('ERROR DETAIL REGIONS: $e');
      debugPrint('STACKTRACE: $stackTrace');
      if (!mounted) return;
      setState(() => isLoadingProvinsi = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat daftar provinsi.')),
      );
    }
  }

  Future<void> _loadRegencies(String provinceId) async {
    setState(() => _isLoadingRegencies = true);
    try {
      final regions = await ref
          .read(administrativeRegionSourceProvider)
          .fetchChildren(provinceId);
      if (!mounted) return;
      if (_province?.id != provinceId) return;
      setState(() {
        _regencies = regions;
      });
    } catch (e) {
      if (!mounted || _province?.id != provinceId) return;
      debugPrint('DEBUG KABUPATEN ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat daftar kabupaten/kota.')),
      );
    } finally {
      if (mounted && _province?.id == provinceId) {
        setState(() => _isLoadingRegencies = false);
      }
    }
  }

  Future<void> _loadDistricts(String regencyId) async {
    setState(() => _isLoadingDistricts = true);
    try {
      final regions = await ref
          .read(administrativeRegionSourceProvider)
          .fetchChildren(regencyId);
      if (!mounted) return;
      if (_regency?.id != regencyId) return;
      setState(() {
        _districts = regions;
      });
    } catch (e) {
      if (!mounted || _regency?.id != regencyId) return;
      debugPrint('DEBUG KECAMATAN ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat daftar kecamatan.')),
      );
    } finally {
      if (mounted && _regency?.id == regencyId) {
        setState(() => _isLoadingDistricts = false);
      }
    }
  }

  Future<void> _loadVillages(String districtId) async {
    setState(() => _isLoadingVillages = true);
    try {
      final regions = await ref
          .read(administrativeRegionSourceProvider)
          .fetchChildren(districtId);
      if (!mounted) return;
      if (_district?.id != districtId) return;
      setState(() {
        _villages = regions;
      });
    } catch (e) {
      if (!mounted || _district?.id != districtId) return;
      debugPrint('DEBUG DESA ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat daftar desa/kelurahan.')),
      );
    } finally {
      if (mounted && _district?.id == districtId) {
        setState(() => _isLoadingVillages = false);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _koordinatController.dispose();
    _reporterNameController.dispose();
    _reporterAddressController.dispose();
    super.dispose();
  }

  Future<void> _isiKoordinatOtomatis() async {
    if (_isLoadingLocation) return;

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationError(
          'Aktifkan layanan lokasi untuk mengambil koordinat.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationError('Izin lokasi diperlukan untuk mengambil koordinat.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;

      _latitude = position.latitude;
      _longitude = position.longitude;
      _koordinatController.text = '${position.latitude}, ${position.longitude}';
    } on LocationServiceDisabledException {
      _showLocationError('Aktifkan layanan lokasi untuk mengambil koordinat.');
    } on PermissionDeniedException {
      _showLocationError('Izin lokasi diperlukan untuk mengambil koordinat.');
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Unable to get current location: $error\n$stackTrace');
      _showLocationError('Koordinat lokasi tidak dapat diambil saat ini.');
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Location plugin is unavailable: $error\n$stackTrace');
      _showLocationError('Fitur lokasi tidak tersedia pada perangkat ini.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
      }
    }
  }

  void _showLocationError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _regionDropdown({
    required String label,
    required AdministrativeRegion? value,
    required List<AdministrativeRegion> items,
    required String hint,
    required IconData icon,
    required ValueChanged<AdministrativeRegion?> onChanged,
    bool isLoading = false,
    bool enabled = true,
    String? disabledHint,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 7),
            Text(
              label,
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<AdministrativeRegion>(
          initialValue: value,
          dropdownColor: colorScheme.surface,
          isExpanded: true,
          disabledHint: isLoading
              ? Text(switch (label) {
                  'Provinsi' => 'Memuat data provinsi...',
                  'Kabupaten/Kota' => 'Memuat kabupaten/kota...',
                  'Kecamatan' => 'Memuat kecamatan...',
                  'Desa/Kelurahan' => 'Memuat desa/kelurahan...',
                  _ => 'Memuat data...',
                }, style: TextStyle(color: colorScheme.onSurfaceVariant))
              : disabledHint == null
              ? null
              : Text(
                  disabledHint,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
            prefixIcon: Icon(
              icon,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            filled: true,
            fillColor: colorScheme.surfaceContainer,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          items: items
              .map(
                (region) => DropdownMenuItem(
                  value: region,
                  child: Text(
                    region.name,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: enabled && !isLoading && items.isNotEmpty
              ? onChanged
              : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final challengeBuilder = ref.watch(turnstileChallengeBuilderProvider);
    ref.listen<SubmitReportState>(submitReportControllerProvider, (
      previous,
      next,
    ) {
      if (next.status == SubmitReportStatus.success) {
        ref.invalidate(activeReportsProvider);
        final onSubmitted = widget.onSubmitted;
        if (onSubmitted != null) {
          onSubmitted();
        }
      }
    });

    final state = ref.watch(submitReportControllerProvider);
    final isLoading = state.status == SubmitReportStatus.loading;
    final submissionUncertain = state.submissionUncertain;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Widget fieldLabel(IconData icon, String label) {
      return Row(
        children: [
          Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 7),
          Text(
            label,
            style: textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    InputDecoration fieldDecoration({
      required String hint,
      required IconData icon,
      bool alignLabelWithHint = false,
    }) {
      final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      );

      return InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
        prefixIcon: Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        alignLabelWithHint: alignLabelWithHint,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: colorScheme.secondary, width: 1.3),
        ),
        errorBorder: border.copyWith(
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: BorderSide(color: colorScheme.error, width: 1.3),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RekanSiaga',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.blueGrey[600],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Laporan Kejadian',
                  style: textTheme.headlineMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => context.push(AppRoutes.myReports),
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('Laporan Saya'),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Sampaikan apa yang Anda amati. Laporan akan ditinjau; pengiriman laporan tidak menjamin verifikasi atau respons darurat.',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.blueGrey[600],
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  margin: EdgeInsets.zero,
                  color: colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(Icons.person_outline, 'Nama Pelapor'),
                        const SizedBox(height: 7),
                        TextFormField(
                          key: const ValueKey('reporter-name-visual-field'),
                          controller: _reporterNameController,
                          textInputAction: TextInputAction.next,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          decoration: fieldDecoration(
                            hint: 'Masukkan nama lengkap',
                            icon: Icons.person_outline,
                          ),
                        ),
                        const SizedBox(height: 11),
                        fieldLabel(
                          Icons.location_on_outlined,
                          'Alamat Pelapor',
                        ),
                        const SizedBox(height: 7),
                        TextFormField(
                          key: const ValueKey('reporter-address-visual-field'),
                          controller: _reporterAddressController,
                          textInputAction: TextInputAction.next,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          decoration: fieldDecoration(
                            hint: 'Masukkan alamat lengkap',
                            icon: Icons.location_on_outlined,
                          ),
                        ),
                        const SizedBox(height: 11),
                        _regionDropdown(
                          label: 'Provinsi',
                          value: _province,
                          items: _provinces,
                          hint: 'Pilih provinsi...',
                          icon: Icons.map_outlined,
                          isLoading: isLoadingProvinsi,
                          onChanged: (value) {
                            setState(() {
                              _province = value;
                              _regency = null;
                              _district = null;
                              _village = null;
                              _regencies = [];
                              _districts = [];
                              _villages = [];
                              _isLoadingRegencies = false;
                              _isLoadingDistricts = false;
                              _isLoadingVillages = false;
                            });
                            if (value != null) {
                              unawaited(_loadRegencies(value.id));
                            }
                          },
                        ),
                        const SizedBox(height: 11),
                        _regionDropdown(
                          label: 'Kabupaten/Kota',
                          value: _regency,
                          items: _regencies,
                          hint: 'Pilih kabupaten/kota...',
                          icon: Icons.location_city_outlined,
                          enabled: _province != null,
                          isLoading: _isLoadingRegencies,
                          disabledHint: 'Pilih Provinsi terlebih dahulu',
                          onChanged: (value) {
                            setState(() {
                              _regency = value;
                              _district = null;
                              _village = null;
                              _districts = [];
                              _villages = [];
                              _isLoadingDistricts = false;
                              _isLoadingVillages = false;
                            });
                            if (value != null) {
                              unawaited(_loadDistricts(value.id));
                            }
                          },
                        ),
                        const SizedBox(height: 11),
                        _regionDropdown(
                          label: 'Kecamatan',
                          value: _district,
                          items: _districts,
                          hint: 'Pilih kecamatan...',
                          icon: Icons.holiday_village_outlined,
                          enabled: _regency != null,
                          isLoading: _isLoadingDistricts,
                          disabledHint: 'Pilih Kabupaten/Kota terlebih dahulu',
                          onChanged: (value) {
                            setState(() {
                              _district = value;
                              _village = null;
                              _villages = [];
                              _isLoadingVillages = false;
                            });
                            if (value != null) {
                              unawaited(_loadVillages(value.id));
                            }
                          },
                        ),
                        const SizedBox(height: 11),
                        _regionDropdown(
                          label: 'Desa/Kelurahan',
                          value: _village,
                          items: _villages,
                          hint: 'Pilih desa/kelurahan...',
                          icon: Icons.home_work_outlined,
                          enabled: _district != null,
                          isLoading: _isLoadingVillages,
                          disabledHint: 'Pilih Kecamatan terlebih dahulu',
                          onChanged: (value) =>
                              setState(() => _village = value),
                        ),
                        const SizedBox(height: 11),
                        fieldLabel(Icons.image_outlined, 'Tambah Foto'),
                        const SizedBox(height: 7),
                        InkWell(
                          onTap: _pilihFoto,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.outlineVariant,
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Row(
                              children: [
                                if (_fotoBukti != null)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.memory(
                                      _fotoPreviewBytes!,
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.camera_alt_outlined,
                                    size: 18,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    _fotoBukti?.name ?? 'Pilih foto bukti',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: colorScheme.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    onPressed: _fotoBukti == null
                                        ? null
                                        : () => setState(() {
                                            _fotoBukti = null;
                                            _fotoPreviewBytes = null;
                                          }),
                                    icon: Icon(
                                      _fotoBukti == null
                                          ? Icons.add
                                          : Icons.close,
                                      size: 18,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 11),
                        fieldLabel(
                          Icons.my_location_outlined,
                          'Lokasi (Koordinat)',
                        ),
                        const SizedBox(height: 7),
                        TextFormField(
                          key: const ValueKey('report-location-visual-field'),
                          controller: _koordinatController,
                          readOnly: true,
                          textInputAction: TextInputAction.next,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          decoration:
                              fieldDecoration(
                                hint: 'Koordinat lokasi akan terisi otomatis',
                                icon: Icons.my_location_outlined,
                              ).copyWith(
                                suffixIcon: _isLoadingLocation
                                    ? const Padding(
                                        padding: EdgeInsets.all(12),
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : IconButton(
                                        key: const ValueKey(
                                          'refresh-location-button',
                                        ),
                                        tooltip: 'Perbarui koordinat',
                                        onPressed: _isiKoordinatOtomatis,
                                        icon: const Icon(Icons.refresh),
                                      ),
                              ),
                        ),
                        const SizedBox(height: 11),
                        fieldLabel(Icons.title_outlined, 'Judul Laporan'),
                        const SizedBox(height: 7),
                        TextFormField(
                          key: const ValueKey('report-title-field'),
                          controller: _titleController,
                          textInputAction: TextInputAction.next,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          decoration: fieldDecoration(
                            hint: 'Contoh: Banjir di wilayah utara',
                            icon: Icons.title_outlined,
                          ),
                          validator: (value) => _requiredField(value, 'Judul'),
                        ),
                        const SizedBox(height: 11),
                        fieldLabel(Icons.category_outlined, 'Jenis Laporan'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String>(
                          key: const ValueKey('report-type-field'),
                          initialValue: _selectedReportType,
                          dropdownColor: colorScheme.surface,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          decoration: fieldDecoration(
                            hint: 'Pilih jenis bencana...',
                            icon: Icons.category_outlined,
                          ),
                          hint: const Text('Pilih jenis bencana...'),
                          items: [
                            for (final type in _disasterTypes)
                              DropdownMenuItem<String>(
                                value: type,
                                child: Text(
                                  type,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                          validator: (value) => value == null || value.isEmpty
                              ? 'Jenis bencana wajib dipilih.'
                              : null,
                          onChanged: (value) {
                            setState(() {
                              _selectedReportType = value;
                            });
                          },
                        ),
                        const SizedBox(height: 11),
                        fieldLabel(Icons.description_outlined, 'Isi Laporan'),
                        const SizedBox(height: 7),
                        TextFormField(
                          key: const ValueKey('report-description-field'),
                          controller: _descriptionController,
                          minLines: 4,
                          maxLines: 4,
                          textInputAction: TextInputAction.newline,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          decoration: fieldDecoration(
                            hint: 'Deskripsikan kejadian, dampak, dan kebutuhan bantuan lapangan.',
                            icon: Icons.description_outlined,
                            alignLabelWithHint: true,
                          ),
                          validator: (value) =>
                              _requiredField(value, 'Deskripsi'),
                        ),
                        const SizedBox(height: 7),
                        FormField<bool>(
                          initialValue: false,
                          builder: (field) => Row(
                            children: [
                              Checkbox(
                                key: const ValueKey('report-privacy-consent'),
                                value: field.value ?? false,
                                visualDensity: VisualDensity.compact,
                                activeColor: colorScheme.primary,
                                onChanged: (value) {
                                  field.didChange(value);
                                  setState(
                                    () => _privacyAccepted = value ?? false,
                                  );
                                },
                              ),
                              Expanded(
                                child: Text(
                                  'Saya menyetujui bahwa informasi laporan ini benar',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text('Verifikasi keamanan'),
                        if (_showChallenge)
                          KeyedSubtree(
                            key: ValueKey(
                              'submit-turnstile-$_challengeVersion',
                            ),
                            child: challengeBuilder(
                              action: 'submit',
                              onToken: (token) =>
                                  setState(() => _captchaToken = token),
                            ),
                          )
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () =>
                                  setState(() => _showChallenge = true),
                              icon: const Icon(Icons.verified_user_outlined),
                              label: const Text('Mulai verifikasi keamanan'),
                            ),
                          ),
                        const SizedBox(height: 5),
                        if (submissionUncertain) ...[
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Hasil pengiriman belum dapat dipastikan. Jangan kirim laporan ini ulang. Minta Admin memeriksa laporan berdasarkan waktu pengiriman sebelum mencoba lagi.',
                              style: TextStyle(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isLoading || submissionUncertain
                                ? null
                                : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              elevation: 0,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                              textStyle: textTheme.labelLarge?.copyWith(
                                color: colorScheme.onPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Submit'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  color: colorScheme.tertiaryContainer,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: colorScheme.tertiary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Perlu Bantuan Segera?',
                                style: textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onTertiaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Hubungi Relawan Terdekat',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  Future<void> _pilihFoto() async {
    final foto = await _picker.pickImage(source: ImageSource.gallery);
    if (foto != null && mounted) {
      final previewBytes = await foto.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoBukti = foto;
        _fotoPreviewBytes = previewBytes;
      });
    }
  }

  void _resetForm() {
    if (!mounted) return;
    setState(() {
      _formKey.currentState?.reset();
      _reporterNameController.clear();
      _reporterAddressController.clear();
      _titleController.clear();
      _descriptionController.clear();
      _koordinatController.clear();
      _latitude = null;
      _longitude = null;
      _fotoBukti = null;
      _fotoPreviewBytes = null;
      _captchaToken = null;
      _showChallenge = false;
      _privacyAccepted = false;
      _selectedReportType = null;
      _province = null;
      _regency = null;
      _district = null;
      _village = null;
      _regencies = [];
      _districts = [];
      _villages = [];
    });
  }

  String _photoMimeType(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => throw const FormatException(
        'Format foto harus JPG, PNG, atau WebP.',
      ),
    };
  }

  Future<void> _showSuccessDialog(BuildContext context, dynamic submitted) {
    final credential = submitted.trackingCredential as String;
    final trackingCode = submitted.trackingCode as String;
    final accessToken = submitted.accessToken as String? ?? '';
    final credentialSaved = submitted.credentialSaved as bool;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(scale: value, child: child);
                  },
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: colorScheme.primary,
                    size: 84,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Laporan berhasil dikirim',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Laporan Anda telah tersimpan dengan status belum terverifikasi. Penerimaan laporan tidak berarti kejadian telah dikonfirmasi atau bantuan telah dikirim.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    credential.isNotEmpty
                        ? credential
                        : 'Kode: $trackingCode\nToken: $accessToken',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(
                        text: credential.isNotEmpty
                            ? credential
                            : 'Kode: $trackingCode\nToken: $accessToken',
                      ),
                    );
                    if (!dialogContext.mounted) return;
                    ScaffoldMessenger.of(dialogContext)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Kredensial pelacakan berhasil disalin!',
                          ),
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin Kode'),
                ),
                Text(
                  credentialSaved
                      ? 'Kredensial pelacakan tersimpan aman di perangkat ini. Salin sebagai cadangan untuk digunakan di perangkat lain.'
                      : 'PENTING: kredensial tidak tersimpan di perangkat. Salin sekarang; jangan kirim laporan ulang.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _resetForm();
                    },
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    final warningColor = Theme.of(context).colorScheme.tertiary;
    if (_province == null ||
        _regency == null ||
        _district == null ||
        _village == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Pilih provinsi, kabupaten/kota, kecamatan, dan desa/kelurahan.',
            ),
            backgroundColor: warningColor,
          ),
        );
      return;
    }

    if (_selectedReportType == null || _selectedReportType!.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Pilih jenis bencana terlebih dahulu'),
            backgroundColor: warningColor,
          ),
        );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_privacyAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Setujui pernyataan kebenaran laporan terlebih dahulu.',
          ),
        ),
      );
      return;
    }
    if (_captchaToken == null || _captchaToken!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selesaikan verifikasi keamanan terlebih dahulu.'),
        ),
      );
      return;
    }

    if (_descriptionController.text.trim().length < 15) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Isi laporan terlalu singkat. Mohon jelaskan situasi minimal 15 karakter agar informasi jelas.',
            ),
            backgroundColor: warningColor,
          ),
        );
      return;
    }

    try {
      final submitted = await ref
          .read(submitReportControllerProvider.notifier)
          .submit(
            title: _titleController.text,
            description: _descriptionController.text,
            reportType: _selectedReportType!,
            latitude: _latitude,
            longitude: _longitude,
            provinceCode: _province?.code,
            regencyCode: _regency?.code,
            districtCode: _district?.code,
            villageCode: _village?.code,
            regionName:
                '${_village!.name}, ${_district!.name}, ${_regency!.name}, ${_province!.name}',
            locationDescription: 'Wilayah ${_village!.name}',
            captchaToken: _captchaToken!,
            photoMimeType: _fotoBukti == null
                ? null
                : _photoMimeType(_fotoBukti!.name),
            photoBytes: _fotoBukti == null
                ? null
                : await _fotoBukti!.readAsBytes(),
          );
      if (!mounted) return;

      await _showSuccessDialog(context, submitted);
      if (mounted) setState(() => _captchaToken = null);
    } catch (error) {
      if (!mounted) return;
      final uncertain = ref
          .read(submitReportControllerProvider)
          .submissionUncertain;
      setState(() {
        _captchaToken = null;
        if (!uncertain) _challengeVersion++;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim laporan: $error'),
            backgroundColor: Colors.red,
          ),
        );
    }
  }
}
