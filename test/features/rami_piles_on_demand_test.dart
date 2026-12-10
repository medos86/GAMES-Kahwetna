// Pioche, défausse fixes (#1200) et boutons du tapis affichés au besoin (#1168).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('pioche et défausse toujours visibles et fixes (#1200)', () {
    expect(
      ramiPilesVisible(canDraw: false, dragging: false, landing: false),
      isTrue,
    );
    expect(
      ramiPilesVisible(canDraw: true, dragging: true, landing: true),
      isTrue,
    );
  });

  test('aucun bouton d\'action sans action disponible', () {
    expect(ramiActionsVisible(0), isFalse);
    expect(ramiActionsVisible(1), isTrue);
  });
}
