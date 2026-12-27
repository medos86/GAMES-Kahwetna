// Bot difficile par simulation.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';

/// Donne complète, contrat posé, avancée de [plays] cartes avec le jeu moyen.
RoundState playing(int seed, int plays) {
  var round = dealRound(firstDealer, math.Random(seed).nextDouble);
  round = placeBid(round, Seat.south, const ValueBid(90, Suit.coupes));
  for (final s in [Seat.east, Seat.north, Seat.west]) {
    round = placeBid(round, s, const PassBid());
  }
  var done = 0;
  while (done < plays) {
    if (round.trick.length == 4) {
      round = collectTrick(round);
      continue;
    }
    final seat = round.turn!;
    round = playCard(round, seat, chooseCard(round, seat));
    done++;
  }
  expect(round.phase, CoinchePhase.playing);
  return round.trick.length == 4 ? collectTrick(round) : round;
}

void main() {
  coincheMcSamples = 8;
  coincheMcBidSamples = 12;

  test('les mains tirées gardent les tailles et les 32 cartes', () {
    for (var seed = 1; seed <= 20; seed++) {
      final round = playing(seed, 13);
      final seat = round.turn!;
      final hands = sampleHands(round, seat, math.Random(seed));
      expect(hands[seat], equals(round.hands[seat]));
      final all = <CoincheCard>{...round.played};
      all.addAll([for (final p in round.trick) p.card]);
      for (final s in Seat.values) {
        expect(hands[s], hasLength(round.hands[s]!.length));
        all.addAll(hands[s]!);
      }
      expect(all, hasLength(32), reason: 'graine $seed');
    }
  });

  test('le bot ne triche pas : les mains cachées ne changent rien', () {
    for (var seed = 1; seed <= 5; seed++) {
      final round = playing(seed, 9);
      final seat = round.turn!;
      final others = [
        for (final s in Seat.values)
          if (s != seat) s,
      ];
      final pool = [for (final s in others) ...round.hands[s]!]
        ..shuffle(math.Random(seed));
      var i = 0;
      final swapped = round.copyWith(
        hands: {
          seat: round.hands[seat]!,
          for (final s in others)
            s: pool.sublist(i, i += round.hands[s]!.length),
        },
      );
      expect(
        chooseCard(swapped, seat, false, null, AiLevel.difficile),
        chooseCard(round, seat, false, null, AiLevel.difficile),
      );
    }
  });

  test('joue toujours une carte légale', () {
    for (var seed = 1; seed <= 10; seed++) {
      final round = playing(seed, 6);
      final seat = round.turn!;
      final id = chooseCard(round, seat, false, null, AiLevel.difficile);
      expect([for (final c in legalCards(round, seat)) c.id], contains(id));
    }
  });

  test('annonce avec une main maîtresse, passe avec une main vide', () {
    CoincheCard c(Suit s, CoincheRank r) =>
        CoincheCard(suit: s, rank: r, id: '${s.name}-${r.label}');
    final strong = [
      c(Suit.coupes, CoincheRank.valet),
      c(Suit.coupes, CoincheRank.nine),
      c(Suit.coupes, CoincheRank.ace),
      c(Suit.coupes, CoincheRank.roi),
      c(Suit.coupes, CoincheRank.dame),
      c(Suit.epees, CoincheRank.ace),
      c(Suit.batons, CoincheRank.ace),
      c(Suit.deniers, CoincheRank.ace),
    ];
    final weak = [
      for (final s in Suit.values) ...[
        c(s, CoincheRank.seven),
        c(s, CoincheRank.eight),
      ],
    ];
    RoundState withSouth(List<CoincheCard> south) {
      final rest = [
        for (final s in Suit.values)
          for (final r in CoincheRank.values) c(s, r),
      ]..removeWhere(south.contains);
      final base = dealRound(firstDealer, () => 0.5);
      return base.copyWith(
        hands: {
          Seat.south: south,
          Seat.west: rest.sublist(0, 8),
          Seat.north: rest.sublist(8, 16),
          Seat.east: rest.sublist(16),
        },
      );
    }

    final bid = chooseBid(withSouth(strong), Seat.south, AiLevel.difficile);
    expect(bid, isA<ValueBid>());
    expect((bid as ValueBid).mode, Suit.coupes);
    expect(bid.value, greaterThanOrEqualTo(130));
    expect(
      chooseBid(withSouth(weak), Seat.south, AiLevel.difficile),
      isA<PassBid>(),
    );
  });
}
