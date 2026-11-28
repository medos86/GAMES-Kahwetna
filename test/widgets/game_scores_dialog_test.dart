import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/widgets/game_scores_dialog.dart';
import 'package:kahwetne/widgets/trophy_badge.dart';

// Coupe en haut du jeu : un tap ouvre le panneau des scores (#1084).
void main() {
  setUp(() => appLanguage.value = AppLanguage.fr);

  testWidgets(
    'la coupe ouvre le panneau avec les totaux de chaque joueur (#1084)',
    (tester) async {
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
                    rows: const [
                      GameScoreRow(label: 'Vous', value: 12),
                      GameScoreRow(label: 'Adversaire', value: 9),
                    ],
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

      expect(find.text('Vous'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Adversaire'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
    },
  );
}
