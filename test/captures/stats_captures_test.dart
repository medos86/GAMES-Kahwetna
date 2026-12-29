// Captures de l'écran Stats (#2350) : FR et AR, 360 dp de large.
// Hors shards de test/ : les PNG sont générés par la CI, pas en local.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';
import 'package:material_ui/material_ui.dart';

class _FakeStore implements GameStatsStore {
  @override
  Future<List<GameRecord>> load(String game) async => [
        for (var i = 0; i < 16; i++)
          GameRecord(
            game: game,
            playedAt: DateTime(2026, 12, 1 + i, 12),
            won: i % 3 != 0 && i % 7 != 5,
            score: 20 + (i * 37) % 80,
            difficulty: i.isEven ? 'facile' : 'moyen',
            abandoned: i % 7 == 5,
          ),
      ];

  @override
  Future<void> append(GameRecord record) async {}

  @override
  Future<void> clear(String game) async {}
}

/// Sans polices chargées, les tests dessinent des carrés à la place du texte.
Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final material = '$sdk/bin/cache/artifacts/material_fonts';
    await _loadFont('Bangers', 'assets/fonts/Bangers-Regular.ttf');
    await _loadFont('Tajawal', 'assets/fonts/Tajawal-Regular.ttf');
    await _loadFont('Roboto', '$material/Roboto-Regular.ttf');
    await _loadFont('MaterialIcons', '$material/MaterialIcons-Regular.otf');
  });

  tearDown(() => appLanguage.value = AppLanguage.fr);

  for (final language in [AppLanguage.fr, AppLanguage.ar]) {
    testWidgets('capture Stats ${language.name}', (tester) async {
      appLanguage.value = language;
      tester.view.physicalSize = const Size(360 * 2, 1400 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'Roboto',
            fontFamilyFallback: const ['Tajawal'],
          ),
          // Comme l'app : mise en page LTR même en arabe (#241).
          builder: (context, child) => Directionality(
            textDirection: TextDirection.ltr,
            child: child!,
          ),
          home: GameStatsScreen(
            game: 'rami',
            title: 'Rami',
            store: _FakeStore(),
            now: () => DateTime(2026, 12, 20),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/stats_${language.name}.png'),
      );
    });
  }
}
