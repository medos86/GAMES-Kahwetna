part of '../ludo_screen.dart';

class _Board extends StatelessWidget {
  const _Board({required this.controller});

  final LudoController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final outer = math.min(constraints.maxWidth, constraints.maxHeight);
        final side = outer - 2 * ludoGaugeMargin;
        final u = side / ludoBoardUnits;
        final legal = controller.legalIds;
        final board = Semantics(
          label: t('ludoBoard'),
          child: SizedBox(
            width: side,
            height: side,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.circular(20),
                // Pas de contour brun autour du grand carré (#689) : il faisait
                // ressortir les traits sombres des bords.
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.none,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final color in ludoBoardColors())
                      _cornerHouse(color, u),
                    for (final color in ludoBoardColors())
                      for (var slot = 0; slot < ludoBaseSlots.length; slot++)
                        // Place de départ d'un pion : plus grande (#625), à la couleur de son joueur.
                        _at(
                          left: (ludoCorner(color).col +
                                  ludoBaseSlots[slot][1] -
                                  0.45) *
                              u,
                          top: (ludoCorner(color).row +
                                  ludoBaseSlots[slot][0] -
                                  0.45) *
                              u,
                          size: 0.9 * u,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _toneOf(color).fill,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _brown.withValues(alpha: 0.5),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    for (var index = 0; index < ludoTrack.length; index++)
                      _trackCell(index, ludoTrack[index], u),
                    for (final color in ludoBoardColors())
                      for (var step = 0;
                          step < ludoHomeColumn(color).length;
                          step++)
                        _at(
                          left: ludoHomeColumn(color)[step].col * u,
                          top: ludoHomeColumn(color)[step].row * u,
                          size: u,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _toneOf(color).fill,
                              border: Border.all(color: ludoGridLineColor),
                            ),
                          ),
                        ),
                    _at(
                      left: 6 * u,
                      top: 6 * u,
                      size: 3 * u,
                      child: const _CenterPiece(),
                    ),
                    for (final placed in layoutTokens(controller.game.tokens))
                      Positioned(
                        key: ValueKey(
                          '${placed.token.id}-${controller.jumpRevision}',
                        ),
                        left: placed.x * u - _tokenHitSize(placed.size * u) / 2,
                        top: placed.y * u - _tokenHitSize(placed.size * u) / 2,
                        width: _tokenHitSize(placed.size * u),
                        height: _tokenHitSize(placed.size * u),
                        child: _HopToken(
                          placed: placed,
                          u: u,
                          clickable: legal.contains(placed.token.id),
                          onTap: () => controller.tapToken(placed.token.id),
                          victimDelayMs: controller.victimDelayMs,
                          golden: controller.goldenFinish &&
                              placed.token.progress == ludoFinish &&
                              controller.humans.contains(placed.token.color),
                        ),
                      ),
                    if (controller.humanTurn)
                      Positioned.fill(
                        child: LudoGhosts(
                          game: controller.game,
                          legalIds: legal,
                          unit: u,
                          colors: kLudoFills,
                        ),
                      ),
                    Positioned.fill(
                      child: LudoDanger(
                        game: controller.game,
                        watched: controller.humans,
                        unit: u,
                      ),
                    ),
                    Positioned.fill(
                      child: LudoBoomLayer(
                        game: controller.game,
                        unit: u,
                        delayMs: controller.victimDelayMs,
                      ),
                    ),
                    Positioned.fill(
                      child: _FinishBursts(
                        rankings: controller.game.rankings,
                        unit: u,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        return SizedBox(
          width: outer,
          height: outer,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: LudoFrameGauge(
                  game: controller.game,
                  colors: kLudoFills,
                ),
              ),
              board,
            ],
          ),
        );
      },
    );
  }
}

/// Trait de grille entre les cases (#664) : couleur opaque, calculée une fois.
/// Un trait semi-transparent se superpose à celui de la case voisine, et les
/// intersections deviennent plus sombres, d'où les angles noirs.
final Color ludoGridLineColor = Color.alphaBlend(
  _brown.withValues(alpha: 0.3),
  _cream,
);

/// Carré positionné dans le Stack du plateau (coordonnées en pixels). Doit rester un `Positioned`
/// direct : un Stack ne accepte pas un widget qui en enveloppe un autre.
Positioned _at({
  required double left,
  required double top,
  required double size,
  required Widget child,
}) =>
    Positioned(left: left, top: top, width: size, height: size, child: child);

Positioned _cornerHouse(LudoColor color, double u) {
  final corner = ludoCorner(color);
  final tone = _toneOf(color);
  // Grand carré de départ (#625) : fond blanc, coins arrondis, double contour
  // (forme du dé de référence), contour à la couleur du joueur.
  return _at(
    left: corner.col * u,
    top: corner.row * u,
    size: 6 * u,
    child: DecoratedBox(
      decoration: BoxDecoration(
        // Même crème que les cases du plateau (#837).
        color: _cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.fill, width: 4),
      ),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.86,
          heightFactor: 0.86,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _brown, width: 2),
            ),
            child: const CustomPaint(painter: LudoNestPainter()),
          ),
        ),
      ),
    ),
  );
}

Positioned _trackCell(int index, Cell cell, double u) {
  LudoColor? starter;
  for (final color in LudoColor.values) {
    if (ludoStartIndex(color) == index) starter = color;
  }
  final isSafe = ludoSafeIndexes.contains(index);
  return _at(
    left: cell.col * u,
    top: cell.row * u,
    size: u,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: starter != null ? _toneOf(starter).fill : _cream,
        border: Border.all(color: ludoGridLineColor),
      ),
      // Étoile dorée qui occupe toute la case, avec un reflet (#623).
      child: starter != null
          ? null
          : CustomPaint(
              painter: const LudoScalePainter(),
              foregroundPainter: isSafe ? const _SafeStarPainter() : null,
            ),
    ),
  );
}

/// Étoile des cases sûres (#623) : pleine case, dorée, avec un effet de brillance.
class _SafeStarPainter extends CustomPainter {
  const _SafeStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2 * 0.96;
    final inner = outer * 0.5;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(c.dx + r * math.cos(angle), c.dy + r * math.sin(angle));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    final bounds = Rect.fromCircle(center: c, radius: outer);
    // Dégradé doré avec reflet clair en haut à gauche = brillance.
    canvas.drawPath(
      path,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.1,
          colors: [
            Color(0xFFFFF1B0),
            kLudoSafeStarColor,
            Color(0xFF7A5300),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(bounds),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF7A5300),
    );
  }

  @override
  bool shouldRepaint(_SafeStarPainter old) => false;
}

/// Centre du plateau : quatre triangles, un par couleur (arrivée propre à chaque joueur, #378).
class _CenterPiece extends StatelessWidget {
  const _CenterPiece();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: _GoalPainter(),
      foregroundPainter: LudoEyePainter(),
    );
  }
}

class _GoalPainter extends CustomPainter {
  const _GoalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final centre = Offset(w / 2, h / 2);
    // Chaque couleur occupe le côté du centre où se trouve sa maison.
    final sides = <LudoColor, List<Offset>>{
      LudoColor.red: [Offset(0, 0), Offset(0, h)],
      LudoColor.green: [Offset(0, 0), Offset(w, 0)],
      LudoColor.yellow: [Offset(w, 0), Offset(w, h)],
      LudoColor.blue: [Offset(0, h), Offset(w, h)],
    };
    final edge = Paint()
      ..color = _brown
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final entry in sides.entries) {
      final points = entry.value;
      final path = Path()
        ..moveTo(points[0].dx, points[0].dy)
        ..lineTo(points[1].dx, points[1].dy)
        ..lineTo(centre.dx, centre.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = _toneOf(entry.key).fill);
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(covariant _GoalPainter oldDelegate) => false;
}

/// Pion qui saute case par case jusqu'à sa nouvelle position (#378).
/// Le Positioned du plateau reste à l'arrivée ; seul le décalage visuel anime le trajet.
/// Capture (#882) : l'attaquant avance normalement ; la victime, après son arrivée,
/// fait sa galipette et est catapultée vers sa base.
class _HopToken extends StatefulWidget {
  const _HopToken({
    required this.placed,
    required this.u,
    required this.clickable,
    required this.onTap,
    required this.victimDelayMs,
    this.golden = false,
  });

  final PlacedToken placed;
  final double u;
  final bool clickable;
  final VoidCallback onTap;

  /// Pion d'un humain arrivé, doré et animé pendant l'attente de l'écran de fin (#1332).
  final bool golden;

  /// Attente (ms) avant que ce pion, s'il est capturé, parte en galipette (#882).
  final int victimDelayMs;

  @override
  State<_HopToken> createState() => _HopTokenState();
}

class _HopTokenState extends State<_HopToken> with TickerProviderStateMixin {
  // Vitesse du coup en cours : rapide pour une sortie de base ou une victime (#869).
  int _msPerCell = ludoHopMsPerCell;

  late final AnimationController _hop =
      AnimationController(vsync: this, duration: Duration.zero);

  // Rebond continu d'un pion jouable (remplace l'ancien contour or, #779).
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  // Points du trajet (unités de case), le dernier est la position finale.
  List<({double x, double y})> _path = const [];

  // Longueur cumulée du trajet à chaque point : la vitesse reste constante (#386).
  List<double> _lengths = const [0];

  // Pion renvoyé à la base : arc de catapulte et galipettes, après le coup de l'attaquant (#662).
  bool _victim = false;
  Timer? _victimTimer;

  // Dernier segment du trajet atteint : sert à jouer un pas à chaque case franchie (#837).
  int _lastSegment = 0;

  @override
  void initState() {
    super.initState();
    _syncBob();
    _hop.addListener(_onHopTick);
  }

  /// Un son de pas par case traversée. Le point d'arrivée n'en joue pas :
  /// le son de fin de coup (pion posé) reste celui de [ludoMoveSfx].
  void _onHopTick() {
    final at = _locate();
    if (at == null || _victim) return;
    final segment = at.segment;
    if (segment <= _lastSegment) return;
    for (var j = _lastSegment + 1; j <= segment; j++) {
      if (j < _path.length - 1) Sounds.play(Sfx.pawnStep);
    }
    _lastSegment = segment;
  }

  /// Le rebond ne tourne que tant que le pion est jouable.
  void _syncBob() {
    if (widget.clickable) {
      if (!_bob.isAnimating) _bob.repeat(reverse: true);
    } else {
      _bob.stop();
      _bob.value = 0;
    }
  }

  void _setPath(List<({double x, double y})> points) {
    _path = points;
    _lengths = [0];
    for (var i = 1; i < points.length; i++) {
      final dx = points[i].x - points[i - 1].x;
      final dy = points[i].y - points[i - 1].y;
      _lengths.add(_lengths.last + math.sqrt(dx * dx + dy * dy));
    }
  }

  @override
  void didUpdateWidget(covariant _HopToken oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBob();
    final before = oldWidget.placed;
    final after = widget.placed;
    final from = before.token.progress;
    final to = after.token.progress;
    // Reconstruction sans déplacement (lancer de dé, tour suivant) : l'animation
    // en cours, saut ou catapulte, va jusqu'au bout (#679).
    final action = ludoHopAction(
      from: from,
      to: to,
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    if (action == LudoHopAction.keep) return;
    _victimTimer?.cancel();
    if (action == LudoHopAction.instant) {
      _hop.stop();
      _path = const [];
      _victim = false;
      return;
    }
    if (to == 0) {
      _msPerCell = ludoFastHopMsPerCell;
      // Renvoyé à la base : la catapulte part une fois l'attaquant posé.
      // Le pion reste à sa place (début du trajet) pendant l'attente.
      _victim = true;
      _hop
        ..stop()
        ..value = 0;
      _setPath([
        (x: before.x, y: before.y),
        (x: after.x, y: after.y),
      ]);
      _victimTimer = Timer(
        Duration(milliseconds: widget.victimDelayMs),
        _play,
      );
      return;
    }
    _victim = false;
    _msPerCell = ludoHopMsPerCellFor(fromBase: from == 0);
    _setPath([
      (x: before.x, y: before.y),
      ...ludoHopWaypoints(after.token.color, from, to),
      (x: after.x, y: after.y),
    ]);
    _play();
  }

  void _play() {
    if (!mounted) return;
    _lastSegment = 0;
    _hop
      ..duration = Duration(milliseconds: (_msPerCell * _lengths.last).round())
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _victimTimer?.cancel();
    _hop.dispose();
    _bob.dispose();
    super.dispose();
  }

  /// Position le long du trajet, à vitesse constante (distance réelle, pas nombre de cases).
  ({double x, double y, double local, int segment})? _locate() {
    if (_path.length < 2 || _lengths.last == 0) return null;
    final s = _hop.value * _lengths.last;
    var i = 0;
    while (i < _path.length - 2 && _lengths[i + 1] < s) {
      i++;
    }
    final segment = _lengths[i + 1] - _lengths[i];
    final local = segment == 0 ? 0.0 : (s - _lengths[i]) / segment;
    final a = _path[i];
    final b = _path[i + 1];
    return (
      x: a.x + (b.x - a.x) * local,
      y: a.y + (b.y - a.y) * local,
      local: local,
      segment: i,
    );
  }

  /// Décalage visuel par rapport à la position finale, saut compris.
  Offset _offset() {
    final at = _locate();
    if (at == null) return Offset.zero;
    final end = _path.last;
    final lift = _victim ? ludoCatapultLift(at.local) : ludoLiftAt(at.local);
    return Offset(
      (at.x - end.x) * widget.u,
      (at.y - lift - end.y) * widget.u,
    );
  }

  /// Galipettes (#869) : la victime tourne pendant sa catapulte.
  double _spinAngle() {
    final at = _locate();
    if (at == null || !_victim) return 0;
    return ludoVictimSpinAngle(at.local);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_hop, _bob]),
      builder: (context, _) {
        final placed = widget.placed;
        // Pion jouable : un peu plus grand, avec halo pulsé. Pendant le saut il garde
        // sa taille pleine et ne se réduit qu'à l'arrivée (#798).
        final base = ludoVisualBaseSize(_hop.isAnimating, placed.size);
        final visual = base * widget.u * (widget.clickable ? 1.12 : 1);
        final bob = reduce ? 0.0 : ludoBobAt(_bob.value) * widget.u;
        return Transform.translate(
          offset: _offset() + Offset(0, bob),
          child: Transform.rotate(
            angle: reduce ? 0 : _spinAngle(),
            child: PulseGlow(
              active: widget.clickable || widget.golden,
              radius: visual / 2,
              child: _TokenButton(
                token: placed.token,
                clickable: widget.clickable,
                onTap: widget.onTap,
                visualSize: visual,
                golden: widget.golden,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Or du pion gagnant (#1332) : dégradé doré lisible sur le plateau.
const Color ludoGoldFill = Color(0xFFFFC83D);
const Color ludoGoldDark = Color(0xFFB8860B);

/// Contour brun cartoon de tous les pions : un pion jouable se signale par son
/// rebond et son halo, pas par un contour de couleur (#779).
const Color ludoPawnOutline = _brown;

/// Zone tactile d'un pion : au moins 44 px (issue #23), même si le pion dessiné est plus petit.
double _tokenHitSize(double visual) => math.max(visual, 44);

class _TokenButton extends StatelessWidget {
  const _TokenButton({
    required this.token,
    required this.clickable,
    required this.onTap,
    required this.visualSize,
    this.golden = false,
  });

  final Token token;
  final bool clickable;
  final VoidCallback onTap;

  /// Taille du pion dessiné, centré dans la zone tactile.
  final double visualSize;

  /// Pion gagnant : or au lieu de la couleur du joueur (#1332).
  final bool golden;

  @override
  Widget build(BuildContext context) {
    final tone = _toneOf(token.color);
    final fill = golden ? ludoGoldFill : tone.fill;
    final dark = golden ? ludoGoldDark : tone.dark;
    return Semantics(
      button: clickable,
      label: tf('sPawn', {'c': tone.name}) + (clickable ? t('sToMove') : ''),
      child: Center(
        // La pointe du pion (bas du dessin) tombe au centre de la case (#837) :
        // on remonte le dessin de 0,6 × sa taille, soit la moitié de sa hauteur (1,2 × taille).
        // La zone tactile suit le dessin remonté (et fait au moins 44 dp) : sinon le
        // tap sur le corps du pion tombe à côté de la zone réactive.
        child: Transform.translate(
          offset: Offset(0, -visualSize * 0.6),
          child: GestureDetector(
            // Pion non jouable : transparent au tap, le pion jouable voisin le reçoit (#2221).
            behavior: ludoTokenAbsorbsTaps(clickable)
                ? HitTestBehavior.opaque
                : HitTestBehavior.deferToChild,
            onTap: clickable ? onTap : null,
            child: Center(
              child: SizedBox(
                width: ludoTokenTapBox(visualSize).width,
                height: ludoTokenTapBox(visualSize).height,
                child: Center(
                  child: SizedBox(
                    width: visualSize,
                    height: visualSize * 1.2,
                    child: CustomPaint(
                      painter: _PawnPainter(
                        fill: fill,
                        dark: dark,
                        outline: ludoPawnOutline,
                        outlineWidth: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pion en forme d'épingle (repère de carte), uniquement à la couleur du joueur (#622, #624) :
/// plus de symbole géométrique au centre.
class _PawnPainter extends CustomPainter {
  const _PawnPainter({
    required this.fill,
    required this.dark,
    required this.outline,
    required this.outlineWidth,
  });

  final Color fill;
  final Color dark;
  final Color outline;
  final double outlineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final head = w / 2;
    final headCenter = Offset(head, w * 0.5);
    final radius = w * 0.46;
    final path = Path()
      ..addOval(Rect.fromCircle(center: headCenter, radius: radius))
      ..moveTo(head - radius * 0.7, headCenter.dy + radius * 0.6)
      ..lineTo(head, size.height - 1)
      ..lineTo(head + radius * 0.7, headCenter.dy + radius * 0.6)
      ..close();
    final rect = Rect.fromCircle(center: headCenter, radius: radius);
    canvas.drawShadow(path, _brown, 3, false);
    if (outline != _brown) {
      // Contour brun sous le liseré : garde la lisibilité sur tous les fonds.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineWidth + 2
          ..color = _brown,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [Colors.white, fill, dark],
          stops: const [0.1, 0.38, 1],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineWidth
        ..color = outline,
    );
  }

  @override
  bool shouldRepaint(_PawnPainter old) =>
      old.fill != fill ||
      old.dark != dark ||
      old.outline != outline ||
      old.outlineWidth != outlineWidth;
}
