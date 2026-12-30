// Enveloppe d'un coup, commune à tous les jeux (#2361).
import 'dart:convert';

/// Un coup écrit dans la salle. Seul le coup voyage, jamais l'état de la partie :
/// chaque appareil le rejoue avec les mêmes règles.
class MoveEnvelope {
  const MoveEnvelope({
    required this.index,
    required this.playerId,
    required this.seat,
    required this.kind,
    this.payload = const {},
    this.auto = false,
  });

  /// Numéro du coup dans la partie, à partir de 0.
  final int index;

  /// Qui l'a écrit : le joueur du siège, ou l'hôte pour un bot.
  final String playerId;

  /// Siège qui joue.
  final int seat;

  /// Nature du coup, propre au jeu : annonce, passe, pioche, pose, défausse…
  final String kind;

  /// Détails du coup (valeurs JSON).
  final Map<String, Object?> payload;

  /// Vrai quand le coup a été joué à la place du joueur (temps écoulé).
  final bool auto;

  /// Le détail est un texte JSON : Realtime Database efface les listes et les
  /// objets vides, et transforme certaines listes en objets.
  Map<String, dynamic> toJson() => {
        'index': index,
        'playerId': playerId,
        'seat': seat,
        'kind': kind,
        'payload': jsonEncode(payload),
        'auto': auto,
      };

  /// Lève [FormatException] si la donnée reçue n'est pas un coup valide.
  factory MoveEnvelope.fromJson(Map<String, dynamic> json) {
    final index = json['index'];
    final playerId = json['playerId'];
    final seat = json['seat'];
    final kind = json['kind'];
    final raw = json['payload'];
    if (index is! int ||
        index < 0 ||
        playerId is! String ||
        seat is! int ||
        kind is! String ||
        raw is! String) {
      throw FormatException('coup mal formé : $json');
    }
    final payload = jsonDecode(raw);
    if (payload is! Map<String, dynamic>) {
      throw FormatException('détail de coup mal formé : $raw');
    }
    return MoveEnvelope(
      index: index,
      playerId: playerId,
      seat: seat,
      kind: kind,
      payload: payload,
      auto: json['auto'] == true,
    );
  }
}

/// Où les coups sont écrits et lus. Un index ne peut être écrit qu'une fois.
abstract interface class MoveEnvelopeStore {
  Future<void> append(MoveEnvelope move);

  /// Coups d'index supérieur ou égal à [index].
  Stream<List<MoveEnvelope>> watchMovesFrom(int index);
}
