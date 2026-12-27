import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/i18n/app_language.dart';
import 'comic/action_burst.dart';

/// Fin de manche en trois temps (#2249) :
/// 1. [hold] : plateau net, le dernier coup finit son vol et son éclairage ;
/// 2. [banner] : éclat BD sur un voile léger, un toucher passe à la suite ;
/// 3. [child] (menu de fin) apparaît en fondu.
///
/// Pendant les deux premiers temps, le plateau ne reçoit aucun toucher.
/// Changer la `key` rejoue la séquence.
class RoundEndReveal extends StatefulWidget {
  const RoundEndReveal({
    super.key,
    required this.burst,
    required this.child,
    this.hold = const Duration(milliseconds: 1100),
    this.banner = const Duration(milliseconds: 1400),
    this.onRevealed,
  });

  final String burst;
  final Widget child;
  final Duration hold;
  final Duration banner;

  /// Appelé une fois, quand le menu de fin apparaît (ex. pub de fin de partie).
  final VoidCallback? onRevealed;

  @override
  State<RoundEndReveal> createState() => _RoundEndRevealState();
}

enum _Step { hold, banner, panel }

class _RoundEndRevealState extends State<RoundEndReveal> {
  _Step _step = _Step.hold;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.hold, _showBanner);
  }

  void _showBanner() {
    if (!mounted) return;
    setState(() => _step = _Step.banner);
    _timer = Timer(widget.banner, _showPanel);
  }

  void _showPanel() {
    _timer?.cancel();
    if (!mounted || _step == _Step.panel) return;
    setState(() => _step = _Step.panel);
    widget.onRevealed?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _Step.hold:
        return const AbsorbPointer(child: SizedBox.expand());
      case _Step.banner:
        return Semantics(
          liveRegion: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _showPanel,
            child: ColoredBox(
              color: const Color(0x55000000),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ActionBurst(text: widget.burst, size: 180),
                    const SizedBox(height: 12),
                    Text(
                      t('endSkip'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        decoration: TextDecoration.none,
                        shadows: [Shadow(blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      case _Step.panel:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          builder: (context, v, child) => Opacity(opacity: v, child: child),
          child: widget.child,
        );
    }
  }
}
