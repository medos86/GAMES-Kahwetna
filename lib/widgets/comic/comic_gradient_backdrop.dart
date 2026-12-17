import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';
import 'halftone_overlay.dart';

/// Fond en dégradé BD (issue #1934) : deux couleurs chaudes et une trame de points par-dessous le contenu.
/// Réservé à l'écran Portefeuille ; les autres écrans gardent le fond papier de [ComicBackdrop].
class ComicGradientBackdrop extends StatelessWidget {
  const ComicGradientBackdrop({super.key, required this.child});

  final Widget child;

  /// Jaune soleil en haut, corail en bas : palette validée dans l'issue #1934.
  static const Color gradientTop = Color(0xFFFFD23F);
  static const Color gradientBottom = Color(0xFFFF6B4A);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [gradientTop, gradientBottom],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: HalftonePainter(
                  color: ComicPalette.halftone,
                  spacing: 14,
                  radius: 2.2,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
