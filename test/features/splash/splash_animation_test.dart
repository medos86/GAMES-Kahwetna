// Écran d'ouverture : fond fixe, rebond du titre, passage automatique (#1453).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/splash/splash_scene.dart';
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
    final zoomedTable = find.descendant(
      of: find.byType(SplashTableScene),
      matching: find.byWidgetPredicate(_isZoomed),
    );

    expect(zoomedTable, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(zoomedTable, findsNothing);

    // Termine l'écran proprement (annule le minuteur).
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('le titre rebondit une seule fois puis reste fixe',
      (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 3));

    expect(find.byKey(const ValueKey('splash_pop')), findsOneWidget);
    expect(find.text('Igua Fans'), findsWidgets);
    expect(find.text(Strings.splashSubtitle), findsWidgets);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('aucun rebond si les animations sont désactivées',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: SplashScreen(next: SizedBox()),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('splash_pop')), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('dure 1,5 s par défaut', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashScreen(next: SizedBox())),
    );

    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('passe automatiquement au widget suivant après la durée',
      (tester) async {
    await _pumpSplash(tester, const Duration(seconds: 2));

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
  });
}
