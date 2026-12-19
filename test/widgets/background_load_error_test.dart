import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/background_load_error.dart';

void main() {
  testWidgets('affiche la raison de l\'échec de chargement du fond', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BackgroundLoadError(error: 'asset manquant'),
      ),
    );

    expect(find.text('Fond introuvable : asset manquant'), findsOneWidget);
    final box = tester.widget<ColoredBox>(find.byType(ColoredBox).first);
    expect(box.color, const Color(0xFF2BB8EA));
  });
}
