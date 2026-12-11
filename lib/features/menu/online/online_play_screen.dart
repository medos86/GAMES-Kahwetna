import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/multiplayer/firebase_anonymous.dart';
import '../../../core/multiplayer/firestore_deal_store.dart';
import '../../../core/multiplayer/firestore_move_store.dart';
import '../../../core/multiplayer/firestore_room_gateway.dart';
import '../../../core/multiplayer/pseudo.dart';
import '../../../core/multiplayer/room_code.dart';
import '../../../core/multiplayer/room_service.dart';
import '../../../core/multiplayer/room_snapshot.dart';
import '../../../core/theme/comic_palette.dart';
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

/// Accès au mode en ligne : pseudo, puis créer ou rejoindre une salle (issue #1349, réécrit #1426).
class OnlinePlayScreen extends StatefulWidget {
  const OnlinePlayScreen({
    super.key,
    this.deps,
    this.pseudoStore = const SharedPrefsPseudoStore(),
  });

  /// Fabrique des dépendances, injectable pour les tests.
  final OnlineDeps Function()? deps;
  final PseudoStore pseudoStore;

  @override
  State<OnlinePlayScreen> createState() => _OnlinePlayScreenState();
}

class _OnlinePlayScreenState extends State<OnlinePlayScreen> {
  final TextEditingController _pseudo = TextEditingController();
  final TextEditingController _code = TextEditingController();
  bool _askedPseudo = true;
  bool _busy = false;
  String? _error;
  String? _uid;

  @override
  void initState() {
    super.initState();
    _loadPseudo();
  }

  @override
  void dispose() {
    _pseudo.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _loadPseudo() async {
    try {
      final saved = await widget.pseudoStore.read();
      if (!mounted || saved == null) return;
      _pseudo.text = saved;
    } catch (_) {
      // Pas de pseudo enregistré : le joueur le saisit.
    }
  }

  OnlineDeps _deps() => widget.deps?.call() ?? liveOnlineDeps();

  String _pseudoMessage(PseudoError error) {
    switch (error) {
      case PseudoError.empty:
        return 'Saisis un pseudo';
      case PseudoError.tooShort:
        return 'Pseudo trop court (2 caractères minimum)';
      case PseudoError.tooLong:
        return 'Pseudo trop long ($kPseudoMaxLength caractères maximum)';
    }
  }

  Future<void> _continueFromPseudo() async {
    final error = validatePseudo(_pseudo.text);
    if (error != null) {
      setState(() => _error = _pseudoMessage(error));
      return;
    }
    try {
      await widget.pseudoStore.write(_pseudo.text.trim());
    } catch (_) {
      // Le pseudo reste utilisable pour cette session même sans sauvegarde.
    }
    if (!mounted) return;
    setState(() {
      _askedPseudo = false;
      _error = null;
    });
  }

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
      final code = await deps.roomService.createRoom(uid);
      _open(code, OnlinePhase.waitingOpponent, deps);
    });
  }

  Future<void> _join() {
    return _run((deps) async {
      final uid = await _ensureUid(deps);
      if (uid == null) return;
      final outcome = await deps.roomService.joinRoom(_code.text, uid);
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

  void _open(String code, OnlinePhase phase, OnlineDeps deps) {
    if (!mounted) return;
    final uid = _uid;
    final starter = deps.startChkobba;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OnlineChkobbaView(
          roomCode: code,
          phase: phase,
          room: deps.watchRoom?.call(code),
          startGame: uid == null || starter == null
              ? null
              : (players) => starter(code, uid, players),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        key: const Key('online-play-screen'),
        backgroundColor: ComicPalette.paper,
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
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 22,
                          color: ComicPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _askedPseudo ? _pseudoStep() : _roomStep(),
                    ],
                  ),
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
      labelStyle: const TextStyle(color: ComicPalette.ink),
      floatingLabelStyle: const TextStyle(
        color: ComicPalette.ink,
        fontWeight: FontWeight.w700,
      ),
      errorText: errorText,
      counterText: '',
      filled: true,
      fillColor: ComicPalette.white,
      enabledBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: ComicPalette.ink, width: 2),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: ComicPalette.tunisBlue, width: 3),
      ),
    );
  }

  Widget _pseudoStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('pseudo-field'),
          controller: _pseudo,
          maxLength: kPseudoMaxLength,
          style: const TextStyle(
            color: ComicPalette.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          cursorColor: ComicPalette.ink,
          decoration: _fieldDecoration('Ton pseudo'),
        ),
        if (_error != null) _errorText(),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('pseudo-continue'),
          onPressed: _continueFromPseudo,
          child: const Text('Continuer'),
        ),
      ],
    );
  }

  Widget _roomStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          key: const Key('create-room'),
          onPressed: _busy ? null : _create,
          child: const Text('Créer une salle'),
        ),
        const SizedBox(height: 24),
        TextField(
          key: const Key('room-code-field'),
          controller: _code,
          maxLength: kRoomCodeMaxLength,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(
            color: ComicPalette.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          cursorColor: ComicPalette.ink,
          decoration: _fieldDecoration('Code de la salle'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('join-room'),
          onPressed: _busy ? null : _join,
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
        style: const TextStyle(
          color: ComicPalette.red,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
