import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../reports/data/region_repository.dart';
import '../../../reports/presentation/providers/submit_report_provider.dart';
import '../../data/official_data_repository.dart';

final officialDataRepositoryProvider = Provider<OfficialDataRepository>((ref) {
  try {
    return SupabaseOfficialDataRepository(Supabase.instance.client);
  } catch (_) {
    return const UnavailableOfficialDataRepository();
  }
});

final officialEarthquakeFeedProvider =
    FutureProvider<OfficialSourceFeed<OfficialEarthquake>>((ref) {
      return ref.watch(officialDataRepositoryProvider).earthquakes();
    });

final officialWeatherAlertsProvider =
    FutureProvider<OfficialSourceFeed<OfficialCapAlert>>((ref) {
      return ref.watch(officialDataRepositoryProvider).weatherAlerts();
    });

final officialForecastProvider =
    FutureProvider.family<OfficialForecast?, String>((ref, adm4) {
      if (!RegExp(r'^\d{2}\.\d{2}\.\d{2}\.\d{4}$').hasMatch(adm4)) {
        return Future.value(null);
      }
      return ref.watch(officialDataRepositoryProvider).forecast(adm4);
    });

final officialRegionProvincesProvider =
    FutureProvider<List<AdministrativeRegion>>(
      (ref) => ref.watch(administrativeRegionSourceProvider).fetchProvinces(),
    );

final officialWestSumatraProvincesProvider =
    FutureProvider<List<AdministrativeRegion>>((ref) async {
      final rows = await ref
          .watch(administrativeRegionSourceProvider)
          .fetchProvinces();
      return westSumatraProvinceOptions(rows);
    });

final officialRegionChildrenProvider =
    FutureProvider.family<List<AdministrativeRegion>, String>((ref, parentId) {
      if (parentId.isEmpty) return Future.value(const []);
      return ref
          .watch(administrativeRegionSourceProvider)
          .fetchChildren(parentId);
    });
