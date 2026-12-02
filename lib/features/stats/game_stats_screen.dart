import 'package:flutter/material.dart';

import '../../core/stats/game_kpis.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/stats_palette.dart';
import '../../core/stats/game_record.dart';
import '../../core/stats/game_stats_store.dart';
import '../../core/theme/stats_theme.dart';
import 'widgets/activity_heatmap.dart';
import 'widgets/score_line_chart.dart';
import 'widgets/stat_kpi_card.dart';
import 'widgets/win_bar_chart.dart';

/// Période affichée sur le dashboard (#1244).
enum StatsPeriod { sevenDays, thirtyDays, all }

/// Dashboard d'un jeu : résumé, parties et records (#1244).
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

  DateTime? _since(DateTime now) => switch (_period) {
        StatsPeriod.sevenDays => now.subtract(const Duration(days: 7)),
        StatsPeriod.thirtyDays => now.subtract(const Duration(days: 30)),
        StatsPeriod.all => null,
      };

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: statsTheme(Theme.of(context)),
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Retour',
            color: AppColors.foreground,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(widget.title),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Résumé'),
              Tab(text: 'Parties'),
              Tab(text: 'Records'),
            ],
          ),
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
              children: [
                _Filters(
                  period: _period,
                  difficulty: _difficulty,
                  difficulties: _difficulties(all),
                  onPeriod: (p) => setState(() => _period = p),
                  onDifficulty: (d) => setState(() => _difficulty = d),
                  colorblind: _colorblind,
                  onColorblind: (v) => setState(() => _colorblind = v),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _SummaryTab(
                        records: all,
                        shown: shown,
                        kpis: kpis,
                        now: now,
                        colorblind: _colorblind,
                      ),
                      _PartiesTab(records: shown),
                      _RecordsTab(kpis: kpis),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<String> _difficulties(List<GameRecord> all) {
    final set = <String>{
      for (final r in all)
        if (r.difficulty != null) r.difficulty!,
    };
    return set.toList()..sort();
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.period,
    required this.difficulty,
    required this.difficulties,
    required this.onPeriod,
    required this.onDifficulty,
    required this.colorblind,
    required this.onColorblind,
  });

  final StatsPeriod period;
  final String? difficulty;
  final List<String> difficulties;
  final ValueChanged<StatsPeriod> onPeriod;
  final ValueChanged<String?> onDifficulty;
  final bool colorblind;
  final ValueChanged<bool> onColorblind;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<StatsPeriod>(
            segments: const [
              ButtonSegment(value: StatsPeriod.sevenDays, label: Text('7 j')),
              ButtonSegment(value: StatsPeriod.thirtyDays, label: Text('30 j')),
              ButtonSegment(value: StatsPeriod.all, label: Text('Tout')),
            ],
            selected: {period},
            onSelectionChanged: (s) => onPeriod(s.first),
          ),
          const SizedBox(height: 8),
          FilterChip(
            label: const Text('Daltonien'),
            selected: colorblind,
            onSelected: onColorblind,
          ),
          if (difficulties.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tous niveaux'),
                  selected: difficulty == null,
                  onSelected: (_) => onDifficulty(null),
                ),
                for (final d in difficulties)
                  ChoiceChip(
                    label: Text(d),
                    selected: difficulty == d,
                    onSelected: (_) => onDifficulty(d),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryTab extends StatelessWidget {
  const _SummaryTab({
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
        Text('Scores', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ScoreLineChart(
          values: [for (final r in shown) r.score],
          color: seriesColor(0, colorblind: colorblind),
        ),
        if (byDifficulty.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Victoires par niveau',
            style: Theme.of(context).textTheme.titleMedium,
          ),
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
        Text(
          'Activité (12 semaines)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ActivityHeatmap(countsByDay: counts, today: now),
      ],
    );
  }
}

class _PartiesTab extends StatelessWidget {
  const _PartiesTab({required this.records});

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

class _RecordsTab extends StatelessWidget {
  const _RecordsTab({required this.kpis});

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
