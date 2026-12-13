import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/widgets/chkobba_showcase_overlay.dart';

/// Régression : une célébration Chkobba / 7AYA joue une seule fois, sans repartir
/// ni réapparaître après sa fin (sans nouveau déclenchement).
void main() {
  testWidgets(
    'la célébration se termine et ne rejoue pas sans nouveau déclenchement',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChkobbaShowcaseOverlay(
              showcase: ChkobbaShowcase.chkobba,
              trigger: 1,
            ),
          ),
        ),
      );

      // Pendant l'animation : visible.
      await tester.pump(const Duration(milliseconds: 1000));
      expect(_opacity(tester), greaterThan(0));

      // Fin de la durée de vie : totalement transparente.
      await tester.pump(showcaseLifetimeDuration);
      expect(_opacity(tester), 0);

      // Pas de rejeu spontané après la fin.
      await tester.pump(const Duration(milliseconds: 500));
      expect(_opacity(tester), 0);
    },
  );
}

double _opacity(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byType(ChkobbaShowcaseOverlay),
    matching: find.byType(Opacity),
  );
  return tester.widget<Opacity>(finder.first).opacity;
}
