import 'package:flutter/material.dart';

import '../../core/stats/game_kpis.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/stats_palette.dart';
import '../../core/stats/game_record.dart';
import '../../core/stats/game_stats_store.dart';
import 'widgets/activity_heatmap.dart';
import 'widgets/score_line_chart.dart';
import 'widgets/stat_kpi_card.dart';
import 'widgets/win_bar_chart.dart';

/// Période affichée sur le dashboard (#1244).
enum StatsPeriod { sevenDays, thirtyDays, all }

/// Onglets du dashboard : résumé, parties et records.
enum _StatsTab { summary, games, records }

/// Dashboard d'un jeu (#1296) : reconstruit sans `TabBar` ni thème dérivé, pour
/// que l'écran ne reçoive plus de voile gris hérité de la route précédente.
class GameStatsScreen extends StatefulWidget {
  const GameStatsScreen({
    super.key,
    required this.game,
    required this.title,
    this.store = const SharedPreferencesGameStatsStore(),
    this.now = DateTime.now,
  });

  final String game;
  final String title;
  final GameStatsStore store;
  final DateTime Function() now;

  @override
  State<GameStatsScreen> createState() => _GameStatsScreenState();
}

class _GameStatsScreenState extends State<GameStatsScreen> {
  late final Future<List<GameRecord>> _future = widget.store.load(widget.game);
  StatsPeriod _period = StatsPeriod.all;
  String? _difficulty;
  bool _colorblind = false;
  _StatsTab _tab = _StatsTab.summary;

  DateTime? _since(DateTime now) => switch (_period) {
        StatsPeriod.sevenDays => now.subtract(const Duration(days: 7)),
        StatsPeriod.thirtyDays => now.subtract(const Duration(days: 30)),
        StatsPeriod.all => null,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.foreground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Retour',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(widget.title),
      ),
      body: FutureBuilder<List<GameRecord>>(
        future: _future,
        builder: (context, snapshot) {
          final all = snapshot.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final now = widget.now();
          final since = _since(now);
          final kpis = GameKpis.compute(
            all,
            since: since,
            difficulty: _difficulty,
          );
          final shown = [
            for (final r in all)
              if ((since == null || !r.playedAt.isBefore(since)) &&
                  (_difficulty == null || r.difficulty == _difficulty))
                r,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Controls(
                period: _period,
                difficulty: _difficulty,
                difficulties: _difficulties(all),
                colorblind: _colorblind,
                onPeriod: (p) => setState(() => _period = p),
                onDifficulty: (d) => setState(() => _difficulty = d),
                onColorblind: () => setState(() => _colorblind = !_colorblind),
              ),
              _TabPills(
                tab: _tab,
                onTab: (t) => setState(() => _tab = t),
              ),
              Expanded(child: _body(all, shown, kpis, now)),
            ],
          );
        },
      ),
    );
  }

  Widget _body(
    List<GameRecord> all,
    List<GameRecord> shown,
    GameKpis kpis,
    DateTime now,
  ) {
    return switch (_tab) {
      _StatsTab.summary => _SummaryView(
          records: all,
          shown: shown,
          kpis: kpis,
          now: now,
          colorblind: _colorblind,
        ),
      _StatsTab.games => _GamesView(records: shown),
      _StatsTab.records => _RecordsView(kpis: kpis),
    };
  }

  List<String> _difficulties(List<GameRecord> all) {
    final set = <String>{
      for (final r in all)
        if (r.difficulty != null) r.difficulty!,
    };
    return set.toList()..sort();
  }
}

/// Pastille de choix commune aux filtres et aux onglets.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primaryForeground : AppColors.foreground;
    return Material(
      color: selected ? AppColors.primary : AppColors.muted,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.period,
    required this.difficulty,
    required this.difficulties,
    required this.colorblind,
    required this.onPeriod,
    required this.onDifficulty,
    required this.onColorblind,
  });

  final StatsPeriod period;
  final String? difficulty;
  final List<String> difficulties;
  final bool colorblind;
  final ValueChanged<StatsPeriod> onPeriod;
  final ValueChanged<String?> onDifficulty;
  final VoidCallback onColorblind;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _Pill(
            label: '7 j',
            selected: period == StatsPeriod.sevenDays,
            icon: period == StatsPeriod.sevenDays ? Icons.check : null,
            onTap: () => onPeriod(StatsPeriod.sevenDays),
          ),
          _Pill(
            label: '30 j',
            selected: period == StatsPeriod.thirtyDays,
            onTap: () => onPeriod(StatsPeriod.thirtyDays),
          ),
          _Pill(
            label: 'Tout',
            selected: period == StatsPeriod.all,
            onTap: () => onPeriod(StatsPeriod.all),
          ),
          _Pill(
            label: 'Daltonien',
            selected: colorblind,
            icon: colorblind ? Icons.check : null,
            onTap: onColorblind,
          ),
          if (difficulties.isNotEmpty) ...[
            _Pill(
              label: 'Tous niveaux',
              selected: difficulty == null,
              onTap: () => onDifficulty(null),
            ),
            for (final d in difficulties)
              _Pill(
                label: d,
                selected: difficulty == d,
                onTap: () => onDifficulty(d),
              ),
          ],
        ],
      ),
    );
  }
}

class _TabPills extends StatelessWidget {
  const _TabPills({required this.tab, required this.onTab});

  final _StatsTab tab;
  final ValueChanged<_StatsTab> onTab;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          _Pill(
            label: 'Résumé',
            selected: tab == _StatsTab.summary,
            onTap: () => onTab(_StatsTab.summary),
          ),
          const SizedBox(width: 8),
          _Pill(
            label: 'Parties',
            selected: tab == _StatsTab.games,
            onTap: () => onTab(_StatsTab.games),
          ),
          const SizedBox(width: 8),
          _Pill(
            label: 'Records',
            selected: tab == _StatsTab.records,
            onTap: () => onTab(_StatsTab.records),
          ),
        ],
      ),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({
    required this.records,
    required this.shown,
    required this.kpis,
    required this.now,
    required this.colorblind,
  });

  final List<GameRecord> records;
  final List<GameRecord> shown;
  final GameKpis kpis;
  final DateTime now;
  final bool colorblind;

  @override
  Widget build(BuildContext context) {
    final winRate = kpis.winRate;
    final streak = kpis.currentStreak;
    final streakText = streak > 0
        ? '$streak victoire${streak > 1 ? 's' : ''}'
        : streak < 0
            ? '${-streak} défaite${-streak > 1 ? 's' : ''}'
            : '—';
    final byDifficulty = <String, List<GameRecord>>{};
    for (final r in records) {
      final d = r.difficulty;
      if (d != null) byDifficulty.putIfAbsent(d, () => []).add(r);
    }
    final counts = <DateTime, int>{};
    for (final r in records) {
      final day = DateTime(r.playedAt.year, r.playedAt.month, r.playedAt.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    final theme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            StatKpiCard(label: 'Parties', value: '${kpis.played}'),
            StatKpiCard(
              label: 'Taux de victoire',
              value: winRate == null ? '—' : '${(winRate * 100).round()} %',
            ),
            StatKpiCard(
              label: 'Meilleur score',
              value: kpis.bestScore?.toString() ?? '—',
            ),
            StatKpiCard(label: 'Série en cours', value: streakText),
          ],
        ),
        const SizedBox(height: 20),
        Text('Scores', style: theme.titleMedium),
        const SizedBox(height: 8),
        ScoreLineChart(
          values: [for (final r in shown) r.score],
          color: seriesColor(0, colorblind: colorblind),
        ),
        if (byDifficulty.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Victoires par niveau', style: theme.titleMedium),
          const SizedBox(height: 8),
          WinBarChart(
            colorblind: colorblind,
            data: [
              for (final e in byDifficulty.entries)
                WinBarDatum(
                  label: e.key,
                  ratio: e.value.where((r) => r.won).length / e.value.length,
                  valueText:
                      '${e.value.where((r) => r.won).length}/${e.value.length}',
                ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        Text('Activité (12 semaines)', style: theme.titleMedium),
        const SizedBox(height: 8),
        ActivityHeatmap(countsByDay: counts, today: now),
      ],
    );
  }
}

class _GamesView extends StatelessWidget {
  const _GamesView({required this.records});

  final List<GameRecord> records;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Center(child: Text('Aucune partie sur cette période'));
    }
    final ordered = records.reversed.toList();
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: ordered.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = ordered[i];
        final d = r.playedAt;
        return ListTile(
          leading: Icon(
            r.won ? Icons.emoji_events_outlined : Icons.close,
            semanticLabel: r.won ? 'Victoire' : 'Défaite',
          ),
          title: Text(r.won ? 'Victoire' : 'Défaite'),
          subtitle: Text(
            '${d.day.toString().padLeft(2, '0')}/'
            '${d.month.toString().padLeft(2, '0')}/${d.year}'
            '${r.difficulty == null ? '' : ' · ${r.difficulty}'}',
          ),
          trailing: Text('${r.score} pts'),
        );
      },
    );
  }
}

class _RecordsView extends StatelessWidget {
  const _RecordsView({required this.kpis});

  final GameKpis kpis;

  @override
  Widget build(BuildContext context) {
    final fastest = kpis.fastestWinSeconds;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StatKpiCard(
          label: 'Meilleur score',
          value: kpis.bestScore?.toString() ?? '—',
        ),
        const SizedBox(height: 10),
        StatKpiCard(
          label: 'Plus longue série de victoires',
          value: kpis.bestWinStreak == 0 ? '—' : '${kpis.bestWinStreak}',
        ),
        const SizedBox(height: 10),
        StatKpiCard(
          label: 'Victoire la plus rapide',
          value: fastest == null ? '—' : _formatDuration(fastest),
        ),
      ],
    );
  }

  static String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
