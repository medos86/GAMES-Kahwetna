/// Célébration plein tapis (#1189) : Chkobba, 7 de carreau, ou prise ratée.
enum ChkobbaShowcase { chkobba, seven, missed }

/// Durée de lecture de chaque GIF/WebP de célébration : 30 images × 100 ms.
/// Les trois assets (Chkobba, 7, iguane raté) ont exactement cette durée.
const Duration showcaseAnimationDuration = Duration(milliseconds: 3000);

/// Fondu de sortie d'une célébration, joué après la fin de l'animation.
const Duration showcaseExitDuration = Duration(milliseconds: 300);

/// Durée totale affichée : l'animation entière puis le fondu (#1660).
/// Constante littérale : `Duration + Duration` n'est pas évaluable en `const`.
const Duration showcaseLifetimeDuration = Duration(milliseconds: 3300);

extension ChkobbaShowcaseLifetime on ChkobbaShowcase {
  /// Toutes les célébrations sont concernées : aucune n'est tronquée.
  Duration get lifetime => showcaseLifetimeDuration;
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
