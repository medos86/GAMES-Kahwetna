import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/avatars/avatar_catalog.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/widgets/avatar_view.dart';
import 'package:kahwetne/widgets/game_scores_dialog.dart';
import 'package:kahwetne/widgets/trophy_badge.dart';

// Détail du panneau des scores (#1085) : manches, avatars, difficulté, descente depuis le haut.
void main() {
  setUp(() => appLanguage.value = AppLanguage.fr);

  Future<void> openPanel(WidgetTester tester, List<GameScoreRow> rows) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TrophyBadge(
                target: 11,
                onTap: () => showGameScores(
                  context,
                  target: 11,
                  rows: rows,
                  subtitle: const Text('Difficile'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TrophyBadge));
    // Pas de pumpAndSettle : le halo de la coupe boucle sans fin.
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('affiche les points de chaque manche et l\'avatar', (
    tester,
  ) async {
    await openPanel(tester, [
      GameScoreRow(
        label: 'Vous',
        value: 7,
        avatarId: defaultAvatar.id,
        rounds: const [3, 4],
      ),
      const GameScoreRow(label: 'Adversaire', value: 5, rounds: [5]),
    ]);

    expect(find.text('Manche 1'), findsNWidgets(2));
    expect(find.text('Manche 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('round-line-0')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('round-line-1')), findsOneWidget);
    expect(find.byType(AvatarView), findsOneWidget);
    expect(find.text('Difficile'), findsOneWidget);
  });

  testWidgets('chaque manche est une ligne : nom à gauche, points à droite (#1776)', (
    tester,
  ) async {
    await openPanel(tester, const [
      GameScoreRow(label: 'Vous', value: 7, rounds: [3, 4]),
    ]);

    final line = find.byKey(const ValueKey('round-line-1'));
    expect(line, findsOneWidget);
    expect(
      find.descendant(of: line, matching: find.text('Manche 2')),
      findsOneWidget,
    );
    expect(find.descendant(of: line, matching: find.text('4')), findsOneWidget);
  });

  testWidgets('sans manches, seul le total apparaît', (tester) async {
    await openPanel(tester, const [
      GameScoreRow(label: 'Vous', value: 2),
    ]);

    expect(find.textContaining('Manche'), findsNothing);
    expect(find.byType(AvatarView), findsNothing);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('le panneau descend du haut de l\'écran', (tester) async {
    await openPanel(tester, const [GameScoreRow(label: 'Vous', value: 1)]);

    final top = tester.getTopLeft(find.byType(Dialog)).dy;
    // En milieu de transition le panneau n'est pas encore entièrement visible :
    // il ne doit pas être centré verticalement.
    expect(top, lessThan(tester.getSize(find.byType(MaterialApp)).height / 2));
  });

  testWidgets('le panneau reprend le cadre et les arrondis du tapis (#1086)', (
    tester,
  ) async {
    await openPanel(tester, const [GameScoreRow(label: 'Vous', value: 1)]);

    final frame = tester.widget<Container>(
      find.byKey(const ValueKey('scores-felt')),
    );
    final decoration = frame.decoration! as BoxDecoration;
    expect(decoration.color, ComicPalette.tableWood);
    expect(decoration.borderRadius, BorderRadius.circular(22));

    final clip = tester.widget<ClipRRect>(
      find.descendant(
        of: find.byKey(const ValueKey('scores-felt')),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(clip.borderRadius, BorderRadius.circular(16));
  });
}
