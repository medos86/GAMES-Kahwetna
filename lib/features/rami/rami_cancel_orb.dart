import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';
import '../../widgets/pulse_glow.dart';

/// Bouton Annuler qui remplace l'avatar pendant la pose (#1656) : disque rouge 3D,
/// symbole ✕ gras au centre, halo qui pulse pour attirer l'attention.
class RamiCancelOrb extends StatelessWidget {
  const RamiCancelOrb({
    super.key,
    required this.label,
    required this.onTap,
    this.size = 40,
    this.icon,
  });

  /// Symbole au centre ; ✕ par défaut, une flèche (ex. Icons.undo) pour « Remettre ».
  final IconData? icon;

  /// Libellé lu par les lecteurs d'écran et affiché en infobulle.
  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: PulseGlow(
            active: true,
            color: ComicPalette.red,
            radius: size / 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: SizedBox(
                width: size,
                height: size,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.4),
                      colors: [
                        ComicPalette.red,
                        ComicPalette.red,
                        ComicPalette.ink.withValues(alpha: 0.6),
                      ],
                      stops: const [0, 0.6, 1],
                    ),
                    border: Border.all(color: ComicPalette.ink, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: ComicPalette.ink,
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: size * 0.12,
                        left: size * 0.2,
                        child: Container(
                          width: size * 0.3,
                          height: size * 0.18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ComicPalette.white.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      if (icon != null)
                        Icon(
                          icon,
                          key: const Key('ramiOrbIcon'),
                          color: ComicPalette.white,
                          size: size * 0.55,
                          shadows: const [
                            Shadow(
                              color: ComicPalette.ink,
                              offset: Offset(0, 1.5),
                            ),
                          ],
                        )
                      else
                        Text(
                          '✕',
                          style: TextStyle(
                            color: ComicPalette.white,
                            fontSize: size * 0.5,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            shadows: const [
                              Shadow(
                                color: ComicPalette.ink,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
