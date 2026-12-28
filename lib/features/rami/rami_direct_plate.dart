import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';

/// Petite plaque lumineuse « RAMI DIRECTE » (#1331) : accrochée au coin haut gauche du tapis
/// quand le joueur pose des paquets avant d'avoir atteint le minimum. Passive (aucun clic).
/// Le halo clignote [pulses] fois à l'apparition puis reste allumé.
class RamiDirectPlate extends StatelessWidget {
  const RamiDirectPlate({super.key});

  static const int pulses = 3;

  static const String label = 'RAMI DIRECTE';

  /// Affichée seulement quand le joueur pose une carte sur un paquet qui n'est pas le sien,
  /// avant d'avoir atteint la mise minimale (#1673).
  static bool visible({
    required bool myTurn,
    required bool hasLayOff,
    required bool opened,
    required int stagedPoints,
    required int openMinimum,
  }) =>
      myTurn && hasLayOff && !opened && stagedPoints < openMinimum;

  @override
  Widget build(BuildContext context) {
    // Animations réduites : plaque allumée fixe.
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: still ? Duration.zero : const Duration(milliseconds: 2400),
          builder: (context, t, child) {
            // 1 au repos, creux à chaque pulsation.
            final glow = 1 - math.sin(t * pulses * math.pi).abs();
            return DecoratedBox(
              key: const Key('ramiDirectGlow'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: ComicPalette.yellowGlow,
                    blurRadius: 4 + 10 * glow,
                    spreadRadius: 2 * glow,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: Container(
            key: const Key('ramiDirectPlate'),
            padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
            decoration: BoxDecoration(
              color: ComicPalette.yellow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ComicPalette.ink, width: 2),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt, size: 14, color: ComicPalette.ink),
                SizedBox(width: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Bangers',
                    color: ComicPalette.ink,
                    fontSize: 14,
                    height: 1.1,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
