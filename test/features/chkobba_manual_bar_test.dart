import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_parts/chkobba_manual_bar.dart';
import 'package:material_ui/material_ui.dart';

Widget _bar({
  String? feedback,
  bool cardChosen = true,
  int sum = 0,
  int pickCount = 0,
  bool flash = false,
}) =>
    MaterialApp(
      home: Scaffold(
        body: ChkobbaManualBar(
          feedback: feedback,
          cardChosen: cardChosen,
          sum: sum,
          pickCount: pickCount,
          flash: flash,
        ),
      ),
    );

void main() {
  testWidgets('sans carte choisie : invite à choisir', (tester) async {
    await tester.pumpWidget(_bar(cardChosen: false));
    expect(find.text('Choisis une carte de ta main'), findsOneWidget);
  });

  testWidgets('aucun bouton Prendre ou Jeter (#1180)', (tester) async {
    await tester.pumpWidget(_bar(sum: 7, pickCount: 2));
    expect(find.byType(TextButton), findsNothing);
    expect(find.text('Prendre'), findsNothing);
    expect(find.text('Jeter'), findsNothing);
  });

  testWidgets('prise en cours : somme affichée', (tester) async {
    await tester.pumpWidget(_bar(sum: 3, pickCount: 1));
    expect(find.text('Somme 3'), findsOneWidget);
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
