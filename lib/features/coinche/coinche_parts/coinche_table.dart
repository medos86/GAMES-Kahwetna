part of '../coinche_screen.dart';

class _Table extends StatelessWidget {
  const _Table({
    required this.controller,
    required this.cardWidth,
    required this.keyOf,
    required this.landing,
    required this.avatarIds,
    required this.seatNames,
    required this.footer,
    required this.me,
  });

  final CoincheController controller;
  final double cardWidth;
  final GlobalKey Function(String name) keyOf;
  final Set<String> landing;

  // Avatar de chaque siège, indexé par Seat (issue #554).
  final List<String> avatarIds;

  // Prénoms des adversaires, tirés au hasard à chaque partie (issue #770).
  final Map<Seat, String> seatNames;

  // Main du joueur, posée dans le même tapis (#838) : un seul grand tapis.
  final Widget footer;

  // Pseudo du joueur, affiché dans son coin (#1004).
  final String me;

  @override
  Widget build(BuildContext context) {
    final round = controller.round;
    final seats = controller.seats;
    // Sièges logiques affichés en haut, à gauche, à droite et en bas (#2360).
    final top = seats.seatOnScreen(Seat.north);
    final left = seats.seatOnScreen(Seat.west);
    final right = seats.seatOnScreen(Seat.east);
    final mine = seats.me;

    return Container(
      key: keyOf('table'),
      decoration: BoxDecoration(
        gradient: coincheFeltGradient(),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _frameColor, width: 6),
        boxShadow: [
          BoxShadow(
            color: _frameColor,
            spreadRadius: 3,
            blurRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CoincheFrameGauge(round: round, us: seats.myTeam),
          ),
          Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: KeyedSubtree(
                          key: keyOf('seat:${top.name}'),
                          child: _SeatInfo(
                            seat: top,
                            screen: Seat.north,
                            round: round,
                            name: coincheSeatName(seatNames, top, me, mine),
                            avatarId: avatarIds[top.index],
                          ),
                        ),
                      ),
                    ),
                    // Pendant l'annonce, ouest et est passent dans la bande haute (#2099) :
                    // le panneau d'enchères du bas ne recouvre plus leur avatar.
                    Align(
                      alignment: controller.isBiddingTurn
                          ? Alignment.topLeft
                          : Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 6,
                          top: controller.isBiddingTurn ? 8 : 0,
                        ),
                        child: KeyedSubtree(
                          key: keyOf('seat:${left.name}'),
                          child: _SeatInfo(
                            seat: left,
                            screen: Seat.west,
                            round: round,
                            name: coincheSeatName(seatNames, left, me, mine),
                            avatarId: avatarIds[left.index],
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: controller.isBiddingTurn
                          ? Alignment.topRight
                          : Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: 6,
                          top: controller.isBiddingTurn ? 8 : 0,
                        ),
                        child: KeyedSubtree(
                          key: keyOf('seat:${right.name}'),
                          child: _SeatInfo(
                            seat: right,
                            screen: Seat.east,
                            round: round,
                            name: coincheSeatName(seatNames, right, me, mine),
                            avatarId: avatarIds[right.index],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: _TrickArea(
                        trick: round.trick,
                        seats: seats,
                        trumpMode: round.contract?.mode,
                        cardWidth: cardWidth,
                        keyOf: keyOf,
                        landing: landing,
                      ),
                    ),
                    Positioned(
                      bottom: 4,
                      right: 4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CoincheBidderTag(
                            seat: mine,
                            contract: round.contract,
                          ),
                          _CornerAvatar(
                            seat: mine,
                            screen: Seat.south,
                            round: round,
                            avatarId: avatarIds[mine.index],
                            name: coincheSeatName(seatNames, mine, me, mine),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: IgnorePointer(
                        child: CoincheRoundMeter(
                          round: round,
                          us: seats.myTeam,
                        ),
                      ),
                    ),
                    // Annonce en cours d'animation, sur la place de son auteur (#2102).
                    if (controller.activeCallFx case final fx?)
                      Align(
                        alignment: coincheCallStampAlignment(
                          seats.screenSeat(fx.seat),
                        ),
                        child: IgnorePointer(
                          child: CoincheCallStamp(
                            key: ValueKey('callFx:${fx.id}'),
                            action: fx.action,
                          ),
                        ),
                      ),
                    // Le panneau d'annonce attend la fin des animations (#2102).
                    if (controller.isBiddingTurn && !controller.callsBusy)
                      Positioned.fill(
                        child: Padding(
                          // Marge basse : le panneau laisse la place à l'avatar sud (#2099).
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 64),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: SingleChildScrollView(
                              child: _BidPanel(
                                controller: controller,
                                avatarIds: avatarIds,
                                seatNames: seatNames,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              footer,
            ],
          ),
        ],
      ),
    );
  }
}

class _SeatInfo extends StatelessWidget {
  const _SeatInfo({
    required this.seat,
    required this.screen,
    required this.round,
    required this.name,
    required this.avatarId,
  });

  final Seat seat;
  final Seat screen;
  final RoundState round;

  // Nom affiché sous l'avatar (issue #770).
  final String name;

  // Avatar du siège, médaillon posé au-dessus du nom (issue #1032).
  final String avatarId;

  @override
  Widget build(BuildContext context) {
    final bidding = round.phase == CoinchePhase.bidding;
    final call = bidding && coincheShowsSeatCall(seat, round.contract)
        ? round.calls[seat]
        : null;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CornerAvatar(
            seat: seat,
            screen: screen,
            round: round,
            avatarId: avatarId,
            name: name,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: CoincheBidderTag(seat: seat, contract: round.contract),
          ),
          if (round.dealer == seat)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                'Donneur',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
              ),
            ),
          if (call != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _frameColor, width: 2),
                ),
                child: Text(
                  coincheCallLabel(call),
                  style: const TextStyle(
                    color: _inkColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Libellé du contrat sur la place de l'annonceur (#733).
String coincheContractLabel(Contract contract, [Team us = Team.ns]) {
  final mult = contract.multiplier > 1 ? ' ×${contract.multiplier}' : '';
  final team = _teamLabel(teamOf(contract.seat), us);
  return '${coincheValueText(contract.value)} ${coincheSuitSymbol(contract.mode)}$mult · $team';
}

class _TrickArea extends StatelessWidget {
  const _TrickArea({
    required this.trick,
    required this.seats,
    this.trumpMode,
    required this.cardWidth,
    required this.keyOf,
    required this.landing,
  });

  final List<Play> trick;
  final TableSeats seats;

  /// Couleur d'atout du contrat (#734), null tant qu'il n'y en a pas.
  final Suit? trumpMode;
  final double cardWidth;
  final GlobalKey Function(String name) keyOf;
  final Set<String> landing;

  @override
  Widget build(BuildContext context) {
    final height = cardWidth * 1.4;
    return SizedBox(
      width: cardWidth * 3.1,
      height: height * 2.1,
      child: Stack(
        children: [
          for (final play in trick)
            Align(
              alignment: _trickAlignment(seats.screenSeat(play.seat)),
              child: KeyedSubtree(
                key: keyOf('trick:${play.card.id}'),
                child: MaskedSlot(
                  hidden: landing.contains(play.card.id),
                  child: CoincheCardView(
                    width: cardWidth,
                    card: play.card,
                    trump: play.card.suit == trumpMode,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Alignment _trickAlignment(Seat seat) => switch (seat) {
        Seat.south => Alignment.bottomCenter,
        Seat.north => Alignment.topCenter,
        Seat.west => Alignment.centerLeft,
        Seat.east => Alignment.centerRight,
      };
}
