part of '../coinche_screen.dart';

/// Médaillon d'un coin, agrandi quand c'est le tour de son siège (#1004).
class _CornerAvatar extends StatelessWidget {
  const _CornerAvatar({
    required this.seat,
    required this.round,
    required this.avatarId,
    required this.name,
  });

  final Seat seat;
  final RoundState round;
  final String avatarId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final active = round.turn == seat &&
        (round.phase == CoinchePhase.bidding ||
            round.phase == CoinchePhase.playing);
    return ReactionAnchor(
      seat: seat.index,
      onLeft: seat == Seat.east,
      child: TurnAvatar(
        tone: coincheSeatRingColor(seat),
        active: active,
        avatarId: avatarId,
        state: gameAvatarState(
          seat: seat.index,
          finished: round.phase == CoinchePhase.done,
          winners: coincheWinnerSeats(round),
        ),
        semanticLabel: name,
        baseSize: coincheAvatarSize(active: false),
        activeSize: coincheAvatarSize(active: true),
      ),
    );
  }
}

/// Coin de l'annonce : atout et contrat. L'avatar de l'annonceur est affiché dans le panneau (#1186).
