import 'package:flutter/material.dart';

/// Petite plaque « RAMI DIRECTE » (#1331) : affichée quand le joueur pose des paquets
/// avant d'avoir atteint le minimum. Discrète, passive (aucun clic).
class RamiDirectPlate extends StatelessWidget {
  const RamiDirectPlate({super.key});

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
    return IgnorePointer(
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Container(
          key: const Key('ramiDirectPlate'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x99000000),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFC9A24A), width: 1),
          ),
          child: const Text(
            label,
            style: TextStyle(
              color: Color(0xFFFFF4C2),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Filigrane « RAMI DIRECTE » en fond de tout le tapis (#1676) : texte doré incliné, traversant
/// le tapis en diagonale pour rester lisible même quand beaucoup de paquets sont posés.
/// Passif (aucun clic), sous les cartes.
class RamiDirectWatermark extends StatelessWidget {
  const RamiDirectWatermark({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Semantics(
        label: RamiDirectPlate.label,
        excludeSemantics: true,
        child: Center(
          child: Transform.rotate(
            angle: -0.25,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                key: const Key('ramiDirectWatermark'),
                RamiDirectPlate.label,
                style: const TextStyle(
                  color: Color(0x80F2C94C),
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  shadows: [
                    Shadow(
                      color: Color(0x59000000),
                      offset: Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
