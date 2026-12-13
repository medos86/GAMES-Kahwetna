import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';

void main() {
  test('difficile n\'annonce jamais avec moins de trois atouts', () {
    for (var seed = 0; seed < 300; seed++) {
      final round = dealRound(Seat.east, math.Random(seed).nextDouble);
      final action = chooseBid(round, Seat.south, AiLevel.difficile);
      if (action is ValueBid) {
        final trumps =
            round.hands[Seat.south]!.where((c) => c.suit == action.mode).length;
        expect(trumps, greaterThanOrEqualTo(3), reason: 'seed $seed');
      }
    }
  });

  test('sideBidValue compte as et dix hors atout, à moitié (#1642)', () {
    final hand = [
      const CoincheCard(suit: Suit.epees, rank: CoincheRank.ace, id: 'e-a'),
      const CoincheCard(suit: Suit.coupes, rank: CoincheRank.ace, id: 'c-a'),
      const CoincheCard(suit: Suit.batons, rank: CoincheRank.ten, id: 'b-10'),
      const CoincheCard(suit: Suit.deniers, rank: CoincheRank.roi, id: 'd-r'),
    ];
    // Atout épées : l'as d'épées est exclu. (11 + 10 + 4) ~/ 2 = 12.
    expect(sideBidValue(hand, Suit.epees), 12);
    // Atout bâtons : le dix de bâtons est exclu. (11 + 11 + 4) ~/ 2 = 13.
    expect(sideBidValue(hand, Suit.batons), 13);
  });

  RoundState playRound(int seed) => dealRound(
        Seat.east,
        math.Random(seed).nextDouble,
      ).copyWith(
        phase: CoinchePhase.playing,
        contract: const Contract(
          seat: Seat.east,
          value: 80,
          mode: Suit.coupes,
          multiplier: 1,
        ),
        turn: Seat.south,
      );

  test('facile joue toujours une carte légale (#282)', () {
    for (var seed = 0; seed < 40; seed++) {
      final round = playRound(seed);
      final legal = legalCards(round, Seat.south).map((c) => c.id);
      for (var i = 0; i < 20; i++) {
        final id = chooseCard(
          round,
          Seat.south,
          true,
          () => i / 20,
          AiLevel.facile,
        );
        expect(legal, contains(id));
      }
    }
  });

  test('facile = moyen hors bruit : tirage au-dessus du seuil (#282)', () {
    for (var seed = 0; seed < 40; seed++) {
      final round = playRound(seed);
      final facile = chooseCard(
        round,
        Seat.south,
        true,
        () => 0.99,
        AiLevel.facile,
      );
      final moyen = chooseCard(
        round,
        Seat.south,
        false,
        () => 0.99,
        AiLevel.moyen,
      );
      expect(facile, moyen);
    }
  });
}
