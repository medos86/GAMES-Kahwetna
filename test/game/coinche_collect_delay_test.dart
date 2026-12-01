// Issue #1252 : délai de ramassage du pli, plus court sur le dernier pli.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';

CoincheCard _card(CoincheSuit suit, CoincheRank rank) =>
    CoincheCard(suit: suit, rank: rank, id: '${suit.name}-${rank.label}');

RoundState _round(Map<Seat, List<CoincheCard>> hands) => RoundState(
      dealer: Seat.east,
      phase: CoinchePhase.playing,
      hands: hands,
      turn: null,
      calls: const {},
      contract: null,
      passes: 0,
      trick: const [],
      tricksPlayed: 0,
      tricksWon: {Team.ns: 0, Team.ew: 0},
      pointsWon: {Team.ns: 0, Team.ew: 0},
      lastWinner: null,
      belote: null,
    );

void main() {
  test('pli intermédiaire : ramassage à 1400 ms', () {
    final round = _round({
      for (final s in Seat.values)
        s: [_card(CoincheSuit.coupes, CoincheRank.roi)],
    });
    expect(collectDelayFor(round), const Duration(milliseconds: 1400));
  });

  test('dernier pli (mains vides) : ramassage rapide à 400 ms', () {
    final round = _round({for (final s in Seat.values) s: <CoincheCard>[]});
    expect(collectDelayFor(round), const Duration(milliseconds: 400));
  });
}
