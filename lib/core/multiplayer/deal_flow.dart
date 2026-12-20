import 'dart:async';

import 'deal_sync.dart';

/// Délai max pour que la donne soit complète. Pas d'interrogation : on écoute la salle (#1690).
const Duration kDealTimeout = Duration(seconds: 30);

/// Attend la donne complète. Chaque changement de la salle relance [DealFlow.advance],
/// une seule fois à la fois, pour qu'un engagement ne soit jamais écrit deux fois.
/// Partagé par le Chkobba et le Domino en ligne (#2078).
Future<List<T>> awaitDeck<T>(
  DealFlow<T> flow,
  Stream<void> changes,
  Duration timeout,
) async {
  final first = await flow.advance();
  if (first != null) return first;
  final ready = Completer<List<T>>();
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

/// Étapes de la donne d'un joueur (issue #1558) : engagement, attente, révélation.
///
/// La graine n'est révélée qu'une fois que tous les joueurs ont engagé la leur :
/// sinon le dernier à s'engager pourrait choisir sa graine en connaissant la nôtre.
class DealFlow<T> {
  DealFlow({
    required this.sync,
    required this.store,
    required this.playerIds,
    required this.cards,
  });

  final DealSync sync;
  final DealStore store;
  final List<String> playerIds;
  final List<T> cards;

  bool _committed = false;
  bool _revealed = false;

  /// Fait avancer la donne d'un pas. Renvoie la donne mélangée quand elle est prête,
  /// sinon null (il faut rappeler plus tard).
  Future<List<T>?> advance() async {
    if (!_committed) {
      await sync.commit();
      _committed = true;
    }
    if (!_revealed) {
      final records = await store.readAll();
      final everyoneCommitted = playerIds.every(
        (id) => records[id]?.commitment != null,
      );
      if (!everyoneCommitted) return null;
      await sync.reveal();
      _revealed = true;
    }
    return sync.deck(playerIds: playerIds, cards: cards);
  }
}
