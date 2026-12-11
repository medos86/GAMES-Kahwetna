/// Carte choisie et montrée par le joueur dont c'est le tour, avant son coup (issue #1616).
///
/// Équivalent en ligne de la phase 1 du solo : l'adversaire voit la carte dans sa main.
/// [index] est le numéro du coup à venir : une révélation périmée (coup déjà joué) est ignorée.
class RevealRecord {
  const RevealRecord({
    required this.index,
    required this.playerId,
    required this.cardId,
  });

  final int index;
  final String playerId;
  final String cardId;

  Map<String, dynamic> toJson() => {
        'index': index,
        'playerId': playerId,
        'cardId': cardId,
      };

  /// Lève [FormatException] si la donnée reçue n'est pas une révélation valide.
  factory RevealRecord.fromJson(Map<String, dynamic> json) {
    final index = json['index'];
    final playerId = json['playerId'];
    final cardId = json['cardId'];
    if (index is! int || playerId is! String || cardId is! String) {
      throw FormatException('révélation mal formée : $json');
    }
    return RevealRecord(index: index, playerId: playerId, cardId: cardId);
  }
}

/// Où la révélation courante est écrite et lue (implémentation : firestore_move_store.dart).
/// `publish(null)` efface la révélation.
abstract interface class RevealStore {
  Future<void> publish(RevealRecord? reveal);

  Stream<RevealRecord?> watchReveal();
}
