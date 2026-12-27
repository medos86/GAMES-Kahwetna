import '../../game/coinche.dart';
import 'coinche_card_view.dart';
import '../../core/i18n/app_language.dart';

/// Texte d'une valeur d'annonce : « 110 » ou « Capot ».
String coincheValueText(int value) =>
    value == capotBid ? t('coincheCapotBid') : '$value';

/// Couleurs rouges, puis noires : chaque groupe a sa rangée dans le panneau d'annonce (#1463).
List<Suit> coincheSuitsRed() => [
      for (final suit in Suit.values)
        if (isRedSuit(suit)) suit,
    ];

List<Suit> coincheSuitsBlack() => [
      for (final suit in Suit.values)
        if (!isRedSuit(suit)) suit,
    ];

/// Aperçu de l'annonce choisie, par ex. « 110 ♥ ». Null tant que la couleur ou la valeur manque.
String? coincheBidPreview(Suit? mode, int? value) {
  if (mode == null || value == null) return null;
  return '${coincheValueText(value)} ${coincheSuitSymbol(mode)}';
}
