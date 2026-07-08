@Tags(['golden'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'package:algoarena/core/theme.dart';

// Pixel golden: proves the heading style (Space Grotesk, wght 700) renders
// visibly heavier than the body style (Inter, wght 400) at the SAME font size,
// so only weight/family differ.
//
// Tagged 'golden' and excluded from CI (goldens are platform-sensitive and need
// committed reference PNGs). Generate/refresh the reference locally with:
//   flutter test --tags golden --update-goldens
// then run:
//   flutter test --tags golden

/// Load a BUNDLED variable font from disk into the test font manager, so the
/// golden renders real glyphs/weights instead of the test placeholder font.
/// (`flutter test` runs with cwd = the package root, so the path is relative.)
Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('SpaceGrotesk', 'assets/fonts/SpaceGrotesk.ttf');
    await _loadFont('Inter', 'assets/fonts/Inter.ttf');
  });

  testWidgets('heading (SpaceGrotesk 700) vs body (Inter 400) render distinctly',
      (tester) async {
    final theme = AppTheme.light();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Same text + same size -> the only difference is weight/family.
                Text('Algorithms', style: theme.textTheme.displaySmall?.copyWith(fontSize: 28)),
                const SizedBox(height: 10),
                Text('Algorithms', style: theme.textTheme.bodyMedium?.copyWith(fontSize: 28)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Column),
      matchesGoldenFile('goldens/heading_vs_body.png'),
    );
  });
}
