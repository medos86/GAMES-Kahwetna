// Bouclier du seuil d'ouverture en haut, à la place du livre (issue #1169) : le livre de règles
// n'existe plus dans l'en-tête, le bouclier reste lisible.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_min_opening_shield.dart';

void main() {
  testWidgets('le bouclier affiche le seuil d\'ouverture', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RamiMinOpeningShield(minimum: 51, label: 'Ouverture 51'),
        ),
      ),
    );
    expect(find.text('Ouverture 51'), findsOneWidget);
    expect(find.byIcon(Icons.menu_book), findsNothing);
  });
}
