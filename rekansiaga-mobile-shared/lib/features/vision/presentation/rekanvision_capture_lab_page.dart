import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class RekanVisionCaptureLabPage extends StatefulWidget {
  const RekanVisionCaptureLabPage({super.key});

  @override
  State<RekanVisionCaptureLabPage> createState() =>
      _RekanVisionCaptureLabPageState();
}

class _RekanVisionCaptureLabPageState extends State<RekanVisionCaptureLabPage> {
  final _picker = ImagePicker();
  XFile? _frame;
  Uint8List? _frameBytes;
  String? _adbCachePath;
  String? _message;
  bool _busy = false;

  Future<void> _capture() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final frame = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 100,
        requestFullMetadata: false,
      );
      if (!mounted) return;
      if (frame == null) {
        setState(() => _message = 'Pengambilan frame dibatalkan.');
        return;
      }
      final frameBytes = await frame.readAsBytes();
      if (!mounted) return;
      final marker = '/com.example.rekansiaga/';
      final markerIndex = frame.path.indexOf(marker);
      final relativePath = markerIndex < 0
          ? null
          : frame.path
                .substring(markerIndex + marker.length)
                .replaceAll('\\', '/');
      setState(() {
        _frame = frame;
        _frameBytes = frameBytes;
        _adbCachePath =
            relativePath != null &&
                relativePath.startsWith('cache/') &&
                !relativePath.contains('..')
            ? relativePath
            : null;
        _message = 'Frame tersimpan lokal di cache aplikasi. Tidak dikirim ke Gateway atau Supabase.';
      });
    } on PlatformException {
      if (mounted) {
        setState(() => _message = 'Kamera tidak tersedia atau izin ditolak.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Frame tidak dapat diambil. Coba lagi setelah kamera siap.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyPath() async {
    final path = _adbCachePath;
    if (path == null) return;
    await Clipboard.setData(ClipboardData(text: path));
    if (mounted) {
      setState(
        () => _message = 'Path cache disalin. Frame tetap lokal di perangkat.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('RekanVision Lab · TEST')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: colors.errorContainer,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'MODE UJI TERKONTROL. Gunakan wadah kecil yang stabil dan jauh dari perangkat listrik. Frame tidak dikirim, tidak dianalisis sebagai bahaya, dan tidak dapat membuat peringatan publik. Matikan lokasi kamera bila memungkinkan. Sebagian perangkat tetap menyimpan metadata pada foto; frame hanya disimpan di cache aplikasi dan helper transfer lokal akan menghapus metadata saat menyalin ke komputer. Hapus foto uji dari cache setelah evaluasi.',
              ),
            ),
          ),
          if (kIsWeb) ...[
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'RekanVision Capture Lab membutuhkan kamera aplikasi Android dan tidak tersedia di development preview Web.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || kIsWeb ? null : _capture,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(
              _busy ? 'Membuka kamera…' : 'Ambil frame dari kamera belakang',
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(_message!)),
          ],
          if (_frame case final frame?) ...[
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(_frameBytes!, fit: BoxFit.contain),
            ),
            const SizedBox(height: 8),
            SelectableText('File lokal: ${frame.name}'),
            if (_adbCachePath case final cachePath?) ...[
              SelectableText('ADB app-cache path: $cachePath'),
              OutlinedButton.icon(
                onPressed: _copyPath,
                icon: const Icon(Icons.copy),
                label: const Text('Salin path untuk transfer lokal via ADB'),
              ),
            ],
            const Text(
              'Kalibrasi ROI, anchor, dan garis air dilakukan pada PoC Python yang sama setelah frame dipindahkan ke komputer. Catat penggaris ground truth pada saat capture; hasil tetap TEST dan tidak mengubah status kebencanaan.',
            ),
          ],
        ],
      ),
    );
  }
}
