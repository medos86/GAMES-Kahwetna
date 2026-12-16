import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../game/chkobba_turn_clock.dart';
import '../../../core/i18n/app_language.dart';

/// Sous ce seuil, l'adversaire voit aussi le chiffre (au-dessus, il ne voit que l'anneau).
const int turnRevealForOpponentSeconds = 5;

/// Couleur de l'anneau : principale, puis ambre à 5 s, puis rouge à 3 s.
Color turnCountdownColor(ColorScheme scheme, int secondsLeft) {
  if (secondsLeft <= chkobbaWarningSeconds) return scheme.error;
  if (secondsLeft <= turnRevealForOpponentSeconds) return scheme.tertiary;
  return scheme.primary;
}

/// Chiffre visible pour le joueur dont c'est le tour, et pour l'adversaire dans les dernières secondes.
bool turnCountdownShowsNumber({
  required bool myTurn,
  required int secondsLeft,
}) {
  return myTurn || secondsLeft <= turnRevealForOpponentSeconds;
}

/// Anneau de compte à rebours autour d'un avatar (#1603).
///
/// L'anneau se vide dans le sens horaire et se rapproche du rouge, il pulse et
/// rayonne dans les 3 dernières secondes. [child] est l'avatar, laissé intact.
class TurnCountdownRing extends StatelessWidget {
  const TurnCountdownRing({
    super.key,
    required this.secondsLeft,
    required this.myTurn,
    required this.child,
  });

  /// Secondes restantes, entre 0 et [chkobbaTurnLimit].
  final int secondsLeft;

  /// Vrai quand l'avatar entouré est celui du joueur de cet appareil.
  final bool myTurn;

  final Widget child;

  /// Taille de la zone de l'anneau, en dp : l'avatar tient au centre.
  static const double diameter = 64;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = turnCountdownColor(scheme, secondsLeft);
    final urgent = secondsLeft <= chkobbaWarningSeconds;
    final showNumber = turnCountdownShowsNumber(
      myTurn: myTurn,
      secondsLeft: secondsLeft,
    );
    final target = secondsLeft / chkobbaTurnLimit.inSeconds;

    return Semantics(
      liveRegion: urgent,
      label: tf('chkobbaTurnCountdown', {
        'who': myTurn ? t('chkobbaYourTurn') : t('chkobbaOpponent'),
        's': '$secondsLeft',
      }),
      child: AnimatedScale(
        scale: urgent ? 1.08 : 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        child: SizedBox.square(
          dimension: diameter,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // L'arc glisse jusqu'à la valeur suivante, sans à-coups à chaque seconde.
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: target),
                duration: const Duration(milliseconds: 950),
                builder: (context, progress, _) => CustomPaint(
                  size: const Size.square(diameter),
                  painter: _RingPainter(
                    progress: progress,
                    color: color,
                    glow: urgent,
                  ),
                ),
              ),
              child,
              if (showNumber)
                Positioned(
                  bottom: -4,
                  child: Container(
                    key: const Key('turn-countdown-value'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child: Text(
                      '$secondsLeft',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dessine la piste et l'arc de progression, avec une lueur quand le temps presse.
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.glow,
  });

  final double progress;
  final Color color;
  final bool glow;

  static const double _stroke = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - _stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..color = color.withValues(alpha: 0.18);
    canvas.drawCircle(center, radius, track);

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (glow) {
      arc.maskFilter = const MaskFilter.blur(BlurStyle.outer, 4);
    }
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) {
    return old.progress != progress || old.color != color || old.glow != glow;
  }
}
