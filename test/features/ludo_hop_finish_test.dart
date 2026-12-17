import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';
import 'package:kahwetne/game/ludo.dart';

// Saut case par case et arrivée propre à chaque couleur (#378).
void main() {
  test('le pion passe par chaque case intermédiaire', () {
    final points = ludoHopWaypoints(LudoColor.red, 1, 4);
    // Progressions 2 et 3 : deux cases intermédiaires, la 4 est la destination.
    expect(points.length, 2);
    final c2 = cellOf(const Token(id: '', color: LudoColor.red, progress: 2))!;
    expect(points.first.x, c2.col + 0.5);
    expect(points.first.y, c2.row + 0.5);
  });

  test('un déplacement d une seule case n a pas de point intermédiaire', () {
    expect(ludoHopWaypoints(LudoColor.red, 5, 6), isEmpty);
  });

  test('chaque emplacement d arrivée reste dans la zone centrale', () {
    for (final color in LudoColor.values) {
      for (var i = 0; i < 4; i++) {
        final slot = ludoGoalSlot(color, i);
        expect(slot.x, inInclusiveRange(5, 10));
        expect(slot.y, inInclusiveRange(5, 10));
      }
    }
  });

  test('les emplacements forment une grille 2×2 dans le triangle (#996)', () {
    for (final color in LudoColor.values) {
      for (var i = 0; i < 4; i++) {
        final slot = ludoGoalSlot(color, i);
        final dx = slot.x - ludoGoalCentre;
        final dy = slot.y - ludoGoalCentre;
        final d = math.sqrt(dx * dx + dy * dy);
        expect(d, inInclusiveRange(0.75, 1.6), reason: '${color.name} $i');
      }
    }
    for (var i = 0; i < 4; i++) {
      final slot = ludoGoalSlot(LudoColor.red, i);
      final dx = (slot.x - ludoGoalCentre).abs();
      final dy = (slot.y - ludoGoalCentre).abs();
      expect(slot.x, lessThan(ludoGoalCentre));
      expect(dy, lessThanOrEqualTo(dx));
    }
  });

  test('les pions arrivés des 4 couleurs ne se chevauchent pas (#996)', () {
    final all = [
      for (final color in LudoColor.values)
        for (var i = 0; i < 4; i++) ludoGoalSlot(color, i),
    ];
    for (var a = 0; a < all.length; a++) {
      for (var b = a + 1; b < all.length; b++) {
        final dx = all[a].x - all[b].x;
        final dy = all[a].y - all[b].y;
        final d = math.sqrt(dx * dx + dy * dy);
        expect(d, greaterThanOrEqualTo(0.5), reason: '$a/$b');
      }
    }
  });

  test('les 4 couleurs ont la même figure, tournée de 90 degrés (#859)', () {
    List<double> rel(LudoColor color) => [
          for (var i = 0; i < 4; i++) ...[
            ludoGoalSlot(color, i).x - ludoGoalCentre,
            ludoGoalSlot(color, i).y - ludoGoalCentre,
          ],
        ];
    final red = rel(LudoColor.red);
    for (var i = 0; i < 4; i++) {
      final dx = red[2 * i];
      final dy = red[2 * i + 1];
      // Rotation de 90 degrés : (dx, dy) devient (-dy, dx) pour le vert, puis deux fois de suite.
      final green = rel(LudoColor.green);
      expect(green[2 * i], closeTo(-dy, 1e-9));
      expect(green[2 * i + 1], closeTo(dx, 1e-9));
      final yellow = rel(LudoColor.yellow);
      expect(yellow[2 * i], closeTo(-dx, 1e-9));
      expect(yellow[2 * i + 1], closeTo(-dy, 1e-9));
      final blue = rel(LudoColor.blue);
      expect(blue[2 * i], closeTo(dy, 1e-9));
      expect(blue[2 * i + 1], closeTo(-dx, 1e-9));
    }
  });

  test('un pion arrivé se place à l emplacement de sa couleur', () {
    final tokens = [
      for (final color in LudoColor.values)
        Token(id: '${color.name}-0', color: color, progress: ludoFinish),
    ];
    final placed = layoutTokens(tokens);
    for (final p in placed) {
      final slot = ludoGoalSlot(p.token.color);
      expect(p.x, slot.x);
      expect(p.y, slot.y);
    }
  });

  test('le premier arrivé prend le premier emplacement (#996)', () {
    for (final color in LudoColor.values) {
      final tokens = [
        Token(
          id: '${color.name}-0',
          color: color,
          progress: ludoFinish,
          arrival: 2,
        ),
        Token(
          id: '${color.name}-1',
          color: color,
          progress: ludoFinish,
          arrival: 1,
        ),
      ];
      final placed = {for (final p in layoutTokens(tokens)) p.token.id: p};
      final first = ludoGoalSlot(color, 0);
      final second = ludoGoalSlot(color, 1);
      expect(placed['${color.name}-1']!.x, first.x, reason: color.name);
      expect(placed['${color.name}-1']!.y, first.y, reason: color.name);
      expect(placed['${color.name}-0']!.x, second.x, reason: color.name);
      expect(placed['${color.name}-0']!.y, second.y, reason: color.name);
    }
  });

  test('les pions arrivés restent loin des bords du triangle (#1331)', () {
    // Rayon d'un pion arrivé (0,5 case) plus une marge : il ne touche pas les bords.
    const clearance = 0.25 + 0.03;
    for (var i = 0; i < 4; i++) {
      final slot = ludoGoalSlot(LudoColor.red, i);
      final dx = (slot.x - ludoGoalCentre).abs();
      final dy = (slot.y - ludoGoalCentre).abs();
      // Distance perpendiculaire à l'un des deux bords (droites dy = ±dx).
      final distance = (dx - dy) / math.sqrt2;
      expect(distance, greaterThanOrEqualTo(clearance), reason: 'rang $i');
    }
  });

  test('les pions arrivés sont symétriques par rapport à l axe (#1331)', () {
    final slots = [
      for (var i = 0; i < 4; i++)
        (
          dx: ludoGoalSlot(LudoColor.red, i).x - ludoGoalCentre,
          dy: ludoGoalSlot(LudoColor.red, i).y - ludoGoalCentre,
        ),
    ];
    // Chaque pion a son symétrique de l'autre côté de l'axe horizontal du triangle.
    for (final p in slots) {
      final mirrored = slots.any(
        (q) => (q.dx - p.dx).abs() < 1e-9 && (q.dy + p.dy).abs() < 1e-9,
      );
      expect(mirrored, isTrue, reason: '${p.dx}, ${p.dy}');
    }
  });

  test('chaque pion arrivé reste entièrement dans son triangle (#1755)', () {
    // Rayon d'un pion arrivé : 0,25 case. Il doit rester à au moins ce rayon du bord de base
    // (à 1,5 case du centre) et des deux bords diagonaux.
    const radius = 0.25;
    for (final color in LudoColor.values) {
      for (var i = 0; i < 4; i++) {
        final slot = ludoGoalSlot(color, i);
        final dx = slot.x - ludoGoalCentre;
        final dy = slot.y - ludoGoalCentre;
        // Repère du triangle rouge : la base est à x = -1,5, les bords sont y = ±x.
        final (x, y) = _toRedFrame(color, dx, dy);
        final baseDistance = x + 1.5;
        expect(
          baseDistance,
          greaterThanOrEqualTo(radius + 0.03),
          reason: '${color.name} $i',
        );
        final edgeDistance = (-x - y.abs()) / math.sqrt2;
        expect(
          edgeDistance,
          greaterThanOrEqualTo(radius),
          reason: '${color.name} $i',
        );
      }
    }
  });
}

/// Ramène un décalage (dx, dy) de la couleur donnée dans le repère du triangle rouge.
(double, double) _toRedFrame(LudoColor color, double dx, double dy) {
  var x = dx;
  var y = dy;
  // Inverse de la rotation horaire appliquée à la couleur (quarts de tour).
  final turns = switch (color) {
    LudoColor.red => 0,
    LudoColor.green => 1,
    LudoColor.yellow => 2,
    LudoColor.blue => 3,
  };
  for (var t = 0; t < turns; t++) {
    final nx = y;
    y = -x;
    x = nx;
  }
  return (x, y);
}
