// Issue #1929 : l'écran de fin du Ludo reprend le style commun (GameEndCard),
// avec ses gifs gagné / perdu à fond transparent.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/game_end_card.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 380, child: child))),
    );

String _gifAsset(WidgetTester tester) {
  final finder = find.byKey(const ValueKey('game-end:gif'));
  final image = tester.widget<Image>(finder);
  return (image.image as AssetImage).assetName;
}

/// Lit l'en-tête WebP : [VP8X] à l'octet 12, drapeaux à l'octet 20.
/// Bit 0x02 = animation, bit 0x10 = canal alpha.
({bool animated, bool alpha}) _webpFlags(String path) {
  final bytes = File(path).readAsBytesSync();
  expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
  expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
  expect(String.fromCharCodes(bytes.sublist(12, 16)), 'VP8X');
  final flags = bytes[20];
  return (animated: flags & 0x02 != 0, alpha: flags & 0x10 != 0);
}

void main() {
  for (final name in ['ludo_win', 'ludo_lose']) {
    test('$name.webp est animé et à fond transparent', () {
      final flags = _webpFlags('assets/images/ludo_end/$name.webp');
      expect(flags.animated, isTrue);
      expect(flags.alpha, isTrue);
    });
  }

  testWidgets('le Ludo utilise le gif gagné ou perdu de son dossier',
      (tester) async {
    await tester.pumpWidget(_host(GameEndCard(
      won: true,
      score: '1er',
      prefix: 'ludo',
      onReplay: () {},
    )));
    expect(_gifAsset(tester), 'assets/images/ludo_end/ludo_win.webp');

    await tester.pumpWidget(_host(GameEndCard(
      won: false,
      score: '4e',
      prefix: 'ludo',
      onReplay: () {},
    )));
    expect(_gifAsset(tester), 'assets/images/ludo_end/ludo_lose.webp');
  });

  testWidgets('le score Ludo est affiché en grand', (tester) async {
    await tester.pumpWidget(_host(GameEndCard(
      won: false,
      score: '2e',
      prefix: 'ludo',
      subtitle: '1er Rouge · 2e Bleu',
      onReplay: () {},
    )));
    expect(find.text('2e'), findsOneWidget);
    expect(find.text('1er Rouge · 2e Bleu'), findsOneWidget);
  });
}
