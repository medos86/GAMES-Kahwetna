import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:kahwetne/widgets/game_end_card.dart';

// Issue #1729 : écran de fin commun (gros score, gif, Rejouer / Quitter).
Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 380, child: child))),
    );

String _gifAsset(WidgetTester tester) {
  final finder = find.byKey(const ValueKey('game-end:gif'));
  final image = tester.widget<Image>(finder);
  return (image.image as AssetImage).assetName;
}

// Écran de téléphone : la carte de fin doit tenir dans la zone de test pour que
// les boutons soient cliquables (sinon le tap tombe hors écran).
void _phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  testWidgets('affiche le score en grand et le gif gagné', (tester) async {
    await tester.pumpWidget(_host(GameEndCard(
      won: true,
      score: '11 – 7',
      prefix: 'chkobba',
      onReplay: () {},
    )));
    expect(find.text('11 – 7'), findsOneWidget);
    expect(_gifAsset(tester), 'assets/images/chkobba_end/chkobba_win.webp');
  });

  testWidgets('gif perdu selon l\'issue', (tester) async {
    await tester.pumpWidget(_host(GameEndCard(
      won: false,
      score: '4 – 11',
      prefix: 'belote',
      onReplay: () {},
    )));
    expect(_gifAsset(tester), 'assets/images/belote_end/belote_lose.webp');
  });

  testWidgets(
    'exactement deux boutons ; Rejouer déclenche onReplay',
    (tester) async {
      _phoneView(tester);
      var replayed = 0;
      await tester.pumpWidget(_host(GameEndCard(
        won: true,
        score: '1 – 0',
        prefix: 'domino',
        onReplay: () => replayed++,
      )));
      expect(find.byType(ComicButton), findsNWidgets(2));
      await tester.tap(find.byType(ComicButton).first);
      expect(replayed, 1);
    },
  );

  testWidgets('Quitter sort sans seconde confirmation', (tester) async {
    _phoneView(tester);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(ctx).push(MaterialPageRoute(
              builder: (_) => Scaffold(
                body: GameEndCard(
                  won: false,
                  score: '0 – 11',
                  prefix: 'chkobba',
                  onReplay: () {},
                ),
              ),
            )),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byType(ComicButton).last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameEndCard), findsNothing);
    expect(find.text('ouvrir'), findsOneWidget);
  });

  test('chaque jeu a ses deux images de fin présentes', () {
    for (final prefix in ['chkobba', 'belote', 'domino']) {
      for (final won in [true, false]) {
        final path = GameEndCard.assetFor(prefix, won);
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });
}
