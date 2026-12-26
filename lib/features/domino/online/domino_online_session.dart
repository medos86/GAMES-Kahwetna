import 'dart:async';

import '../../../core/multiplayer/deal_flow.dart';
import '../../../core/multiplayer/deal_sync.dart';
import '../../../core/multiplayer/domino_deal.dart';
import '../../../core/multiplayer/domino_move_sync.dart';

/// Lance une partie de Domino en ligne une fois la salle pleine (#2079).
///
/// Chaque appareil fait la donne avec l'autre (engagement, puis révélation), puis
/// reçoit la même manche : la partie est prête à recevoir les coups.
Future<DominoOnlineMatch> startOnlineDomino({
  required DealStore dealStore,
  required DominoMoveStore moveStore,
  required String myUid,
  required List<String> players,
  int targetScore = 50,
  Duration timeout = kDealTimeout,
  Future<void> Function()? join,
  Future<void> Function()? leave,
  Stream<String?>? forfeits,
}) async {
  final state = await startOnlineDominoRound(
    store: dealStore,
    myUid: myUid,
    players: players,
    targetScore: targetScore,
    timeout: timeout,
  );
  // Présence publiée une fois la donne faite (#2241). Un échec n'empêche pas de jouer.
  if (join != null) unawaited(join().catchError((_) {}));
  return DominoOnlineMatch(
    store: moveStore,
    myUid: myUid,
    players: players,
    state: state,
  )
    ..onLeave = leave
    ..forfeits = forfeits;
}
