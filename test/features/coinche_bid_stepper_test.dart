// #1522 : raccourcis + stepper à la place de la grille d'annonces.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('le stepper parcourt les valeurs de 10 en 10', () {
    final c = CoincheController(
      target: 1000,
      difficulty: Difficulty.moyen,
      random: () => 0.5,
    );
    expect(c.quickBidValues, [90, 100, 110, 120]);
    expect(c.steppedValue(-1), isNull);
    c.stepChoiceValue(1);
    expect(c.choiceValue, 90);
    expect(c.steppedValue(-1), isNull);
    c.stepChoiceValue(1);
    expect(c.choiceValue, 100);
    c.stepChoiceValue(-1);
    expect(c.choiceValue, 90);
    c.setChoiceValue(c.bidValues.last);
    expect(c.steppedValue(1), isNull);
    c.dispose();
  });

  testWidgets('panneau : raccourci, +, − et valeur affichée', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CoincheScreen(difficulty: Difficulty.facile, targetScore: 1000),
      ),
    );
    // Fin de la distribution : le panneau d'annonce apparaît.
    // Pas de pumpAndSettle : l'avatar actif « respire » sans fin.
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    String shown() =>
        tester.widget<Text>(find.byKey(const Key('coincheBidValue'))).data!;
    Future<void> tap(String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pump();
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
    }

    expect(find.byType(GridView), findsNothing);
    expect(shown(), '—');
    await tap('coincheBidQuick-110');
    expect(shown(), '110');
    await tap('coincheBidPlus');
    expect(shown(), '120');
    await tap('coincheBidMinus');
    expect(shown(), '110');

    // Démontage : coupe les minuteurs et l'animation de l'écran.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
