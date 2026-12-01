import 'package:flutter/material.dart';

/// Carte KPI : libellé, valeur et variation optionnelle (#1243).
class StatKpiCard extends StatelessWidget {
  const StatKpiCard({
    super.key,
    required this.label,
    required this.value,
    this.trend,
  });

  final String label;
  final String value;

  /// Variation en points de pourcentage ; null si pas de comparaison.
  final double? trend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final trendValue = trend;
    final trendText = trendValue == null
        ? null
        : '${trendValue >= 0 ? '+' : ''}${trendValue.toStringAsFixed(0)}';
    return Semantics(
      label: trendText == null
          ? '$label : $value'
          : '$label : $value, variation $trendText',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            if (trendText != null) ...[
              const SizedBox(height: 4),
              Text(trendText, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
