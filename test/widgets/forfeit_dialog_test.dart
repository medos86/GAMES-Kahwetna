// Annonce de fin de partie en ligne par forfait.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/forfeit_dialog.dart';

Future<void> _open(WidgetTester tester, {required bool won}) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => showForfeitDialog(context, won: won),
        child: const Text('ouvrir'),
      ),
    ),
  ));
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le joueur resté apprend que l autre est parti', (tester) async {
    await _open(tester, won: true);

    expect(find.textContaining('a quitté la partie'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('forfeit-dialog')), findsNothing);
  });

  testWidgets('le joueur déconnecté apprend qu il a perdu', (tester) async {
    await _open(tester, won: false);

    expect(find.textContaining('partie perdue'), findsOneWidget);
  });
}
