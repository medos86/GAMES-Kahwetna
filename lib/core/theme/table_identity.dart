import 'package:material_ui/material_ui.dart';

import 'scoba_palette.dart';

/// Identité visuelle propre à chaque table de jeu (#2330). Aucune règle ne change.
/// false : retour au tapis bleu commun.
const bool kTableIdentity = true;

abstract final class TableIdentity {
  /// Tapis complet de la Chkobba : margoum de Kairouan.
  static const Decoration chkobba = kTableIdentity
      ? MargoumDecoration(MargoumPart.field)
      : ScobaPalette.tapisPremiumDecoration;

  /// Zone centrale de la Chkobba : médaillon seul, le fond vient de [chkobba].
  static const Decoration chkobbaCentre = kTableIdentity
      ? MargoumDecoration(MargoumPart.medallion)
      : ScobaPalette.tapisPremiumDecoration;
}

abstract final class MargoumPalette {
  static const Color centre = Color(0xFF8E2434);
  static const Color edge = Color(0xFF3F0D18);
  static const Color cream = Color(0xFFF3E3C3);
  static const Color gold = Color(0xFFE9B949);
}

/// [field] : laine grenat et bordures tissées. [medallion] : losanges à degrés.
enum MargoumPart { field, medallion }

class MargoumDecoration extends Decoration {
  const MargoumDecoration(this.part);

  final MargoumPart part;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _MargoumPainter(part);

  @override
  bool operator ==(Object other) =>
      other is MargoumDecoration && other.part == part;

  @override
  int get hashCode => part.hashCode;
}

class _MargoumPainter extends BoxPainter {
  _MargoumPainter(this.part);

  final MargoumPart part;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final rect = offset & size;
    canvas.save();
    canvas.clipRect(rect);
    switch (part) {
      case MargoumPart.field:
        _field(canvas, rect);
      case MargoumPart.medallion:
        _medallion(canvas, rect);
    }
    canvas.restore();
  }

  void _field(Canvas canvas, Rect rect) {
    const gradient = RadialGradient(
      radius: 0.85,
      colors: [MargoumPalette.centre, MargoumPalette.edge],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    // Bordures latérales en dents de scie, comme la lisière d'un tapis tissé.
    final teeth = Paint()
      ..color = MargoumPalette.cream.withValues(alpha: 0.35);
    const step = 16.0;
    const depth = 8.0;
    for (var y = rect.top; y < rect.bottom; y += step) {
      for (final side in [(rect.left, depth), (rect.right, -depth)]) {
        canvas.drawPath(
          Path()
            ..moveTo(side.$1, y)
            ..lineTo(side.$1 + side.$2, y + step / 2)
            ..lineTo(side.$1, y + step)
            ..close(),
          teeth,
        );
      }
    }
    // Frises de petits losanges or en haut et en bas.
    final gold = Paint()..color = MargoumPalette.gold.withValues(alpha: 0.45);
    for (var x = rect.left + 20; x < rect.right - 12; x += step) {
      for (final y in [rect.top + 6, rect.bottom - 6]) {
        canvas.drawPath(_diamond(Offset(x, y), 5, 5), gold);
      }
    }
  }

  void _medallion(Canvas canvas, Rect rect) {
    final half = rect.shortestSide * 0.46;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    // Trois losanges à degrés, discrets pour que les cartes restent lisibles.
    for (var i = 0; i < 3; i++) {
      line.color = (i.isEven ? MargoumPalette.gold : MargoumPalette.cream)
          .withValues(alpha: 0.22);
      canvas.drawPath(_stepped(rect.center, half * (1 - i * 0.22)), line);
    }
    final dot = Paint()..color = MargoumPalette.gold.withValues(alpha: 0.18);
    canvas.drawPath(_diamond(rect.center, half * 0.18, half * 0.18), dot);
  }

  Path _diamond(Offset c, double w, double h) => Path()
    ..moveTo(c.dx, c.dy - h)
    ..lineTo(c.dx + w, c.dy)
    ..lineTo(c.dx, c.dy + h)
    ..lineTo(c.dx - w, c.dy)
    ..close();

  /// Losange en escalier, motif typique du margoum.
  Path _stepped(Offset c, double half) {
    const steps = 6;
    final s = half / steps;
    final path = Path()..moveTo(c.dx, c.dy - half);
    // Chaque marche : un pas horizontal puis un pas vertical, sur 4 côtés.
    var p = Offset(c.dx, c.dy - half);
    for (final (dx, dy) in [(1, 1), (-1, 1), (-1, -1), (1, -1)]) {
      final horizontalFirst = dx * dy > 0;
      for (var i = 0; i < steps; i++) {
        final h = Offset(dx * s, 0);
        final v = Offset(0, dy * s);
        p += horizontalFirst ? h : v;
        path.lineTo(p.dx, p.dy);
        p += horizontalFirst ? v : h;
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }
}
