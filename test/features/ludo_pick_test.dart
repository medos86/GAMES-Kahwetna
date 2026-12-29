// Sélection des pions Ludo : le pion jouable le plus proche du doigt.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';
import 'package:kahwetne/features/ludo/ludo_pick.dart';
import 'package:kahwetne/game/ludo.dart';
import 'package:material_ui/material_ui.dart';

PlacedToken _pawn(String id, double x, double y, [double size = 0.52]) =>
    PlacedToken(
      token: Token(id: id, color: LudoColor.blue, progress: 1),
      x: x,
      y: y,
      size: size,
    );

void main() {
  // Deux pions sur la même case (diagonale).
  final stack = [_pawn('a', 3.26, 6.26), _pawn('b', 3.74, 6.74)];

  test('tap à côté du pion : sélectionné quand même', () {
    expect(ludoPickToken(4.2, 6.2, stack, {'a'}), 'a');
  });

  test('tap sur la tête du pion : sélectionné', () {
    expect(ludoPickToken(3.26, 5.7, stack, {'a', 'b'}), 'a');
  });

  test('case partagée : le plus proche gagne', () {
    expect(ludoPickToken(3.8, 6.7, stack, {'a', 'b'}), 'b');
  });

  test('pion non jouable ignoré', () {
    expect(ludoPickToken(3.74, 6.74, stack, {'a'}), 'a');
  });

  test('tap loin : rien', () {
    expect(ludoPickToken(12, 12, stack, {'a', 'b'}), isNull);
  });

  test('pion jouable agrandi', () {
    expect(
      ludoPawnWidth(0.52, playable: true),
      closeTo(ludoPlayableMinSize * 1.12, 1e-9),
    );
    expect(ludoPawnWidth(0.52, playable: false), 0.52);
  });

  test('pions jouables dessinés au-dessus', () {
    final order = ludoDrawOrder(stack, {'a'});
    expect(order.map((p) => p.token.id), ['b', 'a']);
  });

  testWidgets('la zone de tap convertit les px en cases', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: LudoPickArea(
            margin: 10,
            unit: 20,
            placed: stack,
            playable: const {'a', 'b'},
            onPick: picked.add,
            child: const SizedBox(width: 320, height: 320),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(10 + 3.8 * 20, 10 + 6.7 * 20));
    await tester.tapAt(const Offset(300, 300));
    expect(picked, ['b']);
  });
}
