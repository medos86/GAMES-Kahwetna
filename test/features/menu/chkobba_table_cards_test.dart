// Choix de la table Chkobba : cartes Solo et En ligne (#1636).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/online/chkobba_table_cards.dart';

Widget _app() {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChkobbaTableCards(
          openOnline: (_) => const Text('ecran-en-ligne'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('deux cartes : Solo (active) et En ligne', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.byKey(const ValueKey('table-card-solo')), findsOneWidget);
    expect(find.byKey(const ValueKey('table-card-online')), findsOneWidget);
    expect(find.text('Solo'), findsOneWidget);
    expect(find.text('En ligne'), findsOneWidget);
  });

  testWidgets('la carte En ligne ouvre l\'écran en ligne', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.byKey(const ValueKey('table-card-online')));
    await tester.pumpAndSettle();

    expect(find.text('ecran-en-ligne'), findsOneWidget);
  });

  testWidgets('la carte Solo ne navigue pas', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.byKey(const ValueKey('table-card-solo')));
    await tester.pumpAndSettle();

    expect(find.text('ecran-en-ligne'), findsNothing);
    expect(find.byKey(const ValueKey('table-card-solo')), findsOneWidget);
  });
}
