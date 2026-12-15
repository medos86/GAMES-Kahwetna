import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/multiplayer/firebase_anonymous.dart';
import '../../../core/multiplayer/firestore_deal_store.dart';
import '../../../core/multiplayer/firestore_move_store.dart';
import '../../../core/multiplayer/firestore_room_gateway.dart';
import '../../../core/multiplayer/invite_text.dart';
import '../../../core/multiplayer/presence_rtdb.dart';
import '../../../core/multiplayer/room_code.dart';
import '../../../core/multiplayer/room_service.dart';
import '../../../core/multiplayer/room_snapshot.dart';
import '../../../core/services/active_room_store.dart';
import '../../../core/services/profile_store.dart';
import '../../../core/services/recent_opponents_store.dart';
import '../../../core/theme/game_style.dart';
import '../../../widgets/comic_button.dart';
import '../../friends/live_friends_screen.dart';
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
      // Présence RTDB : quitter ou perdre la connexion déclenche le forfait (#1688).
      final presence = RtdbPresence(
        db: FirebaseDatabase.instance,
        roomCode: code,
        uid: uid,
      );
      unawaited(presence.start().catchError((_) {}));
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
class OnlineRoomPanel extends StatefulWidget {
  const OnlineRoomPanel({
    super.key,
    this.deps,
    this.openRoomCode,
    this.onRoomOpened,
    this.friendsScreen = buildLiveFriendsScreen,
  });

  /// Fabrique des dépendances, injectable pour les tests.
  final OnlineDeps Function()? deps;

  /// Code d'une salle déjà rejointe (invitation acceptée, #1741) : le panneau
  /// ouvre la salle sans la rejoindre une seconde fois.
  final String? openRoomCode;

  /// Appelé une fois la salle ouverte, pour que le parent efface le code.
  final VoidCallback? onRoomOpened;

  /// Construit l'écran Amis, ouvert par le bouton « Amis » (null : pas de bouton).
  final Future<Widget> Function()? friendsScreen;

  @override
  State<OnlineRoomPanel> createState() => _OnlineRoomPanelState();
}

class _OnlineRoomPanelState extends State<OnlineRoomPanel> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;
  bool _loaded = false;
  String? _error;
  String? _uid;
  String _pseudo = '';
  String? _activeRoom;
  List<RecentOpponent> _recents = const [];

  /// Salle créée ici : le code et l'invitation restent affichés sur ce même écran (#1720).
  String? _hostedRoom;
  StreamSubscription<RoomSnapshot?>? _hostSub;

  @override
  void didUpdateWidget(OnlineRoomPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final code = widget.openRoomCode;
    if (code != null && code != oldWidget.openRoomCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openJoinedRoom(code);
      });
    }
  }

  /// Ouvre une salle déjà rejointe (#1741). Ne rejoint pas la salle.
  void _openJoinedRoom(String code) {
    unawaited(
      _run((deps) async {
        await _ensureUid(deps);
        _open(code, OnlinePhase.connecting, deps);
      }).whenComplete(() => widget.onRoomOpened?.call()),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadPseudo();
    // Invitation acceptée avant le montage du panneau : la salle s'ouvre dès l'arrivée.
    final code = widget.openRoomCode;
    if (code != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openJoinedRoom(code);
      });
    }
  }

  @override
  void dispose() {
    _hostSub?.cancel();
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
    await _reloadLists();
  }

  /// Relit la salle active et les récents (#1638).
  Future<void> _reloadLists() async {
    final active = await loadActiveRoom();
    final recents = await loadRecentOpponents();
    if (!mounted) return;
    setState(() {
      _activeRoom = active;
      _recents = recents;
    });
  }

  OnlineDeps _deps() => widget.deps?.call() ?? liveOnlineDeps();

  /// Ouvre l'écran Amis ; une fois un ami accepté, la salle renvoyée s'ouvre ici (#1741).
  Future<void> _openFriends() async {
    final build = widget.friendsScreen;
    if (build == null) return;
    final Widget screen;
    try {
      screen = await build();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Écran Amis indisponible : vérifie le réseau');
      return;
    }
    if (!mounted) return;
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => screen),
    );
    if (!mounted || code == null) return;
    _openJoinedRoom(code);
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
      final playerId = await ensureOnlineId();
      final code = await deps.roomService.createRoom(
        uid,
        playerId,
        name: _pseudo,
      );
      unawaited(saveActiveRoom(code));
      _host(code, deps);
      unawaited(_reloadLists());
    });
  }

  /// Reste sur ce panneau tant que personne n'a rejoint ; ouvre la partie ensuite (#1720).
  void _host(String code, OnlineDeps deps) {
    if (!mounted) return;
    _hostSub?.cancel();
    _hostSub = null;
    setState(() => _hostedRoom = code);
    final room = deps.watchRoom?.call(code);
    if (room == null) return;
    _hostSub = room.listen((snapshot) {
      if (snapshot == null || !snapshot.started) return;
      _hostSub?.cancel();
      _hostSub = null;
      if (!mounted) return;
      setState(() => _hostedRoom = null);
      _open(code, OnlinePhase.connecting, deps);
    });
  }

  /// Partage l'invitation depuis le panneau (#1720).
  Future<void> _shareHosted() async {
    final code = _hostedRoom;
    if (code == null) return;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    try {
      await Share.share(buildInviteText(code, arabic: arabic));
    } catch (error) {
      debugPrint('Partage impossible ($error)');
    }
  }

  /// Annule la table en attente depuis le panneau (#1720).
  Future<void> _cancelHosted() {
    return _run((deps) async {
      final code = _hostedRoom;
      if (code == null) return;
      await deps.roomService.cancelRoom(code);
      await clearActiveRoom();
      _hostSub?.cancel();
      _hostSub = null;
      if (mounted) setState(() => _hostedRoom = null);
      unawaited(_reloadLists());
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
        name: _pseudo,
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
    unawaited(saveActiveRoom(code));
    final room = deps.watchRoom?.call(code);
    final route = Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OnlineChkobbaView(
          roomCode: code,
          phase: phase,
          room: uid == null ? room : _rememberOpponent(room, uid),
          autoShare: autoShare,
          onCancel: phase == OnlinePhase.waitingOpponent
              ? () async {
                  await deps.roomService.cancelRoom(code);
                  await clearActiveRoom();
                }
              : null,
          startGame: uid == null || starter == null
              ? null
              : (players) => starter(code, uid, players),
        ),
      ),
    );
    unawaited(route.then((_) => _reloadLists()));
  }

  /// Mémorise l'adversaire dès que la salle est pleine (#1638).
  Stream<RoomSnapshot?>? _rememberOpponent(
    Stream<RoomSnapshot?>? source,
    String uid,
  ) {
    if (source == null) return null;
    var remembered = false;
    return source.map((snapshot) {
      if (!remembered && snapshot != null && snapshot.started) {
        final index = snapshot.players.indexWhere((p) => p != uid);
        if (index >= 0 && index < snapshot.names.length) {
          final name = snapshot.names[index];
          if (name.isNotEmpty) {
            remembered = true;
            unawaited(
              rememberOpponent(
                RecentOpponent(id: snapshot.players[index], name: name),
              ),
            );
          }
        }
      }
      return snapshot;
    });
  }

  /// « Reprendre la partie » : rejoindre la salle active, si le joueur y est encore.
  Future<void> _resume() {
    return _run((deps) async {
      final code = _activeRoom;
      if (code == null) return;
      final uid = await _ensureUid(deps);
      if (uid == null) return;
      final playerId = await ensureOnlineId();
      final outcome = await deps.roomService.joinRoom(
        code,
        uid,
        playerId,
        name: _pseudo,
      );
      if (outcome == JoinOutcome.joined || outcome == JoinOutcome.rejoined) {
        _open(code, OnlinePhase.connecting, deps);
        return;
      }
      // La salle n'existe plus, ou elle est pleine sans nous : on oublie la salle active.
      await clearActiveRoom();
      if (mounted) {
        setState(() {
          _activeRoom = null;
          _error = _joinMessage(outcome);
        });
      }
    });
  }

  /// « Défier » un récent : crée une table, le partage s'ouvre à l'arrivée (#1638).
  Future<void> _challenge(RecentOpponent opponent) => _create();

  /// Panneau intégré au menu Chkobba (#1714) : pas d'écran ni de Scaffold propre.
  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('online-play-screen'),
      color: Colors.transparent,
      child: _loaded
          ? (_hostedRoom != null ? _hostedStep() : _roomStep())
          : const SizedBox(height: 120),
    );
  }

  /// Code de la salle et invitation, sur le même écran que « Créer une salle » (#1720).
  Widget _hostedStep() {
    final code = _hostedRoom!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'En attente de l\'adversaire…',
          key: const Key('online-message'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: GameStyle.current.outline,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Code de la salle',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: GameStyle.current.outline,
            fontWeight: FontWeight.w700,
          ),
        ),
        SelectableText(
          code,
          key: const Key('online-room-code'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: GameStyle.current.outline,
            fontSize: 32,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('invite-share'),
          onPressed: _shareHosted,
          child: const Text('Partager l\'invitation'),
        ),
        TextButton(
          key: const Key('invite-copy'),
          onPressed: () => Clipboard.setData(ClipboardData(text: code)),
          child: const Text('Copier le code'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('invite-cancel'),
          onPressed: _busy ? null : _cancelHosted,
          child: const Text('Annuler la table'),
        ),
        if (_error != null) _errorText(),
      ],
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
        if (widget.friendsScreen != null) ...[
          ComicButton(
            key: const Key('online-friends'),
            label: 'Amis',
            icon: Icons.people,
            variant: ComicButtonVariant.white,
            onPressed: _openFriends,
          ),
          const SizedBox(height: 16),
        ],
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
        if (_activeRoom != null) ...[
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('resume-room'),
            onPressed: canPlay ? _resume : null,
            child: const Text('Reprendre la partie'),
          ),
        ],
        if (_recents.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Récents',
            style: TextStyle(
              color: GameStyle.current.outline,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          for (final opponent in _recents)
            Row(
              children: [
                Expanded(
                  child: Text(
                    opponent.name,
                    style: TextStyle(
                      color: GameStyle.current.outline,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton(
                  key: Key('challenge-${opponent.id}'),
                  onPressed: canPlay ? () => _challenge(opponent) : null,
                  child: const Text('Défier'),
                ),
              ],
            ),
        ],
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
