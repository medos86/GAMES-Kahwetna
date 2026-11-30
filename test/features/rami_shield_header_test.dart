// Bouclier du seuil d'ouverture en haut, à la place du livre (issue #1169).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_min_opening_shield.dart';

void main() {
  testWidgets('le bouclier s\'affiche avec le seuil d\'ouverture',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RamiMinOpeningShield(minimum: 51, label: 'Ouverture 51'),
        ),
      ),
    );
    expect(find.byKey(const Key('ramiMinOpeningShield')), findsOneWidget);
    expect(find.byIcon(Icons.menu_book), findsNothing);
  });

  test('un espace positif sépare le bouclier de la coupe (#1184)', () {
    expect(RamiMinOpeningShield.trailingGap, greaterThan(0));
  });
}
