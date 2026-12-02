// ignore_for_file: curly_braces_in_flow_control_structures

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/rekanpantau_daily_summary.dart';
import '../../data/rekanpantau_reader.dart';
import '../../data/watched_area_store.dart';
import '../../../../core/motion/motion_tokens.dart';

const _summaryTitles = {
  DailySummaryCategory.forecast: 'Prakiraan BMKG',
  DailySummaryCategory.officialAlert: 'Peringatan resmi',
  DailySummaryCategory.regionalCap: 'Konteks CAP regional',
  DailySummaryCategory.earthquake: 'Gempa regional',
  DailySummaryCategory.publishedEvent: 'Kejadian terbit',
};

class RekanPantauDailySummary extends StatefulWidget {
  const RekanPantauDailySummary({
    super.key,
    required this.areas,
    this.snapshot,
    required this.loading,
    required this.unavailable,
    required this.onRetry,
  });
  final List<WatchedArea> areas;
  final RekanPantauSnapshot? snapshot;
  final bool loading;
  final bool unavailable;
  final VoidCallback onRetry;

  @override
  State<RekanPantauDailySummary> createState() =>
      _RekanPantauDailySummaryState();
}

class _RekanPantauDailySummaryState extends State<RekanPantauDailySummary> {
  final Set<String> _expanded = {};

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final snapshot = widget.snapshot;
    final summary = snapshot == null
        ? null
        : buildRekanPantauDailySummary(snapshot, widget.areas);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kabar Wilayah Pantauanmu',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      'Ringkasan memakai snapshot yang sama dengan Wilayah Pantauan dan Notification Center.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (snapshot != null) const Chip(label: Text('Snapshot bersama')),
            ],
          ),
        ),
        if (widget.loading && snapshot == null && widget.areas.isNotEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            ),
          ),
        if (widget.unavailable)
          Card(
            color: colors.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      snapshot == null
                          ? 'Reader tidak tersedia. Ringkasan live belum dibuat; data tidak direkayasa.'
                          : 'Pembaruan gagal. Kartu di bawah memakai snapshot terakhir yang berhasil dimuat; status sumber terbaru belum terkonfirmasi.',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          ),
        if (widget.areas.isEmpty && !widget.loading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Tambahkan wilayah pantauan untuk melihat ringkasan. Lokasi perangkat hanya dipakai setelah izin dan konfirmasi wilayah administrasi.',
              ),
            ),
          ),
        if (summary != null) ...[
          ...summary.areas.map(
            (area) => Card(
              color: colors.surfaceContainerLow,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.place_outlined, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                area.locationOrigin == 'DEVICE'
                                    ? 'LOKASI PERANGKAT · WILAYAH DIKONFIRMASI MANUAL'
                                    : 'WILAYAH FAVORIT',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                area.label,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${area.regionName} · ${area.regionCode}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Chip(
                          label: Text(
                            area.regionCode.split('.').length == 4
                                ? 'ADM4'
                                : 'Cakupan terbatas',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(area.sections.first.text),
                    Text(
                      'Diperiksa ${formatSummaryWib(area.checkedAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() => _toggle(area.areaId)),
                        child: Text(
                          _expanded.contains(area.areaId)
                              ? 'Tutup detail'
                              : 'Lihat Detail',
                        ),
                      ),
                    ),
                    MotionExpansion(
                      open: _expanded.contains(area.areaId),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: area.sections
                            .map((section) => _sectionCard(context, section))
                            .toList(growable: false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Card(
            color: colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RINGKASAN REGIONAL',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Ringkasan Kebencanaan Hari Ini',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Text(
                    'Sumatera Barat · cakupan berdasarkan snapshot wilayah pantauan, bukan seluruh provinsi.',
                  ),
                  const SizedBox(height: 8),
                  Text(summary.regional.sections[1].text),
                  Text(
                    'Diperiksa ${formatSummaryWib(summary.regional.checkedAt)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() => _toggle('regional')),
                      child: Text(
                        _expanded.contains('regional')
                            ? 'Tutup detail'
                            : 'Lihat Detail',
                      ),
                    ),
                  ),
                  MotionExpansion(
                    open: _expanded.contains('regional'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...summary.regional.sections.map(
                          (section) => _sectionCard(context, section),
                        ),
                        const Divider(),
                        const Text(
                          'Keterbatasan cakupan',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        ...summary.regional.limitations.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('• $item'),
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
      ],
    );
  }

  void _toggle(String id) {
    if (_expanded.contains(id)) {
      _expanded.remove(id);
    } else {
      _expanded.add(id);
    }
  }

  Widget _sectionCard(BuildContext context, DailySummarySection section) {
    final colors = Theme.of(context).colorScheme;
    final sourceNeedsAttention =
        section.freshness != 'fresh' ||
        !{'available', 'empty', 'not_covered'}.contains(section.sourceStatus);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _summaryTitles[section.category]!,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Chip(
                label: Text(
                  '${section.sourceStatus} · ${section.freshness}',
                  style: TextStyle(
                    color: sourceNeedsAttention ? colors.error : colors.primary,
                  ),
                ),
              ),
            ],
          ),
          Text(section.text),
          Text(
            'Sumber: ${section.source}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'Diperiksa ${formatSummaryWib(section.checkedAt)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (section.messageIds.isNotEmpty)
            Text(
              'ID CAP selaras dengan Notification Center: ${section.messageIds.join(', ')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (section.sourceUrl != null)
            TextButton.icon(
              onPressed: () => _open(section.sourceUrl!),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text('Sumber ${_summaryTitles[section.category]}'),
            ),
        ],
      ),
    );
  }

  void _open(String value) {
    final uri = Uri.tryParse(value);
    if (uri != null && uri.scheme == 'https')
      unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
  }
}
