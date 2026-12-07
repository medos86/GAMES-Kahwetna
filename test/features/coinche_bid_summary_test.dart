// Panneau d'annonce de la Coinche (#1463) : couleurs rouges et noires séparées, aperçu de l'annonce.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_bid_summary.dart';
import 'package:kahwetne/game/coinche.dart';

void main() {
  test('couleurs rouges et noires séparées', () {
    expect(coincheSuitsRed(), [CoincheSuit.deniers, CoincheSuit.coupes]);
    expect(coincheSuitsBlack(), [CoincheSuit.epees, CoincheSuit.batons]);
  });

  test('aucun aperçu tant que le choix est incomplet', () {
    expect(coincheBidPreview(null, null), isNull);
    expect(coincheBidPreview(null, 90), isNull);
    expect(coincheBidPreview(CoincheSuit.coupes, null), isNull);
  });

  test('aperçu : valeur suivie du symbole de la couleur', () {
    expect(coincheBidPreview(CoincheSuit.coupes, 110), '110 ♥');
    expect(coincheBidPreview(CoincheSuit.epees, 80), '80 ♠');
    expect(coincheBidPreview(CoincheSuit.deniers, 90), '90 ♦');
    expect(coincheBidPreview(CoincheSuit.batons, 160), '160 ♣');
  });
}
