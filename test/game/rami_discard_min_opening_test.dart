// Règle du rami directe (#1329, révisé pour l'issue #1371) : après une pose avant ouverture,
// la défausse est masquée tant qu'il reste plus d'une carte ; le reste de la main peut être
// placé sur le tapis sans reprendre de joker ; l'annulation restaure la main.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(RamiSuit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

const RamiCard joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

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
  final other = c(RamiSuit.deniers, 7, 'y');
  final runIds = ['e3', 'e4', 'e5'];
  // Paquet d'un autre joueur sur la table : suite 2-3-4 de coupes.
  final adversary = Meld(
    id: 'adv',
    owner: 1,
    cards: [
      c(RamiSuit.coupes, 2, 'c2'),
      c(RamiSuit.coupes, 3, 'c3'),
      c(RamiSuit.coupes, 4, 'c4'),
    ],
  );

  test('sous le minimum, plus d une carte : défausse refusée', () {
    final base = playState([...run, extra, other]);
    final posed = poseMeld(base, runIds);
    expect(posed.opened[0], isFalse);
    expect(posed.staged, isNotEmpty);
    expect(canDiscard(posed), isFalse);

    final next = discardCard(posed, 'x');
    expect(identical(next, posed), isTrue);
    expect(next.staged, isNotEmpty);
    expect(next.table.length, 1);
    expect(next.hands[0].length, 2);
  });

  test('rami directe : une carte restante, défausse permise', () {
    final base = playState([...run, extra]);
    final posed = poseMeld(base, runIds);
    expect(posed.hands[0].length, 1);
    expect(canDiscard(posed), isTrue);

    final next = discardCard(posed, 'x');
    expect(next.turn, 1);
    expect(next.opened[0], isFalse);
    expect(next.staged, isEmpty);
    expect(next.table.length, 1);
    expect(next.discard.last.id, 'x');
  });

  test('annuler après pose sous le minimum : main restaurée', () {
    final base = playState([...run, extra, other]);
    final posed = poseMeld(base, runIds);
    final back = cancelStaged(posed);
    expect(back.opened[0], isFalse);
    expect(back.staged, isEmpty);
    expect(back.table, isEmpty);
    expect(back.hands[0].length, 4);
    expect(back.hands[0].any((card) => card.id == 'x'), isTrue);
  });

  test('rami directe : pose sur un paquet adverse sans ouvrir', () {
    final hand = [...run, c(RamiSuit.coupes, 5, 'c5'), extra];
    final state = playState(hand).copyWith(table: [adversary]);
    final posed = poseMeld(state, runIds);

    final next = layOff(posed, 'c5', 'adv');
    final adv = next.table.firstWhere((meld) => meld.id == 'adv');
    expect(identical(next, posed), isFalse);
    expect(adv.cards.length, 4);
    expect(next.staged.length, 1);
    expect(next.opened[0], isFalse);
    expect(next.hands[0].length, 1);
  });

  test('rami directe : pas de pose sur le tapis sans pose ce tour', () {
    final hand = [c(RamiSuit.coupes, 5, 'c5'), extra, other];
    final state = playState(hand).copyWith(table: [adversary]);
    expect(identical(layOff(state, 'c5', 'adv'), state), isTrue);
  });

  test('rami directe : pas de reprise de joker avant ouverture', () {
    final withJoker = Meld(
      id: 'adv',
      owner: 1,
      cards: [
        c(RamiSuit.coupes, 2, 'c2'),
        c(RamiSuit.coupes, 3, 'c3'),
        joker,
        c(RamiSuit.coupes, 5, 'c5'),
      ],
    );
    final hand = [...run, c(RamiSuit.coupes, 6, 'c6'), extra];
    final state = playState(hand).copyWith(table: [withJoker]);
    final posed = poseMeld(state, runIds);

    final next = layOff(posed, 'c6', 'adv');
    final meld = next.table.firstWhere((item) => item.id == 'adv');
    expect(meld.cards.any((card) => card.isJoker), isTrue);
    expect(next.hands[0].any((card) => card.isJoker), isFalse);
  });

  test('ouvert : défausser une carte reste permis', () {
    final state = playState([run[0], extra], opened: true);
    expect(canDiscard(state), isTrue);
    final next = discardCard(state, 'x');
    expect(next, isNot(same(state)));
    expect(next.hands[0].length, 1);
    expect(next.turn, 1);
  });

  test('rami direct : la dernière carte jetée fait gagner', () {
    final state = playState([extra], opened: true);
    final won = discardCard(state, 'x');
    expect(won.phase, RamiPhase.end);
  });
}
