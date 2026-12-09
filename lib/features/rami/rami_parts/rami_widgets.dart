part of '../rami_screen.dart';

// ---------------------------------------------------------------------------

class _PlayerChip extends StatelessWidget {
  const _PlayerChip({
    required this.seat,
    required this.game,
    required this.avatarId,
    required this.avatarState,
    this.onAvatarTap,
  });

  final int seat;
  final rules.RamiState game;

  /// Avatar devant le score (issue #552).
  final String avatarId;
  final AvatarState avatarState;

  /// Touche sur l'avatar : ouvre le popup du siège (#887).
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final active = game.turn == seat && game.phase != rules.RamiPhase.end;
    final points = game.openings[seat];
    final opened = game.opened[seat]
        ? (points > 0 ? 'Ouvert $points' : 'Ouvert')
        : 'Fermé';
    final ink = active ? const Color(0xFF513B00) : _inkColor;
    return Semantics(
      label: '${_seatNames[seat]} : ${game.scores[seat]} points, $opened',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: active ? _goldColor : _creamColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _frameColor.withValues(alpha: active ? 1 : 0.6),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onAvatarTap,
                  child: AvatarView(
                    avatarId: avatarId,
                    state: avatarState,
                    size: 22,
                    semanticLabel: _seatNames[seat],
                  ),
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    _seatNames[seat].toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (game.dealer == seat) ...[
                  const SizedBox(width: 3),
                  const CircleAvatar(
                    radius: 7,
                    backgroundColor: _inkColor,
                    child: Text(
                      'D',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Text(
              '${game.scores[seat]}',
              style: TextStyle(
                color: ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              opened,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink.withValues(alpha: 0.75),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Combinaison de la table : cartes qui se chevauchent, comme les piles du source.
/// Bordure et étiquette à la couleur du joueur qui a posé le paquet (#537).
class _MeldView extends StatelessWidget {
  const _MeldView({
    super.key,
    required this.cards,
    required this.cardWidth,
    this.owner = -1,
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
    this.jokerZones = false,
    this.hiddenJoker,
  });

  /// Joker sorti du paquet par la rami directe (#1551) : il reste visible, décalé vers le haut,
  /// derrière la carte qui le remplace.
  final rules.JokerSlot? hiddenJoker;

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

  /// Cartes en route vers ce paquet (#878) : leur case reste vide jusqu'à leur arrivée.
  final Set<String> arriving;
  final bool hot;
  final bool eligible;
  final void Function(bool right)? onTap;

  /// Joker sélectionné : deux zones pleine hauteur (moitié gauche et droite) remplacent le tap (#1377).
  final bool jokerZones;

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
    final ownerColor = ownerName == null ? Colors.white24 : _seatColors[owner];
    final Color border = hot || eligible ? _goldColor : ownerColor;

    return GestureDetector(
      onTapUp: jokerZones ? null : _onTapUp,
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
                  if (hiddenJoker != null)
                    Positioned(
                      key: const ValueKey('hidden-joker'),
                      left: step * hiddenJoker!.index,
                      top: -cardWidth * hiddenJokerLift,
                      child: SizedBox(
                        width: cardWidth,
                        height: cardWidth * 1.4,
                        child: RamiCardView(
                          card: hiddenJoker!.card,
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
          if (jokerZones)
            Positioned.fill(
              child: RamiJokerZones(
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
