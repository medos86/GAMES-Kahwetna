// Domino (#2203) : pioche plus attirante : pile 3D, retournement de la pierre piochée.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';

void main() {
  group('dominoPileLayers', () {
    test('pioche vide ou une seule pierre : pas de couche dessous', () {
      expect(dominoPileLayers(0), 0);
      expect(dominoPileLayers(1), 0);
    });

    test('la pile grossit avec le nombre de pierres, sans dépasser 4', () {
      expect(dominoPileLayers(2), 1);
      expect(dominoPileLayers(8), 2);
      expect(dominoPileLayers(14), 3);
      expect(dominoPileLayers(20), 4);
      expect(dominoPileLayers(28), 4);
    });
  });

  group('dominoFlipAngle', () {
    test('départ dos à plat, de profil au milieu, face à l\'endroit à la fin',
        () {
      expect(dominoFlipAngle(0), closeTo(0, 1e-9));
      // De profil : ±90°, la pierre est vue de côté (cosinus nul).
      expect(dominoFlipAngle(0.5).abs(), closeTo(math.pi / 2, 1e-9));
      expect(dominoFlipAngle(1), closeTo(0, 1e-9));
    });

    test('la face n\'apparaît jamais en miroir (angle entre -90° et 90°)', () {
      for (var i = 0; i <= 20; i++) {
        final a = dominoFlipAngle(i / 20);
        expect(a, inInclusiveRange(-math.pi / 2, math.pi / 2));
      }
    });
  });

  testWidgets(
      'pile : une couche par tranche de pierres sous la pierre du dessus',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DominoPile(unit: 40, count: 20, bounce: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('pile-layer-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('pile-layer-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('pile-layer-5')), findsNothing);
    expect(find.text('20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pioche presque vide : pile plate, pas de couche',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DominoPile(unit: 40, count: 1, bounce: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('pile-layer-1')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
