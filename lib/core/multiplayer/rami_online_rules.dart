// Règles du Rami en ligne (#2363), branchées sur la synchronisation générique.
import '../../game/common.dart';
import '../../game/rami.dart';
import 'move_envelope.dart';
import 'online_game_rules.dart';

/// La manche suivante ne voyage pas : chaque appareil la distribue depuis la graine
/// quand son joueur ferme le récapitulatif ([advance]).
class RamiOnlineRules extends BotGameRules<RamiState> {
  const RamiOnlineRules(this.seed);

  /// Graine commune de la partie.
  final int seed;

  @override
  int? turnOf(RamiState state) =>
      state.phase == RamiPhase.end ? null : state.turn;

  @override
  bool isWaiting(RamiState state) =>
      state.phase == RamiPhase.end && !isOver(state);

  @override
  RamiState advance(RamiState state) => isWaiting(state)
      ? applySeededRamiAction(state, const RamiNextRound(), seed)
      : state;

  RamiAction? _action(MoveEnvelope move) {
    try {
      final action = RamiAction.fromJson({...move.payload, 'type': move.kind});
      return action is RamiNextRound ? null : action;
    } catch (_) {
      // Donnée reçue du réseau : tout ce qui ne se lit pas est refusé.
      return null;
    }
  }

  @override
  String? validate(RamiState state, MoveEnvelope move) {
    final action = _action(move);
    if (action == null) return 'coup mal formé';
    return identical(applySeededRamiAction(state, action, seed), state)
        ? 'coup illégal'
        : null;
  }

  @override
  RamiState apply(RamiState state, MoveEnvelope move) =>
      applySeededRamiAction(state, _action(move)!, seed);

  @override
  bool isOver(RamiState state) => state.matchWinner != null;

  @override
  List<BotMove> botMoves(
    RamiState state, {
    required AiLevel level,
    required RandomDouble random,
  }) {
    var actions = aiActions(state, level, random);
    // Un bot repris au milieu d'une ouverture peut n'avoir aucun coup : il annule
    // ses poses et recommence son tour.
    if (actions.isEmpty &&
        !identical(applyRamiAction(state, const RamiCancel()), state)) {
      actions = const [RamiCancel()];
    }
    return [
      for (final action in actions)
        (kind: action.type, payload: {...action.data}),
    ];
  }
}
