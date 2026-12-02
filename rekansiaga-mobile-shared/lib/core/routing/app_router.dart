import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/public/presentation/pages/public_main_page.dart';
import '../../features/public/presentation/pages/pemantauan_page.dart';
import '../../features/public/presentation/pages/panduan_siaga_page.dart';
import '../../features/public/presentation/pages/pusat_darurat_page.dart';
import '../../features/content/presentation/article_detail_page.dart';
import '../../features/reports/presentation/pages/submit_report_page.dart';
import '../../features/reports/presentation/pages/my_reports_page.dart';

abstract final class AppRoutes {
  static const root = '/';
  static const sos = '/sos';
  static const monitoring = '/pemantauan';
  static const guide = '/panduan';
  @Deprecated('Internal mobile routes are no longer registered.')
  static const login = '/staff-login';
  @Deprecated('Internal mobile routes are no longer registered.')
  static const dashboard = '/staff-dashboard';
  @Deprecated('Internal mobile routes are no longer registered.')
  static const profile = '/profile';
  static const submitReport = '/submit-report';
  static const myReports = '/my-reports';
  @Deprecated('Internal mobile routes are no longer registered.')
  static const sentinel = '/staff-sentinel';
  @Deprecated('Internal mobile routes are no longer registered.')
  static const reportDetailName = 'report-detail';
  @Deprecated('Internal mobile routes are no longer registered.')
  static const reportDetailPath = '/report-detail/:reportId';
  static const articleDetailPath = '/article/:slug';
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.root,
    redirect: (context, state) {
      final path = state.uri.path;
      if (path.startsWith('/staff-') ||
          path == '/admin' ||
          path.startsWith('/admin/') ||
          path == '/profile' ||
          path == '/report-detail' ||
          path.startsWith('/report-detail/') ||
          path == '/rekanvision-lab') {
        return AppRoutes.root;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.root,
        builder: (context, state) => PublicMainPage(
          key: ValueKey(state.uri.queryParameters['tab']),
          initialTab: state.uri.queryParameters['tab'] == '2' ? 2 : 0,
        ),
      ),
      GoRoute(
        path: AppRoutes.sos,
        builder: (context, state) => const PusatDaruratPage(),
      ),
      GoRoute(
        path: AppRoutes.articleDetailPath,
        builder: (context, state) =>
            ArticleDetailPage(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: AppRoutes.monitoring,
        builder: (context, state) {
          final onOpenMap = state.extra;
          return PemantauanPage(
            onOpenMap: onOpenMap is VoidCallback ? onOpenMap : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.guide,
        builder: (context, state) => const PanduanSiagaPage(),
      ),
      GoRoute(
        path: AppRoutes.submitReport,
        builder: (context, state) => const SubmitReportPage(),
      ),
      GoRoute(
        path: AppRoutes.myReports,
        builder: (context, state) => const MyReportsPage(),
      ),
    ],
  );
}
