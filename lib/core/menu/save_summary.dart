/// Résumé lisible d'une partie sauvegardée, affiché avant « Reprendre » (#2206).
class SaveSummary {
  const SaveSummary({this.myScore, this.opponentScore, this.target});

  /// Lit sans planter un état sauvegardé : champ absent ou abîmé → null.
  factory SaveSummary.fromJson(Map<String, dynamic> json) {
    int? asInt(Object? value) => value is num ? value.toInt() : null;
    final scores = json['scores'];
    return SaveSummary(
      myScore: scores is Map ? asInt(scores['player']) : null,
      opponentScore: scores is Map ? asInt(scores['opponent']) : null,
      target: asInt(json['targetScore']),
    );
  }

  final int? myScore;
  final int? opponentScore;
  final int? target;

  bool get hasScore => myScore != null && opponentScore != null;
}
