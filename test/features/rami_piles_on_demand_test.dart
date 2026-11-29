// Pioche, défausse et boutons du tapis du Rami affichés au besoin
// (issues #1167 et #1168).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('pioche et défausse masquées sans besoin', () {
    expect(
      ramiPilesVisible(canDraw: false, dragging: false, landing: false),
      isFalse,
    );
  });

  test('pioche et défausse visibles au besoin', () {
    expect(
      ramiPilesVisible(canDraw: true, dragging: false, landing: false),
      isTrue,
    );
    expect(
      ramiPilesVisible(canDraw: false, dragging: true, landing: false),
      isTrue,
    );
    expect(
      ramiPilesVisible(canDraw: false, dragging: false, landing: true),
      isTrue,
    );
  });

  test('aucun bouton d\'action sans action disponible', () {
    expect(ramiActionsVisible(0), isFalse);
    expect(ramiActionsVisible(1), isTrue);
  });
}
