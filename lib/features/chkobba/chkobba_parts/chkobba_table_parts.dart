part of '../chkobba_screen.dart';

/// Alerte « dernier tour » (pioche vide) : bulle BD avec clochette qui oscille et son unique.
/// Affichée [visibleFor] secondes puis retirée du tapis.
class ChkobbaLastTurnAlert extends StatefulWidget {
  const ChkobbaLastTurnAlert({
    super.key,
    this.visibleFor = const Duration(seconds: 2),
  });

  final Duration visibleFor;

  @override
  State<ChkobbaLastTurnAlert> createState() => _ChkobbaLastTurnAlertState();
}

class _ChkobbaLastTurnAlertState extends State<ChkobbaLastTurnAlert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  )..repeat(reverse: true);

  bool _visible = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    Sounds.play(Sfx.bell);
    _hideTimer = Timer(widget.visibleFor, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox(width: 90, height: 28);
    return Semantics(
      liveRegion: true,
      label: t('sLastTurn'),
      child: ExcludeSemantics(
        child: ComicPanel(
          color: ComicPalette.yellow,
          outlineColor: ComicPalette.ink,
          radius: 10,
          shadowOffset: const Offset(4, 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _swing,
                builder: (context, child) => Transform.rotate(
                  angle: (_swing.value - 0.5) * 0.7,
                  child: child,
                ),
                child: const Icon(
                  Icons.notifications_active,
                  size: 26,
                  color: ComicPalette.ink,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    t('sLastTurn'),
                    style: const TextStyle(
                      fontFamily: 'Bangers',
                      fontSize: 22,
                      letterSpacing: 1.5,
                      color: ComicPalette.ink,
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
