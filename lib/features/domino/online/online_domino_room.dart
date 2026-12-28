import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/multiplayer/domino_move_sync.dart';
import '../../../core/multiplayer/online_game.dart';
import '../../../core/multiplayer/room_service.dart';
import '../../../core/multiplayer/room_snapshot.dart';

/// Dépendances de la salle Domino en ligne (#2079). Injectables pour les tests.
class OnlineDominoDeps {
  const OnlineDominoDeps({
    required this.roomService,
    required this.signIn,
    required this.onlineId,
    required this.playerName,
    required this.watchRoom,
    required this.start,
  });

  final RoomService roomService;

  /// Connexion anonyme : identifiant Firebase, ou null si elle échoue.
  final Future<String?> Function() signIn;

  /// Identifiant interne du joueur, jamais affiché (#1635).
  final Future<String> Function() onlineId;

  /// Pseudo du profil, écrit dans la salle.
  final Future<String> Function() playerName;

  /// Suivi en temps réel de la salle.
  final Stream<RoomSnapshot?> Function(String code) watchRoom;

  /// Lance la partie une fois la salle pleine.
  final Future<DominoOnlineMatch> Function(
    String code,
    String uid,
    List<String> players,
    int targetScore,
  ) start;
}

/// Salle Domino en ligne : créer une salle, ou rejoindre avec son code (#2079).
class OnlineDominoRoom extends StatefulWidget {
  const OnlineDominoRoom({
    super.key,
    required this.deps,
    required this.onStarted,
    this.initialCode,
  });

  final OnlineDominoDeps deps;

  /// Salle déjà rejointe (défi accepté) : la salle s'ouvre et attend l'adversaire.
  final String? initialCode;

  /// Appelé quand la partie est prête : l'écran de jeu la reçoit.
  final void Function(DominoOnlineMatch match) onStarted;

  @override
  State<OnlineDominoRoom> createState() => _OnlineDominoRoomState();
}

class _OnlineDominoRoomState extends State<OnlineDominoRoom> {
  final TextEditingController _codeField = TextEditingController();
  StreamSubscription<RoomSnapshot?>? _sub;
  String? _uid;
  String? _code;
  String? _error;
  bool _starting = false;

  @override
  void dispose() {
    _sub?.cancel();
    _codeField.dispose();
    super.dispose();
  }

  Future<String?> _ensureUid() async {
    final known = _uid;
    if (known != null) return known;
    final uid = await widget.deps.signIn();
    if (uid == null) {
      _fail('Connexion impossible : vérifie le réseau');
      return null;
    }
    _uid = uid;
    return uid;
  }

  void _fail(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _create() async {
    setState(() => _error = null);
    final uid = await _ensureUid();
    if (uid == null) return;
    try {
      final code = await widget.deps.roomService.createRoom(
        uid,
        await widget.deps.onlineId(),
        name: await widget.deps.playerName(),
        gameId: dominoGame.id,
      );
      _attach(code);
    } catch (_) {
      _fail('Erreur réseau, réessaie');
    }
  }

  Future<void> _join() async {
    setState(() => _error = null);
    final uid = await _ensureUid();
    if (uid == null) return;
    final typed = _codeField.text.trim().toUpperCase();
    try {
      final outcome = await widget.deps.roomService.joinRoom(
        typed,
        uid,
        await widget.deps.onlineId(),
        name: await widget.deps.playerName(),
      );
      switch (outcome) {
        case JoinOutcome.joined:
        case JoinOutcome.rejoined:
          _attach(typed);
        case JoinOutcome.full:
          _fail('Salle pleine');
        case JoinOutcome.notFound:
          _fail('Salle introuvable');
        case JoinOutcome.invalidCode:
          _fail('Code invalide');
      }
    } catch (_) {
      _fail('Erreur réseau, réessaie');
    }
  }

  void _attach(String code) {
    _sub?.cancel();
    if (mounted) setState(() => _code = code);
    _sub = widget.deps.watchRoom(code).listen(_onRoom);
  }

  void _onRoom(RoomSnapshot? room) {
    if (_starting || room == null) return;
    if (room.gameId != dominoGame.id) {
      _fail("Cette salle n'est pas une salle de Domino");
      return;
    }
    if (room.players.length >= dominoGame.playerCount) {
      unawaited(_start(room.players, room.target ?? 50));
    }
  }

  Future<void> _start(List<String> players, int targetScore) async {
    final uid = _uid;
    final code = _code;
    if (uid == null || code == null || _starting) return;
    _starting = true;
    try {
      final match = await widget.deps.start(code, uid, players, targetScore);
      if (mounted) {
        widget.onStarted(match);
      } else {
        // Salle fermée pendant la donne : l'adversaire ne doit pas attendre.
        unawaited(match.leave?.call());
      }
    } catch (_) {
      _starting = false;
      _fail('Partie impossible à lancer : vérifie le réseau');
    }
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCode;
    if (initial != null) {
      unawaited(_openInitial(initial));
    }
  }

  Future<void> _openInitial(String code) async {
    final uid = await _ensureUid();
    if (uid == null || !mounted) return;
    _attach(code);
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    final error = _error;
    // Material transparent : le TextField exige un ancêtre Material (#2094),
    // absent quand ce panneau est monté directement dans le menu.
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (code == null) ...[
            ElevatedButton(
              key: const Key('domino-room-create'),
              onPressed: _create,
              child: const Text('Créer une salle'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('domino-room-code'),
              controller: _codeField,
              decoration: const InputDecoration(labelText: 'Code de la salle'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('domino-room-join'),
              onPressed: _join,
              child: const Text('Rejoindre'),
            ),
          ] else
            Text(
              "Code de la salle : $code\nEn attente de l'adversaire…",
              key: const Key('domino-room-code-shown'),
              textAlign: TextAlign.center,
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                error,
                key: const Key('domino-room-error'),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
