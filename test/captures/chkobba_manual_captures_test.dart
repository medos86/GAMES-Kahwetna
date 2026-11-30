// Captures des marqueurs de coin du mode manuel Chkobba (#1209) : FR et AR, 360×780 dp.
// Hors shards de test/ (voir analyze.yml) : seul le workflow « Captures Chkobba manuel » les exécute.
// Les PNG sont générés par la CI, pas en local.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChkobbaCard _card(ChkobbaSuit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

Finder _face(String id) => find.byWidgetPredicate(
      (w) => w is ChkobbaCardFace && w.card.id == id,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = false;
  });

  tearDown(() => cardAnimations.value = false);

  Future<void> pumpManual(WidgetTester tester, AppLanguage language) async {
    appLanguage.value = language;
    // 360×780 dp : physique = 720×1560 à dpr 2.
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: ChkobbaScreen(
          difficulty: Difficulty.facile,
          targetScore: 11,
          mode: ChkobbaMode.manuel,
          initialState: ChkobbaState(
            targetScore: 11,
            deck: const [],
            hands: {
              Player.player: [
                _card(ChkobbaSuit.batons, 7),
                _card(ChkobbaSuit.coupes, 2),
              ],
              Player.opponent: [_card(ChkobbaSuit.deniers, 2)],
            },
            table: [
              _card(ChkobbaSuit.deniers, 3),
              _card(ChkobbaSuit.coupes, 4),
              _card(ChkobbaSuit.epees, 9),
            ],
            won: {Player.player: [], Player.opponent: []},
            chkobbas: {Player.player: 0, Player.opponent: 0},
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
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('marqueurs : flèche rouge et croix orange en français', (
    tester,
  ) async {
    await pumpManual(tester, AppLanguage.fr);
    await tester.tap(_face('batons-7').first);
    await tester.pump();
    await tester.tap(_face('deniers-3').first);
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/chkobba_marqueurs_fr.png'),
    );
  });

  testWidgets('marqueurs : flèche rouge et croix orange en arabe', (
    tester,
  ) async {
    await pumpManual(tester, AppLanguage.ar);
    await tester.tap(_face('batons-7').first);
    await tester.pump();
    await tester.tap(_face('deniers-3').first);
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/chkobba_marqueurs_ar.png'),
    );
  });

  testWidgets('check vert pendant la combinaison valide en français', (
    tester,
  ) async {
    await pumpManual(tester, AppLanguage.fr);
    await tester.tap(_face('batons-7').first);
    await tester.pump();
    await tester.tap(_face('deniers-3').first);
    await tester.pump();
    await tester.tap(_face('coupes-4').first);
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/chkobba_valide_fr.png'),
    );
  });

  testWidgets('check vert pendant la combinaison valide en arabe', (
    tester,
  ) async {
    await pumpManual(tester, AppLanguage.ar);
    await tester.tap(_face('batons-7').first);
    await tester.pump();
    await tester.tap(_face('deniers-3').first);
    await tester.pump();
    await tester.tap(_face('coupes-4').first);
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/chkobba_valide_ar.png'),
    );
  });
}
