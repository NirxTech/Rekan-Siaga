// ignore_for_file: curly_braces_in_flow_control_structures

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/rekanpantau_notification_store.dart';
import '../../data/rekanpantau_reader.dart';
import '../../data/watched_area_store.dart';
import '../../../../core/motion/motion_tokens.dart';

enum _NoticeFilter { all, direct, context, ended }

class RekanPantauNotificationCenter extends StatefulWidget {
  const RekanPantauNotificationCenter({
    super.key,
    required this.areas,
    this.snapshot,
    required this.loading,
    required this.unavailable,
  });
  final List<WatchedArea> areas;
  final RekanPantauSnapshot? snapshot;
  final bool loading;
  final bool unavailable;

  @override
  State<RekanPantauNotificationCenter> createState() =>
      _RekanPantauNotificationCenterState();
}

class _RekanPantauNotificationCenterState
    extends State<RekanPantauNotificationCenter> {
  final _store = LocalRekanPantauNotificationStore();
  List<RekanPantauNotification> _records = const [];
  _NoticeFilter _filter = _NoticeFilter.all;
  bool _busy = true;
  bool _showDismissed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_sync());
  }

  @override
  void didUpdateWidget(covariant RekanPantauNotificationCenter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot != widget.snapshot ||
        oldWidget.unavailable != widget.unavailable ||
        oldWidget.areas != widget.areas)
      unawaited(_sync());
  }

  Future<void> _sync() async {
    try {
      final snapshot = widget.snapshot;
      final rows = snapshot != null && !widget.unavailable
          ? await _store.sync(snapshot, widget.areas)
          : await _store.list();
      if (mounted)
        setState(() {
          _records = rows;
          _error = null;
          _busy = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _error = 'Riwayat notifikasi lokal tidak dapat dibaca. Data lama tidak diubah.';
          _busy = false;
        });
    }
  }

  Future<void> _action(String action, String id) async {
    try {
      final rows = switch (action) {
        'read' => await _store.markRead(id),
        'dismiss' => await _store.dismiss(id),
        _ => await _store.reopen(id),
      };
      if (mounted)
        setState(() {
          _records = rows;
          _error = null;
        });
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'Perubahan tidak dapat disimpan pada perangkat ini.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = _records
        .where(
          (row) => row.status == 'ACTIVE' && row.readVersion != row.version,
        )
        .length;
    final direct = _records
        .where(
          (row) =>
              row.status == 'ACTIVE' &&
              row.category == 'DIRECT' &&
              row.dismissedVersion != row.version,
        )
        .take(2)
        .toList();
    final directUnconfirmed =
        widget.unavailable ||
        direct.any((row) => row.json['sourceState'] != 'available');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (direct.isNotEmpty)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    directUnconfirmed
                        ? 'Peringatan BMKG · status terkini belum terkonfirmasi'
                        : 'Peringatan BMKG cocok langsung',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  ...direct.map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${row.title} · ${row.targets.map((target) => target['label']).join(', ')}',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _open(context),
                    child: const Text('Lihat detail'),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
            onPressed: () => _open(context),
            icon: const Icon(Icons.notifications_outlined),
            label: Text(
              unread > 0
                  ? 'Pusat Notifikasi · $unread belum dibaca'
                  : 'Pusat Notifikasi',
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, modalSetState) {
          final stateKey = widget.loading || _busy
              ? 'loading'
              : widget.unavailable
              ? 'unavailable'
              : widget.snapshot == null
              ? 'empty'
              : 'ready';
          final stateMessage = widget.loading || _busy
              ? 'Memuat snapshot backend bersama…'
              : widget.unavailable
              ? 'Sumber tidak tersedia. Riwayat dipertahankan; tidak ada status aman yang disimpulkan.'
              : widget.snapshot == null
              ? 'Tambahkan wilayah pantauan untuk melihat peringatan.'
              : 'Snapshot ${_wib(widget.snapshot!.snapshotAt.toIso8601String())}. Konteks regional bukan peringatan lokal.';
          final visible = _records.where((row) {
            if (!_showDismissed && row.dismissedVersion == row.version)
              return false;
            return switch (_filter) {
              _NoticeFilter.all => true,
              _NoticeFilter.direct =>
                row.status == 'ACTIVE' && row.category == 'DIRECT',
              _NoticeFilter.context =>
                row.status == 'ACTIVE' && row.category == 'CONTEXT',
              _NoticeFilter.ended => row.status == 'ENDED',
            };
          }).toList();
          return SafeArea(
            child: FractionallySizedBox(
              heightFactor: .92,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pusat Notifikasi RekanPantau',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        MotionSwitcher(
                          child: Text(
                            stateMessage,
                            key: ValueKey(stateKey),
                          ),
                        ),
                        if (_error != null)
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _NoticeFilter.values.map<Widget>((
                              filter,
                            ) {
                              final label = switch (filter) {
                                _NoticeFilter.all => 'Semua',
                                _NoticeFilter.direct => 'Cocok langsung',
                                _NoticeFilter.context => 'Konteks regional',
                                _NoticeFilter.ended => 'Berakhir',
                              };
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(label),
                                  selected: _filter == filter,
                                  onSelected: (_) =>
                                      modalSetState(() => _filter = filter),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: const Text('Tampilkan yang disembunyikan'),
                          value: _showDismissed,
                          onChanged: (value) => modalSetState(
                            () => _showDismissed = value ?? false,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Text(
                              widget.unavailable
                                  ? 'Belum ada notifikasi lokal tersimpan.'
                                  : 'Tidak ada notifikasi pada filter ini. Ketiadaan data bukan pernyataan bahwa wilayah aman.',
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: visible.length,
                            itemBuilder: (context, index) => _noticeCard(
                              context,
                              visible[index],
                              () => modalSetState(() {}),
                            ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Riwayat dan status baca disimpan pada perangkat ini. Tidak disinkronkan dan tidak mengirim notifikasi OS.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _noticeCard(
    BuildContext context,
    RekanPantauNotification record,
    VoidCallback rebuild,
  ) {
    final row = record.json;
    final theme = Theme.of(context);
    final targets = record.targets
        .map(
          (target) =>
              '${target['label']} — ${target['regionName']} (${target['relevance'] == 'DIRECT_MATCH'
                  ? 'cocok langsung'
                  : target['relevance'] == 'PARTIAL_INTERSECTION'
                  ? 'irisan sebagian'
                  : 'konteks regional'})',
        )
        .join('; ');
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(record.title, style: theme.textTheme.titleMedium),
                ),
                Chip(
                  label: Text(
                    record.status == 'ENDED'
                        ? 'BERAKHIR'
                        : record.category == 'DIRECT'
                        ? 'COCOK LANGSUNG'
                        : 'KONTEKS REGIONAL',
                  ),
                ),
              ],
            ),
            Text(
              '${row['severity']} · urgency ${row['urgency']} · certainty ${row['certainty']}',
            ),
            const SizedBox(height: 6),
            Text(row['description'] as String? ?? ''),
            const SizedBox(height: 6),
            Text('Wilayah: $targets'),
            Text(
              'BMKG · dikirim ${_wib(row['sentAt'] as String?)} · diperbarui ${_wib(row['sourceUpdatedAt'] as String?)} · berlaku ${_wib(row['effectiveAt'] as String?)} hingga ${_wib(row['expiresAt'] as String?)}',
            ),
            if (record.status == 'ENDED')
              Text(
                record.endReason == 'EXPIRED' ? 'Masa berlaku berakhir.' : 'Tidak lagi tercantum pada feed resmi yang berhasil dibaca.',
              ),
            TextButton.icon(
              onPressed: () => _openSource(row['sourceUrl'] as String?),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Buka sumber BMKG'),
            ),
            if (record.status == 'ACTIVE')
              Text(
                row['sourceState'] == 'available' && !widget.unavailable
                    ? 'Status dari feed resmi; bukan penilaian keselamatan.'
                    : 'Peringatan terakhir tersimpan; sumber stale/parsial/tidak tersedia sehingga status terkini belum terkonfirmasi.',
                style: theme.textTheme.bodySmall,
              ),
            if (record.history.isNotEmpty)
              ExpansionTile(
                title: Text('Riwayat revisi (${record.history.length})'),
                children: record.history
                    .map(
                      (revision) => ListTile(
                        dense: true,
                        title: Text(revision['title'] as String? ?? ''),
                        subtitle: Text(
                          'Severity ${revision['severity']} · ${_wib(revision['sourceUpdatedAt'] as String?)}',
                        ),
                      ),
                    )
                    .toList(),
              ),
            Wrap(
              spacing: 6,
              children: [
                if (record.status == 'ACTIVE' &&
                    record.readVersion != record.version)
                  TextButton.icon(
                    onPressed: () async {
                      await _action('read', record.id);
                      rebuild();
                    },
                    icon: const Icon(Icons.done, size: 16),
                    label: const Text('Tandai dibaca'),
                  ),
                if (record.dismissedVersion == record.version)
                  TextButton.icon(
                    onPressed: () async {
                      await _action('reopen', record.id);
                      rebuild();
                    },
                    icon: const Icon(Icons.restore, size: 16),
                    label: const Text('Tampilkan lagi'),
                  )
                else
                  TextButton.icon(
                    onPressed: () async {
                      await _action('dismiss', record.id);
                      rebuild();
                    },
                    icon: const Icon(Icons.visibility_off_outlined, size: 16),
                    label: const Text('Sembunyikan'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openSource(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) return;
    unawaited(launchUrl(uri));
  }

  String _wib(String? value) {
    final parsed = value == null ? null : DateTime.tryParse(value)?.toUtc();
    if (parsed == null) return 'tidak tersedia';
    final local = parsed.add(const Duration(hours: 7));
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)} WIB';
  }
}
