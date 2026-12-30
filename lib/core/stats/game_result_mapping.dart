import 'dart:async';

import '../../game/coinche.dart';
import '../../game/common.dart';
import '../../game/ludo.dart';
import 'game_record.dart';
import 'game_stats_store.dart';

/// Traduit la fin de chaque jeu en [GameRecord] (#1242).
/// Le joueur local est le siège `me` (Rami, 0 en solo), Player.player (Domino, Chkobba),
/// l'équipe `us` (Coinche, Team.ns en solo), ou la meilleure couleur humaine (Ludo).

GameRecord ramiRecord({
  required int? matchWinner,
  required List<int> scores,
  required DateTime at,
  String? difficulty,
  int me = 0,
}) =>
    GameRecord(
      game: 'rami',
      playedAt: at,
      won: matchWinner == me,
      score: scores.isEmpty ? 0 : scores[me],
      difficulty: difficulty,
    );

GameRecord coincheRecord({
  required Team? winner,
  required Map<Team, int> scores,
  required DateTime at,
  String? difficulty,
  Team us = Team.ns,
}) =>
    GameRecord(
      game: 'coinche',
      playedAt: at,
      won: winner == us,
      score: scores[us] ?? 0,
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

/// Partie en ligne, tous jeux (#2055, #2066) : mode « online », un résultat par joueur.
/// [seats] associe chaque identifiant à sa place ; [myUid] est le joueur de cet appareil.
GameRecord onlineRecord({
  required String game,
  required String myUid,
  required Map<String, Player> seats,
  required Player? winner,
  required Map<Player, int> scores,
  required DateTime at,
  String? difficulty,
}) {
  final mySeat = seats[myUid];
  return GameRecord(
    game: game,
    playedAt: at,
    won: winner != null && winner == mySeat,
    score: mySeat == null ? 0 : scores[mySeat] ?? 0,
    difficulty: difficulty,
    mode: kStatsModeOnline,
    players: [
      for (final e in seats.entries)
        PlayerResult(
          player: e.key,
          score: scores[e.value] ?? 0,
          won: winner == e.value,
          rank: winner == null ? null : (winner == e.value ? 1 : 2),
        ),
    ],
  );
}

/// Chkobba en ligne (#2055).
GameRecord chkobbaOnlineRecord({
  required String myUid,
  required Map<String, Player> seats,
  required Player? winner,
  required Map<Player, int> scores,
  required DateTime at,
  String? difficulty,
}) =>
    onlineRecord(
      game: 'chkobba',
      myUid: myUid,
      seats: seats,
      winner: winner,
      scores: scores,
      at: at,
      difficulty: difficulty,
    );

/// Domino en ligne (#2066) : préparé, le mode en ligne Domino n'existe pas encore.
GameRecord dominoOnlineRecord({
  required String myUid,
  required Map<String, Player> seats,
  required Player? winner,
  required Map<Player, int> scores,
  required DateTime at,
  String? difficulty,
}) =>
    onlineRecord(
      game: 'domino',
      myUid: myUid,
      seats: seats,
      winner: winner,
      scores: scores,
      at: at,
      difficulty: difficulty,
    );

/// Partie arrêtée avant la fin (#2349), quel que soit le jeu.
GameRecord abandonedRecord({
  required String game,
  required DateTime at,
  String? difficulty,
  String mode = kStatsModeSolo,
}) =>
    GameRecord(
      game: game,
      playedAt: at,
      won: false,
      score: 0,
      difficulty: difficulty,
      mode: mode,
      abandoned: true,
    );

/// Enregistre une partie terminée sans bloquer l'écran.
/// Une erreur de stockage ne doit jamais bloquer le jeu.
void recordGameEnd(GameRecord record) {
  unawaited(
    const SharedPreferencesGameStatsStore().append(record).catchError((_) {}),
  );
}
