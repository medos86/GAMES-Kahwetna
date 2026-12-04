// Domino (#1379 pioche, #1380 pose) : les pierres piochées et posées volent vers leur place.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:kahwetne/widgets/card_motion.dart';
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

/// Vol d'une pierre posée (face visible), à distinguer du dos d'une pioche.
Finder _faceFlights() => find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == '_FlyingTile',
    );

/// Pierres de la main, pour les toucher.
Finder _handTiles() => find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == '_HandTile',
    );

/// Pierres de la chaîne encore en route : leur case est masquée.
Finder _landingSlots() => find.byWidgetPredicate(
      (widget) => widget is MaskedSlot && widget.hidden,
    );

/// Laisse l'IA jouer jusqu'à ce que ce soit au tour du joueur, puis laisse finir les vols.
Future<void> _waitForPlayerTurn(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    if (find.textContaining('voisin').evaluate().isEmpty) break;
    await tester.pump(const Duration(milliseconds: 1300));
  }
  await tester.pump(const Duration(seconds: 1));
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

  group('dominoMotions : poses', () {
    test('pose du joueur : la pierre passe de sa main à la chaîne', () {
      final before = _round();
      final tile = before.hands[Player.player]!.first;
      final after = playDomino(
        before,
        Player.player,
        tile.id,
        DominoSide.right,
      );
      final motions = dominoMotions(before, after);

      expect(motions, hasLength(1));
      final motion = motions.single as DominoPlace;
      expect(motion.player, Player.player);
      expect(motion.tileId, tile.id);
      expect(motion.tile.id, tile.id);
    });

    test('première pierre de l\'adversaire : son mouvement est signalé', () {
      final before = _round(starter: Player.opponent);
      final tile = before.hands[Player.opponent]!.first;
      final after = playDomino(
        before,
        Player.opponent,
        tile.id,
        DominoSide.right,
      );
      final motions = dominoMotions(before, after);

      expect(motions, hasLength(1));
      expect(motions.single.player, Player.opponent);
    });

    test('chaîne déjà ouverte : seule la pierre posée est animée', () {
      var checked = 0;
      for (var seed = 1; seed <= 30; seed++) {
        final start = newDominoRound(
          targetScore: 50,
          random: math.Random(seed).nextDouble,
        );
        final opening = start.hands[Player.player]!.first;
        final opened = playDomino(
          start,
          Player.player,
          opening.id,
          DominoSide.right,
        );
        final replies = playableTiles(opened, Player.opponent);
        if (replies.isEmpty) continue;
        final reply = replies.first;
        final side = canPlace(reply, opened, DominoSide.right)
            ? DominoSide.right
            : DominoSide.left;
        final after = playDomino(opened, Player.opponent, reply.id, side);

        final motions = dominoMotions(opened, after);
        expect(motions, hasLength(1));
        expect(motions.single.tileId, reply.id);
        checked++;
      }
      expect(checked, greaterThan(0));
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

    Future<void> endScreen(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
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

      await endScreen(tester);
    });

    testWidgets('pose du joueur : la pierre vole de la main vers la chaîne', (
      tester,
    ) async {
      await pumpDefi(tester);

      // Ouverture de la chaîne : la première pierre de la main est posée.
      await tester.tap(_handTiles().first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_faceFlights(), findsOneWidget);
      // La pierre reste masquée sur la chaîne pendant le vol.
      expect(_landingSlots(), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(_faceFlights(), findsNothing);
      expect(_landingSlots(), findsNothing);
      expect(tester.takeException(), isNull);

      await endScreen(tester);
    });

    testWidgets('pose de l\'adversaire : un vol depuis sa zone', (
      tester,
    ) async {
      await pumpDefi(tester);
      await tester.tap(_handTiles().first);
      await tester.pump();

      // L'IA répond : elle pioche si besoin, puis pose une pierre.
      var seen = false;
      for (var i = 0; i < 300 && !seen; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        seen = _faceFlights().evaluate().isNotEmpty;
      }
      expect(seen, isTrue);
      expect(tester.takeException(), isNull);

      await endScreen(tester);
    });

    testWidgets('animations désactivées : pose sans vol', (tester) async {
      cardAnimations.value = false;
      await pumpDefi(tester);

      await tester.tap(_handTiles().first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_faceFlights(), findsNothing);
      expect(_landingSlots(), findsNothing);
      expect(tester.takeException(), isNull);

      await endScreen(tester);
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
