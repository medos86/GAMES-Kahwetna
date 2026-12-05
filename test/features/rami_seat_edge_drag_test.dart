import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

/// Avatars adverses : remontés d'1/4 de hauteur, glissables le long de leur bord.
void main() {
  const table = Size(400, 800);

  test("gauche et droite démarrent remontés d'1/4 de la hauteur", () {
    expect(ramiSeatEdgeDefault[1], -0.5);
    expect(ramiSeatEdgeDefault[3], -0.5);
    expect(ramiSeatEdgeDefault[2], 0.0);
  });

  test('gauche glisse verticalement le long du bord gauche', () {
    final t = ramiSeatEdgeMove(1, -0.5, const Offset(0, 80), table);
    expect(t, closeTo(-0.3, 1e-9));
    expect(ramiSeatEdgeAlignment(1, t).x, -1);
  });

  test('droite glisse verticalement le long du bord droit', () {
    final t = ramiSeatEdgeMove(3, 0, const Offset(0, -200), table);
    expect(t, closeTo(-0.5, 1e-9));
    expect(ramiSeatEdgeAlignment(3, t).x, 1);
  });

  test('le haut glisse horizontalement, pas verticalement', () {
    final t = ramiSeatEdgeMove(2, 0, const Offset(100, 500), table);
    expect(t, closeTo(0.5, 1e-9));
  });

  test('le glissé reste borné au bord du tapis', () {
    expect(ramiSeatEdgeMove(1, 0, const Offset(0, 5000), table), 1.0);
    expect(ramiSeatEdgeMove(3, 0, const Offset(0, -5000), table), -1.0);
    expect(ramiSeatEdgeMove(2, 0, const Offset(-5000, 0), table), -1.0);
  });

  test('taille de tapis nulle : position inchangée', () {
    expect(ramiSeatEdgeMove(1, 0.3, const Offset(0, 50), Size.zero), 0.3);
  });

  test('siège 0 refusé pour un avatar adverse', () {
    expect(() => ramiSeatEdgeAlignment(0, 0), throwsArgumentError);
  });
}
