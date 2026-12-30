import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChkobbaCard _c(Suit s, int r) =>
    ChkobbaCard(suit: s, rank: r, id: '${s.name}-$r');

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  for (final (name, size) in [
    ('phone', const Size(393, 852)),
    ('small', const Size(360, 640)),
  ]) {
    testWidgets('capture $name', (tester) async {
      SharedPreferences.setMockInitialValues({});
      cardAnimations.value = false;
      final cache =
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
      await tester.runAsync(() async {
        await _font('Bangers', ['assets/fonts/Bangers-Regular.ttf']);
        await _font('Roboto', ['$cache/Roboto-Regular.ttf', '$cache/Roboto-Black.ttf']);
        await _font('MaterialIcons', ['$cache/MaterialIcons-Regular.otf']);
      });
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: ChkobbaScreen(
            difficulty: Difficulty.facile,
            targetScore: 11,
            initialState: ChkobbaState(
              targetScore: 11,
              deck: [_c(Suit.coupes, 1)],
              hands: {
                Player.player: [_c(Suit.batons, 7), _c(Suit.coupes, 2), _c(Suit.epees, 5)],
                Player.opponent: [_c(Suit.deniers, 2), _c(Suit.deniers, 4), _c(Suit.batons, 2)],
              },
              table: [_c(Suit.deniers, 3), _c(Suit.coupes, 4), _c(Suit.epees, 9), _c(Suit.batons, 10), _c(Suit.coupes, 8), _c(Suit.epees, 1)],
              won: {
                Player.player: [_c(Suit.deniers, 7), _c(Suit.epees, 7), _c(Suit.deniers, 1)],
                Player.opponent: [_c(Suit.coupes, 7), for (var r = 5; r <= 10; r++) if (r != 7) _c(Suit.deniers, r), _c(Suit.deniers, 8)],
              },
              chkobbas: {Player.player: 1, Player.opponent: 0},
              scores: {Player.player: 0, Player.opponent: 0},
              lastCapturer: null,
              turn: Player.player,
              starter: Player.player,
              round: 1,
              winner: null,
            ),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
        await tester.pump(const Duration(milliseconds: 500));
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('$name.png'));
    });
  }
}
