import 'package:flutter/material.dart';

import 'comic_palette.dart';

/// Palette du dashboard Stats, en style cartoon (#1312).
/// Chaque jeu garde sa couleur d'accent, reprise de sa propre identité visuelle.

/// Couleur d'accent du dashboard d'un jeu (identifiant du stockage, ex. « rami »).
Color statsAccentFor(String game) => switch (game) {
      'chkobba' => ComicPalette.gold,
      'rami' => ComicPalette.seatGreen,
      'coinche' => ComicPalette.red,
      'domino' => ComicPalette.tunisBlue,
      'ludo' => ComicPalette.yellow,
      _ => ComicPalette.gold,
    };

/// Couleurs des séries de graphique : l'accent du jeu d'abord, puis la palette BD.
List<Color> statsSeriesPalette(Color accent) => [
      accent,
      ComicPalette.tunisBlue,
      ComicPalette.red,
      ComicPalette.seatGreen,
      ComicPalette.yellow,
    ];

/// Symboles affichés avec le libellé : une forme par série, en plus de la couleur.
const seriesSymbols = ['●', '■', '▲', '◆', '★', '✚'];

/// Couleur de la série [index], cyclique.
Color seriesColor(int index, {required Color accent}) {
  final palette = statsSeriesPalette(accent);
  return palette[index % palette.length];
}

/// Symbole de la série [index], cyclique.
String seriesSymbol(int index) => seriesSymbols[index % seriesSymbols.length];
