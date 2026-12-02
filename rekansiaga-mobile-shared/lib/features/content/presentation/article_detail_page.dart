import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/article_repository.dart';
import '../domain/article.dart';
import 'article_cover.dart';

class ArticleDetailPage extends StatefulWidget {
  const ArticleDetailPage({super.key, required this.slug});

  final String slug;

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  final _repository = ArticleRepository();
  late Future<Article?> _article = _repository.bySlug(widget.slug);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Detail Informasi'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new),
          color: colorScheme.onSurface,
          tooltip: 'Kembali',
        ),
      ),
      body: FutureBuilder<Article?>(
        future: _article,
        builder: (context, snapshot) {
          final colorScheme = Theme.of(context).colorScheme;
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            );
          }
          if (snapshot.hasError) {
            return _state(
              'Konten tidak dapat dimuat',
              'Periksa koneksi internet lalu coba kembali.',
              () => setState(() => _article = _repository.bySlug(widget.slug)),
            );
          }
          final article = snapshot.data;
          if (article == null) {
            return _state(
              'Artikel tidak ditemukan',
              'Artikel mungkin belum dipublikasikan atau sudah diarsipkan.',
              null,
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _article = _repository.bySlug(widget.slug));
              await _article;
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ArticleCover(
                    article: article,
                    repository: _repository,
                    height: 220,
                    width: double.infinity,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  article.title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                    height: 1.25,
                  ),
                ),
                if (article.publishedAt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Dipublikasikan ${_formatDate(article.publishedAt!)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (article.summary != null &&
                    article.summary!.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    article.summary!,
                    style: TextStyle(
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Divider(color: colorScheme.outlineVariant),
                const SizedBox(height: 16),
                Text(
                  article.content,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _state(String title, String message, VoidCallback? retry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (retry != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: retry, child: const Text('Coba lagi')),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
