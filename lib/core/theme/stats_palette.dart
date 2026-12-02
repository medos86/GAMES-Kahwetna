import 'package:flutter/material.dart';

/// Palette accessible au daltonisme (Okabe-Ito) (#1246).
/// Seules les couleurs qui tiennent 3:1 sur le fond sombre du tapis sont gardées.

/// Fond sombre des graphiques du dashboard.
const statsDarkBackground = Color(0xFF10234B);
const okabeItoSeries = <Color>[
  Color(0xFFE69F00),
  Color(0xFF56B4E9),
  Color(0xFF009E73),
  Color(0xFFF0E442),
  Color(0xFFD55E00),
  Color(0xFFCC79A7),
];

/// Palette par défaut, alignée sur le thème de l'application.
const defaultSeries = <Color>[
  Color(0xFFFFD858),
  Color(0xFF2CC4BE),
  Color(0xFFFF8A65),
  Color(0xFFB39DDB),
];

/// Symboles affichés avec le libellé : une forme par série, en plus de la couleur.
const seriesSymbols = ['●', '■', '▲', '◆', '★', '✚'];

/// Couleur de la série [index], cyclique.
Color seriesColor(int index, {bool colorblind = false}) {
  final palette = colorblind ? okabeItoSeries : defaultSeries;
  return palette[index % palette.length];
}

/// Symbole de la série [index], cyclique.
String seriesSymbol(int index) => seriesSymbols[index % seriesSymbols.length];

/// Rapport de contraste WCAG entre deux couleurs (1 à 21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
