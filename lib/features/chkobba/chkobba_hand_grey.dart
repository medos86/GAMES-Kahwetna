import 'package:flutter/material.dart';

/// Matrice niveaux de gris (luminance Rec.601).
const List<double> _greyscaleMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Carte de la main : grisée hors de mon tour, toujours opaque (#1872).
Widget chkobbaHandGrey({required bool canPlay, required Widget child}) {
  return Opacity(
    opacity: 1.0,
    child: canPlay
        ? child
        : ColorFiltered(
            colorFilter: const ColorFilter.matrix(_greyscaleMatrix),
            child: child,
          ),
  );
}
