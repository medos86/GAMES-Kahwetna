// Écran d'ouverture statique : aucune animation, passage automatique au bout de la durée (#1453).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/splash/splash_screen.dart';

bool _isZoomed(Widget w) =>
    w is Transform && w.transform.getMaxScaleOnAxis() > 1.0;

Future<void> _pumpSplash(WidgetTester tester, Duration d) {
  return tester.pumpWidget(
    MaterialApp(
      home: SplashScreen(next: const SizedBox(), duration: d),
    ),
  );
}

void main() {
  testWidgets('la table ne zoome pas pendant l\'ouverture', (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 2));

    expect(find.byWidgetPredicate(_isZoomed), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byWidgetPredicate(_isZoomed), findsNothing);

    // Termine l'écran proprement (annule le minuteur).
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('le titre est pleinement visible dès le départ', (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 3));

    // Aucun fondu ni rebond : le titre n'a pas de transition d'entrée.
    expect(find.byType(FadeTransition), findsNothing);
    expect(find.byType(ScaleTransition), findsNothing);
    expect(find.text('Igua Fans'), findsWidgets);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('passe automatiquement au widget suivant après la durée',
      (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 2));

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
  });
}
