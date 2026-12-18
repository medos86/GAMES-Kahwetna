import 'package:flutter/material.dart';

/// Luminance Rec.601 ramenée en niveaux de gris, puis assombrie (#1968).
/// Le facteur 0,55 donne une carte « dans l'ombre », pas seulement décolorée.
const double _dimFactor = 0.55;
const List<double> _greyscaleDimMatrix = <double>[
  0.2126 * _dimFactor, 0.7152 * _dimFactor, 0.0722 * _dimFactor, 0, 0, //
  0.2126 * _dimFactor, 0.7152 * _dimFactor, 0.0722 * _dimFactor, 0, 0, //
  0.2126 * _dimFactor, 0.7152 * _dimFactor, 0.0722 * _dimFactor, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Carte de la main : hors de mon tour elle est assombrie, posée à plat
/// (léger retrait d'échelle) et reste toujours opaque (#1872, #1968).
Widget chkobbaHandGrey({required bool canPlay, required Widget child}) {
  return Opacity(
    opacity: 1.0,
    child: canPlay
        ? child
        : Transform.scale(
            scale: 0.96,
            child: ColorFiltered(
              colorFilter: const ColorFilter.matrix(_greyscaleDimMatrix),
              child: child,
            ),
          ),
  );
}
