import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/theme/comic_palette.dart';
import 'outcome.dart';

/// Anneau victoires / défaites / arrêtées avec le taux de victoire au centre
/// (#2350). La légende est tactile : elle ouvre la liste filtrée.
class OutcomeRing extends StatelessWidget {
  const OutcomeRing({
    super.key,
    required this.wins,
    required this.losses,
    required this.stopped,
    required this.onSelect,
  });

  final int wins;
  final int losses;
  final int stopped;
  final ValueChanged<GameOutcomeKind> onSelect;

  int _count(GameOutcomeKind k) => switch (k) {
        GameOutcomeKind.win => wins,
        GameOutcomeKind.loss => losses,
        GameOutcomeKind.stopped => stopped,
      };

  static String legendKey(GameOutcomeKind k) => switch (k) {
        GameOutcomeKind.win => 'statsWins',
        GameOutcomeKind.loss => 'statsLosses',
        GameOutcomeKind.stopped => 'statsStoppedPlural',
      };

  @override
  Widget build(BuildContext context) {
    final finished = wins + losses;
    final rate = finished == 0 ? '—' : '${(wins * 100 / finished).round()} %';
    return Column(
      children: [
        Semantics(
          label: '${t('statsWinRate')} : $rate',
          excludeSemantics: true,
          child: SizedBox(
            width: 170,
            height: 170,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, progress, child) => CustomPaint(
                painter: _RingPainter(
                  [for (final k in GameOutcomeKind.values) _count(k)],
                  progress,
                ),
                child: child,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      rate,
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 40,
                        color: ComicPalette.ink,
                      ),
                    ),
                    Text(
                      t('statsWinRate'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: ComicPalette.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final k in GameOutcomeKind.values)
              _LegendPill(
                key: Key('stats-legend-${k.name}'),
                kind: k,
                label: '${t(legendKey(k))} · ${_count(k)}',
                onTap: () => onSelect(k),
              ),
          ],
        ),
      ],
    );
  }
}

/// Puce de légende au style de l'app. Sans `ActionChip` : il exige les
/// `MaterialLocalizations` de Flutter, absentes sous l'app (material_ui).
class _LegendPill extends StatelessWidget {
  const _LegendPill({
    super.key,
    required this.kind,
    required this.label,
    required this.onTap,
  });

  final GameOutcomeKind kind;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: ComicPalette.paper,
        shape: const StadiumBorder(
          side: BorderSide(color: ComicPalette.ink, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: kind.color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(kind.icon, size: 14, color: ComicPalette.ink),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    color: ComicPalette.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.counts, this.progress);

  final List<int> counts;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 22.0;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      paint..color = ComicPalette.ink.withAlpha(0x1f),
    );
    final total = counts.fold<int>(0, (s, c) => s + c);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < counts.length; i++) {
      final sweep = math.pi * 2 * counts[i] / total * progress;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        paint..color = GameOutcomeKind.values[i].color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.counts.join() != counts.join();
}
