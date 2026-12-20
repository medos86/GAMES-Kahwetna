import 'package:flutter/material.dart';

/// Petit label animé qui monte, reste environ une seconde, puis disparaît.
///
/// Rouge pour une erreur (pas de pub, serveur muet), bleu pour une info
/// (limite du jour atteinte). Ne fait rien si aucun Overlay n'est disponible.
void showAdNotice(
  BuildContext context,
  String text, {
  required bool isError,
  Duration hold = const Duration(seconds: 1),
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _AdNoticeToast(
      text: text,
      color: isError ? const Color(0xFFD32F2F) : const Color(0xFF1976D2),
      hold: hold,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _AdNoticeToast extends StatefulWidget {
  const _AdNoticeToast({
    required this.text,
    required this.color,
    required this.hold,
    required this.onDone,
  });

  final String text;
  final Color color;
  final Duration hold;
  final VoidCallback onDone;

  @override
  State<_AdNoticeToast> createState() => _AdNoticeToastState();
}

class _AdNoticeToastState extends State<_AdNoticeToast>
    with SingleTickerProviderStateMixin {
  static const _fade = Duration(milliseconds: 250);
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _fade)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          Future<void>.delayed(widget.hold, () {
            if (mounted) _controller.reverse();
          });
        } else if (status == AnimationStatus.dismissed) {
          widget.onDone();
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    return Positioned(
      left: 24,
      right: 24,
      bottom: 96,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.5),
              end: Offset.zero,
            ).animate(curve),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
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
