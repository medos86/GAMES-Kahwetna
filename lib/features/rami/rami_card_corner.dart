import 'package:flutter/widgets.dart';

import '../../game/rami.dart' as rules;
import 'rami_card_view.dart';

/// Sous cette largeur de carte (zoom arrière du tapis), un paquet n'affiche que
/// le quart haut-gauche de chaque carte : valeur et couleur restent lisibles (#1385).
/// Le tapis ne descend jamais sous 36 px : le seuil est donc au-dessus, pour que
/// le cas « plusieurs paquets » (largeur bloquée au minimum) passe aussi en quart (#1401).
const double ramiMeldCornerMaxWidth = 40;

/// Vrai quand le tapis est assez zoomé-arrière pour passer en quart haut-gauche.
bool ramiMeldShowsCorner(double cardWidth) =>
    cardWidth < ramiMeldCornerMaxWidth;

/// Carte affichée en quart haut-gauche : la carte est dessinée à taille double,
/// puis découpée à la taille du slot (#1385).
class RamiCardCorner extends StatelessWidget {
  const RamiCardCorner({
    super.key,
    required this.card,
    required this.cardWidth,
  });

  final rules.RamiCard card;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    final fullWidth = cardWidth * 2;
    return SizedBox(
      width: cardWidth,
      height: cardWidth * 1.4,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          maxWidth: fullWidth,
          minHeight: 0,
          maxHeight: fullWidth * 1.4,
          child: SizedBox(
            width: fullWidth,
            height: fullWidth * 1.4,
            child: RamiCardView(card: card, width: fullWidth),
          ),
        ),
      ),
    );
  }
}
