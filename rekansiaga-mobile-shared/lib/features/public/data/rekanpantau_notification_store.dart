// ignore_for_file: curly_braces_in_flow_control_structures

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'rekanpantau_reader.dart';
import 'watched_area_store.dart';

const rekanPantauNotificationStorageKey =
    'rekansiaga.rekanpantau-notifications.v1';
const maxRekanPantauNotifications = 100;

class RekanPantauNotification {
  const RekanPantauNotification(this.json);
  final Map<String, dynamic> json;
  String get id => json['id'] as String;
  String get version => json['version'] as String;
  String get title => json['title'] as String;
  String get category => json['category'] as String;
  String get status => json['status'] as String;
  String? get endReason => json['endReason'] as String?;
  String? get readVersion => json['readVersion'] as String?;
  String? get dismissedVersion => json['dismissedVersion'] as String?;
  List<Map<String, dynamic>> get targets => (json['targets'] as List)
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList(growable: false);
  List<Map<String, dynamic>> get history => (json['history'] as List)
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList(growable: false);
  Map<String, dynamic> toJson() => json;
}

int _rank(String relevance) => switch (relevance) {
  'DIRECT_MATCH' => 3,
  'PARTIAL_INTERSECTION' => 2,
  'REGIONAL_CONTEXT' => 1,
  _ => 0,
};
int _severity(String value) => switch (value) {
  'Extreme' => 0,
  'Severe' => 1,
  'Moderate' => 2,
  'Minor' => 3,
  'Unknown' => 4,
  _ => 5,
};
int _compareDerived(Map<String, dynamic> a, Map<String, dynamic> b) {
  final category = (a['category'] == 'DIRECT' ? 0 : 1).compareTo(
    b['category'] == 'DIRECT' ? 0 : 1,
  );
  if (category != 0) return category;
  final severity = _severity(a['severity'] as String)
      .compareTo(_severity(b['severity'] as String));
  if (severity != 0) return severity;
  final sent = DateTime.parse(b['sentAt'] as String)
      .compareTo(DateTime.parse(a['sentAt'] as String));
  return sent != 0 ? sent : (a['id'] as String).compareTo(b['id'] as String);
}

String _version(Map<String, dynamic> item) => jsonEncode([
  item['sentAt'],
  item['sourceUpdatedAt'],
  item['title'],
  item['description'],
  item['severity'],
  item['urgency'],
  item['certainty'],
  item['effectiveAt'],
  item['expiresAt'],
  item['sourceUrl'],
]);

List<Map<String, dynamic>> deriveRekanPantauNotifications(
  RekanPantauSnapshot snapshot,
  List<WatchedArea> areas,
) {
  final areaMap = {for (final area in areas) area.id: area};
  final grouped = <String, Map<String, dynamic>>{};
  for (final readout in snapshot.areas) {
    final area = areaMap[readout.areaId];
    final source = readout.warnings;
    if (area == null ||
        source['status'] != 'available' ||
        source['freshness'] != 'fresh')
      continue;
    final rows = source['items'];
    if (rows is! List) continue;
    for (final raw in rows) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final relevance = item['relevance']?.toString() ?? '';
      if (item['lifecycle'] != 'active' ||
          item['test'] == true ||
          item['messageType'] == 'Cancel' ||
          _rank(relevance) == 0)
        continue;
      final now = snapshot.snapshotAt;
      final expires = DateTime.tryParse(item['expiresAt']?.toString() ?? '');
      final effective = item['effectiveAt'] == null
          ? null
          : DateTime.tryParse(item['effectiveAt'].toString());
      if (expires == null ||
          !expires.isAfter(now) ||
          (effective != null && effective.isAfter(now)))
        continue;
      final id = 'BMKG_CAP:${item['id']}';
      final target = <String, dynamic>{
        'areaId': area.id,
        'label': area.label,
        'regionCode': area.regionCode,
        'regionName': area.regionName,
        'relevance': relevance,
      };
      final version = _version(item);
      final existing = grouped[id];
      if (existing == null) {
        grouped[id] = {
          'id': id,
          'sourceId': 'BMKG_CAP',
          'messageId': item['id'],
          'version': version,
          'title': item['title'],
          'description': item['description'],
          'publisher': item['publisher'],
          'sourceUrl': item['sourceUrl'],
          'severity': item['severity'],
          'urgency': item['urgency'],
          'certainty': item['certainty'],
          'relevance': relevance,
          'category': relevance == 'DIRECT_MATCH' ? 'DIRECT' : 'CONTEXT',
          'targets': [target],
          'sentAt': item['sentAt'],
          'sourceUpdatedAt': item['sourceUpdatedAt'],
          'effectiveAt': item['effectiveAt'],
          'expiresAt': item['expiresAt'],
        };
        continue;
      }
      final targets =
          List<Map<String, dynamic>>.from(existing['targets'] as List)
            ..removeWhere((entry) => entry['areaId'] == area.id)
            ..add(target);
      final currentRelevance = existing['relevance'] as String;
      final timestamp =
          DateTime.tryParse(item['sourceUpdatedAt']?.toString() ?? '') ??
          DateTime(1970);
      final priorTimestamp =
          DateTime.tryParse(existing['sourceUpdatedAt'] as String) ??
          DateTime(1970);
      if (timestamp.isAfter(priorTimestamp) ||
          (timestamp.isAtSameMomentAs(priorTimestamp) &&
              _rank(relevance) > _rank(currentRelevance))) {
        for (final key in [
          'version',
          'title',
          'description',
          'publisher',
          'sourceUrl',
          'severity',
          'urgency',
          'certainty',
          'sentAt',
          'sourceUpdatedAt',
          'effectiveAt',
          'expiresAt',
        ]) {
          existing[key] = key == 'version'
              ? version
              : item[key == 'version' ? 'id' : key];
        }
        existing['relevance'] = relevance;
      }
      var best = existing['relevance'] as String;
      for (final entry in targets) {
        if (_rank(entry['relevance'] as String) > _rank(best))
          best = entry['relevance'] as String;
      }
      targets.sort(
        (a, b) =>
            (a['regionCode'] as String).compareTo(b['regionCode'] as String),
      );
      existing['targets'] = targets;
      existing['relevance'] = best;
      existing['category'] = best == 'DIRECT_MATCH' ? 'DIRECT' : 'CONTEXT';
    }
  }
  final result = grouped.values.toList();
  result.sort(_compareDerived);
  return result;
}

class LocalRekanPantauNotificationStore {
  Future<List<RekanPantauNotification>> list() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      rekanPantauNotificationStorageKey,
    );
    if (raw == null) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! Map ||
        decoded['version'] != 1 ||
        decoded['records'] is! List)
      throw const FormatException(
        'Riwayat notifikasi lokal tidak valid; data lama tidak diubah.',
      );
    final rows = (decoded['records'] as List)
        .map((row) {
          if (row is! Map)
            throw const FormatException('Riwayat notifikasi lokal malformed.');
          final item = Map<String, dynamic>.from(row);
          for (final key in [
            'id',
            'version',
            'title',
            'category',
            'status',
            'targets',
            'history',
          ]) {
            if (!item.containsKey(key))
              throw const FormatException(
                'Riwayat notifikasi lokal tidak lengkap.',
              );
          }
          return RekanPantauNotification(item);
        })
        .toList(growable: false);
    if (rows.length > maxRekanPantauNotifications ||
        rows.map((row) => row.id).toSet().length != rows.length)
      throw const FormatException(
        'Riwayat notifikasi lokal berisi duplikasi atau terlalu banyak baris.',
      );
    return rows;
  }

  Future<List<RekanPantauNotification>> sync(
    RekanPantauSnapshot snapshot,
    List<WatchedArea> areas,
  ) async {
    final prior = await list();
    final state = _sourceState(snapshot);
    final incoming = deriveRekanPantauNotifications(snapshot, areas);
    final next = {for (final row in prior) row.id: row.toJson()};
    for (final current in incoming) {
      final previous = next[current['id'] as String];
      if (previous == null) {
        next[current['id'] as String] = {
          ...current,
          'status': 'ACTIVE',
          'endReason': null,
          'sourceState': state,
          'createdAt': snapshot.snapshotAt.toIso8601String(),
          'observedAt': snapshot.snapshotAt.toIso8601String(),
          'readVersion': null,
          'dismissedVersion': null,
          'history': <dynamic>[],
        };
      } else {
        final history = List<dynamic>.from(previous['history'] as List);
        if (previous['version'] != current['version']) {
          history.add({
            for (final key in [
              'version',
              'title',
              'description',
              'severity',
              'sentAt',
              'sourceUpdatedAt',
              'expiresAt',
            ])
              key: previous[key],
          });
          if (history.length > 5) history.removeAt(0);
        }
        next[current['id'] as String] = {
          ...previous,
          ...current,
          'status': 'ACTIVE',
          'endReason': null,
          'sourceState': state,
          'observedAt': snapshot.snapshotAt.toIso8601String(),
          'history': history,
        };
      }
    }
    final authoritative =
        snapshot.areas.isNotEmpty &&
        snapshot.areas.every(
          (area) =>
              area.warnings['freshness'] == 'fresh' &&
              ['available', 'empty'].contains(area.warnings['status']) &&
              area.warnings['omittedCount'] == 0,
        );
    for (final entry in next.entries.toList()) {
      final row = entry.value;
      if (incoming.any((item) => item['id'] == entry.key)) continue;
      final expired =
          DateTime.tryParse(row['expiresAt']?.toString() ?? '')
              ?.isAfter(snapshot.snapshotAt) ==
          false;
      if (row['status'] == 'ACTIVE' && expired)
        next[entry.key] = {
          ...row,
          'status': 'ENDED',
          'endReason': 'EXPIRED',
          'sourceState': state,
          'observedAt': snapshot.snapshotAt.toIso8601String(),
        };
      else if (row['status'] == 'ACTIVE' && authoritative)
        next[entry.key] = {
          ...row,
          'status': 'ENDED',
          'endReason': 'NO_LONGER_LISTED',
          'sourceState': state,
          'observedAt': snapshot.snapshotAt.toIso8601String(),
        };
      else
        next[entry.key] = {...row, 'sourceState': state};
    }
    final rows = next.values.toList()
      ..sort((a, b) {
        var order = (a['status'] == 'ACTIVE' ? 0 : 1).compareTo(
          b['status'] == 'ACTIVE' ? 0 : 1,
        );
        if (order != 0) return order;
        order = (a['category'] == 'DIRECT' ? 0 : 1).compareTo(
          b['category'] == 'DIRECT' ? 0 : 1,
        );
        if (order != 0) return order;
        order = _severity(a['severity'] as String)
            .compareTo(_severity(b['severity'] as String));
        if (order != 0) return order;
        return DateTime.parse(b['sentAt'] as String)
            .compareTo(DateTime.parse(a['sentAt'] as String));
      });
    return _write(
      rows
          .take(maxRekanPantauNotifications)
          .map((row) => RekanPantauNotification(row))
          .toList(),
    );
  }

  Future<List<RekanPantauNotification>> markRead(String id) =>
      _update(id, (row) => {...row, 'readVersion': row['version']});
  Future<List<RekanPantauNotification>> dismiss(String id) => _update(
    id,
    (row) => {
      ...row,
      'readVersion': row['version'],
      'dismissedVersion': row['version'],
    },
  );
  Future<List<RekanPantauNotification>> reopen(String id) => _update(
    id,
    (row) => {...row, 'readVersion': null, 'dismissedVersion': null},
  );
  Future<List<RekanPantauNotification>> _update(
    String id,
    Map<String, dynamic> Function(Map<String, dynamic>) change,
  ) async {
    final rows = await list();
    return _write(
      rows
          .map(
            (row) => RekanPantauNotification(
              row.id == id ? change(row.json) : row.json,
            ),
          )
          .toList(),
    );
  }

  Future<List<RekanPantauNotification>> _write(
    List<RekanPantauNotification> rows,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      rekanPantauNotificationStorageKey,
      jsonEncode({
        'version': 1,
        'records': rows.map((row) => row.toJson()).toList(),
      }),
    );
    if (!saved) throw StateError('Riwayat notifikasi tidak dapat disimpan.');
    return rows;
  }
}

String _sourceState(RekanPantauSnapshot snapshot) {
  final rows = snapshot.areas.map((area) => area.warnings).toList();
  if (rows.isEmpty) return 'unknown';
  if (rows.any(
    (row) => row['status'] == 'stale' || row['freshness'] == 'stale',
  ))
    return 'stale';
  final failed = rows
      .where(
        (row) =>
            row['status'] == 'unavailable' || row['freshness'] == 'unknown',
      )
      .length;
  if (failed > 0) return failed == rows.length ? 'unavailable' : 'partial';
  if (rows.every(
    (row) =>
        row['freshness'] == 'fresh' &&
        ['available', 'empty'].contains(row['status']),
  ))
    return 'available';
  return 'unknown';
}
