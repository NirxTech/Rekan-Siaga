import 'package:flutter/material.dart';

import '../../content/domain/article.dart';
import '../data/article_repository.dart';

class ArticleCover extends StatelessWidget {
  const ArticleCover({
    super.key,
    required this.article,
    required this.repository,
    this.height,
    this.width,
  });

  final Article article;
  final ArticleRepository repository;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final path = article.coverImagePath?.trim();
    if (path == null || path.isEmpty) return _placeholder(context);
    if (path.startsWith('https://') || path.startsWith('http://')) {
      final uri = Uri.tryParse(path);
      if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
        return _placeholder(context);
      }
      return Image.network(
        uri.toString(),
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(context),
      );
    }
    if (!path.startsWith('article-media/')) return _placeholder(context);
    return Image.network(
      repository.coverUri(article.slug).toString(),
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: width,
      child: Container(
        color: colorScheme.surfaceContainer,
        alignment: Alignment.center,
        child: Icon(
          Icons.article_outlined,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
