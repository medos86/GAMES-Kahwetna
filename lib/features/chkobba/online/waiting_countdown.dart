import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/multiplayer/friend_invites.dart';

/// Durée d'attente de l'adversaire, en secondes.
const int waitingCountdownSeconds = kInviteTtlSeconds;

/// Spinner avec compte à rebours pendant l'attente de l'adversaire.
///
/// L'anneau se vide au fil du temps : il est déterminé, donc il ne tourne pas
/// indéfiniment. [onExpired] est appelé une fois le délai écoulé.
class WaitingCountdown extends StatefulWidget {
  const WaitingCountdown({
    super.key,
    this.seconds = waitingCountdownSeconds,
    this.onExpired,
    this.showSpinner = true,
  });

  final int seconds;
  final VoidCallback? onExpired;

  /// Faux : seul le texte du compte à rebours reste (écran Défier, sans anneau).
  final bool showSpinner;

  @override
  State<WaitingCountdown> createState() => _WaitingCountdownState();
}

class _WaitingCountdownState extends State<WaitingCountdown> {
  late int _left;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _left = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void _tick(Timer timer) {
    if (!mounted) return;
    if (_left <= 1) {
      timer.cancel();
      setState(() => _left = 0);
      widget.onExpired?.call();
      return;
    }
    setState(() => _left -= 1);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expired = _left == 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showSpinner) ...[
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              key: const Key('waiting-spinner'),
              value: widget.seconds == 0 ? 0 : _left / widget.seconds,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          expired ? 'Pas de réponse' : 'Temps restant : $_left s',
          key: const Key('waiting-countdown'),
        ),
      ],
    );
  }
}
