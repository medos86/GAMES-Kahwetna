import 'package:material_ui/material_ui.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/rami.dart';
import '../../core/i18n/app_language.dart';

/// Vrai si le paquet affiche ses deux zones gauche/droite : joker sélectionné et pose permise (#1377).
bool ramiJokerZonesShown({
  required bool eligible,
  required bool jokerSelected,
}) =>
    eligible && jokerSelected;

/// Vrai si le paquet est une suite sans as : seules les suites sans as ont deux boutons (#1394).
/// Un brelan (y compris as-as-as) ou une suite avec un as garde l'affichage d'origine.
bool ramiMeldAllowsJokerZones(List<RamiCard> cards) {
  if (!isValidMeld(cards)) return false;
  final naturals = cards.where((c) => !c.isJoker).toList();
  if (naturals.length < 2) return false;
  // Une suite a une seule couleur et des rangs distincts ; un brelan a des rangs identiques.
  final sameSuit = naturals.every((c) => c.suit == naturals.first.suit);
  final distinctRanks =
      naturals.map((c) => c.rank).toSet().length == naturals.length;
  if (!sameSuit || !distinctRanks) return false;
  return naturals.every((c) => c.rank != 1);
}

/// Côtés où le joker sélectionné peut être posé sur un paquet (#1935).
typedef RamiJokerSides = ({bool left, bool right});

/// Côtés valides pour poser la carte [cardId] (un joker) sur [meldId] (#1935).
/// Même règle que la pose réelle ([layOff]) : une zone n'est affichée que si la pose réussirait.
RamiJokerSides ramiJokerSides(RamiState game, String cardId, String meldId) {
  bool allowed(bool left) =>
      !identical(layOff(game, cardId, meldId, left: left), game);
  return (left: allowed(true), right: allowed(false));
}

/// Deux zones pleine hauteur couvrant chaque moitié d'un paquet : le joker part à gauche ou à droite (#1377).
/// Chaque bouton a sa couleur propre (#1394). Une seule zone si un seul côté est valide (#1935) :
/// elle reste dans sa moitié, pour montrer de quel côté poser.
class RamiJokerZones extends StatelessWidget {
  const RamiJokerZones({
    super.key,
    required this.onLeft,
    required this.onRight,
    this.showLeft = true,
    this.showRight = true,
  });

  final bool showLeft;
  final bool showRight;

  static const Color leftColor = ComicPalette.tunisBlue;
  static const Color rightColor = ComicPalette.red;

  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: showLeft
              ? _JokerZone(
                  zoneKey: const ValueKey('joker-zone-left'),
                  glyph: '‹',
                  label: t('ramiJokerLeft'),
                  color: leftColor,
                  onTap: onLeft,
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: showRight
              ? _JokerZone(
                  zoneKey: const ValueKey('joker-zone-right'),
                  glyph: '›',
                  label: t('ramiJokerRight'),
                  color: rightColor,
                  onTap: onRight,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _JokerZone extends StatelessWidget {
  const _JokerZone({
    required this.zoneKey,
    required this.glyph,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final Key zoneKey;
  final String glyph;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        key: zoneKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color, width: 2),
          ),
          child: Center(
            child: Text(
              glyph,
              style: TextStyle(
                color: color,
                fontSize: 32,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
