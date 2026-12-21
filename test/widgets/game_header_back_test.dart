import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/widgets/comic/comic_nav_pill.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';
import 'package:kahwetne/widgets/game_header.dart';

// Bouton Menu des jeux : pastille BD jaune, contour d'encre (style Paramètres).
void main() {
  testWidgets(
    'le bouton Menu des jeux est une pastille BD jaune à contour d\'encre',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GameHeader(onMenu: () {})),
        ),
      );
      final finder = find.descendant(
        of: find.byType(GameHeader),
        matching: find.byType(ComicPanel),
      );
      final panel = tester.widget<ComicPanel>(finder.first);
      expect(panel.color, ComicPalette.yellow);
      expect(panel.outlineColor, ComicPalette.ink);
    },
  );

  testWidgets('ComicNavPill affiche le libellé en encre sur fond jaune', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ComicNavPill(label: 'Retour')),
      ),
    );
    final panel = tester.widget<ComicPanel>(find.byType(ComicPanel));
    expect(panel.color, ComicNavPill.fill);
    expect(panel.outlineColor, ComicNavPill.outline);
    expect(find.text('Retour'), findsOneWidget);
  });
}
