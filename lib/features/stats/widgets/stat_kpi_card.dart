import 'package:flutter/material.dart';

import '../../../core/theme/comic_palette.dart';
import 'stats_card.dart';

/// Carte KPI en case BD : libellé, valeur et variation optionnelle (#1243, #1244, #1312).
class StatKpiCard extends StatelessWidget {
  const StatKpiCard({
    super.key,
    required this.label,
    required this.value,
    this.trend,
    this.accent = ComicPalette.gold,
  });

  final String label;
  final String value;

  /// Variation en points de pourcentage ; null si pas de comparaison.
  final double? trend;

  /// Couleur d'accent du jeu, sur le fond de la case.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final trendValue = trend;
    final trendText = trendValue == null
        ? null
        : '${trendValue >= 0 ? '+' : ''}${trendValue.toStringAsFixed(0)}';
    return Semantics(
      label: trendText == null
          ? '$label : $value'
          : '$label : $value, variation $trendText',
      excludeSemantics: true,
      child: StatsCard(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ComicPalette.ink, width: 2),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: ComicPalette.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                // Une seule ligne : FittedBox réduit, et la hauteur reste juste.
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 28,
                  letterSpacing: 0.8,
                  color: ComicPalette.ink,
                ),
              ),
            ),
            if (trendText != null) ...[
              const SizedBox(height: 2),
              Text(
                trendText,
                style: const TextStyle(
                  color: ComicPalette.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
