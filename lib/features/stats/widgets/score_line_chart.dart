import 'package:flutter/material.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/theme/comic_palette.dart';

/// Courbe d'évolution des scores, une valeur par partie (#1243).
class ScoreLineChart extends StatefulWidget {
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
  State<ScoreLineChart> createState() => _ScoreLineChartState();
}

class _ScoreLineChartState extends State<ScoreLineChart> {
  /// Point touché (#2350) ; null tant qu'aucun appui.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final values = widget.values;
    final picked =
        _selected != null && _selected! < values.length ? _selected : null;
    final summary = values.isEmpty
        ? 'Aucune partie'
        : 'Évolution des scores sur ${values.length} parties, '
            'minimum ${values.reduce((a, b) => a < b ? a : b)}, '
            'maximum ${values.reduce((a, b) => a > b ? a : b)}';
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pick(d.localPosition.dx, constraints.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  _pick(d.localPosition.dx, constraints.maxWidth),
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _LinePainter(
                    values: values,
                    color: widget.color ?? ComicPalette.gold,
                    gridColor: ComicPalette.ink.withAlpha(0x22),
                    selected: picked,
                  ),
                ),
              ),
            ),
          ),
          if (values.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              picked == null
                  ? t('statsScoreHint')
                  : tf('statsScorePoint', {
                      'i': '${picked + 1}',
                      'score': '${values[picked]}',
                    }),
              style: const TextStyle(color: ComicPalette.ink, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  void _pick(double x, double width) {
    final n = widget.values.length;
    if (n == 0 || width <= 0) return;
    final i = n == 1 ? 0 : (x / width * (n - 1)).round().clamp(0, n - 1);
    if (i != _selected) setState(() => _selected = i);
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.color,
    required this.gridColor,
    this.selected,
  });

  final int? selected;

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
    final i = selected;
    if (i != null) {
      canvas.drawCircle(points[i], 9, dot);
      canvas.drawCircle(points[i], 9, ring);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values ||
      old.selected != selected ||
      old.color != color ||
      old.gridColor != gridColor;
}
