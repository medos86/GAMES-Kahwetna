import 'package:flutter/foundation.dart';

/// Mode de jeu : contre l'IA en local, ou en ligne contre d'autres joueurs.
const kStatsModeSolo = 'solo';
const kStatsModeOnline = 'online';

/// Résultat d'un joueur dans une partie en ligne (#2055).
class PlayerResult {
  const PlayerResult({
    required this.player,
    required this.score,
    required this.won,
    this.rank,
  });

  /// Identifiant ou pseudo du joueur.
  final String player;
  final int score;
  final bool won;

  /// Place finale (1 = premier) ; null si inconnue.
  final int? rank;

  Map<String, dynamic> toJson() => {
        'player': player,
        'score': score,
        'won': won,
        if (rank != null) 'rank': rank,
      };

  static PlayerResult? fromJson(Map<String, dynamic> json) {
    final player = json['player'];
    final score = json['score'];
    final won = json['won'];
    if (player is! String || score is! int || won is! bool) return null;
    final rank = json['rank'];
    return PlayerResult(
      player: player,
      score: score,
      won: won,
      rank: rank is int ? rank : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerResult &&
      other.player == player &&
      other.score == score &&
      other.won == won &&
      other.rank == rank;

  @override
  int get hashCode => Object.hash(player, score, won, rank);
}

/// Résultat d'une partie terminée, quel que soit le jeu (#1240).
///
/// [mode] sépare solo et en ligne ; [difficulty] donne le niveau de l'IA ;
/// [players] liste les résultats de chaque joueur, renseignée en ligne.
class GameRecord {
  const GameRecord({
    required this.game,
    required this.playedAt,
    required this.won,
    required this.score,
    this.difficulty,
    this.durationSeconds,
    this.mode = kStatsModeSolo,
    this.players = const [],
    this.abandoned = false,
  });

  /// Identifiant du jeu : rami, coinche, domino, chkobba, ludo.
  final String game;
  final DateTime playedAt;
  final bool won;
  final int score;

  /// Niveau de l'IA (facile, moyen, difficile) ; null si non applicable.
  final String? difficulty;

  /// Durée de la partie en secondes ; null si inconnue.
  final int? durationSeconds;

  /// « solo » ou « online ». Les anciennes entrées sont lues comme solo.
  final String mode;

  /// Résultats par joueur (partie en ligne) ; vide en solo.
  final List<PlayerResult> players;

  /// Partie arrêtée avant la fin (#2349) : ni victoire ni défaite.
  final bool abandoned;

  bool get isOnline => mode == kStatsModeOnline;

  Map<String, dynamic> toJson() => {
        'game': game,
        'playedAt': playedAt.toUtc().toIso8601String(),
        'won': won,
        'score': score,
        'mode': mode,
        if (abandoned) 'abandoned': true,
        if (difficulty != null) 'difficulty': difficulty,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        if (players.isNotEmpty)
          'players': [for (final p in players) p.toJson()],
      };

  /// Lit une entrée ; renvoie null si un champ obligatoire est absent ou invalide.
  static GameRecord? fromJson(Map<String, dynamic> json) {
    final game = json['game'];
    final playedAt = json['playedAt'];
    final won = json['won'];
    final score = json['score'];
    if (game is! String || playedAt is! String) return null;
    if (won is! bool || score is! int) return null;
    final date = DateTime.tryParse(playedAt);
    if (date == null) return null;
    final difficulty = json['difficulty'];
    final duration = json['durationSeconds'];
    final mode = json['mode'];
    final rawPlayers = json['players'];
    final players = <PlayerResult>[
      if (rawPlayers is List)
        for (final p in rawPlayers)
          if (p is Map<String, dynamic> && PlayerResult.fromJson(p) != null)
            PlayerResult.fromJson(p)!,
    ];
    return GameRecord(
      game: game,
      playedAt: date,
      won: won,
      score: score,
      difficulty: difficulty is String ? difficulty : null,
      durationSeconds: duration is int ? duration : null,
      mode: mode == kStatsModeOnline ? kStatsModeOnline : kStatsModeSolo,
      players: players,
      abandoned: json['abandoned'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GameRecord &&
      other.game == game &&
      other.playedAt == playedAt &&
      other.won == won &&
      other.score == score &&
      other.difficulty == difficulty &&
      other.durationSeconds == durationSeconds &&
      other.mode == mode &&
      other.abandoned == abandoned &&
      listEquals(other.players, players);

  @override
  int get hashCode => Object.hash(
        game,
        playedAt,
        won,
        score,
        difficulty,
        durationSeconds,
        mode,
        Object.hashAll(players),
        abandoned,
      );
}
