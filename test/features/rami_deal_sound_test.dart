import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

// Issue #1446 : le son de distribution suit toute l'animation, une carte = un son, sans plafond.
void main() {
  test('une carte distribuée = un son (14 cartes × 4 sièges = 56 sons)', () {
    final delays = ramiDealDelays([14, 14, 14, 14], ramiDealSeatOrder);
    expect(delays.length, 56);
  });

  test('le son continue jusqu\'à la dernière carte de l\'animation', () {
    final delays = ramiDealDelays([14, 14, 14, 14], ramiDealSeatOrder);
    expect(delays.last, ramiDealStep * 13 + ramiDealSeatStagger * 3);
    expect(delays.last, greaterThan(const Duration(seconds: 2)));
  });

  test('les instants sont dans l\'ordre du tour de table', () {
    final delays = ramiDealDelays([14, 14, 14, 14], ramiDealSeatOrder);
    for (var i = 1; i < delays.length; i++) {
      expect(delays[i] >= delays[i - 1], isTrue, reason: 'indice $i');
    }
  });

  test('un siège sans carte ne joue pas de son', () {
    expect(ramiDealDelays([3, 0, 0, 0], ramiDealSeatOrder).length, 3);
    expect(ramiDealDelays([0, 0, 0, 0], ramiDealSeatOrder), isEmpty);
  });

  test('chaque son coïncide avec le départ d\'une carte de l\'animation', () {
    final delays = ramiDealDelays([2, 2, 1, 2], ramiDealSeatOrder);
    // Premier tour : droite, haut, gauche, moi ; second tour sans le siège 2 (une seule carte).
    expect(delays, [
      Duration.zero,
      ramiDealSeatStagger,
      ramiDealSeatStagger * 2,
      ramiDealSeatStagger * 3,
      ramiDealStep,
      ramiDealStep + ramiDealSeatStagger * 2,
      ramiDealStep + ramiDealSeatStagger * 3,
    ]);
  });
}
