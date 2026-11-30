/// Célébration plein tapis (#1189) : Chkobba ou 7 de carreau.
enum ChkobbaShowcase { chkobba, seven }

/// Choisit la célébration à afficher pour une prise.
/// La Chkobba prime sur le 7 de carreau ; sans prise spéciale, rien.
ChkobbaShowcase? showcaseFor({bool chkobba = false, bool haya = false}) {
  if (chkobba) return ChkobbaShowcase.chkobba;
  if (haya) return ChkobbaShowcase.seven;
  return null;
}
