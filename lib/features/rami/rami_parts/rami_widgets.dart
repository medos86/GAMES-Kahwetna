part of '../rami_screen.dart';

// ---------------------------------------------------------------------------

class _MeldView extends StatelessWidget {
  const _MeldView({
    super.key,
    required this.cards,
    required this.cardWidth,
    this.owner = -1,
    this.seats = TableSeats.solo,
    this.avatarId,
    this.avatarState = AvatarState.neutral,
    this.hot = false,
    this.eligible = false,
    this.arriving = const {},
    this.draggingId,
    this.onTap,
    this.onLongPress,
    this.onCardPointerDown,
    this.slotKey,
    this.jokerSides,
    this.hiddenJokers = const [],
  });

  /// Jokers sortis du paquet par la rami directe (#1551, #2036) : ils restent visibles, décalés
  /// vers le haut, derrière la carte qui les remplace.
  final List<rules.JokerSlot> hiddenJokers;

  /// Décalage vers le haut du joker caché.
  static const double hiddenJokerLift = 0.3;

  /// Carte de ce paquet en cours de glisser : sa case s'estompe, comme dans la main (#1395).
  final String? draggingId;

  final List<rules.RamiCard> cards;
  final double cardWidth;
  final int owner;

  /// Clé de la case de chaque carte : le vol y vise sa vraie place et sa vraie taille (#1056).
  final GlobalKey Function(String cardId)? slotKey;

  /// Avatar du propriétaire, affiché en miniature sur le bord (#942) ; absent, pas d'étiquette.
  final String? avatarId;
  final AvatarState avatarState;

  /// Table vue d'ici, pour la couleur du propriétaire (#2360).
  final TableSeats seats;

  /// Cartes en route vers ce paquet (#878) : leur case reste vide jusqu'à leur arrivée.
  final Set<String> arriving;
  final bool hot;
  final bool eligible;
  final void Function(bool right)? onTap;

  /// Joker sélectionné : zones pleine hauteur sur les côtés valides remplacent le tap (#1377, #1935).
  /// Null quand le joker ne se pose pas ici : tap normal.
  final RamiJokerSides? jokerSides;

  bool get _jokerZones =>
      jokerSides != null && (jokerSides!.left || jokerSides!.right);

  /// Appui long : reprend le paquet posé pendant le tour (#661).
  final VoidCallback? onLongPress;

  /// Appui sur la carte d'indice [index] du paquet (#898).
  final void Function(int index, PointerDownEvent event)? onCardPointerDown;

  double get _tapWidth =>
      cardWidth + cardWidth * ramiMeldStepRatio * (cards.length - 1) + 8;

  void _onTapUp(TapUpDetails details) {
    onTap?.call(ramiLayOffRight(details.localPosition.dx, _tapWidth));
  }

  @override
  Widget build(BuildContext context) {
    final step = cardWidth * ramiMeldStepRatio;
    final width = cardWidth + step * (cards.length - 1);
    final height = cardWidth * 1.4;
    final ownerName = ramiOwnerName(owner);
    final ownerColor = ownerName == null
        ? Colors.white24
        : _seatColors[seats.positionOf(owner)];
    final Color border = hot || eligible ? _goldColor : ownerColor;

    return GestureDetector(
      onTapUp: _jokerZones ? null : _onTapUp,
      onLongPress: onLongPress,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: hot
                  ? _goldColor.withValues(alpha: 0.3)
                  : Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border, width: 2),
            ),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: [
                  for (final slot in hiddenJokers)
                    Positioned(
                      key: ValueKey('hidden-joker-${slot.index}'),
                      left: step * slot.index,
                      top: -cardWidth * hiddenJokerLift,
                      child: SizedBox(
                        width: cardWidth,
                        height: cardWidth * 1.4,
                        child: RamiCardView(
                          card: slot.card,
                          width: cardWidth,
                        ),
                      ),
                    ),
                  for (var i = 0; i < cards.length; i++)
                    Positioned(
                      left: step * i,
                      top: 0,
                      child: Opacity(
                        opacity: arriving.contains(cards[i].id)
                            ? 0
                            : (cards[i].id == draggingId ? 0.3 : 1),
                        child: Listener(
                          onPointerDown: onCardPointerDown == null
                              ? null
                              : (event) => onCardPointerDown!(i, event),
                          child: SizedBox(
                            key: slotKey?.call(cards[i].id),
                            width: cardWidth,
                            height: cardWidth * 1.4,
                            child: ramiMeldShowsCorner(cardWidth)
                                ? RamiCardCorner(
                                    card: cards[i],
                                    cardWidth: cardWidth,
                                  )
                                : RamiCardView(
                                    card: cards[i],
                                    width: cardWidth,
                                  ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_jokerZones)
            Positioned.fill(
              child: RamiJokerZones(
                showLeft: jokerSides!.left,
                showRight: jokerSides!.right,
                onLeft: () => onTap?.call(false),
                onRight: () => onTap?.call(true),
              ),
            ),
          // Avatar miniature posé sur le bord : ne prend aucune place dans le tapis (#942).
          if (avatarId != null)
            Positioned(
              bottom: -7,
              left: 6,
              child: RamiMeldOwnerTag(
                avatarId: avatarId!,
                color: ownerColor,
                state: avatarState,
              ),
            ),
        ],
      ),
    );
  }
}
