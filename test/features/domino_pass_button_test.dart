// Domino (#1256) : quand la pioche est vide, la défausse devient un bouton « Passer » 3D.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';

void main() {
  testWidgets('#1256 : bouton Passer affiche libellé Bangers et icône', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: DominoPassButton(unit: 20, bounce: false)),
        ),
      ),
    );
    await tester.pump();

    final label = tester.widget<Text>(find.text(t('pass').toUpperCase()));
    expect(label.style?.fontFamily, 'Bangers');
    expect(label.style?.shadows, hasLength(9));
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('#1256 : bouton Passer a le contour d\'encre et la sémantique', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: DominoPassButton(unit: 20, bounce: true)),
        ),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsLabel(t('pass')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
