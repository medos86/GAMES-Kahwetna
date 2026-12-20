import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2096 : la bande du bas (pseudo, « TA MAIN », pill d'atout, pill de statut,
/// pill 80 ♦ du coin) est retirée ; seul l'avatar sud reste.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Coinche : pas de bande « TA MAIN » ni pill de statut',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CoincheScreen(
            difficulty: Difficulty.facile,
            targetScore: 1000,
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('TA MAIN'), findsNothing);
      expect(find.textContaining('Atout :'), findsNothing);
      expect(find.text('À toi de jouer'), findsNothing);
    },
  );
}
