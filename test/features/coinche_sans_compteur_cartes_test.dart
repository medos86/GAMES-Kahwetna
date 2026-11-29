import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #1145 : plus de compteur « ×N » de cartes à côté des joueurs.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Coinche : aucun compteur de cartes par joueur', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CoincheScreen(
          difficulty: Difficulty.facile,
          targetScore: 1000,
        ),
      ),
    );
    await tester.pump();
    for (final n in [1, 2, 3, 4, 5, 6, 7, 8]) {
      expect(find.text('×$n'), findsNothing);
    }
  });
}
