import '../../core/reactions/reaction_mood.dart';
import '../../game/ludo.dart';

/// Réactions du Ludo (#763) : capture d'un pion.
Map<int, ReactionMood> ludoReactions(LudoState before, LudoState now) {
  final note = now.note;
  if (note is! CapturedNote || identical(note, before.note)) return const {};
  return {
    note.color.index: ReactionMood.laugh,
    for (final victim in note.victims) victim.index: ReactionMood.angry,
  };
}
