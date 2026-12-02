import 'package:flutter/material.dart';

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

/// Barres horizontales comparant des catégories (#1243, #1246).
/// Chaque ligne porte un symbole et un libellé écrit, pour ne pas dépendre de la
/// couleur seule ; [colorblind] choisit la palette Okabe-Ito.
class WinBarChart extends StatelessWidget {
  const WinBarChart({
    super.key,
    required this.data,
    this.colorblind = false,
  });

  final List<WinBarDatum> data;
  final bool colorblind;

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.outlineVariant;
    return Column(
      children: [
        for (var i = 0; i < data.length; i++) _row(context, i, data[i], track),
      ],
    );
  }

  Widget _row(BuildContext context, int i, WinBarDatum d, Color track) {
    final color = seriesColor(i, colorblind: colorblind);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '${seriesSymbol(i)} ${d.label}',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Expanded(
            child: Semantics(
              label: '${d.label} : ${d.valueText}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: d.ratio.clamp(0.0, 1.0),
                  minHeight: 14,
                  color: color,
                  backgroundColor: track,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            d.valueText,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ],
      ),
    );
  }
}
