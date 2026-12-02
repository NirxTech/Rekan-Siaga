const reportTrackingStatuses = {
  'unverified',
  'under_review',
  'verified',
  'rejected',
};

class ReportTrackingEvent {
  const ReportTrackingEvent({required this.status, required this.changedAt});

  final String status;
  final DateTime changedAt;
}

class ReportTrackingSnapshot {
  const ReportTrackingSnapshot({
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.history,
  });

  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ReportTrackingEvent> history;

  factory ReportTrackingSnapshot.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        !reportTrackingStatuses.contains(value['status'])) {
      throw const FormatException('Respons status laporan tidak valid.');
    }
    final createdAt = _parseTimestamp(value['created_at']);
    final updatedAt = _parseTimestamp(value['updated_at']);
    final rawHistory = value['history'];
    if (createdAt == null || updatedAt == null || rawHistory is! List) {
      throw const FormatException('Respons status laporan tidak lengkap.');
    }
    final history = <ReportTrackingEvent>[];
    for (final item in rawHistory) {
      if (item is! Map || !reportTrackingStatuses.contains(item['status'])) {
        throw const FormatException('Riwayat status laporan tidak valid.');
      }
      final changedAt = _parseTimestamp(item['changed_at']);
      if (changedAt == null) {
        throw const FormatException('Waktu riwayat status tidak valid.');
      }
      history.add(
        ReportTrackingEvent(
          status: item['status'] as String,
          changedAt: changedAt,
        ),
      );
    }
    return ReportTrackingSnapshot(
      status: value['status'] as String,
      createdAt: createdAt,
      updatedAt: updatedAt,
      history: List.unmodifiable(history),
    );
  }
}

DateTime? _parseTimestamp(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value);
}
