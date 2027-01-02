// Règles de la Coinche en ligne (#2363), branchées sur la synchronisation générique.
import '../../game/coinche.dart';
import '../../game/common.dart';
import 'move_envelope.dart';
import 'online_game_rules.dart';

/// Le siège d'un coup est l'indice de [Seat]. Le ramassage du pli et la donne
/// suivante ne voyagent pas : chaque appareil les fait à son rythme ([advance]).
class CoincheOnlineRules extends BotGameRules<CoincheGame> {
  const CoincheOnlineRules();

  @override
  int? turnOf(CoincheGame state) =>
      isOver(state) || isWaiting(state) ? null : state.round.turn?.index;

  @override
  bool isWaiting(CoincheGame state) {
    final round = state.round;
    return !isOver(state) &&
        (round.phase == CoinchePhase.done ||
            round.phase == CoinchePhase.redeal ||
            round.trick.length == 4);
  }

  @override
  CoincheGame advance(CoincheGame state) => isWaiting(state)
      ? state.apply(
          state.round.trick.length == 4
              ? const CoincheCollect()
              : const CoincheDeal(),
        )
      : state;

  CoincheAction? _action(MoveEnvelope move) {
    try {
      final action = CoincheAction.fromJson({
        ...move.payload,
        'type': move.kind,
      });
      // Les étapes de la table ne sont pas des coups de joueur.
      return action is CoincheCall || action is CoinchePlayCard ? action : null;
    } catch (_) {
      // Donnée reçue du réseau : tout ce qui ne se lit pas est refusé.
      return null;
    }
  }

  @override
  String? validate(CoincheGame state, MoveEnvelope move) {
    final action = _action(move);
    if (action == null) return 'coup mal formé';
    return identical(state.apply(action), state) ? 'coup illégal' : null;
  }

  @override
  CoincheGame apply(CoincheGame state, MoveEnvelope move) =>
      state.apply(_action(move)!);

  @override
  bool isOver(CoincheGame state) => state.match.winner != null;

  @override
  List<BotMove> botMoves(
    CoincheGame state, {
    required AiLevel level,
    required RandomDouble random,
  }) {
    final action = coincheAiAction(
      state.round,
      level: level,
      randomPlay: level == AiLevel.facile,
      random: random,
    );
    if (action == null) return const [];
    final json = action.toJson();
    return [(kind: json.remove('type')! as String, payload: json)];
  }
}
