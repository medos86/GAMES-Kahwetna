import 'dart:convert';

/// Version du protocole de messages entre téléphones (issue #1277).
/// Tout message porte ce numéro ; une version inconnue est refusée.
const int kProtocolVersion = 1;

/// Erreur levée quand un message reçu ne respecte pas le protocole.
class ProtocolException implements Exception {
  const ProtocolException(this.message);

  final String message;

  @override
  String toString() => 'ProtocolException: $message';
}

/// Message de jeu échangé entre les appareils.
sealed class GameMessage {
  const GameMessage();

  /// Identifiant court du type, écrit dans le champ `t` de l'enveloppe.
  String get type;

  /// Contenu du message, écrit dans le champ `d` de l'enveloppe.
  Map<String, Object?> toJson();

  /// Reconstruit un message à partir de son type et de son contenu.
  static GameMessage fromJson(String type, Map<String, Object?> data) {
    switch (type) {
      case 'move':
        {
          final card = data['card'];
          if (card is! String || card.isEmpty) {
            throw const ProtocolException('carte manquante pour un coup');
          }
          return MoveMessage(cardId: card);
        }
      case 'draw':
        return const DrawMessage();
      case 'round_end':
        {
          final winner = data['winner'];
          if (winner is! String || winner.isEmpty) {
            throw const ProtocolException(
              'gagnant manquant en fin de manche',
            );
          }
          return RoundEndMessage(winnerId: winner);
        }
      case 'abandon':
        return const AbandonMessage();
      case 'ping':
        return const PingMessage();
      default:
        throw ProtocolException('type de message inconnu: $type');
    }
  }
}

/// Un joueur joue une carte.
class MoveMessage extends GameMessage {
  const MoveMessage({required this.cardId});

  final String cardId;

  @override
  String get type => 'move';

  @override
  Map<String, Object?> toJson() => {'card': cardId};
}

/// Un joueur pioche une carte.
class DrawMessage extends GameMessage {
  const DrawMessage();

  @override
  String get type => 'draw';

  @override
  Map<String, Object?> toJson() => const {};
}

/// Fin de manche, avec l'identifiant du gagnant.
class RoundEndMessage extends GameMessage {
  const RoundEndMessage({required this.winnerId});

  final String winnerId;

  @override
  String get type => 'round_end';

  @override
  Map<String, Object?> toJson() => {'winner': winnerId};
}

/// Un joueur abandonne la partie.
class AbandonMessage extends GameMessage {
  const AbandonMessage();

  @override
  String get type => 'abandon';

  @override
  Map<String, Object?> toJson() => const {};
}

/// Message de maintien de la connexion.
class PingMessage extends GameMessage {
  const PingMessage();

  @override
  String get type => 'ping';

  @override
  Map<String, Object?> toJson() => const {};
}

/// Message numéroté : le numéro de séquence permet de détecter les doublons
/// et de remettre les messages dans l'ordre.
class Envelope {
  const Envelope({required this.seq, required this.body});

  final int seq;
  final GameMessage body;
}

/// Encode une enveloppe en JSON compact.
String encodeEnvelope(Envelope envelope) {
  return jsonEncode({
    'v': kProtocolVersion,
    's': envelope.seq,
    't': envelope.body.type,
    'd': envelope.body.toJson(),
  });
}

/// Décode une enveloppe. Lève [ProtocolException] si le contenu est invalide,
/// tronqué ou dans une version inconnue.
Envelope decodeEnvelope(String raw) {
  final Object? parsed;
  try {
    parsed = jsonDecode(raw);
  } on FormatException catch (e) {
    throw ProtocolException('JSON invalide: ${e.message}');
  }
  if (parsed is! Map<String, Object?>) {
    throw const ProtocolException('le message n\'est pas un objet');
  }
  final version = parsed['v'];
  if (version != kProtocolVersion) {
    throw ProtocolException('version de protocole non supportée: $version');
  }
  final seq = parsed['s'];
  if (seq is! int || seq < 0) {
    throw const ProtocolException('numéro de séquence invalide');
  }
  final type = parsed['t'];
  if (type is! String) {
    throw const ProtocolException('type de message manquant');
  }
  final data = parsed['d'];
  if (data is! Map<String, Object?>) {
    throw const ProtocolException('contenu de message manquant');
  }
  return Envelope(seq: seq, body: GameMessage.fromJson(type, data));
}

/// Remet les enveloppes dans l'ordre de séquence.
///
/// Un message attendu plus tard est gardé en mémoire ; un doublon ou un
/// message déjà traité est ignoré.
class SequenceReorderer {
  SequenceReorderer({int firstSeq = 1}) : _next = firstSeq;

  int _next;
  final Map<int, Envelope> _buffer = {};

  /// Numéro du prochain message attendu.
  int get nextExpected => _next;

  /// Ajoute une enveloppe et renvoie les messages désormais prêts, dans
  /// l'ordre.
  List<Envelope> accept(Envelope envelope) {
    if (envelope.seq < _next || _buffer.containsKey(envelope.seq)) {
      return const [];
    }
    _buffer[envelope.seq] = envelope;
    final ready = <Envelope>[];
    while (_buffer.containsKey(_next)) {
      ready.add(_buffer.remove(_next)!);
      _next++;
    }
    return ready;
  }
}
