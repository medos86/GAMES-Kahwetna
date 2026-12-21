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
    this.iconSize = 20,
    this.fontSize = 18,
  });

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
    return ComicPanel(
      color: fill,
      outlineColor: outline,
      radius: 14,
      shadowOffset: const Offset(3, 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: ComicPalette.ink),
          const SizedBox(width: 6),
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
    );
  }
}
