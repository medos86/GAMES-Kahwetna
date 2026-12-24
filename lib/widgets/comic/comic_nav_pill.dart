import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';
import 'comic_panel.dart';

/// Pastille de navigation en style BD (Retour, Menu) : case jaune, contour d'encre,
/// ombre décalée franche, icône et texte en encre. Même langage que le bouton Paramètres.
///
/// Visuel seul : l'appelant gère le toucher (ex. `Pressable`), pour ne pas avaler le tap.
class ComicNavPill extends StatelessWidget {
  const ComicNavPill({
    super.key,
    required this.label,
    this.icon = Icons.arrow_back,
    this.iconSize = 22,
    this.fontSize = 20,
  });

  /// Épaisseur du contour d'encre (modèle : trait épais).
  static const double outlineWidth = 4;

  /// Décalage de l'ombre dure : identique aux autres boutons BD (ComicPill, menu).
  static const Offset shadowOffset = Offset(3, 3);

  final String label;
  final IconData icon;
  final double iconSize;
  final double fontSize;

  /// Couleur de fond de la pastille (jaune BD).
  static const Color fill = ComicPalette.yellow;

  /// Contour de la pastille (encre).
  static const Color outline = ComicPalette.ink;

  @override
  Widget build(BuildContext context) {
    // Align (widthFactor/heightFactor à 1) rend la pastille à sa taille naturelle.
    // Sans lui, dans un AppBar à largeur forcée, l'ombre s'étire sur toute la place.
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: ComicPanel(
        color: fill,
        outlineColor: outline,
        radius: 16,
        shadowOffset: shadowOffset,
        outlineWidth: outlineWidth,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: iconSize, color: ComicPalette.ink),
            const SizedBox(width: 8),
            // Flexible : si la place manque (ex. AppBar étroit), le libellé
            // rétrécit au lieu de faire déborder la Row.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: fontSize,
                  letterSpacing: 0.8,
                  color: ComicPalette.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
