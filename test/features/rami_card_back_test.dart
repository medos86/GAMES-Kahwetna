import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/game/rami.dart';

/// Issue #372 : chaque jeu de 52 cartes a son dos (bleu pour le jeu 0, rouge pour le jeu 1).
void main() {
  const blue = RamiCard(id: 'epees-7-0', suit: Suit.epees, rank: 7);
  const red = RamiCard(id: 'epees-7-1', suit: Suit.epees, rank: 7);
  const joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

  test('le jeu 0 a le dos bleu, le jeu 1 le dos rouge', () {
    expect(ramiBackAssetOf(blue), ramiCardBackBlueAsset);
    expect(ramiBackAssetOf(red), ramiCardBackAsset);
  });

  test('un joker ou une carte absente garde le dos rouge', () {
    expect(ramiBackAssetOf(joker), ramiCardBackAsset);
    expect(ramiBackAssetOf(null), ramiCardBackAsset);
  });

  test('la pioche affiche le dos de la carte du dessus (#1516)', () {
    // La carte du dessus est la dernière de la liste (stock.last).
    expect(ramiStockBackAsset([red, blue]), ramiCardBackBlueAsset);
    expect(ramiStockBackAsset([blue, red]), ramiCardBackAsset);
    expect(ramiStockBackAsset([blue]), ramiCardBackBlueAsset);
    expect(ramiStockBackAsset(const []), ramiCardBackAsset);
  });

  test('la distribution mélange les dos bleus et rouges des adversaires (#1553)', () {
    final state = newMatch();
    final backs = {
      for (var seat = 1; seat < state.hands.length; seat++)
        for (final card in state.hands[seat]) ramiDealBackAsset(card),
    };
    expect(backs, {ramiCardBackAsset, ramiCardBackBlueAsset});
  });

  test('les deux dos existent dans les assets', () {
    expect(File(ramiCardBackBlueAsset).existsSync(), isTrue);
    expect(File(ramiCardBackAsset).existsSync(), isTrue);
  });

  test('les dos bleu et rouge sont au format 1500x2100', () async {
    for (final path in [ramiCardBackBlueAsset, ramiCardBackAsset]) {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 1500, reason: path);
      expect(frame.image.height, 2100, reason: path);
      frame.image.dispose();
    }
  });
}
