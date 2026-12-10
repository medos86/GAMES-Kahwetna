// Rami directe (#1392) : une carte remplace le joker d'un paquet posé ce tour, sans le prendre.
// Le joker reste caché ; l'annulation remet la carte en main et le joker à sa place.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

RamiState scene({
  required List<RamiCard> hand,
  required List<RamiCard> group,
}) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [false, false, false, false],
    staged: [group],
    table: [Meld(id: 'S1', cards: group, owner: 0)],
    hands: [hand, [], [], []],
    turnMeldIds: const ['S1'],
  );
}

void main() {
  takeBackGuards();
  final group = [
    c(Suit.epees, 8, '8s'),
    joker('jk'),
    c(Suit.batons, 8, '8c'),
  ];
  final hand = [
    c(Suit.coupes, 8, '8h'),
    c(Suit.deniers, 2, 'x'),
    c(Suit.deniers, 5, 'y'),
  ];

  test('la carte prend la place du joker, sans le prendre (#1392)', () {
    final state = scene(hand: hand, group: group);
    final after = layOff(state, '8h', 'S1');

    expect(ids(after.table.single.cards), ['8s', '8h', '8c']);
    expect(ids(after.hands[0]), ['x', 'y']);
    expect(after.hiddenJokers.containsKey('S1'), isTrue);
    expect(canDiscard(after), isFalse);
  });

  test('annulation : carte en main, joker à sa place (#1392)', () {
    final state = scene(hand: hand, group: group);
    final replaced = layOff(state, '8h', 'S1');
    final cancelled = cancelStaged(replaced);

    expect(ids(cancelled.table.single.cards), ['8s', 'jk', '8c']);
    expect(ids(cancelled.hands[0]), ['x', 'y', '8h']);
    expect(cancelled.hiddenJokers, isEmpty);
    expect(cancelled.staged, isEmpty);
  });

  // Régression : paquet déjà sur le tapis (non posé ce tour), joker au milieu 10-J-[joker]-K.
  // La dame remplace le joker à sa place : le joker reste caché et ne passe pas en tête.
  RamiState existingScene() {
    final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
    final staged = [
      c(Suit.deniers, 2, 'd2'),
      c(Suit.deniers, 3, 'd3'),
      c(Suit.deniers, 4, 'd4'),
    ];
    final existing = [
      c(Suit.deniers, 10, 'd10'),
      c(Suit.deniers, 11, 'dj'),
      joker('jk'),
      c(Suit.deniers, 13, 'dk'),
    ];
    return base.copyWith(
      phase: RamiPhase.play,
      turn: 0,
      firstTour: false,
      opened: [false, false, false, false],
      staged: [staged],
      table: [
        Meld(id: 'S1', cards: staged, owner: 0),
        Meld(id: 'E1', cards: existing, owner: 1),
      ],
      hands: [
        [c(Suit.deniers, 12, 'dq'), c(Suit.coupes, 7, 'x')],
        [],
        [],
        [],
      ],
      turnMeldIds: const ['S1'],
    );
  }

  test('pré-ouverture : la dame prend la place du joker (#1432)', () {
    final after = layOff(existingScene(), 'dq', 'E1');

    expect(ids(after.table.last.cards), ['d10', 'dj', 'dq', 'dk']);
    expect(after.hiddenJokers.containsKey('E1'), isTrue);
    expect(ids(after.hands[0]), ['x']);
  });

  test('pré-ouverture : annulation, joker à sa place (#1432)', () {
    final replaced = layOff(existingScene(), 'dq', 'E1');
    final cancelled = cancelStaged(replaced);

    expect(ids(cancelled.table.last.cards), ['d10', 'dj', 'jk', 'dk']);
    expect(ids(cancelled.hands[0]), containsAll(['x', 'dq']));
    expect(cancelled.hiddenJokers, isEmpty);
  });

  test('poser un autre paquet : le joker caché reste sur la table (#1551)', () {
    final replaced = layOff(scene(hand: hand, group: group), '8h', 'S1');
    expect(replaced.hiddenJokers.containsKey('S1'), isTrue);

    final cp = [
      for (final n in [4, 5, 6]) c(Suit.coupes, n, 'c$n')
    ];
    final mine = [...replaced.hands[0], ...cp];
    final next = replaced.copyWith(hands: [mine, [], [], []]);
    final posed = poseMeld(next, ['c4', 'c5', 'c6']);

    // Le joker reste sur la table, décalé, et ne rentre jamais en main (#1551).
    expect(posed.hiddenJokers.containsKey('S1'), isTrue);
    expect(posed.table.length, next.table.length + 1);
    expect(ids(posed.table.firstWhere((m) => m.id == 'S1').cards),
        ['8s', '8h', '8c']);
    expect(ids(posed.hands[0]), containsAll(['x', 'y']));
    expect(posed.hands[0].any((card) => card.id == 'jk'), isFalse);
    expect(posed.hands[0].any((card) => card.id == 'c4'), isFalse);
  });

  test('pose refusée sans effet si la combinaison est invalide (#1440)', () {
    final replaced = layOff(scene(hand: hand, group: group), '8h', 'S1');
    final posed = poseMeld(replaced, ['x', 'y']);

    expect(identical(posed, replaced), isTrue);
    expect(posed.hiddenJokers.containsKey('S1'), isTrue);
  });
}

// Joker caché : aucune reprise de carte ni de paquet tant que l'annulation n'a pas eu lieu.
void takeBackGuards() {
  final fourGroup = [
    c(Suit.epees, 8, '8s'),
    joker('jk'),
    c(Suit.batons, 8, '8c'),
    c(Suit.deniers, 8, '8d'),
  ];
  final hand4 = [
    c(Suit.coupes, 8, '8h'),
    c(Suit.deniers, 2, 'x'),
    c(Suit.deniers, 5, 'y'),
  ];

  test('reprise d\'une carte refusée pendant un joker caché (#1392)', () {
    final replaced = layOff(scene(hand: hand4, group: fourGroup), '8h', 'S1');
    expect(replaced.hiddenJokers.containsKey('S1'), isTrue);
    final attempt = takeBackFromMeld(replaced, '8d', 'S1');
    expect(identical(attempt, replaced), isTrue);
  });

  test('reprise du paquet entier refusée pendant un joker caché (#1392)', () {
    final replaced = layOff(scene(hand: hand4, group: fourGroup), '8h', 'S1');
    final attempt = takeBackMeld(replaced, 'S1');
    expect(identical(attempt, replaced), isTrue);
    final cancelled = cancelStaged(replaced);
    expect(ids(cancelled.table.single.cards), ['8s', 'jk', '8c', '8d']);
  });
}
