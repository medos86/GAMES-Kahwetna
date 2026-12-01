/// Résultat d'une partie terminée, quel que soit le jeu (#1240).
class GameRecord {
  const GameRecord({
    required this.game,
    required this.playedAt,
    required this.won,
    required this.score,
    this.difficulty,
    this.durationSeconds,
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

  Map<String, dynamic> toJson() => {
        'game': game,
        'playedAt': playedAt.toUtc().toIso8601String(),
        'won': won,
        'score': score,
        if (difficulty != null) 'difficulty': difficulty,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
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
    return GameRecord(
      game: game,
      playedAt: date,
      won: won,
      score: score,
      difficulty: difficulty is String ? difficulty : null,
      durationSeconds: duration is int ? duration : null,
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
      other.durationSeconds == durationSeconds;

  @override
  int get hashCode =>
      Object.hash(game, playedAt, won, score, difficulty, durationSeconds);
}
