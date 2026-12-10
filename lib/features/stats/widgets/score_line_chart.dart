import 'package:flutter/material.dart';

import '../../../core/theme/comic_palette.dart';

/// Courbe d'évolution des scores, une valeur par partie (#1243).
class ScoreLineChart extends StatelessWidget {
  const ScoreLineChart({
    super.key,
    required this.values,
    this.color,
    this.height = 180,
  });

  final List<int> values;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final summary = values.isEmpty
        ? 'Aucune partie'
        : 'Évolution des scores sur ${values.length} parties, '
            'minimum ${values.reduce((a, b) => a < b ? a : b)}, '
            'maximum ${values.reduce((a, b) => a > b ? a : b)}';
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _LinePainter(
            values: values,
            color: color ?? ComicPalette.gold,
            gridColor: ComicPalette.ink.withAlpha(0x33),
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.color,
    required this.gridColor,
  });

  final List<int> values;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.isEmpty) return;

    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final span = (maxValue - minValue).clamp(1, 1 << 30).toDouble();
    final stepX = values.length == 1 ? 0.0 : size.width / (values.length - 1);

    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
          i * stepX,
          size.height - (values[i] - minValue) / span * size.height,
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    // Contour d'encre sous le trait coloré : effet bande dessinée (#1312).
    final outline = Paint()
      ..color = ComicPalette.ink
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, outline);
    final line = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, line);

    final dot = Paint()..color = color;
    final ring = Paint()
      ..color = ComicPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final p in points) {
      canvas.drawCircle(p, 5, dot);
      canvas.drawCircle(p, 5, ring);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values || old.color != color || old.gridColor != gridColor;
}
