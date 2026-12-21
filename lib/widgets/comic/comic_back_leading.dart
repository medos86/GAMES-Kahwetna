import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../pressable.dart';
import 'comic_nav_pill.dart';

/// Bouton retour unifié : même pastille BD jaune que le retour des jeux.
/// S'utilise en `leading` d'un AppBar (avec `leadingWidth` adapté) ou dans un en-tête.
/// Par défaut, il revient à l'écran précédent via `maybePop` (respecte `PopScope`).
class ComicBackLeading extends StatelessWidget {
  const ComicBackLeading({super.key, this.onBack});

  /// Action personnalisée ; null : retour à l'écran précédent.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // Pas d'Align ici : il prendrait toute la place disponible et la zone
    // tactile ne serait plus sur la pastille. Le Padding ne prend que sa taille.
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Pressable(
        semanticLabel: Strings.menuBack,
        pressedScale: 0.92,
        onTap: onBack ?? () => Navigator.of(context).maybePop(),
        // Le libellé vient du Semantics du Pressable : on évite un doublon.
        child: ExcludeSemantics(child: ComicNavPill(label: Strings.menuBack)),
      ),
    );
  }
}
