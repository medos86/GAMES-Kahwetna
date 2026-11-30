import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('mode manuel : main puis tapis, somme en direct', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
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
              Player.player: [_card(ChkobbaSuit.batons, 7)],
              Player.opponent: [_card(ChkobbaSuit.deniers, 2)],
            },
            table: [
              _card(ChkobbaSuit.deniers, 3),
              _card(ChkobbaSuit.coupes, 4),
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

    // Choisir la carte de la main : flèche rouge dans le coin (#1209).
    await tester.tap(_face('batons-7').first);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('chkobba-marker-choice')),
      findsOneWidget,
    );

    // Toucher une carte du tapis la sélectionne : croix orange, somme affichée.
    await tester.tap(_face('deniers-3').first);
    await tester.pump();
    expect(find.text('Somme 3'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('chkobba-marker-pending')),
      findsOneWidget,
    );

    // 3 + 4 = 7 : check vert, puis la prise part toute seule, sans bouton (#1178).
    await tester.tap(_face('coupes-4').first);
    await tester.pump();
    expect(find.byKey(const ValueKey('chkobba-marker-valid')), findsWidgets);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Prendre'), findsNothing);
    expect(find.text('Somme 7'), findsNothing);
  });
}
