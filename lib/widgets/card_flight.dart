import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/services/card_animations.dart';

/// Position écran d'un widget identifié par [key], ou null s'il n'est pas affiché (#238).
Rect? rectOfKey(GlobalKey key) {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Fait voler [child] de [from] vers la position courante de [to] (#224).
/// [to] est relue à chaque image : si la mise en page bouge pendant le vol
/// (main qui se recentre, pile qui change), la carte suit sa vraie place.
/// [delay] retarde le départ (distributions échelonnées) ; aucun tween ne tourne
/// pendant ce temps, et le minuteur est annulé si l'écran disparaît avant.
/// [hold] garde la carte visible à [from] pendant le délai, au lieu de la cacher.
/// [occluder] : zone (ex. tableau de score) que la carte traverse sans la
/// recouvrir ; sa partie au-dessus du bord bas de la zone est masquée (#357).
/// Sans effet si le réglage est coupé, si le système réduit les animations,
/// ou si [from] / la cible initiale est absente.
/// Les vols (en cours ou en attente) sont retirés dès que la route de [context]
/// est quittée : ils sont dans l'overlay global et survivraient à l'écran (#2225).
Future<void> flyCard({
  required BuildContext context,
  required Rect? from,
  required Rect? Function() to,
  Widget? child,
  Widget Function(Size size)? sizedChild,
  Widget Function(Rect rect, double t)? frameChild,
  Duration duration = const Duration(milliseconds: 300),
  Duration delay = Duration.zero,
  bool hold = false,
  Future<void>? after,
  Rect? Function()? occluder,
  Curve curve = Curves.easeInOutCubic,
}) {
  final start = to();
  if (from == null || start == null) return Future<void>.value();
  assert(child != null || sizedChild != null || frameChild != null);
  if (!cardAnimations.value || MediaQuery.disableAnimationsOf(context)) {
    return Future<void>.value();
  }
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return Future<void>.value();
  final route = ModalRoute.of(context);
  if (route != null && !route.isActive) return Future<void>.value();

  final done = Completer<void>();
  var lastTo = start;
  OverlayEntry? entry;
  OverlayEntry? waiting;
  var launched = false;
  var cancelled = false;

  void finish() {
    entry?.remove();
    entry = null;
    waiting?.remove();
    waiting = null;
    if (!done.isCompleted) done.complete();
  }

  void launch() {
    if (launched || cancelled) return;
    launched = true;
    waiting?.remove();
    waiting = null;
    if (!overlay.mounted || !context.mounted) {
      if (!done.isCompleted) done.complete();
      return;
    }
    entry = OverlayEntry(
      builder: (_) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: curve,
        onEnd: finish,
        builder: (context, t, _) {
          // Cible relue à chaque image ; on garde la dernière connue si elle disparaît.
          final target = to() ?? lastTo;
          lastTo = target;
          final r = Rect.lerp(from, target, t)!;
          if (frameChild != null) {
            // Cadre piloté par l'appelant (ex. pierre qui tourne sans être étirée) : il reçoit le rect et t.
            return Positioned.fromRect(
              rect: r,
              child: IgnorePointer(child: frameChild(r, t)),
            );
          }
          if (sizedChild != null) {
            // Carte redessinée à son rectangle du moment (ex. pierre qui passe de verticale à
            // horizontale) : jamais étirée par une mise à l'échelle non uniforme.
            return Positioned.fromRect(
              rect: r,
              child: IgnorePointer(child: sizedChild(r.size)),
            );
          }
          // Position fixe (taille de départ) + transformation : aucun relayout par image (#1624).
          final transform = Matrix4.identity()
            ..translate(r.left - from.left, r.top - from.top)
            ..scale(r.width / from.width, r.height / from.height);
          final occ = occluder?.call();
          Widget content = child!;
          if (occ != null) {
            // Coupe sous le bord bas de la zone : exprimée dans l'espace de la carte,
            // donc seul le clip change par image, sans relayout (#357).
            final scaleY = r.height / from.height;
            final clipY = scaleY == 0 ? 0.0 : (occ.bottom - r.top) / scaleY;
            content = ClipRect(clipper: _BelowEdgeClipper(clipY), child: child);
          }
          return Positioned.fromRect(
            rect: from,
            child: IgnorePointer(
              child: Transform(
                alignment: Alignment.topLeft,
                transform: transform,
                child: content,
              ),
            ),
          );
        },
      ),
    );
    overlay.insert(entry!);
  }

  if (delay > Duration.zero || after != null) {
    // Pendant le délai : aucun tween (#1598). hold garde la carte posée à [from].
    final held = Positioned.fromRect(
      rect: from,
      child: IgnorePointer(
        child: child ?? sizedChild?.call(from.size) ?? frameChild!(from, 0),
      ),
    );
    waiting = OverlayEntry(
      builder: (_) => _FlyDelay(
        delay: delay,
        onFire: launch,
        onCancel: () {
          if (launched) return;
          cancelled = true;
          if (!done.isCompleted) done.complete();
        },
        builder: (_) => hold ? held : const SizedBox.shrink(),
      ),
    );
    overlay.insert(waiting!);
    // Avec [after] : le vol part dès que [after] est fini (#1632). L'ordre est
    // celui des appels, donc une carte posée reste au-dessus des cartes prises.
    after?.then((_) {
      launch();
    });
  } else {
    launch();
  }
  // Sortie de l'écran : tout vol disparaît tout de suite.
  route?.popped.then((_) {
    if (done.isCompleted) return;
    cancelled = true;
    finish();
  });
  return done.future;
}

/// Attend [delay] puis appelle [onFire]. Le minuteur est annulé au démontage
/// (écran fermé ou test terminé avant la fin du délai) : [onCancel] est alors
/// appelé, pour que le vol ne reste pas bloqué.
class _FlyDelay extends StatefulWidget {
  const _FlyDelay({
    required this.delay,
    required this.onFire,
    required this.onCancel,
    required this.builder,
  });

  final Duration delay;
  final VoidCallback onFire;
  final VoidCallback onCancel;
  final WidgetBuilder builder;

  @override
  State<_FlyDelay> createState() => _FlyDelayState();
}

class _FlyDelayState extends State<_FlyDelay> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Sans délai (cas [after]), c'est le signal d'attente qui lance le vol.
    if (widget.delay > Duration.zero) {
      _timer = Timer(widget.delay, () {
        _timer = null;
        widget.onFire();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    // Sans effet si le vol a déjà été lancé (voir flyCard).
    widget.onCancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// Garde la partie de la carte située sous [y] (coordonnées locales de la carte).
class _BelowEdgeClipper extends CustomClipper<Rect> {
  const _BelowEdgeClipper(this.y);

  final double y;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-1e4, y, 1e4, 1e4);

  @override
  bool shouldReclip(_BelowEdgeClipper old) => old.y != y;
}
