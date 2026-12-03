// Règle du jet avant ouverture (#1329) : pas de défausse sous le minimum, tour restauré.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(RamiSuit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiState playState(List<RamiCard> hand, {bool opened = false}) =>
    dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0).copyWith(
      phase: RamiPhase.play,
      turn: 0,
      hands: [hand, [], [], []],
      discard: [c(RamiSuit.deniers, 2, 'top')],
      opened: [opened, false, false, false],
      table: const [],
      staged: const [],
      takenId: null,
      firstTour: false,
    );

void main() {
  final run = [
    c(RamiSuit.epees, 3, 'e3'),
    c(RamiSuit.epees, 4, 'e4'),
    c(RamiSuit.epees, 5, 'e5'),
  ];
  final extra = c(RamiSuit.coupes, 9, 'x');

  test('non ouvert, dernière carte : pas de victoire sans ouverture', () {
    final state = playState([extra]);
    expect(discardCard(state, 'x'), same(state));
  });

  test('non ouvert avec paquet sous le minimum : jet refusé et tour restauré',
      () {
    final posed = poseMeld(playState([...run, extra]), ['e3', 'e4', 'e5']);
    expect(posed.opened[0], isFalse);
    expect(posed.staged, isNotEmpty);

    final back = discardCard(posed, 'x');
    expect(back.opened[0], isFalse);
    expect(back.staged, isEmpty);
    expect(back.table, isEmpty);
    expect(back.hands[0].length, 4);
    expect(back.hands[0].any((card) => card.id == 'x'), isTrue);
    expect(back.discard.length, 1);
  });

  test('ouvert : défausser une carte reste permis', () {
    final state = playState([run[0], extra], opened: true);
    final next = discardCard(state, 'x');
    expect(next, isNot(same(state)));
    expect(next.hands[0].length, 1);
    expect(next.turn, 1);
  });

  test('ouvert : rami direct, la dernière carte jetée fait gagner', () {
    final state = playState([extra], opened: true);
    final won = discardCard(state, 'x');
    expect(won.phase, RamiPhase.end);
  });
}
