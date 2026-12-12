import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/multiplayer/firebase_anonymous.dart';
import '../../../core/multiplayer/firestore_deal_store.dart';
import '../../../core/multiplayer/firestore_move_store.dart';
import '../../../core/multiplayer/invite_text.dart';
import '../../../core/multiplayer/firestore_room_gateway.dart';
import '../../../core/multiplayer/room_code.dart';
import '../../../core/multiplayer/room_service.dart';
import '../../../core/multiplayer/room_snapshot.dart';
import '../../../core/services/profile_store.dart';
import '../../../core/theme/game_style.dart';
import '../../../widgets/comic/comic_backdrop.dart';
import '../../../widgets/comic/comic_panel.dart';
import '../../chkobba/online/online_chkobba_session.dart';
import '../../chkobba/online/online_chkobba_view.dart';
import '../../chkobba/online/online_phase.dart';

/// Dépendances du mode en ligne : salles et connexion anonyme (issue #1349).
class OnlineDeps {
  const OnlineDeps({
    required this.roomService,
    required this.signIn,
    this.watchRoom,
    this.startChkobba,
  });

  final RoomService roomService;
  final Future<String?> Function() signIn;

  /// Suivi d'une salle en temps réel (issue #1557). Null : pas de suivi.
  final Stream<RoomSnapshot?> Function(String code)? watchRoom;

  /// Lance la partie de Chkobba une fois la salle pleine (issue #1570). Null : pas de plateau.
  final OnlineChkobbaStarter? startChkobba;
}

/// Dépendances réelles. Créées seulement quand le joueur crée ou rejoint une salle.
OnlineDeps liveOnlineDeps() {
  return OnlineDeps(
    roomService: RoomService(
      gateway: FirestoreRoomGateway(db: FirebaseFirestore.instance),
    ),
    signIn: firebaseAnonymousSignIn,
    watchRoom: (code) => watchRoomInFirestore(FirebaseFirestore.instance, code),
    startChkobba: (code, uid, players) {
      final moves = FirestoreMoveStore(
        db: FirebaseFirestore.instance,
        roomCode: code,
      );
      return startOnlineChkobba(
        dealStore: FirestoreDealStore(
          db: FirebaseFirestore.instance,
          roomCode: code,
        ),
        moveStore: moves,
        revealStore: moves,
        myUid: uid,
        players: players,
        onlineStatus: moves.watchOnline(),
      );
    },
  );
}

/// Accès au mode en ligne : créer ou rejoindre une salle (issue #1349, réécrit #1426).
/// Le pseudo vient du profil de l'appli (issue #1634).
class OnlinePlayScreen extends StatefulWidget {
  const OnlinePlayScreen({super.key, this.deps});

  /// Fabrique des dépendances, injectable pour les tests.
  final OnlineDeps Function()? deps;

  @override
  State<OnlinePlayScreen> createState() => _OnlinePlayScreenState();
}

class _OnlinePlayScreenState extends State<OnlinePlayScreen> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;
  bool _loaded = false;
  String? _error;
  String? _uid;
  String _pseudo = '';

  @override
  void initState() {
    super.initState();
    _loadPseudo();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// Pseudo du profil de l'appli : seule source du pseudo en ligne (#1634).
  Future<void> _loadPseudo() async {
    final profile = await loadProfile();
    if (!mounted) return;
    setState(() {
      _pseudo = profile.name.trim();
      _loaded = true;
    });
  }

  OnlineDeps _deps() => widget.deps?.call() ?? liveOnlineDeps();

  /// Connexion anonyme une seule fois ; renvoie null si elle échoue.
  Future<String?> _ensureUid(OnlineDeps deps) async {
    final known = _uid;
    if (known != null) return known;
    final uid = await deps.signIn();
    if (uid == null) {
      setState(() => _error = 'Connexion impossible : vérifie le réseau');
    }
    _uid = uid;
    return uid;
  }

  Future<void> _run(Future<void> Function(OnlineDeps deps) action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(_deps());
    } catch (error, stack) {
      // Journal visible dans logcat (filtre « flutter ») pour trouver la vraie cause (issue #1442).
      debugPrint('Jouer en ligne : échec $error\n$stack');
      if (mounted) setState(() => _error = 'Erreur réseau, réessaie');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() {
    return _run((deps) async {
      final uid = await _ensureUid(deps);
      if (uid == null) return;
      final playerId = await ensureOnlineId();
      final code = await deps.roomService.createRoom(uid, playerId);
      _open(code, OnlinePhase.waitingOpponent, deps, autoShare: true);
    });
  }

  Future<void> _join() {
    return _run((deps) async {
      final uid = await _ensureUid(deps);
      if (uid == null) return;
      final playerId = await ensureOnlineId();
      // Le code peut venir d'un message collé : on extrait le code du texte.
      final code = extractRoomCode(_code.text) ?? _code.text;
      final outcome = await deps.roomService.joinRoom(
        code,
        uid,
        playerId,
      );
      final message = _joinMessage(outcome);
      if (message != null) {
        if (mounted) setState(() => _error = message);
        return;
      }
      _open(normalizeRoomCode(_code.text), OnlinePhase.connecting, deps);
    });
  }

  String? _joinMessage(JoinOutcome outcome) {
    switch (outcome) {
      case JoinOutcome.joined:
      case JoinOutcome.rejoined:
        return null;
      case JoinOutcome.invalidCode:
        return 'Code invalide (4 à 6 caractères)';
      case JoinOutcome.notFound:
        return 'Salle introuvable';
      case JoinOutcome.full:
        return 'Salle pleine';
    }
  }

  void _open(
    String code,
    OnlinePhase phase,
    OnlineDeps deps, {
    bool autoShare = false,
  }) {
    if (!mounted) return;
    final uid = _uid;
    final starter = deps.startChkobba;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OnlineChkobbaView(
          roomCode: code,
          phase: phase,
          room: deps.watchRoom?.call(code),
          autoShare: autoShare,
          onCancel: phase == OnlinePhase.waitingOpponent
              ? () => deps.roomService.cancelRoom(code)
              : null,
          startGame: uid == null || starter == null
              ? null
              : (players) => starter(code, uid, players),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('online-play-screen'),
      backgroundColor: GameStyle.current.surface,
      body: ComicBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ComicPanel(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Jouer en ligne',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                        color: GameStyle.current.outline,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _loaded ? _roomStep() : const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, {String? errorText}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: GameStyle.current.outline),
      floatingLabelStyle: TextStyle(
        color: GameStyle.current.outline,
        fontWeight: FontWeight.w700,
      ),
      errorText: errorText,
      counterText: '',
      filled: true,
      fillColor: GameStyle.current.surface,
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: GameStyle.current.outline, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: GameStyle.current.accent, width: 3),
      ),
    );
  }

  Widget _roomStep() {
    final canPlay = !_busy && _pseudo.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_pseudo.isEmpty)
          Text(
            'Ton pseudo est vide : ajoute-le dans ton profil',
            key: const Key('online-no-pseudo'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GameStyle.current.felt,
              fontWeight: FontWeight.w700,
            ),
          )
        else
          Text(
            'Tu joues en tant que $_pseudo',
            key: const Key('online-pseudo'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GameStyle.current.outline,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('create-room'),
          onPressed: canPlay ? _create : null,
          child: const Text('Créer une salle'),
        ),
        const SizedBox(height: 24),
        TextField(
          key: const Key('room-code-field'),
          controller: _code,
          maxLength: kRoomCodeMaxLength,
          textCapitalization: TextCapitalization.characters,
          style: TextStyle(
            color: GameStyle.current.outline,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          cursorColor: GameStyle.current.outline,
          decoration: _fieldDecoration('Code de la salle'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('join-room'),
          onPressed: canPlay ? _join : null,
          child: const Text('Rejoindre'),
        ),
        if (_error != null) _errorText(),
      ],
    );
  }

  Widget _errorText() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        _error!,
        key: const Key('online-error'),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: GameStyle.current.felt,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
