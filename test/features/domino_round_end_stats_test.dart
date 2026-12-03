import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_round_stats.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

/// Bilan de fin de manche : mode de fin, pierres/points restants, progression.
DominoState _ended({
  required Player winner,
  int consecutivePasses = 0,
  List<DominoTile> playerHand = const [DominoTile(id: 'p1', a: 6, b: 6)],
  List<DominoTile> opponentHand = const [
    DominoTile(id: 'o1', a: 2, b: 3),
    DominoTile(id: 'o2', a: 1, b: 1),
  ],
  Map<Player, int> scores = const {Player.player: 30, Player.opponent: 20},
  int points = 12,
  Player? matchWinner,
}) {
  final base = newDominoRound(
    targetScore: 50,
    scores: scores,
    round: 2,
    random: () => 0.5,
  );
  final playerGain = winner == Player.player ? points : 0;
  final opponentGain = winner == Player.opponent ? points : 0;
  return base.copyWith(
    hands: {Player.player: playerHand, Player.opponent: opponentHand},
    scores: {
      Player.player: scores[Player.player]! + playerGain,
      Player.opponent: scores[Player.opponent]! + opponentGain,
    },
    roundWinner: winner,
    matchWinner: matchWinner,
    pointsAwarded: points,
    consecutivePasses: consecutivePasses,
  );
}

void main() {
  group('DominoRoundStats', () {
    test('fin par domino : le gagnant a posé sa dernière pierre', () {
      final s = DominoRoundStats(_ended(winner: Player.player));
      expect(s.endedByDomino, isTrue);
      expect(s.endedByBlock, isFalse);
    });

    test('fin par blocage : deux passes d\'affilée', () {
      final s = DominoRoundStats(
        _ended(winner: Player.player, consecutivePasses: 2),
      );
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
      final s = DominoRoundStats(
        _ended(
          winner: Player.player,
          scores: const {Player.player: 60, Player.opponent: 20},
        ),
      );
      expect(s.progress(Player.player), 1.0);
      expect(s.remaining(Player.player), 0);
      expect(s.progress(Player.opponent), closeTo(0.4, 1e-9));
      expect(s.remaining(Player.opponent), 30);
    });
  });

  group('DominoRoundOverlay bilan', () {
    testWidgets('affiche le motif de fin, les pierres et la progression', (
      tester,
    ) async {
    tester.view.physicalSize = const Size(800, 1400);
    addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DominoRoundOverlay(
              game: _ended(winner: Player.player),
              onNext: () {},
              onRestart: () {},
              onMenu: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Domino ! · 1 pierres'), findsOneWidget);
      expect(find.text('Bloqué · 2 pierres'), findsNothing);
      expect(find.text('2 pierres'), findsOneWidget);
      expect(find.byKey(const ValueKey('domino-progress')), findsOneWidget);
      expect(find.text('Objectif 50'), findsOneWidget);
      expect(find.text('Encore 8 pts'), findsOneWidget);
      expect(find.text('Encore 30 pts'), findsOneWidget);
    });

    testWidgets('blocage : le motif indique Bloqué', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DominoRoundOverlay(
              game: _ended(winner: Player.opponent, consecutivePasses: 2),
              onNext: () {},
              onRestart: () {},
              onMenu: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bloqué · 2 pierres'), findsOneWidget);
      expect(find.text('Domino ! · 2 pierres'), findsNothing);
    });
  });
}
