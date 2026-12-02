import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/app_colors.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('le dashboard affiche un bouton retour visible et fonctionnel',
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

    final back = find.widgetWithIcon(IconButton, Icons.arrow_back);
    expect(back, findsOneWidget);
    expect(tester.widget<IconButton>(back).color, AppColors.foreground);
    expect(tester.widget<IconButton>(back).tooltip, 'Retour');

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, AppColors.background);

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('ouvrir'), findsOneWidget);
  });
}
