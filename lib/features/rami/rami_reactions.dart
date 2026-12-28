import '../../core/reactions/reaction_mood.dart';
import '../../game/rami.dart';

/// Réactions du Rami (#763) : paquet posé et défausse ramassée.
Map<int, ReactionMood> ramiReactions(RamiState before, RamiState now) {
  // La carte jetée est reprise par le suivant : défausse maladroite.
  if (before.takenId == null &&
      now.takenId != null &&
      before.turn == now.turn) {
    return {(now.turn + 3) % 4: ReactionMood.disgust};
  }
  final known = {for (final meld in before.table) meld.id};
  return {
    for (final meld in now.table)
      if (meld.owner >= 0 && !known.contains(meld.id))
        meld.owner: ReactionMood.laugh,
  };
}
