import '../../game/chkobba.dart';
import '../../game/common.dart';
import 'move_sync.dart';
import 'online_game_rules.dart';

/// Coup Chkobba tel qu'il circule en ligne (#2045).
class ChkobbaMove {
  const ChkobbaMove({
    required this.who,
    required this.cardId,
    required this.tableIds,
    this.auto = false,
  });

  final Player who;
  final String cardId;
  final List<String> tableIds;

  /// Vrai quand le coup a été joué à la place du joueur (temps écoulé).
  final bool auto;
}

/// Règles de la Chkobba branchées sur l'interface générique (#2045, #2051).
class ChkobbaOnlineRules
    implements
        OnlineGameRules<ChkobbaState, ChkobbaMove, MoveRejection,
            ChkobbaMoveResult> {
  const ChkobbaOnlineRules();

  @override
  MoveRejection? validate(ChkobbaState state, ChkobbaMove move) =>
      checkMove(state, move.who, move.cardId, move.tableIds);

  @override
  ChkobbaMoveResult apply(ChkobbaState state, ChkobbaMove move) => resolveMove(
        state,
        move.who,
        move.cardId,
        move.tableIds,
        auto: move.auto,
      );

  @override
  ChkobbaState stateOf(ChkobbaMoveResult result) => result.state;

  @override
  bool isOver(ChkobbaState state) => state.winner != null;
}

const ChkobbaOnlineRules chkobbaOnlineRules = ChkobbaOnlineRules();
