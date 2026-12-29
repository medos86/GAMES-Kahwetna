import 'game_record.dart';

/// Indicateurs calculés sur un historique de parties (#1241).
class GameKpis {
  const GameKpis({
    required this.played,
    required this.wins,
    required this.currentStreak,
    required this.bestWinStreak,
    this.bestScore,
    this.fastestWinSeconds,
    this.abandoned = 0,
  });

  final int played;
  final int wins;

  /// Série en cours : positive pour des victoires, négative pour des défaites, 0 si aucune.
  final int currentStreak;

  /// Plus longue suite de victoires consécutives.
  final int bestWinStreak;

  /// Meilleur score ; null si aucune partie.
  final int? bestScore;

  /// Victoire la plus rapide, en secondes ; null si aucune durée connue.
  final int? fastestWinSeconds;

  /// Parties arrêtées avant la fin ; exclues de [played], des scores et des séries.
  final int abandoned;

  int get losses => played - wins;

  /// Taux de victoire entre 0 et 1 ; null si aucune partie.
  double? get winRate => played == 0 ? null : wins / played;

  /// Calcule les indicateurs. [since], [difficulty] et [mode] filtrent
  /// l'historique (mode : « solo » ou « online », #2055).
  /// Les parties sont supposées triées du plus ancien au plus récent.
  static GameKpis compute(
    List<GameRecord> records, {
    DateTime? since,
    String? difficulty,
    String? mode,
  }) {
    final filtered = [
      for (final r in records)
        if ((since == null || !r.playedAt.isBefore(since)) &&
            (difficulty == null || r.difficulty == difficulty) &&
            (mode == null || r.mode == mode))
          r,
    ];

    final finished = [
      for (final r in filtered)
        if (!r.abandoned) r,
    ];

    var wins = 0;
    var bestStreak = 0;
    var run = 0;
    int? bestScore;
    int? fastest;
    for (final r in finished) {
      bestScore =
          bestScore == null || r.score > bestScore ? r.score : bestScore;
      if (r.won) {
        wins++;
        run = run > 0 ? run + 1 : 1;
        if (run > bestStreak) bestStreak = run;
        final d = r.durationSeconds;
        if (d != null && (fastest == null || d < fastest)) fastest = d;
      } else {
        run = run < 0 ? run - 1 : -1;
      }
    }

    return GameKpis(
      played: finished.length,
      abandoned: filtered.length - finished.length,
      wins: wins,
      currentStreak: run,
      bestWinStreak: bestStreak,
      bestScore: bestScore,
      fastestWinSeconds: fastest,
    );
  }
}
