import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/multiplayer/room_snapshot.dart';
import 'online_phase.dart';

/// Écran de la Chkobba en ligne : attente, tour du joueur, fin de partie (issue #1348).
///
/// Quand [room] est fourni, l'écran suit la salle : dès que les deux joueurs
/// sont présents, il passe en « Partie lancée » (issue #1557).
class OnlineChkobbaView extends StatefulWidget {
  const OnlineChkobbaView({
    super.key,
    required this.roomCode,
    required this.phase,
    this.iWon,
    this.room,
  });

  final String roomCode;
  final OnlinePhase phase;

  /// Renseigné seulement en fin de partie : vrai si ce joueur a gagné.
  final bool? iWon;

  /// Suivi en temps réel de la salle. Null : pas de suivi (tests, mode hors ligne).
  final Stream<RoomSnapshot?>? room;

  @override
  State<OnlineChkobbaView> createState() => _OnlineChkobbaViewState();
}

class _OnlineChkobbaViewState extends State<OnlineChkobbaView> {
  StreamSubscription<RoomSnapshot?>? _sub;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(OnlineChkobbaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room != widget.room) {
      _sub?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    final room = widget.room;
    if (room == null) return;
    _sub = room.listen(
      (snapshot) {
        if (snapshot?.started == true && !_started && mounted) {
          setState(() => _started = true);
        }
      },
      onError: (Object error) {
        // Une erreur de suivi n'arrête pas l'écran : il reste sur sa phase.
        debugPrint('Salle ${widget.roomCode} : suivi interrompu ($error)');
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Phase affichée : la phase d'origine, sauf quand la salle vient de se remplir.
  OnlinePhase get _effectivePhase {
    final waiting = widget.phase == OnlinePhase.waitingOpponent ||
        widget.phase == OnlinePhase.connecting;
    return _started && waiting ? OnlinePhase.started : widget.phase;
  }

  String get _message {
    switch (_effectivePhase) {
      case OnlinePhase.connecting:
        return 'Connexion à la partie…';
      case OnlinePhase.waitingOpponent:
        return 'En attente de l\'adversaire…';
      case OnlinePhase.started:
        return 'Partie lancée';
      case OnlinePhase.yourTurn:
        return 'À vous de jouer';
      case OnlinePhase.opponentTurn:
        return 'Tour de l\'adversaire';
      case OnlinePhase.finished:
        if (widget.iWon == true) return 'Vous avez gagné !';
        if (widget.iWon == false) return 'Vous avez perdu';
        return 'Partie terminée';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showCode = _effectivePhase == OnlinePhase.waitingOpponent;
    return Scaffold(
      appBar: AppBar(title: const Text('Chkobba en ligne')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _message,
              key: const Key('online-message'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (showCode) ...[
              const SizedBox(height: 16),
              const Text('Code de la salle'),
              SelectableText(
                widget.roomCode,
                key: const Key('online-room-code'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
