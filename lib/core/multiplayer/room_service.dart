import 'dart:math';

import 'network_guard.dart';
import 'room_code.dart';

/// Nombre de joueurs par salle en ligne par défaut (Chkobba : 2 joueurs).
/// Doit rester égal à `chkobbaGame.playerCount` (vérifié dans online_game_test).
const int kRoomPlayerCount = 2;

/// Issue d'une tentative pour rejoindre une salle.
enum JoinOutcome { joined, rejoined, full, notFound, invalidCode }

/// Décision pure : que se passe-t-il si [uid] rejoint une salle avec ces [players] ?
/// [players] vaut null si la salle n'existe pas. Un joueur déjà présent revient dans sa salle.
JoinOutcome decideJoin(
  List<String>? players,
  String uid, {
  int playerCount = kRoomPlayerCount,
}) {
  if (players == null) return JoinOutcome.notFound;
  if (players.contains(uid)) return JoinOutcome.rejoined;
  if (players.length >= playerCount) return JoinOutcome.full;
  return JoinOutcome.joined;
}

/// Accès aux salles. L'implémentation réelle est dans firestore_roomgateway.dart.
abstract interface class RoomGateway {
  /// Crée la salle si ce code est libre. Renvoie false si le code est déjà pris.
  /// [playerId] est l'identifiant interne du joueur, jamais affiché (#1635).
  /// [name] est le pseudo, écrit dans la salle pour les récents (#1638).
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  });

  /// Fait rejoindre la salle si elle a une place libre.
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  );

  /// Supprime la salle (table annulée par son hôte, #1637).
  Future<void> deleteRoom(String code);
}

/// Refus d'un défi par le destinataire (#1975) : la salle reste, marquée `declined`,
/// pour que l'expéditeur voie un refus explicite.
abstract interface class RoomDecliner {
  Future<void> decline(String code);
}

/// Solde de pièces insuffisant pour entrer dans une salle (#1905).
/// Une invitation est déjà en attente : la réservation de 10 pièces est active (#1965).
class InvitePendingException implements Exception {
  const InvitePendingException();
}

class NotEnoughCoinsException implements Exception {
  const NotEnoughCoinsException();
}

/// Aucun code libre trouvé après plusieurs tirages.
class RoomCodeUnavailableException implements Exception {
  const RoomCodeUnavailableException();
}

class RoomService {
  RoomService({
    required this.gateway,
    this.random,
    this.maxAttempts = 5,
  });

  final RoomGateway gateway;
  final Random? random;
  final int maxAttempts;

  /// Crée une salle et renvoie son code.
  Future<String> createRoom(
    String uid,
    String playerId, {
    String name = '',
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final code = generateRoomCode(random: random);
      try {
        if (await gateway.createRoom(
          code,
          uid,
          playerId,
          name,
          gameId: gameId,
          target: target,
          payAll: payAll,
        )) {
          return code;
        }
      } on ConnectionLostException {
        // Le serveur a pu créer la salle avant la coupure : on la supprime, ce qui
        // libère la réservation de pièces (#1982).
        await _releaseQuietly(code);
        rethrow;
      }
    }
    throw const RoomCodeUnavailableException();
  }

  /// Rejoint une salle par son code, tel que le joueur l'a tapé.
  /// Un code mal formé n'atteint jamais la base.
  Future<JoinOutcome> joinRoom(
    String rawCode,
    String uid,
    String playerId, {
    String name = '',
  }) async {
    if (!isValidRoomCode(rawCode)) return JoinOutcome.invalidCode;
    return gateway.joinRoom(normalizeRoomCode(rawCode), uid, playerId, name);
  }

  /// Supprime une salle sans lever d'erreur : sert à rattraper une création interrompue.
  Future<void> _releaseQuietly(String code) async {
    try {
      await gateway.deleteRoom(code);
    } catch (_) {
      return;
    }
  }

  /// Annule une table en attente : la salle disparaît.
  Future<void> cancelRoom(String code) => gateway.deleteRoom(code);
}
