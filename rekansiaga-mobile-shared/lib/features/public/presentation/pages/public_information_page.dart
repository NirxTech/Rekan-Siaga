import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../content/data/article_repository.dart';
import '../../../content/domain/article.dart';
import '../../../content/presentation/article_cover.dart';
import '../widgets/disaster_category_icon.dart';

class PublicInformationPage extends StatefulWidget {
  const PublicInformationPage({
    super.key,
    required this.onOpenMap,
    required this.onOpenEmergency,
    required this.onOpenMonitoring,
    this.repository,
  });

  final VoidCallback onOpenMap;
  final VoidCallback onOpenEmergency;
  final VoidCallback onOpenMonitoring;
  final ArticleRepository? repository;

  @override
  State<PublicInformationPage> createState() => _PublicInformationPageState();
}

class _PublicInformationPageState extends State<PublicInformationPage> {
  static const _categories = [
    _InformationCategory(label: 'Terbaru', icon: null),
    _InformationCategory(label: 'Banjir', icon: DisasterCategoryIconType.flood),
    _InformationCategory(
      label: 'Gempa',
      icon: DisasterCategoryIconType.earthquake,
    ),
    _InformationCategory(
      label: 'Karhutla',
      icon: DisasterCategoryIconType.fire,
    ),
  ];

  int _selectedCategory = 0;
  late final ArticleRepository _repository;
  final _searchController = TextEditingController();
  List<Article> _articles = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _loadMoreFailed = false;
  int _page = 1;
  int _requestGeneration = 0;
  Object? _error;
  String _search = '';
  late final Future<Article?> _featuredArticle;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ArticleRepository();
    _featuredArticle = _repository.featured();
    _loadArticles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadArticles() async {
    if (!mounted) return;
    final generation = ++_requestGeneration;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _hasMore = false;
      _loadMoreFailed = false;
      _page = 1;
      _articles = const [];
      _error = null;
    });
    try {
      final articles = await _repository.publishedPage(
        page: 1,
        pageSize: 20,
        titleSearch: _search,
      );
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _articles = articles;
        _hasMore = articles.length == 20;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _loadMoreArticles() async {
    if (!mounted || _loading || _loadingMore || !_hasMore) return;
    final generation = _requestGeneration;
    final nextPage = _page + 1;
    setState(() {
      _loadingMore = true;
      _loadMoreFailed = false;
    });
    try {
      final articles = await _repository.publishedPage(
        page: nextPage,
        pageSize: 20,
        titleSearch: _search,
      );
      if (!mounted || generation != _requestGeneration) return;
      final knownIds = _articles.map((article) => article.id).toSet();
      setState(() {
        _articles = [
          ..._articles,
          ...articles.where((article) => knownIds.add(article.id)),
        ];
        _page = nextPage;
        _hasMore = articles.length == 20;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _loadingMore = false;
        _loadMoreFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InformationHeader(onEmergencyTap: widget.onOpenEmergency),
              const SizedBox(height: 14),
              _InformationSearchBar(
                controller: _searchController,
                onChanged: (value) {
                  _search = value;
                },
                onSubmitted: (_) => _loadArticles(),
              ),
              const SizedBox(height: 12),
              _CategoryChips(
                categories: _categories,
                selectedIndex: _selectedCategory,
                onSelected: (index) => setState(() {
                  _selectedCategory = index;
                }),
              ),
              const SizedBox(height: 12),
              FutureBuilder<Article?>(
                future: _featuredArticle,
                builder: (context, snapshot) {
                  final article = snapshot.data;
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const _FeaturedStoryLoading();
                  }
                  if (snapshot.hasError || article == null) {
                    return const _FeaturedStoryEmpty();
                  }
                  return _FeaturedStory(
                    article: article,
                    repository: _repository,
                  );
                },
              ),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.public_outlined,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pemantauan Kebencanaan',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Prakiraan, peringatan BMKG, gempa, dan kejadian terbit ditampilkan menurut wilayah, sumber, serta waktu pembaruannya.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const ValueKey('information-open-monitoring-button'),
                  onPressed: widget.onOpenMonitoring,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Lihat pemantauan'),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Artikel',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              _buildArticleContent(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArticleContent(BuildContext context) {
    if (_loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }
    if (_error != null) {
      return _ArticleState(
        icon: Icons.cloud_off_outlined,
        title: 'Artikel tidak dapat dimuat',
        message: 'Periksa koneksi internet lalu coba kembali.',
        onRetry: _loadArticles,
      );
    }
    if (_articles.isEmpty) {
      return const _ArticleState(
        icon: Icons.article_outlined,
        title: 'Belum ada artikel',
        message: 'Artikel yang dipublikasikan akan tampil di sini.',
      );
    }
    return Column(
      children: [
        for (final article in _articles)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => context.push('/article/${article.slug}'),
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: ArticleCover(
                        article: article,
                        repository: _repository,
                        height: 150,
                        width: double.infinity,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.title,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          if (article.summary?.trim().isNotEmpty == true) ...[
                            const SizedBox(height: 6),
                            Text(
                              article.summary!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_hasMore || _loadingMore || _loadMoreFailed)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Center(
              child: OutlinedButton.icon(
                key: const ValueKey('information-load-more'),
                onPressed: _loadingMore ? null : _loadMoreArticles,
                icon: _loadingMore
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_loadMoreFailed ? Icons.refresh : Icons.expand_more),
                label: Text(
                  _loadingMore
                      ? 'Memuat artikel…'
                      : _loadMoreFailed
                      ? 'Gagal memuat. Coba lagi'
                      : 'Muat artikel lainnya',
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _InformationHeader extends StatelessWidget {
  const _InformationHeader({required this.onEmergencyTap});

  final VoidCallback onEmergencyTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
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
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sistem Siaga',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                'RekanSiaga',
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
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
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InformationSearchBar extends StatelessWidget {
  const _InformationSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari berita bencana, lokasi, atau panduan...',
          hintStyle: TextStyle(color: Colors.blueGrey[300], fontSize: 12),
          prefixIcon: Icon(
            Icons.search,
            color: colorScheme.onSurfaceVariant,
            size: 20,
          ),
          suffixIcon: IconButton(
            onPressed: () =>
                _InformationPageStateMessage.show(context, 'Filter pencarian'),
            icon: Icon(
              Icons.tune,
              color: colorScheme.onSurfaceVariant,
              size: 19,
            ),
            tooltip: 'Filter pencarian',
          ),
          filled: true,
          fillColor: colorScheme.surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: Colors.blueGrey.shade100),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: Colors.blueGrey.shade100),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: colorScheme.secondary),
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_InformationCategory> categories;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < categories.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            _CategoryChip(
              category: categories[index],
              selected: index == selectedIndex,
              onTap: () => onSelected(index),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final _InformationCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = selected ? colorScheme.onPrimary : colorScheme.onSurface;

    return Material(
      color: selected ? colorScheme.primary : colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (category.icon case final icon?) ...[
                DisasterCategoryIcon(type: icon, size: 13, color: foreground),
                const SizedBox(width: 4),
              ],
              Text(
                category.label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedStory extends StatelessWidget {
  const _FeaturedStory({required this.article, required this.repository});

  final Article article;
  final ArticleRepository repository;

  @override
  Widget build(BuildContext context) {
    final hasCover = article.coverImagePath?.isNotEmpty == true;
    final colors = Theme.of(context).colorScheme;
    final copy = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.star_rounded, color: colors.primary),
          const SizedBox(height: 8),
          Text(
            article.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            article.summary?.trim().isNotEmpty == true
                ? article.summary!
                : 'Informasi utama dipublikasikan dari RekanSiaga.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 390;
        final image = hasCover
            ? ArticleCover(
                article: article,
                repository: repository,
                height: stacked ? 150 : 160,
                width: stacked ? double.infinity : 120,
              )
            : null;

        return InkWell(
          onTap: () => context.push('/article/${article.slug}'),
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            width: double.infinity,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: stacked
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (image != null)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(14),
                          ),
                          child: image,
                        ),
                      copy,
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: copy),
                      if (image != null)
                        ClipRRect(
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(14),
                          ),
                          child: image,
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _FeaturedStoryLoading extends StatelessWidget {
  const _FeaturedStoryLoading();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 145,
      child: Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _FeaturedStoryEmpty extends StatelessWidget {
  const _FeaturedStoryEmpty();

  @override
  Widget build(BuildContext context) {
    return const _ArticleState(
      icon: Icons.article_outlined,
      title: 'Informasi utama belum tersedia',
      message: 'Belum ada artikel published atau informasi utama aktif.',
    );
  }
}

class _ArticleState extends StatelessWidget {
  const _ArticleState({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    );
  }
}

class _InformationCategory {
  const _InformationCategory({required this.label, required this.icon});

  final String label;
  final DisasterCategoryIconType? icon;
}

abstract final class _InformationPageStateMessage {
  static void show(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$message segera hadir.')));
  }
}
