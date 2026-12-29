import 'package:flutter/material.dart';

import '../../core/stats/game_kpis.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/stats_palette.dart';
import '../../core/stats/game_record.dart';
import '../../core/stats/game_stats_store.dart';
import '../../widgets/comic/comic_back_leading.dart';
import '../../widgets/comic/comic_backdrop.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../core/services/saved_game_store.dart';
import 'widgets/outcome.dart';
import 'widgets/outcome_ring.dart';
import 'widgets/recent_form.dart';
import 'widgets/stats_card.dart';
import 'widgets/activity_heatmap.dart';
import 'widgets/score_line_chart.dart';
import 'widgets/stat_kpi_card.dart';
import 'widgets/win_bar_chart.dart';
import '../../core/i18n/app_language.dart';

/// Période affichée sur le dashboard (#1244).
enum StatsPeriod { sevenDays, thirtyDays, all }

/// Onglets du dashboard : résumé, parties et records.
enum _StatsTab { summary, games, records }

/// Niveau d'IA enregistré (« facile »…) traduit ; les autres restent tels quels.
String difficultyLabel(String difficulty) => switch (difficulty) {
      'facile' => t('levelEasy'),
      'moyen' => t('levelMedium'),
      'difficile' => t('levelHard'),
      _ => difficulty,
    };

/// Dashboard d'un jeu en style cartoon (#1312) : cases BD, contours d'encre et
/// couleur d'accent reprise du jeu. Le filtre daltonien a été retiré.
/// Libellé de la série en cours : « 3 victoires », « 2 défaites » ou « — ».
String streakLabel(int streak) {
  if (streak == 0) return '—';
  final n = streak.abs();
  if (streak > 0) {
    return tf(n > 1 ? 'statsStreakWins' : 'statsStreakWin', {'n': '$n'});
  }
  return tf(n > 1 ? 'statsStreakLosses' : 'statsStreakLoss', {'n': '$n'});
}

class GameStatsScreen extends StatefulWidget {
  const GameStatsScreen({
    super.key,
    required this.game,
    required this.title,
    this.store = const SharedPreferencesGameStatsStore(),
    this.now = DateTime.now,
    this.savedGames = const SharedPreferencesSavedGameStore(),
  });

  /// Parties en pause (#2350).
  final SavedGameStore savedGames;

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
  _StatsTab _tab = _StatsTab.summary;
  GameOutcomeKind? _filter;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _loadPaused();
  }

  Future<void> _loadPaused() async {
    try {
      final saved = await widget.savedGames.load(widget.game);
      if (mounted && saved != null) setState(() => _paused = true);
    } on Object {
      // Sauvegarde illisible : on n'affiche simplement pas la partie en pause.
    }
  }

  DateTime? _since(DateTime now) => switch (_period) {
        StatsPeriod.sevenDays => now.subtract(const Duration(days: 7)),
        StatsPeriod.thirtyDays => now.subtract(const Duration(days: 30)),
        StatsPeriod.all => null,
      };

  @override
  Widget build(BuildContext context) {
    final accent = statsAccentFor(widget.game);
    return Scaffold(
      backgroundColor: ComicPalette.paper,
      body: ComicBackdrop(
        child: SafeArea(
          child: FutureBuilder<List<GameRecord>>(
            future: _future,
            builder: (context, snapshot) {
              final all = snapshot.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    title: widget.title,
                    accent: accent,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  if (all == null)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    ..._content(all, accent),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _content(List<GameRecord> all, Color accent) {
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
    return [
      _Controls(
        period: _period,
        difficulty: _difficulty,
        difficulties: _difficulties(all),
        accent: accent,
        onPeriod: (p) => setState(() => _period = p),
        onDifficulty: (d) => setState(() => _difficulty = d),
      ),
      _TabPills(
        tab: _tab,
        accent: accent,
        onTab: (t) => setState(() => _tab = t),
      ),
      Expanded(child: _body(all, shown, kpis, now, accent)),
    ];
  }

  Widget _body(
    List<GameRecord> all,
    List<GameRecord> shown,
    GameKpis kpis,
    DateTime now,
    Color accent,
  ) {
    return switch (_tab) {
      _StatsTab.summary => _SummaryView(
          records: all,
          shown: shown,
          kpis: kpis,
          now: now,
          accent: accent,
          paused: _paused,
          onSelect: (k) => setState(() {
            _filter = k;
            _tab = _StatsTab.games;
          }),
        ),
      _StatsTab.games => _GamesView(
          records: shown,
          filter: _filter,
          onFilter: (k) => setState(() => _filter = k),
          accent: accent,
        ),
      _StatsTab.records => _RecordsView(kpis: kpis, accent: accent),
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

/// En-tête : bouton retour en pastille BD (même style que les autres retours), titre du jeu.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.accent,
    required this.onBack,
  });

  final String title;
  final Color accent;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          ComicBackLeading(onBack: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: ComicPanel(
              color: accent,
              radius: 14,
              shadowOffset: statsShadow,
              outlineWidth: 2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 28,
                    letterSpacing: 1,
                    color: ComicPalette.ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille de choix commune aux filtres et aux onglets, en case BD.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: ComicPanel(
        color: selected ? accent : ComicPalette.white,
        radius: 999,
        shadowOffset: statsShadow,
        outlineWidth: 2,
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(Icons.check, size: 16, color: ComicPalette.ink),
                    const SizedBox(width: 4),
                  ],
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
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.period,
    required this.difficulty,
    required this.difficulties,
    required this.accent,
    required this.onPeriod,
    required this.onDifficulty,
  });

  final StatsPeriod period;
  final String? difficulty;
  final List<String> difficulties;
  final Color accent;
  final ValueChanged<StatsPeriod> onPeriod;
  final ValueChanged<String?> onDifficulty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _Pill(
            label: t('statsDays7'),
            selected: period == StatsPeriod.sevenDays,
            accent: accent,
            onTap: () => onPeriod(StatsPeriod.sevenDays),
          ),
          _Pill(
            label: t('statsDays30'),
            selected: period == StatsPeriod.thirtyDays,
            accent: accent,
            onTap: () => onPeriod(StatsPeriod.thirtyDays),
          ),
          _Pill(
            label: t('statsAll'),
            selected: period == StatsPeriod.all,
            accent: accent,
            onTap: () => onPeriod(StatsPeriod.all),
          ),
          if (difficulties.isNotEmpty) ...[
            _Pill(
              label: t('statsAllLevels'),
              selected: difficulty == null,
              accent: accent,
              onTap: () => onDifficulty(null),
            ),
            for (final d in difficulties)
              _Pill(
                label: difficultyLabel(d),
                selected: difficulty == d,
                accent: accent,
                onTap: () => onDifficulty(d),
              ),
          ],
        ],
      ),
    );
  }
}

class _TabPills extends StatelessWidget {
  const _TabPills({
    required this.tab,
    required this.accent,
    required this.onTab,
  });

  final _StatsTab tab;
  final Color accent;
  final ValueChanged<_StatsTab> onTab;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      // Les onglets passent à la ligne sur un petit écran.
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _Pill(
            label: t('statsSummary'),
            selected: tab == _StatsTab.summary,
            accent: accent,
            onTap: () => onTab(_StatsTab.summary),
          ),
          _Pill(
            label: t('statsGames'),
            selected: tab == _StatsTab.games,
            accent: accent,
            onTap: () => onTab(_StatsTab.games),
          ),
          _Pill(
            label: t('statsRecords'),
            selected: tab == _StatsTab.records,
            accent: accent,
            onTap: () => onTab(_StatsTab.records),
          ),
        ],
      ),
    );
  }
}

/// Titre de section : texte BD (Bangers) sur fond papier.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Bangers',
        fontSize: 24,
        letterSpacing: 0.8,
        color: ComicPalette.ink,
      ),
    );
  }
}

/// Case BD qui entoure un graphique ou une liste.
class _Frame extends StatelessWidget {
  const _Frame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return StatsCard(child: child);
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({
    required this.records,
    required this.shown,
    required this.kpis,
    required this.now,
    required this.accent,
    required this.paused,
    required this.onSelect,
  });

  final bool paused;
  final ValueChanged<GameOutcomeKind> onSelect;
  final List<GameRecord> records;
  final List<GameRecord> shown;
  final GameKpis kpis;
  final DateTime now;
  final Color accent;

  /// Une barre par niveau : victoires sur parties jouées à ce niveau.
  static WinBarDatum _winDatum(MapEntry<String, List<GameRecord>> e) {
    final wins = e.value.where((r) => r.won).length;
    return WinBarDatum(
      label: difficultyLabel(e.key),
      ratio: wins / e.value.length,
      valueText: '$wins/${e.value.length}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final streak = kpis.currentStreak;
    final streakText = streakLabel(streak);
    final byDifficulty = <String, List<GameRecord>>{};
    for (final r in records.where((r) => !r.abandoned)) {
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
        _Frame(
          child: OutcomeRing(
            wins: kpis.wins,
            losses: kpis.losses,
            stopped: kpis.abandoned,
            onSelect: onSelect,
          ),
        ),
        if (paused) ...[
          const SizedBox(height: 10),
          _Notice(icon: Icons.hourglass_bottom, text: t('statsPaused')),
        ],
        if (kpis.abandoned > 0) ...[
          const SizedBox(height: 10),
          _Notice(
            icon: Icons.pause_circle_outline,
            text: tf('statsStoppedInfo', {'n': '${kpis.abandoned}'}),
          ),
        ],
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, kpi) in [
                (t('statsFinished'), '${kpis.played}'),
                (t('statsBestScore'), kpis.bestScore?.toString() ?? '—'),
                (t('statsCurrentStreak'), streakText),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: StatKpiCard(
                    label: kpi.$1,
                    value: kpi.$2,
                    accent: accent,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 18),
          _SectionTitle(t('statsRecentForm')),
          const SizedBox(height: 8),
          _Frame(child: RecentForm(records: shown)),
        ],
        const SizedBox(height: 18),
        _SectionTitle(t('statsScores')),
        const SizedBox(height: 8),
        _Frame(
          child: ScoreLineChart(
            values: [
              for (final r in shown)
                if (!r.abandoned) r.score,
            ],
            color: accent,
          ),
        ),
        if (byDifficulty.isNotEmpty) ...[
          SizedBox(height: 22),
          _SectionTitle(t('statsWinsByLevel')),
          const SizedBox(height: 8),
          _Frame(
            child: WinBarChart(
              accent: accent,
              data: [
                for (final e in byDifficulty.entries) _winDatum(e),
              ],
            ),
          ),
        ],
        SizedBox(height: 22),
        _SectionTitle(t('statsActivity')),
        const SizedBox(height: 8),
        _Frame(
          child: ActivityHeatmap(
            countsByDay: counts,
            today: now,
            accent: accent,
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Message court : partie en pause ou parties arrêtées.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return StatsCard(
      color: ComicPalette.paper,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Icon(icon, color: ComicPalette.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: ComicPalette.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GamesView extends StatelessWidget {
  const _GamesView({
    required this.records,
    required this.filter,
    required this.onFilter,
    required this.accent,
  });

  final List<GameRecord> records;
  final GameOutcomeKind? filter;
  final ValueChanged<GameOutcomeKind?> onFilter;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final ordered = [
      for (final r in records.reversed)
        if (filter == null || GameOutcomeKind.of(r) == filter) r,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                label: t('statsAll'),
                selected: filter == null,
                accent: accent,
                onTap: () => onFilter(null),
              ),
              for (final k in GameOutcomeKind.values)
                _Pill(
                  label: t(OutcomeRing.legendKey(k)),
                  selected: filter == k,
                  accent: accent,
                  onTap: () => onFilter(k),
                ),
            ],
          ),
        ),
        Expanded(child: _list(ordered)),
      ],
    );
  }

  Widget _list(List<GameRecord> ordered) {
    if (ordered.isEmpty) {
      return Center(
        child: Text(
          t('statsNoGame'),
          style: const TextStyle(
            color: ComicPalette.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ordered.length,
      itemBuilder: (context, i) {
        final r = ordered[i];
        final d = r.playedAt;
        final kind = GameOutcomeKind.of(r);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _Frame(
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: kind.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: ComicPalette.ink, width: 2),
                  ),
                  child: Icon(
                    kind.icon,
                    color: ComicPalette.ink,
                    semanticLabel: t(kind.labelKey),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(kind.labelKey),
                        style: const TextStyle(
                          color: ComicPalette.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${d.day.toString().padLeft(2, '0')}/'
                        '${d.month.toString().padLeft(2, '0')}/${d.year}'
                        '${r.difficulty == null ? '' : ' · ${difficultyLabel(r.difficulty!)}'}',
                        style: const TextStyle(color: ComicPalette.ink),
                      ),
                    ],
                  ),
                ),
                Text(
                  r.abandoned ? '—' : '${r.score} pts',
                  style: const TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 20,
                    color: ComicPalette.ink,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecordsView extends StatelessWidget {
  const _RecordsView({required this.kpis, required this.accent});

  final GameKpis kpis;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fastest = kpis.fastestWinSeconds;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StatKpiCard(
          label: t('statsBestScore'),
          value: kpis.bestScore?.toString() ?? '—',
          accent: accent,
        ),
        SizedBox(height: 12),
        StatKpiCard(
          label: t('statsLongestStreak'),
          value: kpis.bestWinStreak == 0 ? '—' : '${kpis.bestWinStreak}',
          accent: accent,
        ),
        SizedBox(height: 12),
        StatKpiCard(
          label: t('statsFastestWin'),
          value: fastest == null ? '—' : _formatDuration(fastest),
          accent: accent,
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
