// Carrousel 3D des jeux : flèches, glisser, sélection et teinte d'ambiance.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/main_menu/game_carousel.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  required void Function(GameEntry) onSelect,
  required void Function(GameEntry) onChanged,
  GameEntry? initialGame,
}) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 600,
          child: GameCarousel(
            onSelect: onSelect,
            onChanged: onChanged,
            initialGame: initialGame,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'le carrousel occupe toute la largeur : les cartes voisines ne sont '
      'plus coupées par les flèches (#1946)', (tester) async {
    await _pump(
      tester,
      onSelect: (_) {},
      onChanged: (_) {},
    );

    final pageSize = tester.getSize(find.byType(PageView));
    expect(pageSize.width, 400);
  });

  test('carouselIndexOf boucle sur la liste des jeux', () {
    final n = gameEntries.length;
    expect(carouselIndexOf(0), 0);
    expect(carouselIndexOf(n), 0);
    expect(carouselIndexOf(n + 2), 2);
  });

  testWidgets('la flèche droite passe au jeu suivant et prévient le parent',
      (tester) async {
    final changed = <String>[];
    await _pump(
      tester,
      onSelect: (_) {},
      onChanged: (g) => changed.add(g.name),
    );

    await tester.tap(find.bySemanticsLabel('Jeu suivant'));
    await tester.pumpAndSettle();

    expect(changed, [gameEntries[1].name]);
    expect(find.text(gameEntries[1].name), findsOneWidget);
  });

  testWidgets('la flèche gauche revient au jeu précédent', (tester) async {
    final changed = <String>[];
    await _pump(
      tester,
      onSelect: (_) {},
      onChanged: (g) => changed.add(g.name),
    );

    await tester.tap(find.bySemanticsLabel('Jeu précédent'));
    await tester.pumpAndSettle();

    expect(changed, [gameEntries.last.name]);
  });

  testWidgets('glisser le carrousel change de jeu', (tester) async {
    final changed = <String>[];
    await _pump(
      tester,
      onSelect: (_) {},
      onChanged: (g) => changed.add(g.name),
    );

    await tester.drag(find.byType(PageView), const Offset(-200, 0));
    await tester.pumpAndSettle();

    expect(changed, [gameEntries[1].name]);
  });

  testWidgets('toucher le jeu affiché le sélectionne', (tester) async {
    GameEntry? selected;
    await _pump(
      tester,
      onSelect: (g) => selected = g,
      onChanged: (_) {},
    );

    await tester.tap(find.text(gameEntries.first.name));
    await tester.pumpAndSettle();

    expect(selected?.name, gameEntries.first.name);
  });

  testWidgets('la teinte d\'ambiance prend la couleur du jeu', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            MoodTint(color: gameEntries.first.gradientFrom),
          ],
        ),
      ),
    );
    expect(find.byType(MoodTint), findsOneWidget);
  });

  testWidgets(
    'le carrousel reprend le dernier jeu ouvert (#946)',
    (tester) async {
      final last = gameEntries[2];
      await _pump(
        tester,
        onSelect: (_) {},
        onChanged: (_) {},
        initialGame: last,
      );

      expect(find.text(last.name), findsOneWidget);
    },
  );
}
