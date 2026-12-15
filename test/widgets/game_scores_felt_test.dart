import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/theme/scoba_palette.dart';
import 'package:kahwetne/widgets/game_scores_dialog.dart';
import 'package:kahwetne/widgets/trophy_badge.dart';

const _green = BoxDecoration(color: Color(0xFF0E6B3A));

// Le fond du panneau reprend le tapis du jeu (#1698).
Future<void> _openPanel(
  WidgetTester tester,
  BoxDecoration? felt, {
  Color textColor = Colors.white,
}) async {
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
                feltDecoration: felt,
                textColor: textColor,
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

  testWidgets('le fond du panneau reprend le tapis du jeu', (tester) async {
    await _openPanel(tester, _green);

    expect(
      find.byWidgetPredicate(
        (w) => w is DecoratedBox && w.decoration == _green,
      ),
      findsOneWidget,
    );
  });

  testWidgets('sans tapis précisé, le panneau garde le tapis bleu', (
    tester,
  ) async {
    await _openPanel(tester, null);

    final bleu = ScobaPalette.tapisPremiumDecoration;
    expect(
      find.byWidgetPredicate((w) => w is DecoratedBox && w.decoration == bleu),
      findsOneWidget,
    );
  });

  testWidgets('le plateau crème de Ludo : texte sombre lisible (#1778)', (
    tester,
  ) async {
    const cream = BoxDecoration(color: Color(0xFFFFF8E7));
    await _openPanel(tester, cream, textColor: const Color(0xFF15111A));

    expect(
      find.byWidgetPredicate(
        (w) => w is DecoratedBox && w.decoration == cream,
      ),
      findsOneWidget,
    );
    final title = tester.widget<Text>(find.textContaining('· 21'));
    expect(title.style?.color, const Color(0xFF15111A));
  });
}
