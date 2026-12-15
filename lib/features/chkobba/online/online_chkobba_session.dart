import 'dart:async';

import '../../../core/multiplayer/deal_flow.dart';
import '../../../core/multiplayer/deal_sync.dart';
import '../../../core/multiplayer/move_sync.dart';
import '../../../core/multiplayer/reconnect_machine.dart';
import '../../../core/multiplayer/reveal_sync.dart';
import '../../../core/multiplayer/round_ack_sync.dart';
import '../../../game/chkobba.dart';
import '../../../game/chkobba_online.dart';
import '../../../game/common.dart';
import 'online_chkobba_controller.dart';

/// Lance une partie de Chkobba en ligne, une fois la salle pleine (issue #1570).
///
/// Chaque appareil : fait la donne équitable avec l'autre (engagement, puis
/// révélation), puis crée sa partie à partir du même paquet mélangé.
typedef OnlineChkobbaStarter = Future<OnlineChkobbaController> Function(
  String code,
  String myUid,
  List<String> players,
);

/// Délai max pour que la donne soit complète. Pas d'interrogation : on écoute la salle (#1690).
const Duration kDealTimeout = Duration(seconds: 30);

/// Attend la donne complète. Chaque changement de la salle relance [DealFlow.advance],
/// une seule fois à la fois, pour qu'un engagement ne soit jamais écrit deux fois.
Future<List<ChkobbaCard>> _awaitDeck(
  DealFlow<ChkobbaCard> flow,
  Stream<void> changes,
  Duration timeout,
) async {
  final first = await flow.advance();
  if (first != null) return first;
  final ready = Completer<List<ChkobbaCard>>();
  var queue = Future<void>.value();
  // L'abonnement reçoit l'état courant d'emblée : aucune écriture ne peut être manquée.
  final sub = changes.listen((_) {
    queue = queue.then((_) async {
      if (ready.isCompleted) return;
      try {
        final deck = await flow.advance();
        if (deck != null && !ready.isCompleted) ready.complete(deck);
      } catch (error, stack) {
        if (!ready.isCompleted) ready.completeError(error, stack);
      }
    });
  });
  try {
    return await ready.future.timeout(timeout);
  } finally {
    await sub.cancel();
  }
}

/// Crée le contrôleur en ligne de cet appareil. Ne dépend que des interfaces
/// de stockage : le test le fait tourner sans Firebase.
///
/// La place du premier arrivé est [Player.player] (repère de la salle) ; chaque
/// appareil voit ensuite la partie depuis sa propre place (voir OnlineChkobbaController).
Future<OnlineChkobbaController> startOnlineChkobba({
  required DealStore dealStore,
  required MoveStore moveStore,
  RevealStore? revealStore,
  RoundAckStore? ackStore,
  required String myUid,
  required List<String> players,
  int targetScore = chkobbaDefaultTarget,
  Duration timeout = kDealTimeout,
  Stream<bool>? onlineStatus,
  ReconnectPolicy policy = const ReconnectPolicy(),
}) async {
  final flow = DealFlow<ChkobbaCard>(
    sync: DealSync(store: dealStore, myId: myUid),
    store: dealStore,
    playerIds: players,
    cards: chkobbaOrderedDeck(),
  );

  final deck = await _awaitDeck(flow, dealStore.changes, timeout);

  final match = OnlineMatch(
    store: moveStore,
    myUid: myUid,
    seats: {for (final uid in players) uid: seatOf(players, uid)!},
    state: onlineStartState(deck, targetScore: targetScore),
    roundSeed: onlineRoundSeed(deck),
    reveals: revealStore,
    acks: ackStore,
  );
  return OnlineChkobbaController(
    match: match,
    targetScore: targetScore,
    onlineStatus: onlineStatus,
    policy: policy,
    opponentMoveDelay: kOpponentMoveDelay,
  );
}
