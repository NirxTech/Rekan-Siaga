import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/content/data/article_repository.dart';
import 'package:rekansiaga/features/content/domain/article.dart';
import 'package:rekansiaga/features/public/presentation/pages/public_information_page.dart';

void main() {
  testWidgets(
    'featured article card adapts at compact, standard and wide phone widths',
    (tester) async {
      for (final width in [360.0, 390.0, 430.0]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 820);
        final repository = _FakeArticleRepository()
          ..featuredArticle = Article(
            id: 'featured',
            title:
                'Informasi kesiapsiagaan dengan judul panjang untuk menguji lebar layar',
            slug: 'featured',
            summary:
                'Ringkasan panjang berisi beberapa kalimat yang harus membungkus tanpa mendorong konten keluar dari kartu unggulan.',
            content: 'Konten',
            coverImagePath: null,
            sourceUrl: null,
            publicationStatus: 'published',
            publishedAt: DateTime.utc(2026),
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
            isFeatured: true,
          );

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
              child: Scaffold(
                body: PublicInformationPage(
                  onOpenMap: () {},
                  onOpenEmergency: () {},
                  onOpenMonitoring: () {},
                  repository: repository,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'width=$width');
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'loads the next published article page and retries a failed page',
    (tester) async {
      final repository = _FakeArticleRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PublicInformationPage(
              onOpenMap: () {},
              onOpenEmergency: () {},
              onOpenMonitoring: () {},
              repository: repository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Artikel 01'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('information-load-more')),
        findsOneWidget,
      );

      repository.failNextPageTwoRequest = true;
      await tester.ensureVisible(
        find.byKey(const ValueKey('information-load-more')),
      );
      await tester.tap(find.byKey(const ValueKey('information-load-more')));
      await tester.pumpAndSettle();
      expect(find.text('Gagal memuat. Coba lagi'), findsOneWidget);
      expect(find.text('Artikel 01'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('information-load-more')));
      await tester.pumpAndSettle();
      expect(find.text('Artikel halaman berikutnya'), findsOneWidget);
      expect(find.byKey(const ValueKey('information-load-more')), findsNothing);
      expect(repository.requestedPages, [1, 2, 2]);
      expect(repository.featuredRequests, 1);
    },
  );
}

class _FakeArticleRepository extends ArticleRepository {
  bool failNextPageTwoRequest = false;
  Article? featuredArticle;
  int featuredRequests = 0;
  final List<int> requestedPages = [];

  _FakeArticleRepository() : super();

  @override
  Future<List<Article>> publishedPage({
    int page = 1,
    int pageSize = 20,
    String? titleSearch,
  }) async {
    requestedPages.add(page);
    if (page == 2 && failNextPageTwoRequest) {
      failNextPageTwoRequest = false;
      throw StateError('synthetic network failure');
    }
    if (page == 1) {
      return List.generate(
        20,
        (index) => _article(
          'Artikel ${(index + 1).toString().padLeft(2, '0')}',
          index,
        ),
      );
    }
    return [_article('Artikel halaman berikutnya', 21)];
  }

  @override
  Future<Article?> featured() async {
    featuredRequests++;
    return featuredArticle;
  }

  Article _article(String title, int index, {String? summary}) => Article(
    id: 'article-$index',
    title: title,
    slug: 'article-$index',
    summary: summary,
    content: 'Isi contoh',
    coverImagePath: null,
    sourceUrl: null,
    publicationStatus: 'published',
    publishedAt: DateTime.utc(2026, 1, 1).add(Duration(minutes: index)),
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
    isFeatured: false,
  );
}
