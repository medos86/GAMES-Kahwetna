import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_parts/chkobba_manual_bar.dart';
import 'package:material_ui/material_ui.dart';

Widget _bar({
  String? feedback,
  bool cardChosen = true,
  int sum = 0,
  int pickCount = 0,
  bool flash = false,
  VoidCallback? onValidate,
}) =>
    MaterialApp(
      home: Scaffold(
        body: ChkobbaManualBar(
          feedback: feedback,
          cardChosen: cardChosen,
          sum: sum,
          pickCount: pickCount,
          flash: flash,
          onValidate: onValidate ?? () {},
        ),
      ),
    );

void main() {
  testWidgets('sans carte choisie : invite à choisir, bouton désactivé', (
    tester,
  ) async {
    await tester.pumpWidget(_bar(cardChosen: false));
    expect(find.text('Choisis une carte de ta main'), findsOneWidget);
    final button = tester.widget<TextButton>(
      find.byKey(const ValueKey('chkobba-manual-validate')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('carte choisie sans prise : Jeter', (tester) async {
    await tester.pumpWidget(_bar());
    expect(find.text('Jeter'), findsOneWidget);
    expect(
      find.text('Touche des cartes du tapis, ou jette la carte'),
      findsOneWidget,
    );
  });

  testWidgets('prise sélectionnée : somme affichée, Prendre déclenche', (
    tester,
  ) async {
    var validated = 0;
    await tester.pumpWidget(
      _bar(sum: 7, pickCount: 2, onValidate: () => validated++),
    );
    expect(find.text('Somme 7'), findsOneWidget);
    await tester.tap(find.text('Prendre'));
    expect(validated, 1);
  });

  testWidgets('prise ratée : le message s\'affiche', (tester) async {
    await tester.pumpWidget(
      _bar(feedback: 'Prise ratée : carte capturée par l\'adversaire'),
    );
    expect(
      find.text('Prise ratée : carte capturée par l\'adversaire'),
      findsOneWidget,
    );
  });
}
