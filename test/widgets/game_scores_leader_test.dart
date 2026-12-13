import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/widgets/game_scores_dialog.dart';
import 'package:kahwetne/widgets/trophy_badge.dart';

// Le joueur en tête passe en or ; égalité en tête = aucun en or (#1700).
Future<void> _openPanel(WidgetTester tester, List<GameScoreRow> rows) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TrophyBadge(
              target: 21,
              onTap: () => showGameScores(context, target: 21, rows: rows),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.byType(TrophyBadge));
  // Pas de pumpAndSettle : le halo de la coupe boucle sans fin.
  await tester.pump(const Duration(milliseconds: 400));
}

Finder _goldChips() => find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color == ComicPalette.gold,
    );

void main() {
  setUp(() => appLanguage.value = AppLanguage.fr);

  testWidgets('seul le joueur en tête est en or', (tester) async {
    await _openPanel(tester, const [
      GameScoreRow(label: 'Vous', value: 12),
      GameScoreRow(label: 'Adversaire', value: 9),
    ]);

    expect(_goldChips(), findsOneWidget);
  });

  testWidgets('égalité en tête : aucune puce en or', (tester) async {
    await _openPanel(tester, const [
      GameScoreRow(label: 'Vous', value: 9),
      GameScoreRow(label: 'Adversaire', value: 9),
    ]);

    expect(_goldChips(), findsNothing);
  });
}
