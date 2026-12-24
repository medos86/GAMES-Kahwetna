// Domino (#2201) : pierres en relief (tranche, clou laiton) et dos assorti.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_tiles.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  test('épaisseur proportionnelle et bornée', () {
    expect(dominoDepth(10, 20), 2);
    expect(dominoDepth(36, 68), closeTo(36 * 0.14, 1e-9));
    expect(dominoDepth(200, 400), 7);
  });

  test('relief : ombre douce, contour puis tranche ivoire', () {
    final shadows = dominoReliefShadows(5);
    expect(shadows, hasLength(3));
    expect(shadows.first.blurRadius, greaterThan(0));
    expect(shadows.last.offset, const Offset(0, 5));
    expect(shadows.last.color, dominoSideColor);
  });

  testWidgets('la face porte un clou central et garde sa taille', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const DominoFace(first: 6, second: 3, width: 36, height: 68)),
    );
    expect(find.byKey(const ValueKey('domino-rivet')), findsOneWidget);
    expect(tester.getSize(find.byType(DominoFace)), const Size(36, 68));
    expect(tester.takeException(), isNull);
  });

  testWidgets('le dos remplit sa case avec le clou', (tester) async {
    await tester.pumpWidget(
      _host(const SizedBox(width: 30, height: 55, child: DominoBack())),
    );
    expect(tester.getSize(find.byType(DominoBack)), const Size(30, 55));
    expect(find.byKey(const ValueKey('domino-rivet')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
