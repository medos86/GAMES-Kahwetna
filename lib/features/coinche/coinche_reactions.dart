import '../../core/reactions/reaction_mood.dart';
import '../../game/coinche.dart';
import 'coinche_avatars.dart';

/// Réactions de la Belote (#763) : fin de manche et annonce contrée.
Map<int, ReactionMood> coincheReactions(RoundState before, RoundState now) {
  if (before.phase != CoinchePhase.done && now.phase == CoinchePhase.done) {
    final winners = coincheWinnerSeats(now);
    if (winners.isEmpty) return const {};
    return {
      for (final seat in Seat.values)
        seat.index: winners.contains(seat.index)
            ? ReactionMood.kiss
            : ReactionMood.cry,
    };
  }
  final contract = now.contract;
  if (contract != null &&
      before.contract?.multiplier == 1 &&
      contract.multiplier == 2) {
    return {contract.seat.index: ReactionMood.angry};
  }
  return const {};
}
