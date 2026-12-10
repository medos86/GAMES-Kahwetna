import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/multiplayer/room_snapshot.dart';
import 'online_chkobba_board.dart';
import 'online_chkobba_controller.dart';
import 'online_chkobba_session.dart';
import 'online_phase.dart';

/// Écran de la Chkobba en ligne : attente, tour du joueur, fin de partie (issue #1348).
///
/// Quand [room] est fourni, l'écran suit la salle : dès que les deux joueurs
/// sont présents, il passe en « Partie lancée » (issue #1557). Si [startGame]
/// est fourni, il lance alors la partie et affiche le plateau (issue #1570).
class OnlineChkobbaView extends StatefulWidget {
  const OnlineChkobbaView({
    super.key,
    required this.roomCode,
    required this.phase,
    this.iWon,
    this.room,
    this.startGame,
  });

  final String roomCode;
  final OnlinePhase phase;

  /// Renseigné seulement en fin de partie : vrai si ce joueur a gagné.
  final bool? iWon;

  /// Suivi en temps réel de la salle. Null : pas de suivi (tests, mode hors ligne).
  final Stream<RoomSnapshot?>? room;

  /// Crée la partie une fois la salle pleine. Null : pas de plateau (tests).
  final Future<OnlineChkobbaController> Function(List<String> players)?
      startGame;

  @override
  State<OnlineChkobbaView> createState() => _OnlineChkobbaViewState();
}

class _OnlineChkobbaViewState extends State<OnlineChkobbaView> {
  StreamSubscription<RoomSnapshot?>? _sub;
  bool _started = false;
  List<String> _players = const [];
  bool _starting = false;
  String? _startError;
  OnlineChkobbaController? _controller;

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
        if (_started || snapshot == null || !snapshot.started) return;
        if (!mounted) return;
        setState(() {
          _started = true;
          _players = snapshot.players;
        });
        _maybeStartGame();
      },
      onError: (Object error) {
        // Une erreur de suivi n'arrête pas l'écran : il reste sur sa phase.
        debugPrint('Salle ${widget.roomCode} : suivi interrompu ($error)');
      },
    );
  }

  /// Lance la partie une seule fois, quand la salle est pleine.
  void _maybeStartGame() {
    final start = widget.startGame;
    if (start == null || _starting || _controller != null) return;
    _starting = true;
    unawaited(
      start(_players).then<void>(
        (controller) {
          if (!mounted) {
            controller.dispose();
            return;
          }
          setState(() {
            _controller = controller;
            _starting = false;
          });
        },
        onError: (Object error) {
          debugPrint(
            'Salle ${widget.roomCode} : lancement impossible ($error)',
          );
          if (!mounted) return;
          setState(() {
            _starting = false;
            _startError = 'Partie impossible à lancer : vérifie le réseau';
          });
        },
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  /// Phase affichée : la phase d'origine, sauf quand la salle vient de se remplir.
  OnlinePhase get _effectivePhase {
    final waiting = widget.phase == OnlinePhase.waitingOpponent ||
        widget.phase == OnlinePhase.connecting;
    return _started && waiting ? OnlinePhase.started : widget.phase;
  }

  String get _message {
    final error = _startError;
    if (error != null) return error;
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
    final controller = _controller;
    if (controller != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chkobba en ligne')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: OnlineChkobbaBoard(controller: controller),
        ),
      );
    }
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
