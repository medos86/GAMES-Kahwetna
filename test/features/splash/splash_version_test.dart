import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/app/app_identity.dart';
import 'package:kahwetne/features/splash/splash_screen.dart';

// La version de l'application est affichée en petit sur le splash (#1605).
void main() {
  testWidgets('le splash affiche la version actuelle', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          next: const SizedBox(),
          duration: const Duration(seconds: 5),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('splash_version')), findsOneWidget);
    expect(find.text('v$kAppVersion'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });
}
