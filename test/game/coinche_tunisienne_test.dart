// Règles tunisiennes de la belote : https://9hiwa.tn/rules/belote
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';

CoincheCard card(Suit suit, CoincheRank rank) =>
    CoincheCard(suit: suit, rank: rank, id: '${suit.name}-${rank.label}');

const mode = Suit.coupes;

RoundState bidding({List<CoincheCard> south = const []}) => RoundState(
      dealer: Seat.east,
      phase: CoinchePhase.bidding,
      hands: {
        for (final s in Seat.values) s: <CoincheCard>[],
        Seat.south: south
      },
      turn: Seat.south,
      calls: const {},
      contract: null,
      passes: 0,
      trick: const [],
      tricksPlayed: 0,
      tricksWon: const {Team.ns: 0, Team.ew: 0},
      pointsWon: const {Team.ns: 0, Team.ew: 0},
      lastWinner: null,
      belote: null,
    );

/// Manche finie : la défense (est-ouest) a [defense] points, dix de der compris.
CoincheRoundResult score(
  int value,
  int defense, {
  int multiplier = 1,
  Team? belote,
  int defenseTricks = 2,
}) =>
    scoreRound(
      bidding().copyWith(
        phase: CoinchePhase.done,
        contract: Contract(
          seat: Seat.south,
          value: value,
          mode: mode,
          multiplier: multiplier,
        ),
        tricksWon: {Team.ns: 8 - defenseTricks, Team.ew: defenseTricks},
        pointsWon: {Team.ns: 162 - defense, Team.ew: defense},
        lastWinner: Seat.south,
        belote: belote,
      ),
    )!;

void main() {
  group('enchères', () {
    test('la mise commence à 90', () {
      final round = bidding();
      expect(canBid(round, Seat.south, 80, mode), isFalse);
      expect(canBid(round, Seat.south, 90, mode), isTrue);
    });

    test('170 et 180 demandent le roi et la dame d\'atout', () {
      final pair = [card(mode, CoincheRank.roi), card(mode, CoincheRank.dame)];
      expect(canBid(bidding(), Seat.south, 170, mode), isFalse);
      expect(canBid(bidding(south: pair), Seat.south, 180, mode), isTrue);
      expect(
        canBid(bidding(south: pair), Seat.south, 180, Suit.epees),
        isFalse,
      );
    });

    test('capot est l\'annonce la plus haute', () {
      final round = placeBid(
        bidding(),
        Seat.south,
        const ValueBid(capotBid, mode),
      );
      expect(round.contract!.value, capotBid);
      expect(canBid(round, Seat.west, 160, mode), isFalse);
      expect(canBid(round, Seat.west, capotBid, mode), isFalse);
    });

    test('après un contre, plus aucune annonce', () {
      var round = placeBid(bidding(), Seat.south, const ValueBid(90, mode));
      round = placeBid(round, Seat.east, const ContreBid());
      expect(canBid(round, Seat.north, 120, mode), isFalse);
      expect(chooseBid(round, Seat.north), isA<PassBid>());
    });
  });

  test('jeu et enchères vers la droite', () {
    expect(nextSeat(Seat.south), Seat.east);
    expect(nextSeat(Seat.east), Seat.north);
    expect(dealRound(firstDealer, () => 0.5).turn, Seat.south);
  });

  test('pas d\'annonce de suite ni de carré dans la partie', () {
    final json = dealRound(firstDealer, () => 0.5).toJson();
    expect(json.containsKey('annonces'), isFalse);
  });

  group('comptage', () {
    test('arrondi à la dizaine, 5 vers le haut', () {
      expect(roundCardPoints(74), 70);
      expect(roundCardPoints(75), 80);
      expect(roundCardPoints(162), 160);
    });

    test('90 réussi quand la défense a 74 (preneur 90 + mise 90)', () {
      final r = score(90, 74);
      expect(r.made, isTrue);
      expect(r.awarded[Team.ns], 180);
      expect(r.awarded[Team.ew], 70);
    });

    test('90 chuté quand la défense a 75 : 160 + 90', () {
      final r = score(90, 75);
      expect(r.made, isFalse);
      expect(r.awarded[Team.ew], 250);
      expect(r.awarded[Team.ns], 0);
    });

    test('la belote aide le preneur à réussir', () {
      final r = score(110, 74, belote: Team.ns);
      expect(r.made, isTrue);
      expect(r.awarded[Team.ns], 90 + 20 + 110);
    });

    test('chute : la belote du preneur va à la défense', () {
      final r = score(130, 75, belote: Team.ns);
      expect(r.made, isFalse);
      expect(r.awarded[Team.ew], 160 + 130 + 20);
    });

    test('contre réussi : tout au preneur, belote non doublée', () {
      final r = score(100, 40, multiplier: 2, belote: Team.ns);
      expect(r.awarded[Team.ns], 260 * 2 + 20);
      expect(r.awarded[Team.ew], 0);
    });

    test('surcontre chuté : mise x4', () {
      expect(score(100, 90, multiplier: 4).awarded[Team.ew], 260 * 4);
    });

    test('capot annoncé : 500 réussi, 410 chuté', () {
      expect(score(capotBid, 0, defenseTricks: 0).awarded[Team.ns], 500);
      final failed = score(capotBid, 10, defenseTricks: 1);
      expect(failed.made, isFalse);
      expect(failed.awarded[Team.ew], 410);
    });

    test('capot non annoncé : 250 + mise', () {
      expect(score(90, 0, defenseTricks: 0).awarded[Team.ns], 340);
    });
  });

  test('jauge : la défense fait chuter 90 à partir de 75 points', () {
    final round = bidding().copyWith(
      phase: CoinchePhase.playing,
      contract: const Contract(
        seat: Seat.south,
        value: 90,
        mode: mode,
        multiplier: 1,
      ),
    );
    expect(roundProgress(round)![Team.ew]!.goal, 75);
  });
}
