import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rekansiaga/main.dart';

void main() {
  testWidgets('assembles the brand, reveals copy, holds, then fades home in', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Beranda siap'))),
        ),
      ],
    );

    await tester.pumpWidget(
      MyApp(
        router: router,
        welcomeFrameReady: Future<void>.value(),
        welcomeLogoReady: Future<void>.value(),
      ),
    );
    expect(find.byKey(const ValueKey('welcome-content')), findsOneWidget);
    expect(
      tester
          .widget<ColoredBox>(find.byKey(const ValueKey('welcome-background')))
          .color,
      const Color(0xFF0B4C56),
    );
    expect(
      tester
          .widget<Opacity>(find.byKey(const ValueKey('welcome-content')))
          .opacity,
      0,
      reason:
          'The first Flutter frame must render before the animation starts.',
    );
    expect(
      (tester
                  .widget<AnimatedBuilder>(
                    find.byKey(const ValueKey('welcome-progress-clock')),
                  )
                  .animation
              as Animation<double>)
          .value,
      0,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      (tester
                  .widget<AnimatedBuilder>(
                    find.byKey(const ValueKey('welcome-progress-clock')),
                  )
                  .animation
              as Animation<double>)
          .value,
      greaterThan(0),
    );
    expect(
      tester
          .widget<Opacity>(find.byKey(const ValueKey('welcome-content')))
          .opacity,
      greaterThan(0),
    );
    expect(find.byKey(const ValueKey('welcome-logo-band-top')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('welcome-logo-band-middle')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('welcome-logo-band-bottom')),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 2700));
    expect(
      tester
          .widget<FadeTransition>(find.byKey(const ValueKey('welcome-title')))
          .opacity
          .value,
      0,
    );

    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester
          .widget<FadeTransition>(find.byKey(const ValueKey('welcome-title')))
          .opacity
          .value,
      greaterThan(0),
    );
    await tester.pump(const Duration(milliseconds: 900));
    expect(
      tester
          .widget<FadeTransition>(find.byKey(const ValueKey('welcome-title')))
          .opacity
          .value,
      closeTo(1, .001),
    );
    expect(
      tester
          .widget<FadeTransition>(find.byKey(const ValueKey('welcome-tagline')))
          .opacity
          .value,
      closeTo(1, .001),
    );

    await tester.pump(const Duration(milliseconds: 300));
    final titleSlide = find.descendant(
      of: find.byKey(const ValueKey('welcome-title')),
      matching: find.byType(SlideTransition),
    );
    final heldTitlePosition = tester
        .widget<SlideTransition>(titleSlide)
        .position
        .value;
    final heldLogoScale = tester
        .widget<ScaleTransition>(
          find.byKey(const ValueKey('welcome-logo-scale')),
        )
        .scale
        .value;
    await tester.pump(const Duration(milliseconds: 1000));
    expect(
      tester.widget<SlideTransition>(titleSlide).position.value,
      heldTitlePosition,
      reason: 'Logo and title must be still throughout the final hold.',
    );
    expect(
      tester
          .widget<ScaleTransition>(
            find.byKey(const ValueKey('welcome-logo-scale')),
          )
          .scale
          .value,
      heldLogoScale,
    );
    expect(
      tester
          .widget<Opacity>(
            find.byKey(const ValueKey('welcome-canonical-logo-opacity')),
          )
          .opacity,
      1,
    );
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('startup-welcome-overlay')),
          )
          .opacity,
      1,
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('startup-welcome-overlay')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey('startup-welcome-overlay')), findsNothing);
    expect(find.text('Beranda siap'), findsOneWidget);
    router.dispose();
  });

  testWidgets('reduced motion shows the finished brand without moving parts', (
    tester,
  ) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('Beranda')),
        ),
      ],
    );

    await tester.pumpWidget(
      MyApp(
        router: router,
        welcomeFrameReady: Future<void>.value(),
        welcomeLogoReady: Future<void>.value(),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<FadeTransition>(find.byKey(const ValueKey('welcome-title')))
          .opacity
          .value,
      1,
    );
    await tester.pump(const Duration(milliseconds: 850));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('startup-welcome-overlay')), findsNothing);
    router.dispose();
    tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
  });
}
