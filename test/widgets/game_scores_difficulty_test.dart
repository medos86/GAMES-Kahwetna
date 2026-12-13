import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/widgets/difficulty_chip.dart';
import 'package:kahwetne/widgets/game_scores_dialog.dart';
import 'package:kahwetne/widgets/trophy_badge.dart';

// Le panneau des scores affiche le niveau de difficulté (#1697).
Future<void> _openPanel(WidgetTester tester, Difficulty? difficulty) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TrophyBadge(
              target: 21,
              onTap: () => showGameScores(
                context,
                target: 21,
                difficulty: difficulty,
                rows: const [GameScoreRow(label: 'Vous', value: 3)],
              ),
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

void main() {
  setUp(() => appLanguage.value = AppLanguage.fr);

  testWidgets('le panneau affiche la difficulté quand elle est fournie', (
    tester,
  ) async {
    await _openPanel(tester, Difficulty.difficile);

    expect(find.byType(DifficultyChip), findsOneWidget);
  });

  testWidgets('pas de pastille de difficulté sans niveau (jeu en ligne)', (
    tester,
  ) async {
    await _openPanel(tester, null);

    expect(find.byType(DifficultyChip), findsNothing);
  });
}
