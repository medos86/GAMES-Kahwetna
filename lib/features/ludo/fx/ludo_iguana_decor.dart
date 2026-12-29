import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/ludo_iguana_colors.dart';

/// Décor iguane du plateau Ludo : fixe (aucune animation), sans effet sur le jeu.

/// Écailles discrètes d'une case de la piste.
class LudoScalePainter extends CustomPainter {
  const LudoScalePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ludoScaleColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width / 2, size.height * 0.3),
        radius: size.shortestSide * 0.4,
      ),
      math.pi * 0.1,
      math.pi * 0.8,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(LudoScalePainter oldDelegate) => false;
}

/// Nid de huit feuilles sous les places de départ.
class LudoNestPainter extends CustomPainter {
  const LudoNestPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final leaf = Paint()..color = ludoNestLeafColor;
    final vein = Paint()
      ..color = ludoNestVeinColor
      ..strokeWidth = 1.5;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    for (var i = 0; i < 8; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -r * 0.6),
          width: r * 0.42,
          height: r * 0.7,
        ),
        leaf,
      );
      canvas.drawLine(Offset(0, -r * 0.35), Offset(0, -r * 0.85), vein);
      canvas.rotate(math.pi / 4);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LudoNestPainter oldDelegate) => false;
}

/// Œil d'iguane au centre du plateau ; les quatre triangles restent visibles.
class LudoEyePainter extends CustomPainter {
  const LudoEyePainter();

  /// Rayon de l'œil rapporté au côté du carré central.
  static const double radiusRatio = 0.17;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * radiusRatio;
    canvas.drawCircle(c, r, Paint()..color = ludoEyeRingColor);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = ludoEyePupilColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(c, r * 0.68, Paint()..color = ludoEyeIrisColor);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: r * 0.3, height: r * 1.1),
      Paint()..color = ludoEyePupilColor,
    );
    canvas.drawCircle(
      c + Offset(-r * 0.25, -r * 0.25),
      r * 0.12,
      Paint()..color = ludoEyeGlintColor,
    );
  }

  @override
  bool shouldRepaint(LudoEyePainter oldDelegate) => false;
}
