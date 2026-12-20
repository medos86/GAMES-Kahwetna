import '../../game/domino.dart';
import 'deal_flow.dart';
import 'deal_sync.dart';

/// Donne équitable des dominos en ligne (#2078).
///
/// Les 28 pierres passent par la même cérémonie que le Chkobba (engagement,
/// révélation, mélange) : les deux appareils obtiennent la même pioche, dans le
/// même ordre, et donc les mêmes mains et la même pioche.
///
/// La donne est écrite dans le repère de la salle : la première place reçoit la
/// main [Player.player], la seconde [Player.opponent]. Chaque appareil adapte
/// ensuite l'affichage à sa propre place (issue #2079).
Future<DominoState> startOnlineDominoRound({
  required DealStore store,
  required String myUid,
  required List<String> players,
  required int targetScore,
  Duration timeout = kDealTimeout,
}) async {
  final flow = DealFlow<DominoTile>(
    sync: DealSync(store: store, myId: myUid),
    store: store,
    playerIds: players,
    cards: dominoOrderedDeck(),
  );
  final tiles = await awaitDeck(flow, store.changes, timeout);
  return dominoRoundFromDeck(tiles, targetScore: targetScore);
}
