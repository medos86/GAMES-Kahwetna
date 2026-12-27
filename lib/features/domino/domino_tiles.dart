// Rendu des dominos : demi-tuile avec ses points, tuile de la main, serpentin de la chaîne.
// Géométrie reprise de DominoGameScreen.tsx (DominoHalf, DominoFace, ChainTile, DominoChain).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/strings.dart';
import '../../core/theme/domino_palette.dart';
import '../../game/domino.dart';
import '../../widgets/card_motion.dart';
import 'domino_chain_layout.dart';

const _pipColor = DominoPalette.pip;
// Issue #686 : face teintée du bleu du tapis (au lieu d'un crème blanc isolé),
// pour que les pierres fassent partie du tapis. Contraste des points vérifié en test.
const _faceColor = DominoPalette.face;

/// Couleurs publiques des pierres (utilisées par les tests de contraste).
const Color dominoPipColor = _pipColor;
const Color dominoFaceColor = _faceColor;

/// Tranche d'ivoire visible sous la face (effet 3D, #2201).
const Color dominoSideColor = DominoPalette.side;
const _brassLight = DominoPalette.brassLight;
const _brassDark = DominoPalette.brassDark;

/// Épaisseur visible d'une pierre selon son petit côté.
double dominoDepth(double width, double height) =>
    (math.min(width, height) * 0.14).clamp(2.0, 7.0);

/// Ombres d'une pierre en relief : ombre de contact, contour de la tranche, tranche.
List<BoxShadow> dominoReliefShadows(double depth,
    {Color side = dominoSideColor}) {
  return [
    BoxShadow(
      color: DominoPalette.softShadow,
      offset: Offset(depth * 0.5, depth * 1.9),
      blurRadius: depth * 1.4,
    ),
    BoxShadow(color: _shadowColor, offset: Offset(0, depth + 2)),
    BoxShadow(color: side, offset: Offset(0, depth)),
  ];
}

const _edgeColor = DominoPalette.edge;
// Style cartoon : contour sombre épais et ombre dure.
const _outlineColor = DominoPalette.outline;
const _shadowColor = DominoPalette.shadow;

/// Position des points par valeur (mêmes emplacements que pipPositions du source).
const _pipLayouts = <int, List<String>>{
  0: [],
  1: ['center'],
  2: ['top-left', 'bottom-right'],
  3: ['top-left', 'center', 'bottom-right'],
  4: ['top-left', 'top-right', 'bottom-left', 'bottom-right'],
  5: ['top-left', 'top-right', 'center', 'bottom-left', 'bottom-right'],
  6: [
    'top-left',
    'top-right',
    'middle-left',
    'middle-right',
    'bottom-left',
    'bottom-right',
  ],
};

/// Une moitié de domino : des points à 18 % du bord, comme le CSS source.
class _HalfPainter extends CustomPainter {
  const _HalfPainter(this.value, {this.rotated = false});

  final int value;
  // Pierre posée à plat : le motif de points tourne de 90°, comme sur une vraie pierre.
  final bool rotated;

  @override
  void paint(Canvas canvas, Size size) {
    if (!rotated) {
      _paintPips(canvas, size);
      return;
    }
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(math.pi / 2);
    canvas.translate(-size.height / 2, -size.width / 2);
    _paintPips(canvas, Size(size.height, size.width));
    canvas.restore();
  }

  void _paintPips(Canvas canvas, Size size) {
    // Points ronds (même diamètre en largeur et en hauteur), taille proportionnelle à la plus petite dimension.
    final pipD = math.min(size.width, size.height) * 0.24;
    final pipW = pipD;
    final pipH = pipD;
    const inset = 0.18;
    for (final position in _pipLayouts[value] ?? const <String>[]) {
      final double x;
      final double y;
      switch (position) {
        case 'top-left':
          x = size.width * inset;
          y = size.height * inset;
        case 'top-right':
          x = size.width - size.width * inset - pipW;
          y = size.height * inset;
        case 'middle-left':
          x = size.width * inset;
          y = (size.height - pipH) / 2;
        case 'middle-right':
          x = size.width - size.width * inset - pipW;
          y = (size.height - pipH) / 2;
        case 'center':
          x = (size.width - pipW) / 2;
          y = (size.height - pipH) / 2;
        case 'bottom-left':
          x = size.width * inset;
          y = size.height - size.height * inset - pipH;
        default: // bottom-right
          x = size.width - size.width * inset - pipW;
          y = size.height - size.height * inset - pipH;
      }
      _paintPip(canvas, Rect.fromLTWH(x, y, pipW, pipH));
    }
  }

  /// Point gravé : liseré clair en bas, creux sombre en haut.
  void _paintPip(Canvas canvas, Rect rect) {
    canvas.drawOval(
      rect.shift(Offset(0, rect.height * 0.12)),
      Paint()..color = DominoPalette.white,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.3, 0.45),
          radius: 0.7,
          colors: [DominoPalette.pipLight, _pipColor, DominoPalette.pipDeep],
          stops: [0, 0.6, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _HalfPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.rotated != rotated;
}

/// Tuile complète (fond crème, bordure foncée, ombre dure). `horizontal` la couche à plat.
class DominoFace extends StatelessWidget {
  const DominoFace({
    super.key,
    required this.first,
    required this.second,
    required this.width,
    required this.height,
    this.horizontal = false,
    this.highlight = false,
  });

  final int first;
  final int second;
  final double width;
  final double height;
  final bool horizontal;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final halves = [
      // SizedBox.expand : sans cela, CustomPaint garde une taille nulle dans l'axe libre et rien ne s'affiche.
      Expanded(
        child: SizedBox.expand(
          child: CustomPaint(painter: _HalfPainter(first, rotated: horizontal)),
        ),
      ),
      horizontal
          ? Container(
              width: 2,
              margin: const EdgeInsets.symmetric(vertical: 3),
              color: _edgeColor.withValues(alpha: 0.5),
            )
          : Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              color: _edgeColor.withValues(alpha: 0.5),
            ),
      Expanded(
        child: SizedBox.expand(
          child: CustomPaint(
            painter: _HalfPainter(second, rotated: horizontal),
          ),
        ),
      ),
    ];
    return Semantics(
      label: tf('sTile', {'a': '$first', 'b': '$second'}),
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [DominoPalette.white, _faceColor, DominoPalette.faceShade],
            stops: [0, 0.55, 1],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _outlineColor, width: 2.5),
          boxShadow: [
            ...dominoReliefShadows(dominoDepth(width, height)),
            if (highlight)
              const BoxShadow(color: DominoPalette.highlight, spreadRadius: 3),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Stack(
            children: [
              horizontal ? Row(children: halves) : Column(children: halves),
              Center(
                child: _Rivet(size: math.min(width, height) * 0.16),
              ),
              // Reflet cartoon : bande claire en haut à gauche, sans bloquer le toucher.
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment(0.3, 0.3),
                        colors: [DominoPalette.sheen, DominoPalette.sheenEnd],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clou central en laiton, comme sur les vraies pierres.
class _Rivet extends StatelessWidget {
  const _Rivet({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('domino-rivet'),
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [_brassLight, _brassDark],
        ),
      ),
    );
  }
}

/// Dos d'une pierre en relief (pioche, main adverse, vols), #2201.
class DominoBack extends StatelessWidget {
  const DominoBack({super.key, this.radius = 5, this.depth});

  final double radius;

  /// Épaisseur visible ; null : déduite de la taille.
  final double? depth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final short = math.min(constraints.maxWidth, constraints.maxHeight);
        final side = short.isFinite ? short : 24.0;
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                DominoPalette.backLight,
                DominoPalette.back,
                DominoPalette.backDark
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: _outlineColor, width: 2),
            boxShadow: dominoReliefShadows(
              depth ?? dominoDepth(side, side),
              side: DominoPalette.backSide,
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            margin: EdgeInsets.all(side * 0.1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius * 0.6),
              border: Border.all(color: DominoPalette.backTrim),
            ),
            alignment: Alignment.center,
            child: _Rivet(size: side * 0.28),
          ),
        );
      },
    );
  }
}

/// Tuile posée dans la chaîne. Horizontale dans une rangée, verticale au virage.
class ChainTile extends StatelessWidget {
  const ChainTile({
    super.key,
    required this.tile,
    required this.length,
    required this.turn,
    required this.reverse,
    this.highlight = false,
    this.onTap,
  });

  final PlacedTile tile;
  final double length;
  final bool turn;
  final bool reverse;
  final bool highlight;
  final void Function(TapUpDetails details)? onTap;

  @override
  Widget build(BuildContext context) {
    final first = (turn || !reverse) ? tile.left : tile.right;
    final second = (turn || !reverse) ? tile.right : tile.left;
    final width = turn ? length / 2 : length;
    final height = turn ? length : length / 2;
    final face = DominoFace(
      first: first,
      second: second,
      width: width,
      height: height,
      horizontal: !turn,
      highlight: highlight,
    );
    if (onTap == null) return face;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: onTap,
      child: face,
    );
  }
}

/// Chaîne posée autour de la première pierre (#930, #960). La pierre d'ouverture reste au centre
/// et chaque pierre a une place fixe : ajouter une pierre ne déplace jamais les autres.
/// Le zoom ne réduit la chaîne que lorsqu'elle déborde du tapis.
class DominoChain extends StatefulWidget {
  const DominoChain({
    super.key,
    required this.chain,
    required this.leftOpen,
    required this.rightOpen,
    required this.onEndTap,
    this.openingId,
    this.litId,
    this.landing = const <String>{},
    this.keyOf,
  });

  final List<PlacedTile> chain;
  final bool leftOpen;
  final bool rightOpen;
  final void Function(DominoSide side) onEndTap;

  /// Id de la première pierre posée. Sans lui (partie rechargée), la pierre du milieu sert de centre.
  final String? openingId;

  /// Pierre à éclairer (dernier coup de la manche, #2249).
  final String? litId;

  /// Pierres en route vers la chaîne : leur case reste vide jusqu'à l'arrivée (#1380).
  final Set<String> landing;

  /// Repères des vols sur chaque pierre posée (#1380).
  final GlobalKey Function(String name)? keyOf;

  @override
  State<DominoChain> createState() => _DominoChainState();
}

class _DominoChainState extends State<DominoChain> {
  int _openingIndex() {
    final chain = widget.chain;
    final id = widget.openingId;
    final index = id == null ? -1 : chain.indexWhere((tile) => tile.id == id);
    return index >= 0 ? index : chain.length ~/ 2;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final chain = widget.chain;
        final availableWidth = constraints.maxWidth;
        final availableHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : availableWidth;
        // Demi-largeur du tapis en unités de demi-pierre (pair).
        final halfWidth = availableWidth >= 480 ? 8 : 6;
        // Taille de départ : la chaîne commence grande (#960, #1022).
        final startUnit = chainStartUnit(
          width: availableWidth,
          halfWidth: halfWidth,
        );
        // Zoom arrière dès que la chaîne déborde en largeur OU en hauteur ; le serpent est
        // recalé à ce zoom. Jamais de défilement (#1043).
        final fitted = layoutChainFitted(
          count: chain.length,
          openIndex: _openingIndex(),
          width: availableWidth,
          height: availableHeight,
          unit: startUnit,
        );
        final slots = fitted.slots;
        // Taille réelle à l'écran : le zoom est appliqué à la taille de pierre, sans transformation.
        final unit = startUnit * fitted.scale;
        final length = unit * 2;
        // Hauteur du contenu = zone disponible : la chaîne tient entière, sans défilement (#1043).
        final contentHeight = availableHeight;

        final last = chain.length - 1;
        final tiles = <Widget>[];
        for (var i = 0; i < chain.length; i++) {
          final slot = slots[i];
          final sides = <DominoSide>[
            if (i == 0 && widget.leftOpen) DominoSide.left,
            if (i == last && widget.rightOpen) DominoSide.right,
          ];
          void Function(TapUpDetails)? onTap;
          if (sides.isNotEmpty) {
            onTap = (details) {
              if (sides.length == 1) {
                widget.onEndTap(sides.first);
              } else {
                final tileWidth = slot.vertical ? unit : length;
                widget.onEndTap(
                  details.localPosition.dx < tileWidth / 2
                      ? DominoSide.left
                      : DominoSide.right,
                );
              }
            };
          }
          final hidden = widget.landing.contains(chain[i].id);
          final tile = DominoImpact(
            hidden: hidden,
            child: MaskedSlot(
              key: widget.keyOf?.call('chain:${chain[i].id}'),
              hidden: hidden,
              child: ChainTile(
                tile: chain[i],
                length: length,
                turn: slot.vertical,
                reverse: slot.reverse,
                highlight: onTap != null || chain[i].id == widget.litId,
                onTap: onTap,
              ),
            ),
          );
          // Position absolue depuis le centre fixe : la pierre d'ouverture (x=-1..1, y=0..1) est centrée.
          tiles.add(
            Positioned(
              key: ValueKey(chain[i].id),
              left: availableWidth / 2 + slot.x * unit,
              top: contentHeight / 2 + (slot.y - 0.5) * unit,
              width: slot.width * unit,
              height: slot.height * unit,
              child: sides.isNotEmpty
                  ? Semantics(
                      button: true,
                      label: Strings.dominoPlaceHere,
                      child: tile,
                    )
                  : tile,
            ),
          );
        }

        return ClipRect(
          child: SizedBox(
            width: availableWidth,
            height: contentHeight,
            child: Stack(clipBehavior: Clip.none, children: tiles),
          ),
        );
      },
    );
  }
}

/// Atterrissage (#2202) : quand la pierre arrive ([hidden] passe à faux), elle
/// s'écrase un instant puis se stabilise, avec une onde de choc.
class DominoImpact extends StatefulWidget {
  const DominoImpact({super.key, required this.hidden, required this.child});

  final bool hidden;
  final Widget child;

  @override
  State<DominoImpact> createState() => _DominoImpactState();
}

class _DominoImpactState extends State<DominoImpact>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant DominoImpact oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hidden && !widget.hidden) _hit.forward(from: 0);
  }

  @override
  void dispose() {
    _hit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _hit,
      child: widget.child,
      builder: (context, child) {
        final t = _hit.value;
        final rest = 1 - t;
        return CustomPaint(
          painter: t < 1 ? _ShockwavePainter(t) : null,
          child: Transform.scale(
            scale: 1 + 0.16 * rest * math.cos(t * math.pi * 2),
            child: child,
          ),
        );
      },
    );
  }
}

class _ShockwavePainter extends CustomPainter {
  const _ShockwavePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).inflate(14 * t);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - t)
        ..color = Color.fromRGBO(255, 244, 200, 0.9 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(covariant _ShockwavePainter oldDelegate) =>
      oldDelegate.t != t;
}
