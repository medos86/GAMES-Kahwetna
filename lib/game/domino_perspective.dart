import 'common.dart';
import 'domino.dart';

/// Vue d'une partie Domino depuis une place (#2077).
///
/// La salle garde l'état dans son repère. Le joueur arrivé second voit les deux
/// joueurs échangés ([flipDominoState]). Chacun ne voit que sa main : la main
/// adverse et la pioche sont remplacées par des dos de pierre, en gardant le nombre.

/// Pierre face cachée : identifiant et valeurs inconnus.
const DominoTile dominoHiddenTile = DominoTile(id: 'hidden', a: -1, b: -1);

/// Échange les deux places (repère de la salle ↔ repère du second joueur).
/// Appliquée deux fois, rend l'état d'origine.
DominoState flipDominoState(DominoState s) {
  Map<Player, V> flip<V>(Map<Player, V> m) => {
        for (final e in m.entries) other(e.key): e.value,
      };
  return DominoState(
    hands: flip(s.hands),
    boneyard: s.boneyard,
    chain: s.chain,
    leftEnd: s.leftEnd,
    rightEnd: s.rightEnd,
    scores: flip(s.scores),
    turn: other(s.turn),
    consecutivePasses: s.consecutivePasses,
    roundWinner: s.roundWinner == null ? null : other(s.roundWinner!),
    matchWinner: s.matchWinner == null ? null : other(s.matchWinner!),
    pointsAwarded: s.pointsAwarded,
    targetScore: s.targetScore,
    round: s.round,
    roundHistory: [for (final r in s.roundHistory) flip(r)],
  );
}

/// Vue de [viewer] : sa main reste visible, la main adverse et la pioche sont masquées.
/// En fin de manche, les mains sont révélées.
DominoState maskDominoStateFor(DominoState s, Player viewer) {
  final over = s.roundWinner != null || s.matchWinner != null;
  final opponent = other(viewer);
  final opponentHand = s.hands[opponent]!;
  final hiddenHand = [for (final _ in opponentHand) dominoHiddenTile];
  final hiddenBoneyard = [for (final _ in s.boneyard) dominoHiddenTile];
  final hands = {
    viewer: s.hands[viewer]!,
    opponent: over ? opponentHand : hiddenHand,
  };
  final boneyard = over ? s.boneyard : hiddenBoneyard;
  return s.copyWith(hands: hands, boneyard: boneyard);
}
