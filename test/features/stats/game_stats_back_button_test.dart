import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('le dashboard affiche un bouton retour BD fonctionnel',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const GameStatsScreen(
                game: 'rami',
                title: 'Rami',
              ),
            ),
          ),
          child: const Text('ouvrir'),
        ),
      ),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    final back = find.text('Retour');
    expect(back, findsOneWidget);
    expect(find.bySemanticsLabel('Retour'), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, ComicPalette.paper);

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('ouvrir'), findsOneWidget);
  });
}
