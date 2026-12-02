import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/report_tracking.dart';
import '../widgets/turnstile_challenge.dart';

Map<String, dynamic>? decodeSavedReportRecord(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    final credential = decoded['credential'];
    final accessToken = decoded['access_token'];
    if ((credential != null && credential is! String) ||
        (accessToken != null && accessToken is! String)) {
      return null;
    }
    if (!((credential is String && credential.isNotEmpty) ||
        (accessToken is String && accessToken.isNotEmpty))) {
      return null;
    }
    if (decoded['title'] != null && decoded['title'] is! String) {
      return null;
    }
    if (decoded['type'] != null && decoded['type'] is! String) {
      return null;
    }
    return decoded;
  } catch (_) {
    return null;
  }
}

class MyReportsPage extends StatefulWidget {
  const MyReportsPage({super.key});

  @override
  State<MyReportsPage> createState() => _MyReportsPageState();
}

class _MyReportsPageState extends State<MyReportsPage> {
  static const _storage = FlutterSecureStorage();
  static const _prefix = 'report_tracking:';
  Map<String, String> _saved = {};
  final Map<String, ReportTrackingSnapshot> _statuses = {};
  String? _activeCode;
  String? _captcha;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await _storage.readAll();
      if (!mounted) return;
      setState(() {
        _saved = Map.fromEntries(
          all.entries.where((entry) => entry.key.startsWith(_prefix)).toList()
            ..sort((a, b) => b.key.compareTo(a.key)),
        );
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Kredensial laporan lokal tidak dapat dibaca.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _track(String code, String credential, String captcha) async {
    if (captcha.isEmpty || credential.isEmpty) return;
    setState(() {
      _activeCode = code;
      _error = null;
    });
    try {
      final singleCodeEnabled =
          dotenv.env['VITE_REPORT_SINGLE_CODE_ENABLED'] == 'true';
      final isSingleCredential =
          singleCodeEnabled && credential.startsWith('RK2-');
      final accessToken = credential;
      final response = await Supabase.instance.client.functions
          .invoke(
            'report-gateway',
            body: {
              'action': 'track',
              if (isSingleCredential) 'tracking_credential': credential,
              if (!isSingleCredential) 'tracking_code': code,
              if (!isSingleCredential) 'access_token': accessToken,
              'captcha_token': captcha,
            },
          )
          .timeout(const Duration(seconds: 25));
      final data = ReportTrackingSnapshot.fromJson(response.data);
      if (!mounted) return;
      setState(() {
        _statuses[code] = data;
        _activeCode = null;
        _captcha = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Status belum dapat dimuat. Periksa koneksi, deployment Gateway, dan kredensial; laporan tidak dikirim ulang.';
          _activeCode = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Saya'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _saved.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : _saved.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada kredensial laporan yang tersimpan di perangkat ini. Simpan kredensial saat mengirim laporan.',
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null)
                  Text(_error!, style: TextStyle(color: colors.error)),
                for (final entry in _saved.entries) _card(entry),
              ],
            ),
    );
  }

  Widget _card(MapEntry<String, String> entry) {
    final code = entry.key.substring(_prefix.length);
    final record = decodeSavedReportRecord(entry.value);
    if (record == null) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Data tersimpan untuk laporan $code tidak dapat dibaca. Statusnya tidak diperiksa; simpan data ini untuk bantuan pemulihan.',
          ),
        ),
      );
    }
    final status = _statuses[code];
    final active = _activeCode == code;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              record['title'] as String? ?? 'Laporan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('${record['type'] ?? 'Kategori'} • $code'),
            const SizedBox(height: 12),
            if (status == null)
              const Text('Status belum diperiksa dari server.'),
            if (status != null) ...[
              Text(
                'Status: ${_statusLabel(status.status)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text('Dibuat: ${_formatTimestamp(status.createdAt)}'),
              Text('Diperbarui: ${_formatTimestamp(status.updatedAt)}'),
              for (final event in status.history)
                Text(
                  '${_statusLabel(event.status)} • ${_formatTimestamp(event.changedAt)}',
                ),
            ],
            if (active && _captcha == null)
              TurnstileChallenge(
                action: 'track',
                onToken: (token) {
                  if (token == null) {
                    if (mounted) {
                      setState(() {
                        _captcha = null;
                        _activeCode = null;
                        _error = 'Verifikasi kedaluwarsa atau gagal dimuat. Tekan Periksa status untuk mencoba verifikasi baru.';
                      });
                    }
                    return;
                  }
                  setState(() => _captcha = token);
                  _track(
                    code,
                    ((record['credential'] as String?)?.isNotEmpty ?? false)
                        ? record['credential'] as String
                        : record['access_token'] as String? ?? '',
                    token,
                  );
                },
              ),
            if (active) const LinearProgressIndicator(),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: active
                    ? null
                    : () => setState(() {
                        _activeCode = code;
                        _captcha = null;
                        _error = null;
                      }),
                icon: const Icon(Icons.refresh),
                label: Text(active ? 'Memeriksa…' : 'Periksa status'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status) => switch (status) {
    'unverified' => 'Diterima, belum diverifikasi',
    'under_review' => 'Sedang ditinjau',
    'verified' => 'Terverifikasi',
    'rejected' => 'Ditolak',
    _ => 'Status tidak diketahui',
  };

  String _formatTimestamp(DateTime value) => value.toLocal().toString();
}
