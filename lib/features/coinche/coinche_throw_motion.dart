import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../game/coinche.dart';
import 'coinche_card_view.dart';

/// Pose d'une carte jetée sur le tapis à l'instant [t] (#2173) :
/// arc vers le haut, légère rotation et léger zoom, qui reviennent à l'arrivée.
class CoincheThrowPose {
  const CoincheThrowPose({
    required this.lift,
    required this.angle,
    required this.scale,
    required this.glow,
  });

  /// Hauteur de l'arc, en fraction de la hauteur de la carte.
  final double lift;

  /// Rotation en radians.
  final double angle;

  /// Zoom (1 = taille normale).
  final double scale;

  /// Intensité de la lueur dorée (0 pour une carte non atout).
  final double glow;
}

/// Trajectoire du jet : nulle au départ et à l'arrivée, maximale au milieu.
CoincheThrowPose coincheThrowPose(double t, {required bool trump}) {
  final x = t.clamp(0.0, 1.0);
  final arc = math.sin(math.pi * x);
  return CoincheThrowPose(
    lift: 0.12 * arc,
    angle: 0.18 * arc,
    scale: 1 + 0.1 * arc,
    glow: trump ? arc : 0,
  );
}

/// Cadre d'une carte en vol : la carte est dessinée à [rect] et suit [coincheThrowPose].
Widget coincheThrowFrame({
  required Rect rect,
  required double t,
  required CoincheCard card,
  required double width,
  required bool trump,
}) {
  final pose = coincheThrowPose(t, trump: trump);
  Widget face = CoincheCardView(width: width, card: card, trump: trump);
  if (pose.glow > 0) {
    face = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.12),
        boxShadow: [
          BoxShadow(
            color: coincheTrumpBorder.withValues(alpha: 0.7 * pose.glow),
            blurRadius: width * 0.35,
            spreadRadius: width * 0.04,
          ),
        ],
      ),
      child: face,
    );
  }
  final cardHeight = rect.height;
  return Transform(
    alignment: Alignment.center,
    transform: Matrix4.identity()
      ..translate(0.0, -pose.lift * cardHeight)
      ..rotateZ(pose.angle)
      ..scale(pose.scale),
    child: face,
  );
}
