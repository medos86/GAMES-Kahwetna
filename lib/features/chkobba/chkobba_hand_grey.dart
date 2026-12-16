import 'package:flutter/material.dart';

/// Matrice niveaux de gris (luminance Rec.601).
const List<double> _greyscaleMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Carte de la main hors de mon tour : grisée et opaque (#1872), jamais transparente.
Widget chkobbaHandGrey({required bool canPlay, required Widget child}) {
  if (canPlay) return child;
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix(_greyscaleMatrix),
    child: child,
  );
}
