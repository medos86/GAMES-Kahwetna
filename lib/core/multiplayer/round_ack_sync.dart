/// Accord de fin de manche (issues #1844, #1845).
///
/// Chaque joueur confirme qu'il a fermé le récapitulatif de la manche, par OK ou au bout
/// de 10 secondes. La manche suivante n'est distribuée qu'une fois les deux accords reçus.
class RoundAckRecord {
  const RoundAckRecord({
    required this.round,
    required this.playerId,
  });

  /// Numéro de la manche qui vient de se terminer.
  final int round;

  final String playerId;

  Map<String, dynamic> toJson() => {
        'round': round,
        'playerId': playerId,
      };

  /// Lève [FormatException] si la donnée reçue n'est pas un accord valide.
  factory RoundAckRecord.fromJson(Map<String, dynamic> json) {
    final round = json['round'];
    final playerId = json['playerId'];
    if (round is! int || playerId is! String) {
      throw FormatException('accord mal formé : $json');
    }
    return RoundAckRecord(round: round, playerId: playerId);
  }
}

/// Où les accords sont écrits et lus (implémentation : firestore_round_ack_store.dart).
abstract interface class RoundAckStore {
  /// Écrit l'accord de ce joueur. Un accord déjà écrit n'est pas réécrit.
  Future<void> publish(RoundAckRecord ack);

  /// Identifiants des joueurs qui ont accepté la fin de la manche [round].
  Stream<Set<String>> watchAcks(int round);
}
