import 'package:flutter/material.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../core/theme/stats_palette.dart';

/// Une barre comparative : libellé, proportion entre 0 et 1, et valeur affichée.
class WinBarDatum {
  const WinBarDatum({
    required this.label,
    required this.ratio,
    required this.valueText,
  });

  final String label;
  final double ratio;
  final String valueText;
}

/// Barres horizontales comparant des catégories, en style cartoon (#1243, #1312).
/// Chaque ligne porte un symbole et un libellé écrit, en plus de la couleur.
class WinBarChart extends StatelessWidget {
  const WinBarChart({
    super.key,
    required this.data,
    this.accent = ComicPalette.gold,
  });

  final List<WinBarDatum> data;

  /// Couleur d'accent du jeu : la première barre la reprend.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < data.length; i++) _row(i, data[i]),
      ],
    );
  }

  Widget _row(int i, WinBarDatum d) {
    final color = seriesColor(i, accent: accent);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '${seriesSymbol(i)} ${d.label}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ComicPalette.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              label: '${d.label} : ${d.valueText}',
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: ComicPalette.ink, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: d.ratio.clamp(0.0, 1.0),
                    minHeight: 16,
                    color: color,
                    backgroundColor: ComicPalette.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            d.valueText,
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 18,
              color: ComicPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}
