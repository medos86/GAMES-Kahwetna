// Mise min (#1094) : dès que le joueur pose sur un paquet qui n'est pas à lui, la mise min
// se fige au total atteint à cet instant ; les poses suivantes ne comptent plus.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(RamiSuit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

// Mes deux premiers paquets du tour : 3 dames (30) et 4 dix (40).
final queens = [
  c(RamiSuit.epees, 12, 'qs'),
  c(RamiSuit.coupes, 12, 'qh'),
  c(RamiSuit.deniers, 12, 'qd'),
];
final tens = [
  c(RamiSuit.epees, 10, 'ts'),
  c(RamiSuit.coupes, 10, 'th'),
  c(RamiSuit.batons, 10, 'tc'),
  c(RamiSuit.deniers, 10, 'td'),
];
// Mon troisième paquet : 3 huit (24).
final eights = [
  c(RamiSuit.epees, 8, '8s'),
  c(RamiSuit.coupes, 8, '8h'),
  c(RamiSuit.batons, 8, '8c'),
];

RamiState scene({required List<RamiCard> hand, required List<Meld> table}) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    staged: const [],
    opened: [true, false, false, false],
    lastOpening: 60,
    turnOpenMin: 61,
    hands: [hand, [], [], []],
    table: table,
    turnMeldIds: const ['M1', 'M2'],
  );
}

void main() {
  final mine = [
    Meld(id: 'M1', cards: queens, owner: 0),
    Meld(id: 'M2', cards: tens, owner: 0),
  ];

  test('mise min figée après pose sur paquet adverse (#1094)', () {
    final state = scene(
      hand: [
        c(RamiSuit.deniers, 13, 'kd'),
        ...eights,
        c(RamiSuit.deniers, 2, 'x'),
      ],
      table: [
        ...mine,
        // Paquet d'un autre joueur contenant un joker (4 rois avec joker).
        Meld(
          id: 'J',
          cards: [
            c(RamiSuit.epees, 13, 'ks'),
            c(RamiSuit.coupes, 13, 'kh'),
            c(RamiSuit.batons, 13, 'kc'),
            joker('joker-0'),
          ],
          owner: 1,
        ),
      ],
    );

    // 1. Reprise du joker sur le paquet adverse : le total 30 + 40 est figé.
    final tookJoker = takeJoker(state, 'kd', 'J');
    expect(
      identical(tookJoker, state),
      isFalse,
      reason: 'la reprise doit réussir',
    );
    expect(tookJoker.turnFrozen, 70);

    // 2. Pose d'un nouveau paquet (3 huit) : il ne compte plus.
    final posed = poseMeld(tookJoker, ['8s', '8h', '8c']);
    expect(posed.turnMeldIds.length, 3);

    // 3. Fin de tour : mise min = 70 + 1 = 71.
    final done = discardCard(posed, 'x');
    expect(done.lastOpening, 70);
    expect(minOpening(done), 71);
  });

  test('mise min : mes paquets comptent sans pose adverse (#1094)', () {
    final state = scene(
      hand: [
        ...eights,
        c(RamiSuit.deniers, 2, 'x'),
        c(RamiSuit.deniers, 3, 'y'),
      ],
      table: mine,
    );
    final posed = poseMeld(state, ['8s', '8h', '8c']);
    final done = discardCard(posed, 'x');
    expect(done.lastOpening, 94);
    expect(minOpening(done), 95);
  });
}
