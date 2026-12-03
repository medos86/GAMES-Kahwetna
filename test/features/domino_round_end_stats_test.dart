import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_round_stats.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

/// Manche terminée avec des mains connues.
DominoState _ended({
  required Player winner,
  int consecutivePasses = 0,
  Map<Player, int> scores = const {Player.player: 30, Player.opponent: 20},
}) {
  final base = newDominoRound(
    targetScore: 50,
    scores: scores,
    round: 2,
    random: () => 0.5,
  );
  final gain = {
    Player.player: winner == Player.player ? 12 : 0,
    Player.opponent: winner == Player.opponent ? 12 : 0,
  };
  return base.copyWith(
    hands: {
      Player.player: const [DominoTile(id: 'p1', a: 6, b: 6)],
      Player.opponent: const [
        DominoTile(id: 'o1', a: 2, b: 3),
        DominoTile(id: 'o2', a: 1, b: 1),
      ],
    },
    scores: {
      Player.player: scores[Player.player]! + gain[Player.player]!,
      Player.opponent: scores[Player.opponent]! + gain[Player.opponent]!,
    },
    roundWinner: winner,
    pointsAwarded: 12,
    consecutivePasses: consecutivePasses,
  );
}

Widget _overlay(DominoState game) {
  return MaterialApp(
    home: Scaffold(
      body: DominoRoundOverlay(
        game: game,
        onNext: () {},
        onRestart: () {},
        onMenu: () {},
      ),
    ),
  );
}

void main() {
  group('DominoRoundStats', () {
    test('fin par domino : le gagnant a posé sa dernière pierre', () {
      final s = DominoRoundStats(_ended(winner: Player.player));
      expect(s.endedByDomino, isTrue);
      expect(s.endedByBlock, isFalse);
    });

    test("fin par blocage : deux passes d'affilée", () {
      final game = _ended(winner: Player.player, consecutivePasses: 2);
      final s = DominoRoundStats(game);
      expect(s.endedByBlock, isTrue);
      expect(s.endedByDomino, isFalse);
    });

    test('pierres et points restants par joueur', () {
      final s = DominoRoundStats(_ended(winner: Player.player));
      expect(s.tilesLeft(Player.player), 1);
      expect(s.pipsLeft(Player.player), 12);
      expect(s.tilesLeft(Player.opponent), 2);
      expect(s.pipsLeft(Player.opponent), 7);
    });

    test('progression bornée à 0..1 et restant jamais négatif', () {
      final game = _ended(
        winner: Player.player,
        scores: const {Player.player: 60, Player.opponent: 20},
      );
      final s = DominoRoundStats(game);
      expect(s.progress(Player.player), 1.0);
      expect(s.remaining(Player.player), 0);
      expect(s.progress(Player.opponent), closeTo(0.4, 1e-9));
      expect(s.remaining(Player.opponent), 30);
    });
  });

  group('DominoRoundOverlay bilan', () {
    testWidgets('motif de fin, pierres et progression', (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(_overlay(_ended(winner: Player.player)));
      await tester.pumpAndSettle();
      expect(find.text('Vous · Domino ! · 1 pierres'), findsOneWidget);
      expect(find.text('Adversaire · 2 pierres'), findsOneWidget);
      expect(find.byKey(const ValueKey('domino-progress')), findsOneWidget);
      expect(find.text('Objectif 50'), findsOneWidget);
      expect(find.text('Encore 8 pts'), findsOneWidget);
      expect(find.text('Encore 30 pts'), findsOneWidget);
    });

    testWidgets('blocage : le motif indique Bloqué', (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      final game = _ended(winner: Player.opponent, consecutivePasses: 2);
      await tester.pumpWidget(_overlay(game));
      await tester.pumpAndSettle();
      expect(find.text('Adversaire · Bloqué · 2 pierres'), findsOneWidget);
      expect(find.text('Vous · Bloqué · 1 pierres'), findsOneWidget);
    });
  });
}
