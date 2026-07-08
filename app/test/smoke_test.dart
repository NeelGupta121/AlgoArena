import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:algoarena/core/theme.dart';
import 'package:algoarena/core/widgets/difficulty_chip.dart';

// Hermetic smoke tests: they exercise real app widgets through the Flutter
// render pipeline but deliberately AVOID AppTheme (which pulls runtime-fetched
// Google Fonts) and any plugin-backed widgets — so they run offline in CI with
// no network calls and no platform channels.
void main() {
  group('AppColors.difficulty', () {
    test('maps known difficulties and falls back to primary', () {
      expect(AppColors.difficulty('EASY'), AppColors.easy);
      expect(AppColors.difficulty('MEDIUM'), AppColors.medium);
      expect(AppColors.difficulty('HARD'), AppColors.hard);
      expect(AppColors.difficulty('UNKNOWN'), AppColors.primary);
    });
  });

  group('DifficultyChip', () {
    Future<void> pumpChip(WidgetTester tester, String difficulty) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Center(child: DifficultyChip(difficulty))),
        ),
      );
    }

    testWidgets('renders a capitalized label for each difficulty', (tester) async {
      await pumpChip(tester, 'EASY');
      expect(find.text('Easy'), findsOneWidget);

      await pumpChip(tester, 'MEDIUM');
      expect(find.text('Medium'), findsOneWidget);

      await pumpChip(tester, 'HARD');
      expect(find.text('Hard'), findsOneWidget);
    });

    testWidgets('colors the label by difficulty', (tester) async {
      await pumpChip(tester, 'HARD');
      final text = tester.widget<Text>(find.text('Hard'));
      expect(text.style?.color, AppColors.hard);
    });
  });

  group('StatusPill', () {
    testWidgets('renders its label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: StatusPill('LIVE', color: AppColors.easy)),
        ),
      );
      expect(find.text('LIVE'), findsOneWidget);
    });
  });

  group('AppTheme (bundled fonts — offline-safe)', () {
    testWidgets('light/dark themes build and render without a font fetch', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const Scaffold(body: Center(child: DifficultyChip('MEDIUM'))),
      ));
      expect(find.text('Medium'), findsOneWidget);
    });

    test('heading and body slots resolve to distinct weights', () {
      final t = AppTheme.light().textTheme;
      final heading = t.displaySmall!;
      final body = t.bodyMedium!;
      double wght(TextStyle s) =>
          s.fontVariations!.firstWhere((v) => v.axis == 'wght').value;
      // Heading is explicitly bold; body is not. The decisive check is the
      // variable-font wght axis (body's fontWeight may be null/inherited, so we
      // assert the axis value that _withWeightAxis resolves per slot).
      expect(heading.fontWeight, FontWeight.w700);
      expect(wght(heading), 700);
      expect(wght(body), 400);
      expect(wght(heading), greaterThan(wght(body)));
    });
  });
}
