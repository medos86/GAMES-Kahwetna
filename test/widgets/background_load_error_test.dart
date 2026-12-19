import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/background_load_error.dart';

void main() {
  testWidgets('affiche la raison du fond manquant', (tester) async {
    const fallback = BackgroundLoadError(error: 'asset manquant');
    await tester.pumpWidget(const MaterialApp(home: fallback));

    expect(find.text('Fond introuvable : asset manquant'), findsOneWidget);
    final colored = find.descendant(
      of: find.byType(BackgroundLoadError),
      matching: find.byType(ColoredBox),
    );
    final box = tester.widget<ColoredBox>(colored);
    expect(box.color, const Color(0xFF2BB8EA));
  });
}
