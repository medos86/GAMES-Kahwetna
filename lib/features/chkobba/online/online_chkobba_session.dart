import 'dart:async';

import '../../../core/multiplayer/deal_flow.dart';
import '../../../core/multiplayer/deal_sync.dart';
import '../../../core/multiplayer/move_sync.dart';
import '../../../core/multiplayer/reconnect_machine.dart';
import '../../../core/multiplayer/reveal_sync.dart';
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

/// Délai entre deux lectures de la donne tant que l'autre n'a pas encore joué son rôle.
const Duration kDealPollInterval = Duration(seconds: 1);

/// Nombre de lectures avant d'abandonner la donne.
const int kDealMaxAttempts = 30;

/// Crée le contrôleur en ligne de cet appareil. Ne dépend que des interfaces
/// de stockage : le test le fait tourner sans Firebase.
///
/// La place du premier arrivé est [Player.player] (repère de la salle) ; chaque
/// appareil voit ensuite la partie depuis sa propre place (voir OnlineChkobbaController).
Future<OnlineChkobbaController> startOnlineChkobba({
  required DealStore dealStore,
  required MoveStore moveStore,
  RevealStore? revealStore,
  required String myUid,
  required List<String> players,
  int targetScore = chkobbaDefaultTarget,
  Duration pollInterval = kDealPollInterval,
  int maxAttempts = kDealMaxAttempts,
  Stream<bool>? onlineStatus,
  ReconnectPolicy policy = const ReconnectPolicy(),
}) async {
  final flow = DealFlow<ChkobbaCard>(
    sync: DealSync(store: dealStore, myId: myUid),
    store: dealStore,
    playerIds: players,
    cards: chkobbaOrderedDeck(),
  );

  List<ChkobbaCard>? deck;
  for (var attempt = 0; attempt < maxAttempts && deck == null; attempt++) {
    deck = await flow.advance();
    if (deck == null) await Future<void>.delayed(pollInterval);
  }
  if (deck == null) {
    throw TimeoutException('donne non prête après $maxAttempts lectures');
  }

  final match = OnlineMatch(
    store: moveStore,
    myUid: myUid,
    seats: {for (final uid in players) uid: seatOf(players, uid)!},
    state: onlineStartState(deck, targetScore: targetScore),
    roundSeed: onlineRoundSeed(deck),
    reveals: revealStore,
  );
  return OnlineChkobbaController(
    match: match,
    targetScore: targetScore,
    onlineStatus: onlineStatus,
    policy: policy,
    opponentMoveDelay: kOpponentMoveDelay,
  );
}
