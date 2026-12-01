import 'dart:async';

import '../../game/chkobba.dart';
import '../../game/coinche.dart';
import '../../game/common.dart';
import '../../game/ludo.dart';
import 'game_record.dart';
import 'game_stats_store.dart';

/// Traduit la fin de chaque jeu en [GameRecord] (#1242).
/// Le joueur humain est la place 0 (Rami), Player.player (Domino, Chkobba),
/// l'équipe Team.ns (Coinche), ou la meilleure couleur humaine (Ludo).

GameRecord ramiRecord({
  required int? matchWinner,
  required List<int> scores,
  required DateTime at,
  String? difficulty,
}) =>
    GameRecord(
      game: 'rami',
      playedAt: at,
      won: matchWinner == 0,
      score: scores.isEmpty ? 0 : scores.first,
      difficulty: difficulty,
    );

GameRecord coincheRecord({
  required Team? winner,
  required Map<Team, int> scores,
  required DateTime at,
  String? difficulty,
}) =>
    GameRecord(
      game: 'coinche',
      playedAt: at,
      won: winner == Team.ns,
      score: scores[Team.ns] ?? 0,
      difficulty: difficulty,
    );

GameRecord dominoRecord({
  required Player? matchWinner,
  required Map<Player, int> scores,
  required DateTime at,
  String? difficulty,
}) =>
    GameRecord(
      game: 'domino',
      playedAt: at,
      won: matchWinner == Player.player,
      score: scores[Player.player] ?? 0,
      difficulty: difficulty,
    );

GameRecord chkobbaRecord({
  required Player? winner,
  required Map<Player, int> scores,
  required DateTime at,
  String? difficulty,
}) =>
    GameRecord(
      game: 'chkobba',
      playedAt: at,
      won: winner == Player.player,
      score: scores[Player.player] ?? 0,
      difficulty: difficulty,
    );

/// Ludo : victoire si la meilleure couleur humaine finit première.
/// Le score est le nombre de places gagnées (plus il est haut, mieux c'est).
GameRecord ludoRecord({
  required List<LudoColor> rankings,
  required List<LudoColor> humans,
  required DateTime at,
  String? difficulty,
}) {
  final places = [
    for (var i = 0; i < rankings.length; i++)
      if (humans.contains(rankings[i])) i,
  ];
  final best = places.isEmpty ? null : places.first;
  return GameRecord(
    game: 'ludo',
    playedAt: at,
    won: best == 0,
    score: best == null ? 0 : rankings.length - best,
    difficulty: difficulty,
  );
}

/// Enregistre une partie terminée sans bloquer l'écran.
void recordGameEnd(GameRecord record) {
  unawaited(const SharedPreferencesGameStatsStore().append(record));
}
