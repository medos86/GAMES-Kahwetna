import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/stats/stats_palette.dart';

const _background = Color(0xFF10234B);

void main() {
  test('chaque couleur daltonien tient 3:1 sur le fond sombre', () {
    for (final c in okabeItoSeries) {
      expect(contrastRatio(c, _background), greaterThanOrEqualTo(3.0),
          reason: '$c');
    }
  });

  test('la palette daltonien a des couleurs distinctes', () {
    expect(okabeItoSeries.toSet().length, okabeItoSeries.length);
  });

  test('seriesColor cycle sur la palette choisie', () {
    expect(seriesColor(0, colorblind: true), okabeItoSeries.first);
    expect(seriesColor(okabeItoSeries.length, colorblind: true),
        okabeItoSeries.first);
    expect(seriesColor(0), defaultSeries.first);
  });

  test('chaque série a un symbole distinct', () {
    final symbols = [
      for (var i = 0; i < seriesSymbols.length; i++) seriesSymbol(i),
    ];
    expect(symbols.toSet().length, seriesSymbols.length);
  });

  test('contrastRatio : noir sur blanc vaut 21', () {
    expect(
      contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 0.01),
    );
  });
}
