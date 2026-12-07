import '../../game/coinche.dart';
import 'coinche_card_view.dart';

/// Couleurs rouges, puis noires : chaque groupe a sa rangée dans le panneau d'annonce (#1463).
List<CoincheSuit> coincheSuitsRed() => [
      for (final suit in CoincheSuit.values)
        if (isRedSuit(suit)) suit,
    ];

List<CoincheSuit> coincheSuitsBlack() => [
      for (final suit in CoincheSuit.values)
        if (!isRedSuit(suit)) suit,
    ];

/// Aperçu de l'annonce choisie, par ex. « 110 ♥ ». Null tant que la couleur ou la valeur manque.
String? coincheBidPreview(CoincheSuit? mode, int? value) {
  if (mode == null || value == null) return null;
  return '$value ${coincheSuitSymbol(mode)}';
}
