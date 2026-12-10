import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/stats/game_stats_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('chaque route de jeu a un identifiant de stats', () {
    expect(statsGameIdFor('/game'), 'chkobba');
    expect(statsGameIdFor('/domino'), 'domino');
    expect(statsGameIdFor('/coinche'), 'coinche');
    expect(statsGameIdFor('/ludo'), 'ludo');
    expect(statsGameIdFor('/rami'), 'rami');
    expect(statsGameIdFor('/inconnu'), isNull);
  });

  testWidgets('openGameStats ouvre le dashboard du jeu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => openGameStats(
            context,
            game: 'rami',
            title: 'Rami',
          ),
          child: const Text('ouvrir'),
        ),
      ),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Résumé'), findsOneWidget);
    expect(find.text('Rami'), findsOneWidget);
  });
}
