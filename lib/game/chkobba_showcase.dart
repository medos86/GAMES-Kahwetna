/// Célébration plein tapis (#1189) : Chkobba, 7 de carreau, ou prise ratée.
enum ChkobbaShowcase { chkobba, seven, missed }

/// Durée de lecture de l'iguane « prise ratée » : 30 images × 100 ms (WebP animé).
const Duration missedAnimationDuration = Duration(milliseconds: 3000);

/// Fondu de sortie d'une célébration, joué après la fin de l'animation.
const Duration showcaseExitDuration = Duration(milliseconds: 300);

/// Durée de vie des célébrations courtes (Chkobba et 7 de carreau).
const Duration shortShowcaseLifetime = Duration(milliseconds: 1500);

extension ChkobbaShowcaseLifetime on ChkobbaShowcase {
  /// Durée totale affichée : l'animation entière puis le fondu, sans la couper.
  Duration get lifetime {
    if (this == ChkobbaShowcase.missed) {
      return missedAnimationDuration + showcaseExitDuration;
    }
    return shortShowcaseLifetime;
  }
}

/// Choisit la célébration à afficher pour une prise.
/// La Chkobba prime sur le 7 de carreau ; une prise ratée n'affiche que l'iguane.
ChkobbaShowcase? showcaseFor({
  bool chkobba = false,
  bool haya = false,
  bool missed = false,
}) {
  if (chkobba) return ChkobbaShowcase.chkobba;
  if (haya) return ChkobbaShowcase.seven;
  if (missed) return ChkobbaShowcase.missed;
  return null;
}
