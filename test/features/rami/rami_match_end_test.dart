import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/widgets/game_end_card.dart';

// Fin de partie Rami : rang au lieu de victoire / défaite, gifs rami_end.
void main() {
  setUp(() => appLanguage.value = AppLanguage.fr);
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test('le rang se lit en français', () {
    expect(Strings.ramiRank(1), 'Tu es 1er');
    expect(Strings.ramiRank(2), 'Tu es 2ème');
    expect(Strings.ramiRank(3), 'Tu es 3ème');
    expect(Strings.ramiRank(4), 'Tu es 4ème');
  });

  test('le rang se lit en anglais', () {
    appLanguage.value = AppLanguage.en;
    expect(Strings.ramiRank(1), 'You are 1st');
    expect(Strings.ramiRank(4), 'You are 4th');
  });

  test('les gifs Rami sont présents et portent le bon nom', () {
    expect(
      GameEndCard.assetFor('rami', true),
      'assets/images/rami_end/rami_win.webp',
    );
    expect(
      GameEndCard.assetFor('rami', false),
      'assets/images/rami_end/rami_lose.webp',
    );
    expect(File('assets/images/rami_end/rami_win.webp').existsSync(), isTrue);
    expect(File('assets/images/rami_end/rami_lose.webp').existsSync(), isTrue);
  });

  testWidgets('la carte affiche le rang et le gif heureux pour le 2ème',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 380,
            child: GameEndCard(
              won: true,
              title: Strings.ramiRank(2),
              score: '42',
              prefix: 'rami',
              onReplay: () {},
            ),
          ),
        ),
      ),
    ));
    expect(find.text('Tu es 2ème'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    final image =
        tester.widget<Image>(find.byKey(const ValueKey('game-end:gif')));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/rami_end/rami_win.webp',
    );
  });
}
