import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../../core/multiplayer/domino_move_sync.dart';
import '../../../core/multiplayer/firebase_anonymous.dart';
import '../../../core/multiplayer/online_game.dart';
import '../../../core/multiplayer/deal_sync.dart';
import '../../../core/multiplayer/firestore_deal_store.dart';
import '../../../core/multiplayer/firestore_move_store.dart';
import '../../../core/multiplayer/firestore_round_ack_store.dart';
import '../../../core/multiplayer/firestore_room_gateway.dart';
import '../../../core/multiplayer/own_hold.dart';
import '../../../core/multiplayer/presence_rtdb.dart';
import '../../../core/multiplayer/move_sync.dart';
import '../../../core/multiplayer/reveal_sync.dart';
import '../../../core/multiplayer/round_ack_sync.dart';
import '../../../core/multiplayer/room_service.dart';
import '../../../core/multiplayer/rtdb_deal_store.dart';
import '../../../core/multiplayer/rtdb_move_store.dart';
import '../../../core/multiplayer/room_snapshot.dart';
import '../../../core/services/active_room_store.dart';
import '../../../core/strings.dart';
import '../../../core/services/profile_store.dart';
import '../../../core/services/recent_opponents_store.dart';
import '../../../core/theme/game_style.dart';
import '../../friends/live_friends_screen.dart';
import '../../chkobba/online/online_chkobba_session.dart';
import '../../chkobba/online/online_chkobba_view.dart';
import '../../chkobba/online/online_phase.dart';
import '../../domino/online/online_domino_deps.dart';
import '../../domino/online/online_domino_room.dart';
import '../../../core/wallet/wallet_source.dart';
import '../../../widgets/comic/comic_back_leading.dart';

/// Dépendances du mode en ligne : salles et connexion anonyme (issue #1349).
class OnlineDeps {
  const OnlineDeps({
    required this.roomService,
    required this.signIn,
    this.watchRoom,
    this.startChkobba,
    this.leaveChkobba,
  });

  final RoomService roomService;
  final Future<String?> Function() signIn;

  /// Suivi d'une salle en temps réel (issue #1557). Null : pas de suivi.
  final Stream<RoomSnapshot?> Function(String code)? watchRoom;

  /// Lance la partie de Chkobba une fois la salle pleine (issue #1570). Null : pas de plateau.
  final OnlineChkobbaStarter? startChkobba;

  /// Quitte la partie : présence hors-ligne, donc forfait pour l'adversaire (#1838).
  final Future<void> Function(String code)? leaveChkobba;
}

/// Dépendances réelles. Créées seulement quand le joueur crée ou rejoint une salle.
OnlineDeps liveOnlineDeps() {
  final presences = <String, RtdbPresence>{};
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
      presences[code] = presence;
      unawaited(presence.start().catchError((_) {}));
      final stores = _chkobbaStores(code);
      return startOnlineChkobba(
        dealStore: stores.deals,
        moveStore: stores.moves,
        revealStore: stores.reveals,
        ackStore: stores.acks,
        myUid: uid,
        players: players,
        onlineStatus: stores.online,
      );
    },
    leaveChkobba: (code) async {
      final presence = presences.remove(code);
      if (presence != null) await presence.stop();
    },
  );
}

/// Accès au mode en ligne : amis et salles reçues par invitation (#1809).
/// Le pseudo vient du profil de l'appli (issue #1634).
class OnlineRoomPanel extends StatefulWidget {
  const OnlineRoomPanel({
    super.key,
    this.deps,
    this.openRoomCode,
    this.onRoomOpened,
    this.friendsScreen = buildLiveFriendsList,
    this.game = chkobbaGame,
    this.onDominoStarted,
    this.wallet,
  });

  /// Portefeuille du joueur : ses pièces s'affichent pendant une partie Chkobba (#2149).
  final WalletSource? wallet;

  /// Jeu du panneau : Chkobba (salle en plateau) ou Domino (même écran, partie Domino).
  final OnlineGame game;

  /// Domino : appelé quand la partie est prête, pour ouvrir l'écran de jeu.
  final void Function(DominoOnlineMatch match)? onDominoStarted;

  /// Fabrique des dépendances, injectable pour les tests.
  final OnlineDeps Function()? deps;

  /// Code d'une salle déjà rejointe (invitation acceptée, #1741) : le panneau
  /// ouvre la salle sans la rejoindre une seconde fois.
  final String? openRoomCode;

  /// Appelé une fois la salle ouverte, pour que le parent efface le code.
  final VoidCallback? onRoomOpened;

  /// Construit l'écran Amis, affiché directement dans le panneau (null : pas d'écran Amis).
  /// Le callback reçoit le code d'une salle à ouvrir (#1811).
  final Future<Widget> Function(ValueChanged<String> onRoomCode)? friendsScreen;

  @override
  State<OnlineRoomPanel> createState() => _OnlineRoomPanelState();
}

class _OnlineRoomPanelState extends State<OnlineRoomPanel> {
  bool _loaded = false;
  String? _error;
  String? _uid;
  String _pseudo = '';
  Future<Widget>? _friends;
  // Nettoyage au lancement fait une seule fois par session (coût Firestore, #1917).
  bool _leftoverChecked = false;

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
    // catchError : une erreur avant le montage du FutureBuilder ne doit pas
    // rester sans écouteur (exception non gérée).
    _friends = widget.friendsScreen?.call(_openJoinedRoom).then<Widget>(
          (screen) => screen,
          onError: (Object _) => _friendsUnavailable(),
        );
    // Invitation acceptée avant le montage du panneau : la salle s'ouvre dès l'arrivée.
    final code = widget.openRoomCode;
    if (code != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openJoinedRoom(code);
      });
    }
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

  Widget _friendsUnavailable() {
    return const Center(
      child: Text(
        'Écran Amis indisponible : vérifie le réseau',
        key: Key('friends-unavailable'),
        textAlign: TextAlign.center,
      ),
    );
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
    if (uid != null && !_leftoverChecked) {
      _leftoverChecked = true;
      unawaited(_releaseLeftover(uid));
    }
    return uid;
  }

  /// Libère une réservation restée d'une invitation interrompue (#1917). Sans effet si Firebase
  /// n'est pas disponible : le hold expire seul en 60 s.
  Future<void> _releaseLeftover(String uid) async {
    try {
      await releaseLeftoverHold(FirebaseFirestore.instance, uid);
    } catch (error) {
      debugPrint('Nettoyage de la réservation impossible ($error)');
    }
  }

  /// Lève la réservation de la salle [code] quand l'invitation est annulée (#1917).
  Future<void> _releaseHold(String? uid, String code) async {
    if (uid == null) return;
    try {
      await releaseOwnHold(FirebaseFirestore.instance, uid, code);
    } catch (error) {
      debugPrint('Réservation non levée ($error)');
    }
  }

  Future<void> _run(Future<void> Function(OnlineDeps deps) action) async {
    setState(() => _error = null);
    try {
      await action(_deps());
    } catch (error, stack) {
      // Journal visible dans logcat (filtre « flutter ») pour trouver la vraie cause (issue #1442).
      debugPrint('Jouer en ligne : échec $error\n$stack');
      if (mounted) {
        setState(() {
          _error = error is NotEnoughCoinsException
              ? Strings.walletNotEnough
              : 'Erreur réseau, réessaie';
        });
      }
    }
  }

  void _open(
    String code,
    OnlinePhase phase,
    OnlineDeps deps, {
    bool autoShare = false,
  }) {
    if (!mounted) return;
    if (widget.game.id == dominoGame.id) {
      _openDomino(code);
      return;
    }
    final uid = _uid;
    final starter = deps.startChkobba;
    unawaited(saveActiveRoom(code));
    final room = deps.watchRoom?.call(code);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OnlineChkobbaView(
            roomCode: code,
            phase: phase,
            wallet: widget.wallet,
            myUid: uid,
            room: uid == null ? room : _rememberOpponent(room, uid),
            autoShare: autoShare,
            onCancel: phase == OnlinePhase.waitingOpponent
                ? () async {
                    // Réservation levée d'abord : elle n'échoue pas si la salle a déjà disparu.
                    await _releaseHold(uid, code);
                    await deps.roomService.cancelRoom(code);
                    await clearActiveRoom();
                  }
                : null,
            startGame: uid == null || starter == null
                ? null
                : (players) => starter(code, uid, players),
            onLeave: deps.leaveChkobba == null
                ? null
                : () => deps.leaveChkobba!(code),
          ),
        ),
      ),
    );
  }

  /// Salle Domino : même écran (amis, défis), la salle attend l'adversaire puis lance la partie.
  void _openDomino(String code) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (pageContext) => Scaffold(
            appBar: AppBar(
              leading: const ComicBackLeading(),
              leadingWidth: 170,
              title: const Text('Domino en ligne'),
            ),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: SingleChildScrollView(
                  child: OnlineDominoRoom(
                    deps: liveOnlineDominoDeps(),
                    initialCode: code,
                    onStarted: (match) {
                      Navigator.of(pageContext).pop();
                      widget.onDominoStarted?.call(match);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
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

  /// Panneau intégré au menu Chkobba (#1714) : pas d'écran ni de Scaffold propre.
  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('online-play-screen'),
      color: Colors.transparent,
      child: _loaded ? _roomStep() : const SizedBox(height: 120),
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

  Widget _roomStep() {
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
        if (_friends != null)
          SizedBox(
            key: const Key('online-friends'),
            height: 420,
            child: FutureBuilder<Widget>(
              future: _friends,
              builder: (context, snap) {
                if (snap.hasError) return _friendsUnavailable();
                if (!snap.hasData) return const SizedBox.shrink();
                return snap.data!;
              },
            ),
          ),
        if (_error != null) _errorText(),
      ],
    );
  }
}

/// Stores d'une partie de Chkobba en ligne (#2123) : coups, révélation, connexion, donne et accords.
/// Realtime Database si le flag kRtdbChkobbaMoves est activé, sinon Firestore (comportement actuel).
({
  MoveStore moves,
  RevealStore reveals,
  Stream<bool> online,
  DealStore deals,
  RoundAckStore acks,
}) _chkobbaStores(String code) {
  if (kRtdbChkobbaMoves) {
    final db = FirebaseRtdbMoveDb(FirebaseDatabase.instance);
    final rtdb = RtdbMoveStore(db: db, roomCode: code);
    return (
      moves: rtdb,
      reveals: rtdb,
      online: rtdb.watchOnline(),
      deals: RtdbDealStore(db: db, roomCode: code),
      acks: RtdbRoundAckStore(db: db, roomCode: code),
    );
  }
  final firestore = FirestoreMoveStore(
    db: FirebaseFirestore.instance,
    roomCode: code,
  );
  return (
    moves: firestore,
    reveals: firestore,
    online: firestore.watchOnline(),
    deals: FirestoreDealStore(
      db: FirebaseFirestore.instance,
      roomCode: code,
    ),
    acks: FirestoreRoundAckStore(
      db: FirebaseFirestore.instance,
      roomCode: code,
    ),
  );
}
