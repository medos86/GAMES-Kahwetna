import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Carte KPI : libellé, valeur et variation optionnelle (#1243, #1244).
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
    final textTheme = Theme.of(context).textTheme;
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
          color: AppColors.muted,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.mutedForeground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            if (trendText != null) ...[
              const SizedBox(height: 4),
              Text(
                trendText,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
