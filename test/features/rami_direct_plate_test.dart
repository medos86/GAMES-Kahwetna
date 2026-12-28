// Plaque RAMI DIRECTE (#1331) : affichée, passive et lisible.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_direct_plate.dart';

void main() {
  testWidgets('affiche le libellé RAMI DIRECTE', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: RamiDirectPlate())),
    ));
    expect(find.text(RamiDirectPlate.label), findsOneWidget);
    expect(find.byKey(const Key('ramiDirectPlate')), findsOneWidget);
  });

  testWidgets('passive : ne capte aucun toucher', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: RamiDirectPlate())),
    ));
    expect(
      find.ancestor(
        of: find.byKey(const Key('ramiDirectPlate')),
        matching: find.byType(IgnorePointer),
      ),
      findsWidgets,
    );
  });

  test('la plaque RAMI DIRECTE ne s\'affiche qu\'en posant sous la mise min',
      () {
    bool visible({
      bool myTurn = true,
      bool layOff = true,
      bool opened = false,
      int points = 20,
      int min = 51,
    }) {
      return RamiDirectPlate.visible(
        myTurn: myTurn,
        hasLayOff: layOff,
        opened: opened,
        stagedPoints: points,
        openMinimum: min,
      );
    }

    expect(visible(), isTrue);
    expect(visible(layOff: false), isFalse);
    expect(visible(opened: true), isFalse);
    expect(visible(points: 51), isFalse);
    expect(visible(myTurn: false), isFalse);
  });

  BoxShadow glow(WidgetTester tester) => (tester
          .widget<DecoratedBox>(find.byKey(const Key('ramiDirectGlow')))
          .decoration as BoxDecoration)
      .boxShadow!
      .single;

  testWidgets('petite plaque : tient dans un coin du tapis', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: RamiDirectPlate())),
    ));
    final size = tester.getSize(find.byKey(const Key('ramiDirectPlate')));
    expect(size.height, lessThanOrEqualTo(28));
    // La police de test (un carré par lettre) est plus large que Bangers.
    expect(size.width, lessThanOrEqualTo(220));
  });

  testWidgets('le halo pulse puis reste allumé', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: RamiDirectPlate())),
    ));
    final lit = glow(tester).blurRadius;
    await tester.pump(const Duration(milliseconds: 400));
    expect(glow(tester).blurRadius, lessThan(lit));
    // Animation finie : pumpAndSettle se termine et le halo reste.
    await tester.pumpAndSettle();
    expect(glow(tester).blurRadius, closeTo(lit, 0.01));
  });

  testWidgets('animations réduites : halo fixe', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Scaffold(body: Center(child: RamiDirectPlate())),
      ),
    ));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
