import 'package:flutter/material.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../core/i18n/app_language.dart';

/// Niveau d'activité entre 0 (aucune partie) et 4 (maximum), pour la couleur (#1243).
int activityLevel(int count, int max) {
  if (count <= 0 || max <= 0) return 0;
  final level = (count * 4 / max).ceil();
  return level.clamp(1, 4);
}

/// Calendrier d'activité façon heatmap : une case par jour, sur [weeks] semaines.
/// [countsByDay] associe chaque jour (clé sans heure) à son nombre de parties.
class ActivityHeatmap extends StatelessWidget {
  const ActivityHeatmap({
    super.key,
    required this.countsByDay,
    required this.today,
    this.weeks = 12,
    this.accent = ComicPalette.gold,
  });

  final Map<DateTime, int> countsByDay;
  final DateTime today;
  final int weeks;

  /// Couleur d'accent du jeu, pour les cases d'activité.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final days = weeks * 7;
    final start = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: days - 1));
    final max = countsByDay.values.fold<int>(0, (m, v) => v > m ? v : m);
    final total = countsByDay.values.fold<int>(0, (s, v) => s + v);
    final base = accent;

    return Semantics(
      label: tf('statsActivityCaption', {'weeks': '$weeks', 'total': '$total'}),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var row = 0; row < 7; row++)
            Row(
              children: [
                for (var col = 0; col < weeks; col++)
                  _cell(
                    start.add(Duration(days: col * 7 + row)),
                    base,
                    max,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cell(DateTime day, Color base, int max) {
    final key = DateTime(day.year, day.month, day.day);
    final level = activityLevel(countsByDay[key] ?? 0, max);
    // Niveau 0 : case blanche ; niveaux 1 à 4 : teinte de l'accent, de plus en plus pleine.
    final tint = level == 0 ? 0.0 : 0.4 + level * 0.15;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: Color.lerp(ComicPalette.white, base, tint),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: ComicPalette.ink, width: 1.5),
        ),
      ),
    );
  }
}
