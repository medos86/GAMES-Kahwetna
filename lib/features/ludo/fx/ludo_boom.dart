import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/theme/comic_palette.dart';
import '../../../game/ludo.dart';

/// Cases où un pion vient d'être capturé entre [before] et [after].
List<Cell> ludoCaptureCells(List<Token> before, List<Token> after) {
  final old = {for (final k in before) k.id: k};
  return {
    for (final k in after)
      if (k.progress == 0 && (old[k.id]?.progress ?? 0) != 0)
        cellOf(old[k.id]!)!,
  }.toList();
}

/// « BOUM ! » et onde de choc sur la case de capture (#2302), après [delayMs].
class LudoBoomLayer extends StatefulWidget {
  const LudoBoomLayer({
    super.key,
    required this.game,
    required this.unit,
    required this.delayMs,
  });

  final LudoState game;
  final double unit;
  final int delayMs;

  @override
  State<LudoBoomLayer> createState() => _LudoBoomLayerState();
}

class _LudoBoomLayerState extends State<LudoBoomLayer>
    with SingleTickerProviderStateMixin {
  static const _boomMs = 800;
  late final AnimationController _anim = AnimationController(vsync: this);
  List<Cell> _cells = const [];
  int _delay = 0;

  @override
  void didUpdateWidget(LudoBoomLayer old) {
    super.didUpdateWidget(old);
    // Seule une capture annoncée compte : une nouvelle partie n'explose pas.
    if (widget.game.note is! CapturedNote ||
        identical(widget.game.note, old.game.note) ||
        MediaQuery.disableAnimationsOf(context)) return;
    _cells = ludoCaptureCells(old.game.tokens, widget.game.tokens);
    _delay = widget.delayMs;
    _anim
      ..duration = Duration(milliseconds: _delay + _boomMs)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.unit;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final elapsed = _anim.value * (_delay + _boomMs);
          if (!_anim.isAnimating || elapsed < _delay) {
            return const SizedBox.shrink();
          }
          final v = ((elapsed - _delay) / _boomMs).clamp(0.0, 1.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final cell in _cells)
                Positioned(
                  left: (cell.col - 1.5) * u,
                  top: (cell.row - 1.5) * u,
                  width: 4 * u,
                  height: 4 * u,
                  child: Opacity(
                    opacity: v < 0.6 ? 1 : (1 - v) / 0.4,
                    child: CustomPaint(
                      painter: _ShockPainter(v),
                      child: Center(
                        child: Transform.scale(
                          scale: Curves.elasticOut.transform(
                            (v * 1.6).clamp(0.0, 1.0),
                          ),
                          child: Transform.rotate(
                            angle: -0.18,
                            child: FittedBox(
                              child: Text(
                                t('ludoBoom'),
                                style: const TextStyle(
                                  fontFamily: 'Bangers',
                                  fontSize: 34,
                                  color: ComicPalette.yellow,
                                  shadows: [
                                    Shadow(
                                      color: ComicPalette.ink,
                                      offset: Offset(3, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Anneau qui s'élargit et traits d'impact.
class _ShockPainter extends CustomPainter {
  const _ShockPainter(this.v);

  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * Curves.easeOut.transform(v);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas.drawCircle(c, r, stroke(ComicPalette.ink, 7 * (1 - v) + 2));
    canvas.drawCircle(c, r, stroke(ComicPalette.orange, 5 * (1 - v) + 1));
    for (var i = 0; i < 10; i++) {
      final dir = Offset.fromDirection(i * math.pi / 5);
      canvas.drawLine(c + dir * r * 0.8, c + dir * r * 1.15,
          stroke(ComicPalette.red, 4 * (1 - v) + 1));
    }
  }

  @override
  bool shouldRepaint(_ShockPainter old) => old.v != v;
}
