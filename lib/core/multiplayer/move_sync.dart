import 'dart:async';
import 'dart:math';

import '../../game/chkobba.dart';
import '../../game/chkobba_online.dart';
import '../../game/chkobba_turn_clock.dart';
import '../../game/common.dart';
import 'chkobba_online_rules.dart';
import 'move_log.dart';
import 'online_game_rules.dart';
import 'reveal_sync.dart';
import 'round_ack_sync.dart';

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

/// Redonne de la salle : quand les deux mains sont vides et que le paquet n'est pas épuisé,
/// les 6 cartes suivantes sont distribuées. Calculée dans le repère de la salle, sur l'état
/// partagé : chaque appareil obtient la même main, sans coup écrit (issue Chkobba en ligne).
ChkobbaState dealIfHandsEmpty(ChkobbaState state) {
  if (state.hands[Player.player]!.isNotEmpty ||
      state.hands[Player.opponent]!.isNotEmpty) {
    return state;
  }
  if (state.deck.isEmpty) return state;
  return dealHands(state);
}

/// Applique la redonne au résultat d'un coup. Renvoie le même objet si rien n'est distribué.
ChkobbaMoveResult dealAfterMove(ChkobbaMoveResult result) {
  final dealt = dealIfHandsEmpty(result.state);
  if (identical(dealt, result.state)) return result;
  return ChkobbaMoveResult(
    state: dealt,
    captured: result.captured,
    chkobba: result.chkobba,
    haya: result.haya,
    missed: result.missed,
  );
}

/// Où les coups sont écrits et lus (implémentation : firestore_move_store.dart).
abstract interface class MoveStore {
  Future<void> append(MoveRecord move);

  /// Coups d'index supérieur ou égal à [index] (écoute incrémentale, #1691).
  Stream<List<MoveRecord>> watchMovesFrom(int index);
}

/// Une partie en ligne vue depuis un appareil.
class OnlineMatch {
  OnlineMatch({
    required this.store,
    required this.myUid,
    required this.seats,
    required this.state,
    this.onIllegal,
    this.roundSeed = 0,
    this.reveals,
    this.acks,
    this.rules = chkobbaOnlineRules,
  });

  /// Règles de validation des coups (#2045). Défaut : la Chkobba.
  final OnlineGameRules<ChkobbaState, ChkobbaMove, MoveRejection,
      ChkobbaMoveResult> rules;

  /// Graine de la partie (donne agréée) : fixe la donne de chaque manche suivante (#1614).
  final int roundSeed;

  final MoveStore store;

  /// Révélation de la carte choisie (#1616). Null : pas de révélation (tests anciens).
  final RevealStore? reveals;

  /// Accords de fin de manche (#1844). Null : pas de salle à attendre, la manche part tout de suite.
  final RoundAckStore? acks;

  /// Vrai quand la manche est finie et que la suivante attend l'accord des deux joueurs (#1844).
  /// Les mains sont vides : aucun coup n'est possible avant la distribution.
  bool awaitingNextRound = false;

  /// Appelé quand la manche suivante est distribuée (accords reçus, ou coup reçu d'un
  /// appareil qui les a déjà vus). L'écran ferme alors le récapitulatif (#1844).
  void Function()? onRoundAdvanced;

  /// Identifiant de ce joueur, tel qu'écrit dans chaque coup.
  final String myUid;

  /// Place de chaque identifiant dans la partie.
  final Map<String, Player> seats;
  final void Function(Object error)? onIllegal;

  ChkobbaState state;

  /// Vrai quand le dernier coup appliqué était un coup automatique (temps écoulé).
  bool lastMoveAuto = false;

  /// Vrai quand le dernier coup appliqué a déclenché une redonne (mains vidées)
  /// ou le début d'une manche suivante.
  bool lastDealt = false;

  /// Manche terminée par le dernier coup (score de la salle), ou null (#1614).
  ChkobbaRoundScore? lastRound;

  /// Appelé après chaque coup appliqué, local ou reçu, avec sa place et son résultat (#1570).
  void Function(Player who, String cardId, ChkobbaMoveResult result)? onMove;

  /// Ordre, rejeu et envoi, communs à tous les jeux (#2361).
  final MoveLog _log = MoveLog();

  /// Nombre de coups déjà appliqués localement.
  int get applied => _log.applied;
  set applied(int value) => _log.applied = value;

  /// Joue un coup local : vérifié, appliqué, puis envoyé.
  /// Renvoie le motif de refus, ou null si le coup est parti.
  Future<MoveRejection?> play(String cardId, List<String> tableIds) async {
    final me = seats[myUid];
    if (me == null) throw StateError('joueur $myUid absent de la partie');
    final rejection = rules.validate(
      state,
      ChkobbaMove(who: me, cardId: cardId, tableIds: tableIds),
    );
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
    final resolved = rules.apply(
      state,
      ChkobbaMove(who: me, cardId: cardId, tableIds: tableIds, auto: auto),
    );
    final result = _settle(resolved);
    state = result.state;
    lastMoveAuto = auto;
    // Coup non envoyé : on revient à l'état d'avant. L'écran se resynchronise
    // avec [state] (voir OnlineChkobbaController).
    final sent = _log.commit(
      (index) => store.append(MoveRecord(
        index: index,
        playerId: myUid,
        cardId: cardId,
        tableIds: tableIds,
        auto: auto,
      )),
      undo: () => state = previous,
    );
    // Affiché tout de suite (#1676) : l'écriture part sans attendre le serveur.
    onMove?.call(me, cardId, result);
    await sent;
    return null;
  }

  /// Redonne en cours de manche, puis fin de manche (#1614). La fin de manche est scorée
  /// tout de suite, mais la manche suivante n'est distribuée qu'une fois les deux joueurs
  /// ont accepté le récapitulatif (#1844). Met à jour [lastDealt], [lastRound] et [awaitingNextRound].
  ChkobbaMoveResult _settle(ChkobbaMoveResult resolved) {
    lastRound = null;
    final dealt = dealAfterMove(resolved);
    lastDealt = !identical(dealt, resolved);
    final s = dealt.state;
    final roundOver = s.winner == null &&
        s.deck.isEmpty &&
        s.hands[Player.player]!.isEmpty &&
        s.hands[Player.opponent]!.isEmpty;
    if (!roundOver) return dealt;
    final scored = scoreRound(s);
    lastRound = scored;
    awaitingNextRound = scored.state.winner == null;
    return ChkobbaMoveResult(
      state: scored.state,
      captured: dealt.captured,
      chkobba: dealt.chkobba,
      haya: dealt.haya,
      missed: dealt.missed,
    );
  }

  /// Distribue la manche suivante, une fois les accords des deux joueurs reçus (#1844).
  /// Renvoie false si aucune manche n'attend. Même donne sur les deux appareils (graine partagée).
  bool advanceRound() {
    if (!awaitingNextRound) return false;
    awaitingNextRound = false;
    state = onlineNextRound(state, roundSeed);
    onRoundAdvanced?.call();
    return true;
  }

  /// Écrit l'accord de fin de manche de ce joueur pour la manche [round] (#1844).
  /// Sans [acks], ne fait rien.
  Future<void> acknowledgeRound(int round) async {
    final store = acks;
    if (store == null) return;
    await store.publish(RoundAckRecord(round: round, playerId: myUid));
  }

  /// Écoute les accords de la manche [round]. Null sans [acks].
  Stream<Set<String>>? watchRoundAcks(int round) => acks?.watchAcks(round);

  /// Applique les coups reçus, dans l'ordre. Un trou dans les index attend le coup manquant.
  /// Un coup illégal est signalé et n'est pas appliqué.
  void receive(List<MoveRecord> moves) {
    _log.replay<MoveRecord>(moves, (m) => m.index, (move) {
      // Un coup de la manche suivante n'existe qu'après les deux accords : la donne part avant lui (#1844).
      advanceRound();
      final who = seats[move.playerId];
      final rejection = who == null
          ? MoveRejection.cardNotInHand
          : rules.validate(
              state,
              ChkobbaMove(
                  who: who, cardId: move.cardId, tableIds: move.tableIds),
            );
      if (rejection != null || who == null) {
        final error = StateError(
          'coup illégal reçu de ${move.playerId} : ${rejection?.name}',
        );
        if (onIllegal != null) {
          onIllegal!(error);
          return false;
        }
        throw error;
      }
      final resolved = rules.apply(
        state,
        ChkobbaMove(
          who: who,
          cardId: move.cardId,
          tableIds: move.tableIds,
          auto: move.auto,
        ),
      );
      final result = _settle(resolved);
      state = result.state;
      lastMoveAuto = move.auto;
      onMove?.call(who, move.cardId, result);
      return true;
    });
  }

  /// Écoute la salle et applique les coups adverses au fur et à mesure.
  /// Ne demande que les coups pas encore appliqués (#1691) : pas de relecture de toute la salle.
  StreamSubscription<List<MoveRecord>> listen() {
    return store.watchMovesFrom(applied).listen(receive);
  }

  /// Montre la carte choisie à l'adversaire (#1616). Seul le joueur dont c'est le tour écrit.
  /// `null` efface la révélation. Sans [reveals], ne fait rien.
  Future<void> reveal(String? cardId) async {
    final store = reveals;
    if (store == null) return;
    final me = seats[myUid];
    final publish = cardId != null && me != null && state.turn == me;
    if (publish) {
      await store.publish(
        RevealRecord(index: applied, playerId: myUid, cardId: cardId),
      );
      _revealPublished = true;
      return;
    }
    // Rien à effacer : évite une écriture de suppression à chaque coup (#1691).
    if (!_revealPublished) return;
    _revealPublished = false;
    await store.publish(null);
  }

  /// Vrai quand une révélation de ce joueur est écrite dans la salle.
  bool _revealPublished = false;

  /// Écoute les révélations de la salle. Renvoie null sans [reveals].
  StreamSubscription<RevealRecord?>? listenReveal(
    void Function(RevealRecord? reveal) onReveal,
  ) {
    final store = reveals;
    if (store == null) return null;
    return store.watchReveal().listen(onReveal);
  }
}
