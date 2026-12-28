// Issue #2290 : en difficile, l'IA ne gaspille pas ses jokers.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

const joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

final kings = [c(Suit.deniers, 13), c(Suit.coupes, 13), c(Suit.batons, 13)];
final nines = [c(Suit.epees, 9), c(Suit.batons, 9), c(Suit.deniers, 9)];
final rest = [c(Suit.epees, 2), c(Suit.coupes, 4), c(Suit.epees, 12)];

RamiState start(
  List<RamiCard> hand, {
  bool opened = false,
  List<Meld> table = const [],
  int rivalCards = 8,
}) {
  final rival = [for (var i = 1; i <= rivalCards; i++) c(Suit.coupes, i)];
  return dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0).copyWith(
    phase: RamiPhase.play,
    turn: 1,
    hands: [rival, hand, rival, rival],
    discard: [c(Suit.deniers, 2)],
    opened: [false, opened, false, false],
    table: table,
    staged: const [],
    takenId: null,
    firstTour: false,
  );
}

bool keepsJoker(RamiState state) => state.hands[1].any((card) => card.isJoker);

void main() {
  test('ouverture possible sans joker : le joker reste en main', () {
    final after = aiStep(
      start([...kings, ...nines, joker, ...rest]),
      AiLevel.difficile,
      () => 0.0,
    );
    expect(after.opened[1], isTrue);
    expect(keepsJoker(after), isTrue);
  });

  test('ouverture impossible sans joker : le joker est utilisé', () {
    final after = aiStep(
      start([
        ...kings,
        c(Suit.epees, 6),
        c(Suit.batons, 6),
        c(Suit.deniers, 6),
        joker,
        ...rest,
      ]),
      AiLevel.difficile,
      () => 0.0,
    );
    expect(after.opened[1], isTrue);
    expect(keepsJoker(after), isFalse);
  });

  test('déjà ouvert : pas de joker ajouté sur le tapis', () {
    final after = aiStep(
      start(
        [joker, ...rest],
        opened: true,
        table: [Meld(id: 'k', cards: kings)],
      ),
      AiLevel.difficile,
      () => 0.0,
    );
    expect(keepsJoker(after), isTrue);
  });

  test('adversaire proche de finir : le joker part', () {
    final after = aiStep(
      start(
        [joker, ...rest],
        opened: true,
        table: [Meld(id: 'k', cards: kings)],
        rivalCards: 2,
      ),
      AiLevel.difficile,
      () => 0.0,
    );
    expect(keepsJoker(after), isFalse);
  });
}
