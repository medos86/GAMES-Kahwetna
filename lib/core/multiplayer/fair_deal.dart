import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../utils/js_compat.dart';

/// Mélange équitable par engagement (issue #1278).
///
/// Chaque joueur envoie d'abord un hachage de sa graine (engagement), puis
/// révèle sa graine. La donne dépend de toutes les graines : aucun joueur ne
/// peut la prévoir ni la choisir, car les graines des autres sont déjà
/// engagées avant que la sienne ne soit révélée.

/// Longueur d'une graine, en octets.
const int kSeedBytes = 16;

/// Génère une graine aléatoire, en hexadécimal.
String newSeedHex({Random? random}) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(kSeedBytes, (_) => rng.nextInt(256));
  return _toHex(bytes);
}

/// Engagement d'un joueur : SHA-256 de son identifiant et de sa graine.
String commitmentFor(String playerId, String seedHex) {
  return _toHex(sha256.convert(utf8.encode('$playerId|$seedHex')).bytes);
}

/// Vérifie qu'une graine révélée correspond à l'engagement reçu plus tôt.
bool verifyCommitment(String commitment, String playerId, String seedHex) {
  return commitment == commitmentFor(playerId, seedHex);
}

/// Graine commune : SHA-256 des graines révélées, triées par identifiant pour
/// que l'ordre de réception n'ait pas d'effet.
List<int> combinedSeedBytes(Map<String, String> revealedSeeds) {
  final ids = revealedSeeds.keys.toList()..sort();
  final joined = ids.map((id) => '$id=${revealedSeeds[id]}').join('\n');
  return sha256.convert(utf8.encode(joined)).bytes;
}

/// Flux pseudo-aléatoire dérivé de la graine commune : SHA-256 de la graine
/// suivi d'un compteur. Le résultat est identique sur tous les appareils.
class DeterministicStream {
  DeterministicStream(this._key);

  final List<int> _key;
  int _counter = 0;

  /// Nombre dans [0, 1), à 48 bits pour rester exact sur le web.
  double nextDouble() {
    final input = [
      ..._key,
      (_counter >> 24) & 0xff,
      (_counter >> 16) & 0xff,
      (_counter >> 8) & 0xff,
      _counter & 0xff,
    ];
    _counter++;
    final digest = sha256.convert(input).bytes;
    var value = 0;
    for (var i = 0; i < 6; i++) {
      value = value * 256 + digest[i];
    }
    return value / 281474976710656.0;
  }
}

/// Mélange une donne à partir des graines révélées de tous les joueurs.
/// La liste d'origine n'est pas modifiée.
List<T> fairShuffle<T>(List<T> deck, Map<String, String> revealedSeeds) {
  final stream = DeterministicStream(combinedSeedBytes(revealedSeeds));
  return shuffled(deck, stream.nextDouble);
}

/// Étapes d'une donne : engagements, puis révélations, puis mélange.
enum DealPhase { commit, reveal, done }

/// Déroulement d'une donne entre plusieurs joueurs.
class DealCeremony {
  DealCeremony({required Iterable<String> playerIds}) {
    _playerIds.addAll(playerIds.toSet().toList()..sort());
    if (_playerIds.isEmpty) {
      throw ArgumentError.value(playerIds, 'playerIds', 'aucun joueur');
    }
  }

  final List<String> _playerIds = [];
  final Map<String, String> _commitments = {};
  final Map<String, String> _seeds = {};

  /// Étape en cours.
  DealPhase get phase {
    if (_commitments.length < _playerIds.length) return DealPhase.commit;
    if (_seeds.length < _playerIds.length) return DealPhase.reveal;
    return DealPhase.done;
  }

  /// Enregistre l'engagement d'un joueur. Refusé si la graine d'un autre
  /// joueur est déjà révélée, ou si l'engagement existe déjà.
  void commit(String playerId, String commitment) {
    _requirePhase(DealPhase.commit);
    _requireKnown(playerId);
    if (_commitments.containsKey(playerId)) {
      throw StateError('engagement déjà reçu pour $playerId');
    }
    _commitments[playerId] = commitment;
  }

  /// Enregistre la graine révélée d'un joueur. Refusé si elle ne correspond
  /// pas à son engagement.
  void reveal(String playerId, String seedHex) {
    _requirePhase(DealPhase.reveal);
    _requireKnown(playerId);
    if (_seeds.containsKey(playerId)) {
      throw StateError('graine déjà révélée pour $playerId');
    }
    final commitment = _commitments[playerId]!;
    if (!verifyCommitment(commitment, playerId, seedHex)) {
      throw StateError('la révélation de $playerId ne correspond pas');
    }
    _seeds[playerId] = seedHex;
  }

  /// Mélange la donne. Possible seulement quand toutes les graines sont
  /// révélées.
  List<T> shuffleDeck<T>(List<T> deck) {
    _requirePhase(DealPhase.done);
    return fairShuffle(deck, Map.unmodifiable(_seeds));
  }

  void _requirePhase(DealPhase expected) {
    if (phase != expected) {
      throw StateError(
        'étape ${expected.name} attendue, étape actuelle : ${phase.name}',
      );
    }
  }

  void _requireKnown(String playerId) {
    if (!_playerIds.contains(playerId)) {
      throw ArgumentError.value(playerId, 'playerId', 'joueur inconnu');
    }
  }
}

/// Résultat de la vérification d'un coup par l'hôte.
class MoveVerdict {
  const MoveVerdict.accepted()
      : accepted = true,
        reason = null;

  const MoveVerdict.rejected(this.reason) : accepted = false;

  final bool accepted;
  final String? reason;
}

/// Arbitre de la partie. Seul l'hôte (celui qui a créé la partie) l'exécute :
/// il tient les mains et l'ordre de jeu, et valide chaque coup.
class HostReferee {
  HostReferee({
    required this.hostId,
    required List<String> seatOrder,
    required Map<String, List<String>> hands,
  }) {
    _seatOrder.addAll(seatOrder);
    for (final entry in hands.entries) {
      _hands[entry.key] = List<String>.of(entry.value);
    }
    if (!_seatOrder.contains(hostId)) {
      throw ArgumentError.value(hostId, 'hostId', 'hôte absent de la partie');
    }
  }

  final String hostId;
  final List<String> _seatOrder = [];
  final Map<String, List<String>> _hands = {};
  int _turn = 0;

  /// Joueur dont c'est le tour.
  String get currentPlayer => _seatOrder[_turn];

  /// Cartes restantes d'un joueur.
  List<String> handOf(String playerId) {
    return List.unmodifiable(_hands[playerId] ?? const <String>[]);
  }

  /// Valide un coup : joueur connu, son tour, carte dans sa main. Un coup
  /// accepté retire la carte de la main et passe le tour.
  MoveVerdict validateMove(String playerId, String cardId) {
    final hand = _hands[playerId];
    if (hand == null) {
      return const MoveVerdict.rejected('joueur inconnu');
    }
    if (playerId != currentPlayer) {
      return const MoveVerdict.rejected("ce n'est pas le tour de ce joueur");
    }
    final index = hand.indexOf(cardId);
    if (index < 0) {
      return const MoveVerdict.rejected('carte absente de la main');
    }
    hand.removeAt(index);
    _turn = (_turn + 1) % _seatOrder.length;
    return const MoveVerdict.accepted();
  }
}

String _toHex(List<int> bytes) {
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
