import 'package:flutter/material.dart';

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

/// Barres horizontales comparant des catégories (#1243).
/// Libellés et valeurs sont écrits, pour ne pas dépendre de la couleur seule.
class WinBarChart extends StatelessWidget {
  const WinBarChart({
    super.key,
    required this.data,
    this.color = const Color(0xFF2CC4BE),
  });

  final List<WinBarDatum> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.outlineVariant;
    return Column(
      children: [
        for (final d in data)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    d.label,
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
          ),
      ],
    );
  }
}
