import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/core/theme/stats_palette.dart';

void main() {
  test('chaque jeu a sa couleur d\'accent et Chkobba reprend le jaune BD', () {
    expect(statsAccentFor('chkobba'), ComicPalette.gold);
    expect(statsAccentFor('rami'), ComicPalette.seatGreen);
    expect(statsAccentFor('coinche'), ComicPalette.red);
    expect(statsAccentFor('domino'), ComicPalette.tunisBlue);
    expect(statsAccentFor('ludo'), ComicPalette.yellow);
    expect(statsAccentFor('inconnu'), ComicPalette.gold);
  });

  test('seriesColor part de l\'accent puis cycle sur la palette BD', () {
    const accent = ComicPalette.red;
    expect(seriesColor(0, accent: accent), accent);
    expect(seriesColor(statsSeriesPalette(accent).length, accent: accent),
        accent);
  });

  test('chaque série a un symbole distinct', () {
    final symbols = [
      for (var i = 0; i < seriesSymbols.length; i++) seriesSymbol(i),
    ];
    expect(symbols.toSet().length, seriesSymbols.length);
  });

  test('contrastRatio : noir sur blanc vaut 21', () {
    expect(
      contrastRatio(Colors.black, Colors.white),
      closeTo(21, 0.01),
    );
  });
}
