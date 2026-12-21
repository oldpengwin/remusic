import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/motion/ui_moment.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/shared/widgets/moments/moment_glyph.dart';

Future<void> _pumpGlyph(
  WidgetTester tester,
  UiMoment moment, {
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: build_dark_theme(),
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: MomentGlyph(
              moment: moment,
              size: 72,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 30));
}

void main() {
  testWidgets('all 36 interactions build and respond to a tap', (tester) async {
    for (final spec in uiMomentCatalog) {
      await _pumpGlyph(tester, spec.moment);
      expect(find.byType(MomentGlyph), findsOneWidget);
      await tester.tap(find.byType(MomentGlyph));
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.takeException(), isNull, reason: spec.label);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('reduced motion keeps every interaction operable', (tester) async {
    for (final spec in uiMomentCatalog) {
      await _pumpGlyph(tester, spec.moment, disableAnimations: true);
      await tester.tap(find.byType(MomentGlyph));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull, reason: spec.label);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('glyph exposes its label as a button for assistive tech',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpGlyph(tester, UiMoment.like);
    expect(find.bySemanticsLabel('Like'), findsOneWidget);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
