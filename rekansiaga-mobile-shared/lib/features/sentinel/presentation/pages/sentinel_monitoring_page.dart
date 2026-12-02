import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:rekansiaga/features/sentinel/data/sentinel_case_service.dart';

class SentinelMonitoringPage extends StatefulWidget {
  const SentinelMonitoringPage({super.key});

  @override
  State<SentinelMonitoringPage> createState() => _SentinelMonitoringPageState();
}

class _SentinelMonitoringPageState extends State<SentinelMonitoringPage> {
  late final SupabaseClient _client = Supabase.instance.client;
  late final SentinelCaseService _caseService = SentinelCaseService(_client);
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _stations = [];
  List<Map<String, dynamic>> _observations = [];
  List<Map<String, dynamic>> _cases = [];
  List<Map<String, dynamic>> _sourceChecks = [];
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _openingAudit = [];
  bool _openingAuditAvailable = true;
  bool _observingSource = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _client.rpc('sentinel_station_dashboard'),
        _client
            .from('sentinel_observations')
            .select(
              'id,station_id,device_id,event_id,observed_at,received_at,observation_type,measured_value,unit,quality_status,quality_score,quality_reason,source_url,source_authority,source_fetched_at,evidence_path,mode',
            )
            .order('observed_at', ascending: false)
            .limit(50),
        _client
            .from('sentinel_monitoring_cases')
            .select(
              'id,case_origin,finding_code,summary,details,case_status,case_version,mode,opened_at,station_id,source_id,observation_id',
            )
            .order('opened_at', ascending: false)
            .limit(100),
        _client
            .from('sentinel_source_checks')
            .select(
              'id,dataset,health_status,source_url,record_count,latest_source_at,fetched_at,checked_at,expires_at,error_code,mode',
            )
            .order('checked_at', ascending: false)
            .limit(50),
        _client
            .from('sentinel_case_reviews')
            .select(
              'id,case_id,case_version,from_status,to_status,reason,actor_id,correlation_id,reviewed_at',
            )
            .order('reviewed_at', ascending: false)
            .limit(200),
      ]);
      final openingAudit = await _loadOpeningAudit();
      if (!mounted) return;
      setState(() {
        _stations = _rows(results[0]);
        _observations = _rows(results[1]);
        _cases = _rows(results[2]);
        _sourceChecks = _rows(results[3]);
        _reviews = _rows(results[4]);
        _openingAudit = openingAudit;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Data Sentinel belum tersedia atau akun tidak memiliki akses operator.';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _rows(dynamic value) => (value as List)
      .map((row) => Map<String, dynamic>.from(row as Map))
      .toList();

  Future<List<Map<String, dynamic>>> _loadOpeningAudit() async {
    try {
      final rows = await _client
          .from('sentinel_case_open_audit')
          .select(
            'id,case_id,observation_id,actor_id,event_type,occurred_at,details',
          )
          .order('occurred_at', ascending: false)
          .limit(200);
      _openingAuditAvailable = true;
      return _rows(rows);
    } on PostgrestException catch (error) {
      if (error.code == '42P01' || error.code == 'PGRST205') {
        _openingAuditAvailable = false;
        return [];
      }
      rethrow;
    }
  }

  String _requestId() {
    final bytes = List<int>.generate(
      16,
      (_) => math.Random.secure().nextInt(256),
    );
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _observeSource(String dataset) async {
    setState(() => _observingSource = true);
    try {
      await _client.functions.invoke(
        'sentinel-source-observe',
        body: {'dataset': dataset, 'request_id': _requestId()},
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pemeriksaan sumber dicatat internal; tidak membuat peringatan publik.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pemeriksaan sumber gagal. Pastikan fungsi backend tersedia dan akun memiliki peran operator.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _observingSource = false);
    }
  }

  Future<void> _review(Map<String, dynamic> item, String nextStatus) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Review ${item['id']}'),
        content: TextField(
          controller: reasonController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Alasan review (wajib)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final value = reasonController.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Simpan review'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || !mounted) return;
    try {
      await _client.rpc(
        'sentinel_review_case',
        params: {
          'p_case_id': item['id'],
          'p_expected_version': item['case_version'],
          'p_new_status': nextStatus,
          'p_reason': reason,
        },
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review tersimpan pada backend bersama.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Review gagal disimpan. Muat ulang dan periksa akses atau konflik status.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openTestCase(Map<String, dynamic> observation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buat kasus pemeriksaan TEST?'),
        content: Text(
          'Kasus internal dibuat dari observasi ${observation['id']}. Ini bukan klaim bahaya dan tidak membuat peringatan publik.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Buat kasus TEST')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final result = await _caseService.openTestCaseFromObservation(
        observation['id'] as String,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.duplicate ? 'Kasus untuk observasi ini sudah ada.' : 'Kasus pemeriksaan TEST dan audit pembukaan tersimpan.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kasus gagal dibuat. Periksa akses operator dan muat ulang data.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Sentinel internal'),
      actions: [
        IconButton(
          onPressed: _load,
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'INTERNAL · Data TEST tetap terpisah dari informasi dan peringatan publik.',
                    ),
                  ),
                ),
                _section(
                  'Station health',
                  _stations
                      .map(
                        (row) => ListTile(
                          leading: const Icon(Icons.sensors_outlined),
                          title: Text(
                            '${row['station_name'] ?? row['station_code']} · ${row['health_status']}',
                          ),
                          subtitle: Text(
                            '${row['device_code'] ?? 'Tanpa perangkat'} · heartbeat ${row['last_heartbeat_at'] ?? 'tidak tersedia'}',
                          ),
                        ),
                      )
                      .toList(),
                ),
                Card(
                  margin: const EdgeInsets.only(top: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemeriksaan sumber resmi',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Text(
                          'Provenance dicatat internal. Cakupan nasional tidak otomatis dipetakan menjadi kejadian lokal.',
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final entry in const {
                              'earthquakes': 'Gempa terbaru',
                              'felt_earthquakes': 'Gempa dirasakan',
                              'weather_alerts': 'Peringatan cuaca',
                            }.entries)
                              OutlinedButton(
                                onPressed: _observingSource
                                    ? null
                                    : () => _observeSource(entry.key),
                                child: Text(entry.value),
                              ),
                          ],
                        ),
                        if (_observingSource) const LinearProgressIndicator(),
                        ..._sourceChecks
                            .take(5)
                            .map(
                              (row) => ListTile(
                                dense: true,
                                title: Text(
                                  '${row['dataset']} · ${row['health_status']} · ${row['mode']}',
                                ),
                                subtitle: Text(
                                  'Diperiksa ${row['checked_at']} · ${row['source_url'] ?? row['error_code'] ?? 'Sumber tidak tersedia'}',
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                _section(
                  'Observasi Cloud internal (${_observations.length})',
                  _observations
                      .map(
                        (row) => Card(
                          child: ExpansionTile(
                            leading: const Icon(Icons.fact_check_outlined),
                            title: Text(
                              '${row['observation_type']} · ${row['quality_status']}',
                            ),
                            subtitle: Text(
                              '${row['measured_value'] ?? 'Nilai tidak tersedia'} ${row['unit'] ?? ''} · ${row['mode']} · ${row['observed_at']}',
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              12,
                            ),
                            children: [
                              _detail('Observation ID', row['id']),
                              _detail('Status kualitas', row['quality_status']),
                              _detail(
                                'Mode / event',
                                '${row['mode']} / ${row['event_id']}',
                              ),
                              _detail(
                                'Stasiun / perangkat',
                                '${row['station_id']} / ${row['device_id']}',
                              ),
                              _detail(
                                'Waktu observasi / diterima',
                                '${row['observed_at']} / ${row['received_at']}',
                              ),
                              _detail(
                                'Alasan kualitas',
                                row['quality_reason'] ?? 'Tidak dicantumkan',
                              ),
                              _detail(
                                'Sumber / otoritas',
                                '${row['source_url'] ?? 'Tidak dicantumkan'} / ${row['source_authority'] ?? 'Tidak dicantumkan'}',
                              ),
                              if (row['mode'] == 'TEST')
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: !_openingAuditAvailable ||
                                            _cases.any(
                                              (item) =>
                                                  item['observation_id'] ==
                                                      row['id'] &&
                                                  item['mode'] == 'TEST',
                                            )
                                        ? null
                                        : () => _openTestCase(row),
                                    child: Text(
                                      _cases.any(
                                        (item) =>
                                            item['observation_id'] == row['id'] &&
                                            item['mode'] == 'TEST',
                                      )
                                          ? 'Kasus TEST sudah ada'
                                          : _openingAuditAvailable
                                              ? 'Buat kasus pemeriksaan TEST'
                                              : 'Menunggu migration backend',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
                if (!_openingAuditAvailable)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Dukungan kasus TEST menunggu migration backend. '
                        'Observasi dan kasus yang sudah ada tetap dapat dibaca.',
                      ),
                    ),
                  ),
                _section(
                  'Antrean review',
                  _cases.map((row) {
                    final status = row['case_status'] as String;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${row['finding_code']} · $status',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${row['summary']} · ${row['mode']} · ${row['opened_at']}',
                            ),
                            Text(
                              'Case ID: ${row['id']} · Observation ID: ${row['observation_id'] ?? 'Tidak terkait'}',
                            ),
                            if (row['details'] != null)
                              Text('Detail: ${row['details']}'),
                            ..._openingAudit
                                .where((entry) => entry['case_id'] == row['id'])
                                .map((entry) => Text(
                                      'Dibuka staf ${entry['actor_id']} · ${entry['occurred_at']} · ${entry['details']}',
                                    )),
                            ..._reviews
                                .where((entry) => entry['case_id'] == row['id'])
                                .map(
                                  (entry) => Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'Audit: ${entry['from_status']} → ${entry['to_status']} · ${entry['reason']} · ${entry['actor_id']} · ${entry['reviewed_at']}',
                                    ),
                                  ),
                                ),
                            if (status == 'OPEN')
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => _review(row, 'IN_REVIEW'),
                                  child: const Text('Mulai review'),
                                ),
                              ),
                            if (status == 'IN_REVIEW')
                              Wrap(
                                alignment: WrapAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => _review(row, 'RESOLVED'),
                                    child: const Text('Selesaikan'),
                                  ),
                                  TextButton(
                                    onPressed: () => _review(row, 'DISMISSED'),
                                    child: const Text(
                                      'Tutup sebagai tidak perlu',
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
  );

  Widget _section(String title, List<Widget> rows) => Card(
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Belum ada data.'),
            )
          else
            ...rows,
        ],
      ),
    ),
  );

  Widget _detail(String label, Object? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text('$label: ${value ?? 'Tidak tersedia'}'),
    ),
  );
}
