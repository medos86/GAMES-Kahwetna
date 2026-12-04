// Domino (#1379) : la pioche envoie un dos de pierre de la pioche vers la main.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:kahwetne/widgets/pressable.dart';
import 'package:shared_preferences/shared_preferences.dart';

DominoState _round({Player starter = Player.player, int round = 1}) =>
    newDominoRound(
      targetScore: 50,
      starter: starter,
      round: round,
      random: () => 0.5,
    );

bool _isFlight(Widget widget) {
  final key = widget.key;
  return key is ValueKey<String> && key.value.startsWith('fly-');
}

Finder _flights() => find.byWidgetPredicate(_isFlight);

/// Laisse l'IA jouer jusqu'à ce que ce soit au tour du joueur.
Future<void> _waitForPlayerTurn(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    if (find.textContaining('voisin').evaluate().isEmpty) return;
    await tester.pump(const Duration(milliseconds: 1300));
  }
}

void main() {
  group('dominoMotions', () {
    test('pioche du joueur : une pierre de plus dans sa main', () {
      final before = _round();
      final after = drawDomino(before, Player.player);
      final motions = dominoMotions(before, after);

      expect(motions, hasLength(1));
      final motion = motions.single as DominoDraw;
      expect(motion.player, Player.player);
      expect(
        after.hands[Player.player]!.map((tile) => tile.id),
        contains(motion.tileId),
      );
      expect(
        before.hands[Player.player]!.map((tile) => tile.id),
        isNot(contains(motion.tileId)),
      );
    });

    test('pioche de l\'adversaire : son mouvement est signalé', () {
      final before = _round(starter: Player.opponent);
      final after = drawDomino(before, Player.opponent);
      final motions = dominoMotions(before, after);

      expect(motions, hasLength(1));
      expect(motions.single.player, Player.opponent);
    });

    test('deux pioches successives : un mouvement pour chacune', () {
      final first = _round();
      final once = drawDomino(first, Player.player);
      final twice = drawDomino(once, Player.player);

      final firstStep = dominoMotions(first, once);
      final secondStep = dominoMotions(once, twice);

      expect(firstStep, hasLength(1));
      expect(secondStep, hasLength(1));
      expect(secondStep.single.tileId, isNot(firstStep.single.tileId));
    });

    test('aucun changement : rien à animer', () {
      final state = _round();
      expect(dominoMotions(state, state), isEmpty);
    });

    test('tour de l\'adversaire : la pioche du joueur ne change rien', () {
      final state = _round(starter: Player.opponent);
      final after = drawDomino(state, Player.player);
      expect(dominoMotions(state, after), isEmpty);
    });

    test('nouvelle manche : rien à animer', () {
      final before = _round();
      final next = _round(round: 2);
      expect(dominoMotions(before, next), isEmpty);
    });
  });

  group('dominoMotions : pose (#1396)', () {
    test('pose du joueur : la pierre quitte sa main vers la chaîne', () {
      final before = _round();
      final tileId = playableTiles(before, Player.player).first.id;
      final after = playDomino(before, Player.player, tileId, DominoSide.right);
      final motions = dominoMotions(before, after);

      expect(motions, hasLength(1));
      final motion = motions.single as DominoPlay;
      expect(motion.player, Player.player);
      expect(motion.tileId, tileId);
      expect(after.chain.map((tile) => tile.id), contains(tileId));
    });

    test('pose de l\'adversaire : son mouvement est signalé', () {
      final before = _round(starter: Player.opponent);
      final tileId = playableTiles(before, Player.opponent).first.id;
      final after = playDomino(
        before,
        Player.opponent,
        tileId,
        DominoSide.right,
      );
      final motions = dominoMotions(before, after);

      expect(motions, hasLength(1));
      expect(motions.single, isA<DominoPlay>());
      expect(motions.single.player, Player.opponent);
      expect(motions.single.tileId, tileId);
    });

    test('pose sans changement de main ni de chaîne : rien à animer', () {
      final state = _round();
      expect(dominoMotions(state, state), isEmpty);
    });
  });

  group('écran Domino', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      cardAnimations.value = true;
    });

    tearDown(() => cardAnimations.value = false);

    Future<void> pumpDefi(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: DominoScreen(
            difficulty: Difficulty.facile,
            targetScore: 50,
            mode: DominoMode.defi,
          ),
        ),
      );
      await tester.pump();
      await _waitForPlayerTurn(tester);
    }

    Future<void> tapPile(WidgetTester tester) async {
      final pile = find.ancestor(
        of: find.text(t('draw')),
        matching: find.byType(Pressable),
      );
      await tester.tap(pile.first);
    }

    testWidgets('la pioche lance un dos de pierre vers la main', (
      tester,
    ) async {
      await pumpDefi(tester);
      expect(_flights(), findsNothing);

      await tapPile(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_flights(), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(_flights(), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('animations désactivées : pioche sans vol', (tester) async {
      cardAnimations.value = false;
      await pumpDefi(tester);

      await tapPile(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_flights(), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });
}
