// Titre du menu : pastille tagline retirée, couleurs animées (#1383).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/app/app_identity.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';

void main() {
  test('la couleur du titre démarre en jaune et revient au départ', () {
    expect(MenuTitleBlock.colorAt(0), ComicPalette.yellow);
    expect(MenuTitleBlock.colorAt(1), MenuTitleBlock.colorAt(0));
  });

  test('la couleur du titre change pendant le cycle', () {
    expect(MenuTitleBlock.colorAt(0.1), isNot(ComicPalette.yellow));
    expect(MenuTitleBlock.colorAt(0.1), isNot(MenuTitleBlock.colorAt(0.5)));
  });

  testWidgets('le titre s\'affiche sans la pastille tagline', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuTitleBlock(vw: 400, sm: false),
        ),
      ),
    );
    expect(find.text(Strings.menuTagline), findsNothing);
    // Contour et remplissage : le nom apparaît deux fois.
    expect(find.text(kAppName), findsNWidgets(2));

    // Libère le contrôleur d'animation.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('le titre ne se balance plus (#2184)', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuTitleBlock(vw: 400, sm: false),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.descendant(
        of: find.byType(MenuTitleBlock),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );

    // Libère le contrôleur d'animation.
    await tester.pumpWidget(const SizedBox());
  });
}
