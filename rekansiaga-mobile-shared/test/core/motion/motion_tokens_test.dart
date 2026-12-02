import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/core/motion/motion_tokens.dart';

void main() {
  test('shared motion tokens match React timing and easing', () {
    expect(MotionTokens.micro, const Duration(milliseconds: 160));
    expect(MotionTokens.panel, const Duration(milliseconds: 240));
    expect(MotionTokens.page, const Duration(milliseconds: 320));
    expect(
      [
        MotionTokens.easing.a,
        MotionTokens.easing.b,
        MotionTokens.easing.c,
        MotionTokens.easing.d,
      ],
      [0.2, 0.7, 0.2, 1.0],
    );
  });

  testWidgets('MotionReveal settles and keeps content available', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MotionReveal(child: Text('Siap'))),
      ),
    );
    await tester.pumpAndSettle(MotionTokens.panel);

    expect(find.text('Siap'), findsOneWidget);
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      1,
    );
  });

  testWidgets('MotionReveal is immediate when reduced motion is enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: MotionReveal(child: Text('Siap'))),
        ),
      ),
    );

    final opacity = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(opacity.opacity, 1);
    expect(opacity.duration, Duration.zero);
  });

  testWidgets('MotionExpansion follows an explicit open and close action', (
    tester,
  ) async {
    var open = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => setState(() => open = !open),
                  child: const Text('Toggle'),
                ),
                MotionExpansion(open: open, child: const Text('Rincian')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Rincian'), findsNothing);

    await tester.tap(find.text('Toggle'));
    await tester.pumpAndSettle(MotionTokens.panel);
    expect(find.text('Rincian'), findsOneWidget);

    await tester.tap(find.text('Toggle'));
    await tester.pumpAndSettle(MotionTokens.panel);
    expect(find.text('Rincian'), findsNothing);
  });
}
