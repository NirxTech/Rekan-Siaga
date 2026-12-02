import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/public_event_repository.dart';

final publicEventRepositoryProvider = Provider<PublicEventRepository>((ref) {
  return PublicEventRepository(Supabase.instance.client);
});

typedef PublicEventQuery = ({
  String regionCode,
  String kind,
  String status,
  String search,
  String sort,
  int page,
});

final publicEventPageProvider =
    FutureProvider.family<PublicEventPage, PublicEventQuery>((ref, query) {
      return ref
          .watch(publicEventRepositoryProvider)
          .fetchPage(
            PublicEventPageRequest(
              regionCode: query.regionCode,
              kind: query.kind,
              status: query.status,
              search: query.search,
              page: query.page,
              sort: query.sort,
            ),
          );
    });
