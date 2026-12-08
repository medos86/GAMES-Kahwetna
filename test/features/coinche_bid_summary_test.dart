// Panneau d'annonce de la Coinche (#1463) : couleurs rouges et noires séparées, aperçu de l'annonce.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_bid_summary.dart';
import 'package:kahwetne/game/coinche.dart';

void main() {
  test('couleurs rouges et noires séparées', () {
    expect(coincheSuitsRed(), [Suit.deniers, Suit.coupes]);
    expect(coincheSuitsBlack(), [Suit.epees, Suit.batons]);
  });

  test('aucun aperçu tant que le choix est incomplet', () {
    expect(coincheBidPreview(null, null), isNull);
    expect(coincheBidPreview(null, 90), isNull);
    expect(coincheBidPreview(Suit.coupes, null), isNull);
  });

  test('aperçu : valeur suivie du symbole de la couleur', () {
    expect(coincheBidPreview(Suit.coupes, 110), '110 ♥');
    expect(coincheBidPreview(Suit.epees, 80), '80 ♠');
    expect(coincheBidPreview(Suit.deniers, 90), '90 ♦');
    expect(coincheBidPreview(Suit.batons, 160), '160 ♣');
  });
}
