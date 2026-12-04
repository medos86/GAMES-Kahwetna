// Animation de l'écran d'ouverture : table qui zoome, titre qui rebondit (#1382).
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
  testWidgets('la table zoome pendant l\'ouverture', (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 2));

    // Au démarrage, la table n'est pas encore zoomée.
    expect(find.byWidgetPredicate(_isZoomed), findsNothing);

    // À mi-parcours, elle est zoomée.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byWidgetPredicate(_isZoomed), findsOneWidget);

    // Termine l'écran proprement (annule le minuteur).
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('le titre apparaît en fondu puis reste visible', (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 3));

    // Dès le départ, le titre est transparent.
    final start = tester.widget<FadeTransition>(
      find.byType(FadeTransition).first,
    );
    expect(start.opacity.value, lessThan(1.0));

    // Une fois l'entrée terminée, il est pleinement visible.
    await tester.pump(const Duration(milliseconds: 1200));
    final end = tester.widget<FadeTransition>(
      find.byType(FadeTransition).first,
    );
    expect(end.opacity.value, 1.0);

    await tester.pump(const Duration(seconds: 3));
  });
}
