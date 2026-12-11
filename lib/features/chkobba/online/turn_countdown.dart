import 'package:flutter/material.dart';

import '../../../game/chkobba_turn_clock.dart';

/// Minuteur du tour en ligne : un anneau qui se vide sur 15 secondes.
/// La couleur passe à l'alerte dans les 3 dernières secondes.
class TurnCountdown extends StatelessWidget {
  const TurnCountdown({
    super.key,
    required this.secondsLeft,
    required this.myTurn,
  });

  /// Secondes restantes, entre 0 et [chkobbaTurnLimit].
  final int secondsLeft;

  /// Vrai quand c'est au joueur de jouer ; sinon le libellé désigne l'adversaire.
  final bool myTurn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final urgent = secondsLeft <= chkobbaWarningSeconds;
    final color = urgent ? scheme.error : scheme.primary;
    final label = myTurn ? 'À toi' : 'Adversaire';
    final total = chkobbaTurnLimit.inSeconds;

    return Semantics(
      liveRegion: urgent,
      label: '$label, $secondsLeft secondes restantes',
      child: Container(
        key: const Key('turn-countdown'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 28,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: secondsLeft / total,
                    strokeWidth: 3,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.2),
                  ),
                  Text(
                    '$secondsLeft',
                    key: const Key('turn-countdown-value'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}
