import 'deal_sync.dart';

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
