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

  test('la plaque RAMI DIRECTE ne s\'affiche qu\'en posant sous la mise min', () {
    bool v({bool myTurn = true, bool staged = true, bool opened = false,
            int points = 20, int min = 51}) =>
        RamiDirectPlate.visible(
          myTurn: myTurn,
          hasStaged: staged,
          opened: opened,
          stagedPoints: points,
          openMinimum: min,
        );
    expect(v(), isTrue);
    expect(v(staged: false), isFalse);
    expect(v(opened: true), isFalse);
    expect(v(points: 51), isFalse);
    expect(v(myTurn: false), isFalse);
  });
}
