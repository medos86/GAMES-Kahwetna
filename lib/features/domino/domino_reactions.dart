import '../../core/reactions/reaction_mood.dart';
import '../../game/common.dart';
import '../../game/domino.dart';

/// Réactions du Domino (#763) : joueur bloqué et double posé.
Map<int, ReactionMood> dominoReactions(DominoState before, DominoState now) {
  // « Passe » : le joueur dont c'était le tour n'a rien pu poser.
  if (now.consecutivePasses > before.consecutivePasses) {
    return {before.turn.index: ReactionMood.thinking};
  }
  if (now.chain.length == before.chain.length + 1) {
    final known = {for (final tile in before.chain) tile.id};
    final placed = now.chain.where((tile) => !known.contains(tile.id));
    if (placed.any((tile) => tile.a == tile.b)) {
      return {before.turn.index: ReactionMood.laugh};
    }
  }
  return const {};
}
