import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/accessibility/accessibility_settings.dart';
import '../../../../core/motion/motion_tokens.dart';
import '../../../content/data/article_repository.dart';
import '../../../content/domain/article.dart';
import '../../../content/presentation/article_cover.dart';
import '../widgets/disaster_warning_dialog.dart';

class PublicHomePage extends StatefulWidget {
  const PublicHomePage({
    super.key,
    required this.onOpenMap,
    required this.onOpenReport,
    required this.onOpenEmergency,
    required this.onOpenMonitoring,
    required this.onOpenInformation,
  });

  final VoidCallback onOpenMap;
  final VoidCallback onOpenReport;
  final VoidCallback onOpenEmergency;
  final VoidCallback onOpenMonitoring;
  final VoidCallback onOpenInformation;

  @override
  State<PublicHomePage> createState() => _PublicHomePageState();
}

class _PublicHomePageState extends State<PublicHomePage> {
  String _textSize = 'Normal';
  bool _autoReadText = true;
  bool _showSignLanguage = false;

  @override
  void initState() {
    super.initState();
    _textSize = switch (fontSizeFactorNotifier.value) {
      1.2 => 'Besar',
      1.4 => 'Sangat Besar',
      _ => 'Normal',
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(requestLocationPermission());
    });
  }

  Future<void> requestLocationPermission() async {
    // Keep the Web preview free of an automatic browser permission prompt.
    // Location remains available from explicit map/report actions.
    if (kIsWeb) return;
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (!mounted || permission != LocationPermission.deniedForever) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi ditolak permanen. Aktifkan izin lokasi melalui pengaturan aplikasi.',
            ),
          ),
        );
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Unable to request location permission: $error\n$stackTrace');
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Izin lokasi tidak dapat diminta saat ini.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            sliver: SliverList.list(
              children: [
                _HomeHeader(
                  onEmergencyTap: widget.onOpenEmergency,
                  onAccessibilityTap: () => _showAccessibilityModal(context),
                ),
                const SizedBox(height: 28),
                Text(
                  'RekanSiaga',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Halo, mari bersiap.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Informasi yang jelas membantu Anda memahami langkah berikutnya.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 20),
                MotionReveal(
                  child: _HighlightCard(onMonitoringTap: widget.onOpenMonitoring),
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 24),
                Text(
                  'Akses cepat',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = (constraints.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _QuickActionCard(
                          width: cardWidth,
                          icon: Icons.menu_book_outlined,
                          title: 'Panduan Siaga',
                          onTap: () => context.push('/panduan'),
                        ),
                        _QuickActionCard(
                          width: cardWidth,
                          icon: Icons.phone_in_talk_outlined,
                          title: 'Pusat darurat',
                          onTap: widget.onOpenEmergency,
                        ),
                        _QuickActionCard(
                          width: cardWidth,
                          icon: Icons.description_outlined,
                          title: 'Laporan saya',
                          onTap: () => context.push('/my-reports'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                _RiskAnalysisCard(
                  onPreviewWarning: () {
                    unawaited(showDisasterWarningDialog(context));
                  },
                ),
                const SizedBox(height: 24),
                _NewsSection(onSeeAll: widget.onOpenInformation),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAccessibilityModal(BuildContext context) {
    var selectedTextSize = _textSize;
    var autoReadText = _autoReadText;
    var showSignLanguage = _showSignLanguage;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final dialogColors = Theme.of(dialogContext).colorScheme;
        return Dialog(
          backgroundColor: dialogColors.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              final colorScheme = Theme.of(context).colorScheme;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Aksesibilitas & Bantuan Khusus',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: colorScheme.surfaceContainer,
                          ),
                          icon: Icon(
                            Icons.close_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ukuran Teks',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          'A-  A+',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final option in const [
                          'Normal',
                          'Besar',
                          'Sangat Besar',
                        ])
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: option == 'Sangat Besar' ? 0 : 6,
                              ),
                              child: OutlinedButton(
                                onPressed: () {
                                  setDialogState(() {
                                    selectedTextSize = option;
                                  });
                                },
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  foregroundColor: selectedTextSize == option
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant,
                                  backgroundColor: selectedTextSize == option
                                      ? colorScheme.primaryContainer
                                      : colorScheme.surface,
                                  side: BorderSide(
                                    color: selectedTextSize == option
                                        ? colorScheme.primary
                                        : colorScheme.outlineVariant,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: FittedBox(
                                  child: Text(
                                    option,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Bacakan Teks Otomatis',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        'Screen Reader Helper',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      value: autoReadText,
                      activeThumbColor: colorScheme.primary,
                      onChanged: (value) {
                        setDialogState(() => autoReadText = value);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Tampilkan Video Bahasa Isyarat pada Berita/Darurat',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      value: showSignLanguage,
                      activeThumbColor: colorScheme.primary,
                      onChanged: (value) {
                        setDialogState(() => showSignLanguage = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _textSize = selectedTextSize;
                            _autoReadText = autoReadText;
                            _showSignLanguage = showSignLanguage;
                          });
                          fontSizeFactorNotifier.value =
                              switch (selectedTextSize) {
                                'Besar' => 1.2,
                                'Sangat Besar' => 1.4,
                                _ => 1.0,
                              };
                          Navigator.of(dialogContext).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          elevation: 0,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Simpan Pengaturan'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.onEmergencyTap,
    required this.onAccessibilityTap,
  });

  final VoidCallback onEmergencyTap;
  final VoidCallback onAccessibilityTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Image.asset(
              'assets/images/logo-mobile.png',
              width: 32,
              height: 32,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sistem Siaga',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'RekanSiaga',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Aksesibilitas & Bantuan Khusus',
              onPressed: onAccessibilityTap,
              style: IconButton.styleFrom(
                backgroundColor: colorScheme.primaryContainer,
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: colorScheme.primary.withValues(alpha: 0.35),
                  ),
                ),
              ),
              icon: Icon(
                Icons.accessibility_new_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 5),
            ElevatedButton.icon(
              onPressed: onEmergencyTap,
              icon: const Icon(Icons.phone_in_talk_outlined, size: 17),
              label: const Text('Darurat'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.surface,
                foregroundColor: colorScheme.onSurface,
                side: BorderSide(color: colorScheme.outline),
                elevation: 0,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.onMonitoringTap});

  final VoidCallback onMonitoringTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pahami informasi.\nSiapkan langkah.',
              style: textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Periksa sumber dan waktu. Bedakan status kejadian dari verifikasi laporan.',
              style: textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onMonitoringTap,
              icon: const Icon(Icons.monitor_heart_outlined),
              label: const Text('Lihat pemantauan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, color: colorScheme.primary, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Icon(Icons.arrow_forward, size: 16, color: colorScheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskAnalysisCard extends StatelessWidget {
  const _RiskAnalysisCard({required this.onPreviewWarning});

  final VoidCallback onPreviewWarning;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Informasi risiko wilayah',
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  Icons.info_outline,
                  color: colorScheme.onSurfaceVariant,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Penilaian risiko terverifikasi belum tersedia',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Data risiko terverifikasi belum tersedia. Informasi yang tidak tersedia tidak berarti lokasi aman.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onPreviewWarning,
                icon: const Icon(Icons.warning_amber_rounded, size: 17),
                label: const Text('Lihat informasi peringatan'),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewsSection extends StatelessWidget {
  const _NewsSection({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final repository = ArticleRepository();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Berita Terbaru',
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: const Text('Lihat semua'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FutureBuilder<Article?>(
          future: repository.featured(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: colorScheme.primary),
              );
            }
            if (snapshot.hasError) {
              return _newsState(
                context,
                Icons.cloud_off_outlined,
                'Artikel tidak dapat dimuat. Periksa koneksi internet.',
              );
            }
            final article = snapshot.data;
            if (article == null) {
              return _newsState(
                context,
                Icons.article_outlined,
                'Belum ada artikel published.',
              );
            }
            return InkWell(
              onTap: () => context.push('/article/${article.slug}'),
              borderRadius: BorderRadius.circular(10),
              child: Ink(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ArticleCover(
                        article: article,
                        repository: repository,
                        height: 92,
                        width: 92,
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              article.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            if (article.publishedAt != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _formatNewsDate(article.publishedAt!),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  String _formatNewsDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _newsState(BuildContext context, IconData icon, String message) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
