part of '../chkobba_screen.dart';

/// Taille de l'avatar inactif et de l'avatar du joueur dont c'est le tour, en dp.
/// Mêmes tailles que les médaillons de la Belote (`_SeatInfo`).
const double _sideAvatarSize = 34;
const double _sideAvatarActiveSize = 48;

/// Coin d'un joueur, mis en page comme à la Belote (`_SeatInfo`) : avatar, pastille du pseudo,
/// puis pastille du score (même style que le score de la Belote). La pile gagnée et la pioche
/// sont dans l'autre coin de la même rangée (voir `_SeatRow`).
class _SidePanel extends StatelessWidget {
  const _SidePanel({
    super.key,
    required this.game,
    required this.player,
    required this.name,
    required this.color,
    required this.avatarId,
    this.spinTick = 0,
    required this.avatarKey,
  });

  final ChkobbaState game;
  final Player player;
  final String name;
  final Color color;
  final String avatarId;

  /// Compteur de prises : chaque hausse fait tourner l'avatar une fois (#988).
  final int spinTick;

  /// Repère des cartes gagnées : elles volent vers l'avatar et s'y cachent (#1018).
  final GlobalKey avatarKey;

  @override
  Widget build(BuildContext context) {
    final finished = game.winner != null;
    final winners = game.winner == null ? <int>[] : [game.winner!.index];
    final score = game.scores[player]!;
    final active = game.winner == null && game.turn == player;
    final avatarState = gameAvatarState(
      seat: player.index,
      finished: finished,
      winners: winners,
    );
    final avatar = TurnAvatar(
      tone: color,
      active: active,
      avatarId: avatarId,
      state: avatarState,
      semanticLabel: name,
      baseSize: _sideAvatarSize,
      activeSize: _sideAvatarActiveSize,
    );
    // Anneau 3D couleur du joueur (bleu, rouge pour l'adversaire).
    final ring = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.45)!,
            color,
            Color.lerp(color, Colors.black, 0.35)!,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            offset: Offset(0, 3),
            blurRadius: 2,
          ),
        ],
      ),
      child: avatar,
    );
    // Avatar et gains tournent ensemble (#988). Emplacement de taille fixe (#954).
    // Appui sur l'avatar : popup avec les cartes gagnées et les Chkobbas (#984).
    final avatarSlot = GestureDetector(
      key: ValueKey('seat-avatar:${player.name}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => ChkobbaSeatInfo.show(
        context,
        name: name,
        wonCards: game.won[player]?.length ?? 0,
        chkobbas: game.chkobbas[player] ?? 0,
        avatarId: avatarId,
        avatarState: avatarState,
      ),
      child: ChkobbaAvatarFlip(
        trigger: spinTick,
        wonCards: game.won[player]?.length ?? 0,
        chkobbas: game.chkobbas[player] ?? 0,
        child: SizedBox(
          key: avatarKey,
          width: _sideAvatarActiveSize + 8,
          height: _sideAvatarActiveSize + 8,
          child: Center(child: ring),
        ),
      ),
    );
    return Semantics(
      container: true,
      label: '$name $score',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          avatarSlot,
          const SizedBox(height: 4),
          _ScorePill(score: score, color: color),
        ],
      ),
    );
  }
}

/// Pastille du score, comme le score d'équipe de la Belote : fond blanc, chiffre à la couleur du joueur.
class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 44),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ComicPalette.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        '$score',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 20,
        ),
      ),
    );
  }
}

/// Avatar qui se retourne à chaque hausse de [trigger] (#988, #1019, #1137).
/// Séquence : demi-tour 3D qui révèle un trou sous l'avatar, tenue le temps que les cartes rentrent,
/// puis second demi-tour qui referme le trou et remet l'avatar à sa place.
class ChkobbaAvatarFlip extends StatefulWidget {
  const ChkobbaAvatarFlip({
    super.key,
    required this.trigger,
    required this.child,
    this.wonCards = 0,
    this.chkobbas = 0,
  });

  final int trigger;
  final Widget child;

  /// Cartes gagnées et Chkobbas, affichées au verso de l'avatar (#1287).
  final int wonCards;
  final int chkobbas;

  static const Duration duration = Duration(milliseconds: 1800);

  /// Fin de la première demi-rotation (ouverture) et début de la seconde (fermeture), en fraction de [duration].
  static const double openEnd = 0.4;
  static const double holdEnd = 0.6;

  /// Angle (radians) à la fraction [t] : 0 → π (ouverture), tenue à π, puis π → 2π (fermeture).
  static double angleAt(double t) {
    if (t < openEnd) {
      return math.pi * Curves.easeInOut.transform(t / openEnd);
    }
    if (t < holdEnd) return math.pi;
    return math.pi +
        math.pi * Curves.easeInOut.transform((t - holdEnd) / (1 - holdEnd));
  }

  @override
  State<ChkobbaAvatarFlip> createState() => _ChkobbaAvatarFlipState();
}

/// Face arrière de l'avatar pendant la prise : trou où les cartes rentrent, avec le nombre
/// de cartes gagnées et de Chkobbas écrit dessus (#1287).
class _ChkobbaHole extends StatelessWidget {
  const _ChkobbaHole({required this.wonCards, required this.chkobbas});

  final int wonCards;
  final int chkobbas;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey('chkobba-avatar-hole'),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Colors.black, Color(0xFF2B1A0E)],
        ),
        border: Border.all(color: Colors.black54, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 4),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _ComicNumber(
                '$wonCards',
                textKey: const ValueKey('chkobba-back:won'),
                size: 30,
                fill: ComicPalette.white,
              ),
            ),
          ),
          // Une étoile par Chkobba, sur la bordure basse du cercle (#1300).
          if (chkobbas > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: -4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < chkobbas; i++)
                    _ChkobbaStar(key: ValueKey('chkobba-star-$i')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Étoile BD (jaune, contour encre) posée sur le bord du verso de l'avatar (#1300).
class _ChkobbaStar extends StatelessWidget {
  const _ChkobbaStar({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        const Icon(Icons.star, size: 14, color: ComicPalette.ink),
        const Icon(Icons.star, size: 10, color: ComicPalette.gold),
      ],
    );
  }
}

/// Chiffre en grand, style BD : Bangers, fill couleur plein, contour encre.
class _ComicNumber extends StatelessWidget {
  const _ComicNumber(
    this.text, {
    this.textKey,
    required this.size,
    required this.fill,
  });

  final String text;

  /// Clé posée sur le texte visible (pour les tests).
  final Key? textKey;
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: 'Bangers',
      fontSize: size,
      height: 1,
      letterSpacing: 1,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = ComicPalette.ink,
          ),
        ),
        Text(text, key: textKey, style: base.copyWith(color: fill)),
      ],
    );
  }
}

class _ChkobbaAvatarFlipState extends State<ChkobbaAvatarFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ChkobbaAvatarFlip.duration,
    )..addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    // Tour terminé : l'angle revient à zéro, la transformation disparaît.
    if (status == AnimationStatus.completed) _controller.reset();
  }

  @override
  void didUpdateWidget(ChkobbaAvatarFlip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger == oldWidget.trigger) return;
    if (!cardAnimations.value || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Verso de l'avatar, contre-rotation comprise : le texte reste lisible (#1287).
  Widget _backFace() {
    return Positioned.fill(
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationY(math.pi),
        child: _ChkobbaHole(
          wonCards: widget.wonCards,
          chkobbas: widget.chkobbas,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        if (_controller.value == 0) return child!;
        final angle = ChkobbaAvatarFlip.angleAt(_controller.value);
        // Face arrière (cos < 0) : le trou remplace l'avatar pendant la tenue.
        final onBack = math.cos(angle) < 0;
        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(angle);
        return Transform(
          key: const ValueKey('chkobba-avatar-flip'),
          alignment: Alignment.center,
          transform: transform,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility(
                visible: !onBack,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: child!,
              ),
              if (onBack) _backFace(),
            ],
          ),
        );
      },
    );
  }
}
