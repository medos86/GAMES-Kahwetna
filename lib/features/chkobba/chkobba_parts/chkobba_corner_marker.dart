import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';

/// Marqueur du coin haut droit d'une carte en mode manuel (#1209).
enum ChkobbaMarkerKind {
  /// Carte choisie dans la main : flèche rouge.
  choice,

  /// Carte du tapis sélectionnée, combinaison pas encore valide : croix orange.
  pending,

  /// Combinaison valide, prise imminente : check vert.
  valid,
}

/// Petit badge carré posé dans le coin haut droit de la carte (style BD : contour encre).
class ChkobbaCornerMarker extends StatelessWidget {
  const ChkobbaCornerMarker({super.key, required this.kind});

  final ChkobbaMarkerKind kind;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (kind) {
      ChkobbaMarkerKind.choice => (
          Icons.arrow_upward,
          ComicPalette.red,
          'Carte choisie',
        ),
      ChkobbaMarkerKind.pending => (
          Icons.close,
          ComicPalette.orange,
          'Carte du tapis sélectionnée',
        ),
      ChkobbaMarkerKind.valid => (
          Icons.check,
          ComicPalette.seatGreen,
          'Prise valide',
        ),
    };
    return Semantics(
      label: label,
      child: Container(
        key: ValueKey('chkobba-marker-${kind.name}'),
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: ComicPalette.ink, width: 2),
          boxShadow: const [
            BoxShadow(color: ComicPalette.ink, offset: Offset(0, 2)),
          ],
        ),
        child: Icon(icon, size: 18, color: ComicPalette.white),
      ),
    );
  }
}
