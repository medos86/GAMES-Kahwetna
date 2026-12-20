import '../../game/common.dart';
import '../../game/domino.dart';
import 'online_game_rules.dart';

/// Coup Domino tel qu'il circule en ligne (#2076).
sealed class DominoMove {
  const DominoMove(this.who);

  final Player who;
}

/// Pose une pierre sur un bout de la chaîne.
class DominoPlay extends DominoMove {
  const DominoPlay(super.who, this.tileId, this.side);

  final String tileId;
  final DominoSide side;
}

/// Pioche une pierre dans la pioche.
class DominoDraw extends DominoMove {
  const DominoDraw(super.who);
}

/// Passe son tour.
class DominoPass extends DominoMove {
  const DominoPass(super.who);
}

/// Règles de Domino branchées sur l'interface générique (#2076).
/// Le résultat est l'état complet : la raison de refus est un message court.
class DominoOnlineRules
    implements OnlineGameRules<DominoState, DominoMove, String, DominoState> {
  const DominoOnlineRules();

  @override
  String? validate(DominoState state, DominoMove move) {
    if (state.roundWinner != null || state.matchWinner != null) {
      return 'Partie terminée';
    }
    if (state.turn != move.who) return "Ce n'est pas ton tour";
    if (move is DominoPlay) {
      final hand = state.hands[move.who]!;
      final tile = hand.where((t) => t.id == move.tileId);
      if (tile.isEmpty) return 'Pierre absente de ta main';
      if (!canPlace(tile.first, state, move.side)) return 'Pierre non jouable';
    }
    return null;
  }

  @override
  DominoState apply(DominoState state, DominoMove move) => switch (move) {
        DominoPlay(:final who, :final tileId, :final side) =>
          playDomino(state, who, tileId, side),
        DominoDraw(:final who) => drawDomino(state, who),
        DominoPass(:final who) => passDomino(state, who),
      };

  @override
  DominoState stateOf(DominoState result) => result;

  @override
  bool isOver(DominoState state) => state.matchWinner != null;
}

const DominoOnlineRules dominoOnlineRules = DominoOnlineRules();
