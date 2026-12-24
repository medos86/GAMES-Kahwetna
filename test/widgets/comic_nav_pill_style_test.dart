import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/widgets/comic/comic_back_leading.dart';
import 'package:kahwetne/widgets/comic/comic_nav_pill.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';

// Style du retour BD : contour épais et ombre franche, comme le modèle.
void main() {
  testWidgets('la pastille a un contour épais et une ombre nette',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ComicNavPill(label: 'Retour')),
      ),
    );
    final panel = tester.widget<ComicPanel>(find.byType(ComicPanel));
    expect(panel.outlineWidth, ComicNavPill.outlineWidth);
    expect(panel.outlineWidth, greaterThanOrEqualTo(4));
    expect(panel.shadowOffset, ComicNavPill.shadowOffset);
    expect(panel.shadowOffset, const Offset(3, 3));
    expect(panel.shadowOffset.dx, 3);
  });

  testWidgets('même ombre que les autres boutons BD (ComicPill)',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ComicNavPill(label: 'Retour')),
      ),
    );
    final panel = tester.widget<ComicPanel>(find.byType(ComicPanel));
    expect(panel.shadowOffset, const Offset(3, 3));
  });

  testWidgets('le retour tient dans un AppBar de 170 px', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            leading: const ComicBackLeading(),
            leadingWidth: 170,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(Strings.menuBack), findsOneWidget);
  });

  testWidgets("l'ombre ne s'étire pas sur toute la largeur de l'AppBar",
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            leading: const ComicBackLeading(),
            leadingWidth: 170,
          ),
        ),
      ),
    );
    // Bug : le Stack prenait la largeur forcée (170 px). Corrigé : taille du contenu.
    final width = tester.getSize(find.byType(ComicPanel)).width;
    expect(width, lessThan(170));
  });
}
