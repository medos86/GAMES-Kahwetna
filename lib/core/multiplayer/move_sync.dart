import 'dart:async';
import 'dart:math';

import '../../game/chkobba.dart';
import '../../game/chkobba_turn_clock.dart';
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
    this.auto = false,
  });

  final int index;
  final String playerId;
  final String cardId;
  final List<String> tableIds;

  /// Vrai quand le coup a été joué à la place du joueur (temps écoulé) : sa prise est pénalisée.
  final bool auto;

  Map<String, dynamic> toJson() => {
        'index': index,
        'playerId': playerId,
        'cardId': cardId,
        'tableIds': tableIds,
        'auto': auto,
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
      auto: json['auto'] == true,
    );
  }
}

/// Pourquoi un coup est refusé.
enum MoveRejection { notYourTurn, cardNotInHand, illegalCapture }

/// Vérifie un coup selon les règles de la Chkobba. Renvoie null si le coup est légal.
/// Pas de capture obligatoire : une pose (sans carte du tapis) est toujours permise.
/// Une sélection du tapis doit être une prise légale pour la carte.
MoveRejection? checkMove(
  ChkobbaState state,
  Player who,
  String cardId,
  List<String> tableIds,
) {
  if (state.turn != who) return MoveRejection.notYourTurn;
  final inHand = state.hands[who]!.any((c) => c.id == cardId);
  if (!inHand) return MoveRejection.cardNotInHand;
  if (tableIds.isEmpty) return null;
  final options = getCaptureOptions(state, who, cardId);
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
  return playManual(state, who, cardId, tableIds);
}

/// Résultat d'un coup, local ou reçu. Un coup automatique (temps écoulé) pénalise sa prise.
/// Déterministe : chaque appareil obtient le même état à partir de la même donnée.
ChkobbaMoveResult resolveMove(
  ChkobbaState state,
  Player who,
  String cardId,
  List<String> tableIds, {
  bool auto = false,
}) {
  final result = applyMoveResult(state, who, cardId, tableIds);
  if (!auto) return result;
  return penalizeAutoCapture(
    result,
    before: state,
    who: who,
    cardId: cardId,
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

  /// Vrai quand le dernier coup appliqué était un coup automatique (temps écoulé).
  bool lastMoveAuto = false;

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
    return _commit(me, cardId, tableIds, auto: false);
  }

  /// Temps écoulé : joue à la place de ce joueur une carte au hasard (prise pénalisée si elle prend).
  /// Renvoie le motif de refus, ou null si le coup est parti.
  Future<MoveRejection?> playAuto(Random random) async {
    final me = seats[myUid];
    if (me == null) throw StateError('joueur $myUid absent de la partie');
    if (state.turn != me) return MoveRejection.notYourTurn;
    final move = autoMoveFor(state, me, random);
    if (move == null) return MoveRejection.cardNotInHand;
    return _commit(me, move.cardId, move.tableIds, auto: true);
  }

  Future<MoveRejection?> _commit(
    Player me,
    String cardId,
    List<String> tableIds, {
    required bool auto,
  }) async {
    final previous = state;
    final index = applied;
    final result = resolveMove(state, me, cardId, tableIds, auto: auto);
    state = result.state;
    applied++;
    try {
      await store.append(MoveRecord(
        index: index,
        playerId: myUid,
        cardId: cardId,
        tableIds: tableIds,
        auto: auto,
      ));
    } catch (_) {
      // Coup non envoyé : on revient à l'état d'avant.
      state = previous;
      applied--;
      rethrow;
    }
    lastMoveAuto = auto;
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
      final result = resolveMove(
        state,
        who,
        move.cardId,
        move.tableIds,
        auto: move.auto,
      );
      state = result.state;
      applied++;
      lastMoveAuto = move.auto;
      onMove?.call(who, move.cardId, result);
    }
  }

  /// Écoute la salle et applique les coups adverses au fur et à mesure.
  StreamSubscription<List<MoveRecord>> listen() {
    return store.watchMoves().listen(receive);
  }
}
