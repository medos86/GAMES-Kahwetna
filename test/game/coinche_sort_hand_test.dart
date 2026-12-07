// Tri de la main de la Coinche (#1464) : rouge et noir alternés, aucun rouge collé à un rouge.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';

List<CoincheCard> fullSuitsHand() {
  final cards = <CoincheCard>[];
  for (final suit in CoincheSuit.values) {
    for (final rank in CoincheRank.values.take(3)) {
      cards.add(
        CoincheCard(
          suit: suit,
          rank: rank,
          id: '${suit.name}-${rank.label}',
        ),
      );
    }
  }
  return cards;
}

void main() {
  test('les couleurs rouges et noires sont bien identifiées', () {
    expect(isRedSuit(CoincheSuit.deniers), isTrue);
    expect(isRedSuit(CoincheSuit.coupes), isTrue);
    expect(isRedSuit(CoincheSuit.epees), isFalse);
    expect(isRedSuit(CoincheSuit.batons), isFalse);
  });

  test('la main suit l\'ordre carreau, pique, cœur, trèfle', () {
    final sorted = sortHand(fullSuitsHand().reversed.toList());
    final suits = <CoincheSuit>[];
    for (final card in sorted) {
      if (!suits.contains(card.suit)) suits.add(card.suit);
    }
    expect(suits, [
      CoincheSuit.deniers,
      CoincheSuit.epees,
      CoincheSuit.coupes,
      CoincheSuit.batons,
    ]);
  });

  test('deux cartes rouges de couleurs différentes ne se touchent jamais', () {
    final sorted = sortHand(fullSuitsHand());
    for (var i = 1; i < sorted.length; i++) {
      final previous = sorted[i - 1].suit;
      final current = sorted[i].suit;
      if (previous != current) {
        expect(
          isRedSuit(previous) && isRedSuit(current),
          isFalse,
          reason: 'rouges voisines à l\'index $i',
        );
      }
    }
  });

  test('dans une même couleur, les cartes restent triées par valeur', () {
    final sorted = sortHand(fullSuitsHand());
    final deniers = <CoincheRank>[
      for (final card in sorted)
        if (card.suit == CoincheSuit.deniers) card.rank,
    ];
    final expected = <CoincheRank>[
      for (final rank in plainOrder)
        if (CoincheRank.values.take(3).contains(rank)) rank,
    ];
    expect(deniers, expected);
  });
}
