import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../widgets/disaster_category_icon.dart';

class PetaBencanaPage extends StatefulWidget {
  const PetaBencanaPage({super.key, this.onEmergencyTap});

  final VoidCallback? onEmergencyTap;

  @override
  State<PetaBencanaPage> createState() => _PetaBencanaPageState();
}

class _PetaBencanaPageState extends State<PetaBencanaPage> {
  final MapController _mapController = MapController();
  LatLng? _userLocation;
  bool _isGettingLocation = false;
  bool _showVolunteers = false;
  bool _showPosts = false;
  String _selectedCategory = 'Semua';

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _moveToCurrentLocation() async {
    if (_isGettingLocation) return;

    setState(() {
      _isGettingLocation = true;
    });

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationMessage(
          'Aktifkan layanan lokasi untuk menemukan posisi Anda.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationMessage(
          'Izin lokasi diperlukan untuk menemukan posisi Anda.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;

      final location = LatLng(position.latitude, position.longitude);
      setState(() {
        _userLocation = location;
      });
      _mapController.move(location, 15);
    } on LocationServiceDisabledException {
      _showLocationMessage(
        'Aktifkan layanan lokasi untuk menemukan posisi Anda.',
      );
    } on PermissionDeniedException {
      _showLocationMessage(
        'Izin lokasi diperlukan untuk menemukan posisi Anda.',
      );
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Unable to get current location: $error\n$stackTrace');
      _showLocationMessage('Lokasi Anda tidak dapat diambil saat ini.');
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Location plugin is unavailable: $error\n$stackTrace');
      _showLocationMessage('Fitur lokasi tidak tersedia pada perangkat ini.');
    } finally {
      if (mounted) {
        setState(() {
          _isGettingLocation = false;
        });
      }
    }
  }

  void _showLocationMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget? _categoryIcon(String category) {
    final selected = category == _selectedCategory;
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;
    return switch (category) {
      'Gunung Berapi' => DisasterCategoryIcon(
        type: DisasterCategoryIconType.volcano,
        size: 18,
        color: color,
      ),
      'Banjir' => DisasterCategoryIcon(
        type: DisasterCategoryIconType.flood,
        size: 18,
        color: color,
      ),
      'Api' => DisasterCategoryIcon(
        type: DisasterCategoryIconType.fire,
        size: 18,
        color: color,
      ),
      'Gempa' => DisasterCategoryIcon(
        type: DisasterCategoryIconType.earthquake,
        size: 18,
        color: color,
      ),
      'Tsunami' => DisasterCategoryIcon(
        type: DisasterCategoryIconType.tsunami,
        size: 18,
        color: color,
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(-2.548926, 118.0148634),
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.rekansiaga',
              ),
              if (_userLocation case final location?)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: location,
                      width: 24,
                      height: 24,
                      key: const ValueKey('user-location-marker'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.shadow.withValues(alpha: 0.2),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Peta Bencana',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Menunggu data kejadian publik resmi',
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.onEmergencyTap != null) ...[
                    const SizedBox(width: 8),
                    FloatingActionButton.small(
                      heroTag: 'map-emergency',
                      backgroundColor: colorScheme.error,
                      foregroundColor: colorScheme.onError,
                      tooltip: 'Buka SOS',
                      onPressed: widget.onEmergencyTap,
                      child: const Icon(Icons.notifications_active_outlined),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 28,
            child: SafeArea(
              child: Material(
                color: colorScheme.surface,
                shadowColor: colorScheme.shadow.withValues(alpha: 0.14),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final category in const [
                              'Semua',
                              'Gunung Berapi',
                              'Banjir',
                              'Api',
                              'Gempa',
                              'Tsunami',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(category),
                                  selected: _selectedCategory == category,
                                  selectedColor: colorScheme.primary,
                                  backgroundColor: colorScheme.surface,
                                  avatar: _categoryIcon(category),
                                  labelStyle: TextStyle(
                                    color: _selectedCategory == category
                                        ? colorScheme.onPrimary
                                        : colorScheme.onSurface,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedCategory = category;
                                    });
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Lapisan Peta',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                        ),
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          Icons.groups_outlined,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          'Tampilkan Relawan',
                          style: TextStyle(color: colorScheme.onSurface),
                        ),
                        value: _showVolunteers,
                        activeThumbColor: colorScheme.primary,
                        onChanged: (value) {
                          setState(() => _showVolunteers = value);
                        },
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          Icons.home_work_outlined,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          'Tampilkan Posko',
                          style: TextStyle(color: colorScheme.onSurface),
                        ),
                        value: _showPosts,
                        activeThumbColor: colorScheme.primary,
                        onChanged: (value) {
                          setState(() => _showPosts = value);
                        },
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _moveToCurrentLocation,
                          icon: const Icon(Icons.my_location_outlined),
                          label: const Text('Temukan Lokasi Saya'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isGettingLocation ? null : _moveToCurrentLocation,
        tooltip: 'Lokasi saya',
        child: _isGettingLocation
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.my_location),
      ),
    );
  }
}
