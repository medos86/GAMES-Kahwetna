import 'dart:async';

import '../../game/chkobba.dart';
import '../../game/common.dart';

/// Synchronisation des coups en temps réel (issue #1346).
///
/// Chaque coup est vérifié selon les règles de la Chkobba avant d'être envoyé.
/// Les coups adverses sont revérifiés à la réception, dans l'ordre de leur index.

/// Un coup écrit dans la salle. [index] est le numéro du coup dans la partie.
class MoveRecord {
  const MoveRecord({
    required this.index,
    required this.playerId,
    required this.cardId,
    required this.tableIds,
  });

  final int index;
  final String playerId;
  final String cardId;
  final List<String> tableIds;

  Map<String, dynamic> toJson() => {
        'index': index,
        'playerId': playerId,
        'cardId': cardId,
        'tableIds': tableIds,
      };

  /// Lève [FormatException] si la donnée reçue n'est pas un coup valide.
  factory MoveRecord.fromJson(Map<String, dynamic> json) {
    final index = json['index'];
    final playerId = json['playerId'];
    final cardId = json['cardId'];
    final tableIds = json['tableIds'];
    if (index is! int ||
        playerId is! String ||
        cardId is! String ||
        tableIds is! List<dynamic> ||
        tableIds.any((id) => id is! String)) {
      throw FormatException('coup mal formé : $json');
    }
    return MoveRecord(
      index: index,
      playerId: playerId,
      cardId: cardId,
      tableIds: tableIds.cast<String>(),
    );
  }
}

/// Pourquoi un coup est refusé.
enum MoveRejection { notYourTurn, cardNotInHand, illegalCapture }

/// Vérifie un coup selon les règles de la Chkobba. Renvoie null si le coup est légal.
/// Une carte qui peut prendre doit prendre (capture obligatoire) : on ne pose pas à côté.
MoveRejection? checkMove(
  ChkobbaState state,
  Player who,
  String cardId,
  List<String> tableIds,
) {
  if (state.turn != who) return MoveRejection.notYourTurn;
  final inHand = state.hands[who]!.any((c) => c.id == cardId);
  if (!inHand) return MoveRejection.cardNotInHand;
  final options = getCaptureOptions(state, who, cardId);
  if (tableIds.isEmpty) {
    return options.isEmpty ? null : MoveRejection.illegalCapture;
  }
  final legal = options.any(
    (option) =>
        option.length == tableIds.length &&
        option.every((card) => tableIds.contains(card.id)),
  );
  return legal ? null : MoveRejection.illegalCapture;
}

/// Applique un coup déjà vérifié par [checkMove] et renvoie le résultat complet (#1570).
ChkobbaMoveResult applyMoveResult(
  ChkobbaState state,
  Player who,
  String cardId,
  List<String> tableIds,
) {
  return playCard(
    state,
    who,
    cardId,
    chosenIds: tableIds.isEmpty ? null : tableIds,
  );
}

/// Applique un coup déjà vérifié par [checkMove].
ChkobbaState applyMove(
  ChkobbaState state,
  Player who,
  String cardId,
  List<String> tableIds,
) =>
    applyMoveResult(state, who, cardId, tableIds).state;

/// Où les coups sont écrits et lus (implémentation : firestore_move_store.dart).
abstract interface class MoveStore {
  Future<void> append(MoveRecord move);

  Stream<List<MoveRecord>> watchMoves();
}

/// Une partie en ligne vue depuis un appareil.
class OnlineMatch {
  OnlineMatch({
    required this.store,
    required this.myUid,
    required this.seats,
    required this.state,
    this.onIllegal,
  });

  final MoveStore store;

  /// Identifiant de ce joueur, tel qu'écrit dans chaque coup.
  final String myUid;

  /// Place de chaque identifiant dans la partie.
  final Map<String, Player> seats;
  final void Function(Object error)? onIllegal;

  ChkobbaState state;

  /// Appelé après chaque coup appliqué, local ou reçu, avec sa place et son résultat (#1570).
  void Function(Player who, String cardId, ChkobbaMoveResult result)? onMove;

  /// Nombre de coups déjà appliqués localement.
  int applied = 0;

  /// Joue un coup local : vérifié, appliqué, puis envoyé.
  /// Renvoie le motif de refus, ou null si le coup est parti.
  Future<MoveRejection?> play(String cardId, List<String> tableIds) async {
    final me = seats[myUid];
    if (me == null) throw StateError('joueur $myUid absent de la partie');
    final rejection = checkMove(state, me, cardId, tableIds);
    if (rejection != null) return rejection;

    final previous = state;
    final index = applied;
    final result = applyMoveResult(state, me, cardId, tableIds);
    state = result.state;
    applied++;
    try {
      await store.append(MoveRecord(
        index: index,
        playerId: myUid,
        cardId: cardId,
        tableIds: tableIds,
      ));
    } catch (_) {
      // Coup non envoyé : on revient à l'état d'avant.
      state = previous;
      applied--;
      rethrow;
    }
    onMove?.call(me, cardId, result);
    return null;
  }

  /// Applique les coups reçus, dans l'ordre. Un trou dans les index attend le coup manquant.
  /// Un coup illégal est signalé et n'est pas appliqué.
  void receive(List<MoveRecord> moves) {
    final sorted = [...moves]..sort((a, b) => a.index.compareTo(b.index));
    for (final move in sorted) {
      if (move.index < applied) continue;
      if (move.index != applied) break;
      final who = seats[move.playerId];
      final rejection = who == null
          ? MoveRejection.cardNotInHand
          : checkMove(state, who, move.cardId, move.tableIds);
      if (rejection != null || who == null) {
        final error = StateError(
          'coup illégal reçu de ${move.playerId} : ${rejection?.name}',
        );
        if (onIllegal != null) {
          onIllegal!(error);
          return;
        }
        throw error;
      }
      final result = applyMoveResult(state, who, move.cardId, move.tableIds);
      state = result.state;
      applied++;
      onMove?.call(who, move.cardId, result);
    }
  }

  /// Écoute la salle et applique les coups adverses au fur et à mesure.
  StreamSubscription<List<MoveRecord>> listen() {
    return store.watchMoves().listen(receive);
  }
}
