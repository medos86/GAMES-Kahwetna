import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/multiplayer/firestore_invite_gateway.dart';
import '../../core/multiplayer/firestore_room_gateway.dart';
import '../../core/multiplayer/friend_code_store.dart';
import '../../core/multiplayer/friend_request_service.dart';
import '../../core/multiplayer/invite_service.dart';
import '../../core/i18n/app_language.dart';
import '../../core/multiplayer/connection_watcher.dart';
import '../../core/multiplayer/online_game.dart';
import '../../core/multiplayer/device_token_service.dart';
import '../../core/multiplayer/device_tokens.dart';
import '../../core/multiplayer/push_gateway.dart';
import '../../core/multiplayer/presence_reader.dart';
import '../../core/multiplayer/public_names.dart';
import '../../core/multiplayer/room_service.dart';
import '../../core/multiplayer/room_snapshot.dart';
import '../../core/services/profile_store.dart';
import '../../core/strings.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_message.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../core/wallet/entry_pricing.dart';
import '../wallet/entry_choice_panel.dart';
import 'friends_screen.dart';
import 'friends_tab.dart';
import 'challenge_waiting_card.dart';
import 'invite_messages.dart';
import 'invite_feed.dart';

/// Jeu proposé par le bouton « Inviter » de l'écran Amis (#1741). Premier jeu
/// branché ; les autres suivront le même chemin.
const String kInviteGameChkobba = 'chkobba';

/// Écran Amis branché sur les données réelles (issue #1741). Les dépendances
/// sont injectées pour que le widget soit testable sans Firebase.
class LiveFriendsScreen extends StatefulWidget {
  const LiveFriendsScreen({
    super.key,
    required this.uid,
    required this.service,
    required this.codes,
    required this.initialCode,
    this.invites,
    this.inviteFeed,
    this.connection,
    this.pushTokens,
    this.loadName,
    this.loadOnlineId,
    this.publicNames,
    this.onRoomCode,
    this.watchRoom,
    this.friendsOnly = false,
    this.wallet,
    this.game = chkobbaGame,
  });

  /// Jeu défié et invitations filtrées sur ce jeu (Chkobba ou Domino).
  final OnlineGame game;

  /// Suit une salle créée par une invitation : elle passe à « started » quand l'ami accepte.
  final Stream<RoomSnapshot?> Function(String code)? watchRoom;

  /// Pseudos publics des amis (issue #1802). Null : « Joueur » partout.
  final PublicNames? publicNames;

  /// Panneau En ligne (#1817) : seulement la liste des amis, avec Défier.
  final bool friendsOnly;

  /// Solde de pièces (#1906) : défier un ami coûte 10 pièces. Null : pas de contrôle.
  final WalletSource? wallet;

  /// Reçoit le code d'une salle (ami accepté, invitation) quand l'écran est
  /// affiché dans le panneau En ligne (#1811). Null : l'écran se ferme avec le code.
  final ValueChanged<String>? onRoomCode;

  final String uid;
  final FriendRequestService service;
  final FriendCodeStore codes;
  final String initialCode;

  /// Service d'envoi d'invitation. Null : le bouton « Inviter » est masqué.
  final InviteService? invites;

  /// Enregistrement du jeton push après envoi d'invitation (#1985). Null : pas de push.
  final DeviceTokenService? pushTokens;

  /// Suivi de la connexion temps réel (#1982). Null : pas d'alerte de coupure.
  final ConnectionWatcher? connection;

  /// Flux des invitations reçues et leurs actions. Null : onglet vide.
  final InviteFeed? inviteFeed;

  /// Pseudo et identifiant en ligne de l'expéditeur (injectés pour les tests).
  final Future<String> Function()? loadName;
  final Future<String> Function()? loadOnlineId;

  @override
  State<LiveFriendsScreen> createState() => _LiveFriendsScreenState();
}

class _LiveFriendsScreenState extends State<LiveFriendsScreen> {
  late String _code;
  late final Stream<List<String>> _friends;
  late final Stream<List<String>> _incoming;
  late final Stream<List<FriendInvite>>? _gameInvites;
  StreamSubscription<RoomSnapshot?>? _roomSub;
  String? _waitingRoom;

  /// Ami défié et son pseudo, pour l'écran d'attente (#1977).
  String? _waitingFriend;
  String? _waitingName;

  /// Vrai quand la connexion temps réel est coupée pendant l'attente (#1982).
  StreamSubscription<bool>? _connSub;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _code = widget.initialCode;
    _friends = widget.service.graph.friendsOf(widget.uid);
    _incoming = widget.service.graph.incomingFrom(widget.uid);
    final feed = widget.inviteFeed?.stream;
    final gameId = widget.game.id;
    _gameInvites = feed?.map(
      (all) => all.where((i) => i.game == gameId).toList(),
    );
    _connSub = widget.connection?.connected.listen((on) {
      if (mounted) setState(() => _offline = !on);
    });
    // Ouvrir l'écran Amis est une action volontaire : le destinataire d'un défi
    // doit pouvoir être notifié même s'il n'a jamais envoyé d'invitation (#1985).
    unawaited(_registerPush());
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _connSub?.cancel();
    // Écran fermé pendant l'attente : la salle est libérée, donc la réservation aussi (#1979).
    unawaited(releaseWaitingRoom(_waitingRoom, widget.invites?.rooms));
    super.dispose();
  }

  /// Renvoie le code de salle au panneau inline, ou ferme l'écran s'il est seul (#1811).
  void _finish(String code) {
    final onRoomCode = widget.onRoomCode;
    if (onRoomCode != null) {
      onRoomCode(code);
    } else {
      Navigator.of(context).pop(code);
    }
  }

  Future<void> _regenerate() async {
    final next = await widget.codes.regenerate(widget.uid);
    if (!mounted) return;
    setState(() => _code = next);
  }

  Future<String?> Function(String uid)? get _tagOf {
    final names = widget.publicNames;
    return names is PseudoTags ? (names as PseudoTags).tagOf : null;
  }

  /// Pseudo de l'expéditeur, ou « Joueur » si aucun n'est enregistré.
  Future<String> _displayName() async {
    final name = widget.loadName == null ? '' : await widget.loadName!();
    return name.isEmpty ? 'Joueur' : name;
  }

  /// Coût du dernier choix de partie (null : 10 pièces).
  int? _entryCost;

  /// Envoie l'invitation Chkobba à [friendUid]. Le refus éventuel (blocage,
  /// invitation déjà en attente) n'est pas révélé à l'expéditeur.
  /// Défie un ami : envoie l'invitation et renvoie le code de la salle créée
  /// (null si l'envoi a échoué).
  Future<String?> _invite(String friendUid) async {
    final invites = widget.invites;
    if (invites == null) return null;
    final name = await _displayName();
    final playerId = widget.loadOnlineId == null
        ? await ensureOnlineId()
        : await widget.loadOnlineId!();
    // Choix de l'objectif et du payeur avant l'envoi (sans portefeuille : défaut serveur).
    EntryChoice? choice;
    if (widget.wallet != null) {
      choice = await _confirmEntry();
      if (choice == null) return null;
      final picked = choice;
      // Le coût affiché sur la liste Amis suit le dernier choix.
      setState(
        () => _entryCost = entryPayerAmount(
          widget.game.id,
          picked.target,
          payAll: picked.payAll,
        ),
      );
    }
    String? roomId;
    try {
      final refusal = await invites.send(
        fromUid: widget.uid,
        playerId: playerId,
        name: name,
        targetUid: friendUid,
        game: widget.game.id,
        onSent: (id) => roomId = id,
        target: choice?.target,
        payAll: choice?.payAll ?? false,
      );
      // Un refus (ami bloqué, invitation déjà en attente) doit être visible :
      // sinon l'expéditeur attend une partie qui n'arrivera jamais (#1965).
      if (refusal != null) {
        _notify(inviteRefusalText(refusal));
        return null;
      }
    } on NotEnoughCoinsException {
      _notify(Strings.walletNotEnough);
      return null;
    } on InvitePendingException {
      _notify(Strings.invitePending);
      return null;
    } catch (_) {
      // Réseau ou serveur injoignable : rien n'est envoyé, on le dit (#1976).
      _notify(Strings.connectionLost);
      return null;
    }
    return roomId;
  }

  /// Affiche le message dans une fenêtre centrée en style BD (même style que l'appli).
  void _notify(String text) {
    if (!mounted) return;
    unawaited(showComicMessage(context, text));
  }

  /// Confirmation avant de défier (#1906) : objectif, payeur, coût, puis « Jouer » ou « Regarder une pub ».
  Future<EntryChoice?> _confirmEntry() async {
    return showDialog<EntryChoice>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: ComicPalette.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ComicPanel(
          padding: const EdgeInsets.all(16),
          child: EntryChoicePanel(
            gameId: widget.game.id,
            wallet: widget.wallet!,
            onConfirm: (choice) => Navigator.of(dialogContext).pop(choice),
          ),
        ),
      ),
    );
  }

  /// Rejoint la salle de l'invitation reçue.
  /// Rejoint la salle, puis ferme l'écran Amis avec son code : le menu
  /// ouvre alors le panneau de la salle (#1741).
  Future<void> _acceptInvite(FriendInvite invite) async {
    final feed = widget.inviteFeed;
    if (feed == null) return;
    final code = await feed.onAccept(invite, await _displayName());
    if (!mounted || code == null) return;
    _finish(code);
  }

  Future<void> _declineInvite(FriendInvite invite) async {
    final feed = widget.inviteFeed;
    if (feed == null) return;
    await feed.onDecline(invite);
  }

  /// Après l'envoi, ferme l'écran Amis avec le code : le panneau En ligne
  /// ouvre la salle et attend l'ami sans code à taper (#1741).
  void _inviteFriend(String friend) => unawaited(_inviteAndWait(friend));

  /// Reste sur l'écran avec le compte à rebours, et ouvre le plateau dès que l'ami accepte.
  Future<void> _inviteAndWait(String friend) async {
    final code = await _invite(friend);
    if (!mounted || code == null) return;
    unawaited(_registerPush());
    final name = await widget.publicNames?.nameOf(friend);
    if (!mounted) return;
    _waitingFriend = friend;
    _waitingName = name;
    _watchForAcceptance(code);
  }

  /// Enregistre le jeton push après une action du joueur. Les erreurs sont ignorées :
  /// l'invitation est déjà envoyée, la notification est un bonus (#1985).
  Future<void> _registerPush() async {
    final push = widget.pushTokens;
    if (push == null) return;
    try {
      await push.ensureRegistered(
        uid: widget.uid,
        locale: appLanguage.value.name,
        userActed: true,
      );
    } catch (_) {
      // Ignoré : l'invitation est déjà envoyée.
    }
  }

  /// Annule le défi envoyé (#1977). Si l'annulation échoue, on reste en attente et on le dit.
  Future<void> _cancelWaiting() async {
    final code = _waitingRoom;
    final friend = _waitingFriend;
    final invites = widget.invites;
    if (code == null || friend == null || invites == null) return;
    _roomSub?.cancel();
    _roomSub = null;
    try {
      await invites.cancelSent(
        fromUid: widget.uid,
        targetUid: friend,
        game: widget.game.id,
        roomId: code,
      );
    } catch (_) {
      if (!mounted) return;
      _notify(Strings.connectionLost);
      _watchForAcceptance(code);
      return;
    }
    if (!mounted) return;
    setState(() {
      _waitingRoom = null;
      _waitingFriend = null;
      _waitingName = null;
    });
  }

  void _watchForAcceptance(String code) {
    _roomSub?.cancel();
    _roomSub = null;
    setState(() => _waitingRoom = code);
    final watch = widget.watchRoom;
    if (watch == null) return;
    _roomSub = watch(code).listen((snapshot) {
      // Salle supprimée (expirée ou nettoyée) : on arrête d'attendre, sans parler de refus (#1975).
      if (snapshot == null) {
        _roomSub?.cancel();
        _roomSub = null;
        if (!mounted) return;
        setState(() => _waitingRoom = null);
        _notify(Strings.inviteGone);
        return;
      }
      // Refus explicite par l'ami (#1975) : on libère la salle côté expéditeur.
      if (snapshot.declined) {
        _roomSub?.cancel();
        _roomSub = null;
        if (!mounted) return;
        setState(() => _waitingRoom = null);
        _notify(Strings.inviteDeclined);
        unawaited(widget.invites?.rooms.cancelRoom(code));
        return;
      }
      if (!snapshot.started) return;
      _roomSub?.cancel();
      _roomSub = null;
      if (!mounted) return;
      setState(() => _waitingRoom = null);
      _finish(code);
    });
  }

  /// Délai dépassé : on arrête d'écouter et on supprime la salle restée vide.
  void _onWaitExpired() {
    _roomSub?.cancel();
    _roomSub = null;
    final code = _waitingRoom;
    final invites = widget.invites;
    if (code != null && invites != null) {
      unawaited(invites.rooms.cancelRoom(code));
    }
  }

  void _acceptFriendInvite(FriendInvite invite) =>
      unawaited(_acceptInvite(invite));

  void _declineFriendInvite(FriendInvite invite) =>
      unawaited(_declineInvite(invite));

  /// Demande d'ami envoyée avec le code tapé par l'utilisateur (#1775).
  Future<SendOutcome> _addByCode(String code) =>
      widget.service.sendByCode(fromUid: widget.uid, code: code);

  @override
  Widget build(BuildContext context) {
    final uid = widget.uid;
    final service = widget.service;
    final feed = widget.inviteFeed;
    final canInvite = widget.invites != null;
    final canAnswer = feed != null;
    if (widget.friendsOnly) {
      final list = FriendsTab(
        friends: _friends,
        onInvite: canInvite ? _inviteFriend : null,
        nameOf: widget.publicNames?.nameOf,
        tagOf: _tagOf,
        wallet: widget.wallet,
        entryCost: _entryCost ?? entryDefaultPayerAmount(widget.game.id),
      );
      final waiting = _waitingRoom;
      if (waiting == null) return list;
      return Column(
        children: [
          ChallengeWaitingCard(
            key: ValueKey(waiting),
            friendName: _waitingName,
            onCancel: () => unawaited(_cancelWaiting()),
            onExpired: _onWaitExpired,
            offline: _offline,
          ),
          Expanded(child: list),
        ],
      );
    }
    return FriendsScreen(
      friends: _friends,
      incoming: _incoming,
      code: _code,
      onRegenerate: _regenerate,
      onAddByCode: _addByCode,
      onRemove: (friend) =>
          unawaited(service.removeFriend(uid: uid, friendUid: friend)),
      onAccept: (from) => unawaited(service.accept(uid: uid, fromUid: from)),
      onDecline: (from) => unawaited(service.decline(uid: uid, fromUid: from)),
      onInvite: null,
      nameOf: widget.publicNames?.nameOf,
      tagOf: _tagOf,
      invites: _gameInvites,
      onAcceptInvite: canAnswer ? _acceptFriendInvite : null,
      onDeclineInvite: canAnswer ? _declineFriendInvite : null,
    );
  }
}

/// Construit l'écran Amis avec Firebase : connexion anonyme, code d'ami, flux.
Future<Widget> buildLiveFriendsScreen(ValueChanged<String> onRoomCode) async {
  try {
    return await _buildLiveFriendsScreen(onRoomCode);
  } catch (_) {
    // Firebase peut échouer (auth anonyme désactivée, réseau) : on affiche
    // le message au lieu de laisser le bouton Amis sans réaction (#1795).
    return _friendsError();
  }
}

/// Liste d'amis seule pour le panneau En ligne de Chkobba (#1817).
Future<Widget> buildLiveFriendsList(
  ValueChanged<String> onRoomCode, {
  OnlineGame game = chkobbaGame,
}) async {
  try {
    return await _buildLiveFriendsScreen(
      onRoomCode,
      friendsOnly: true,
      game: game,
    );
  } catch (_) {
    return _friendsError();
  }
}

Widget _friendsError() {
  return const Scaffold(
    body: Center(
      child: Text(
        'Connexion impossible. Réessayez plus tard.',
        key: Key('friends-error'),
        textAlign: TextAlign.center,
      ),
    ),
  );
}

Future<Widget> _buildLiveFriendsScreen(
  ValueChanged<String> onRoomCode, {
  bool friendsOnly = false,
  OnlineGame game = chkobbaGame,
}) async {
  final db = FirebaseFirestore.instance;
  final uid = await firebaseAnonymousSignIn();
  if (uid == null) return _friendsError();
  final service = FriendRequestService(graph: FirestoreFriendGraph(db: db));
  final codes = FriendCodeStore(repo: FirestoreFriendCodeRepository(db: db));
  final code = await codes.ensure(uid);
  final invites = InviteService(
    invites: FirestoreInviteGateway(db: db),
    rooms: RoomService(gateway: FirestoreRoomGateway(db: db)),
    presence: RtdbPresenceReader(db: FirebaseDatabase.instance),
    decliner: FirestoreRoomDecliner(),
  );
  final names = FirestorePublicNames(db: db);
  // Le pseudo local est publié pour que les amis le voient (issue #1802).
  unawaited(
    loadProfile().then((p) => names.publish(uid, p.name)).catchError((_) {}),
  );
  return LiveFriendsScreen(
    friendsOnly: friendsOnly,
    game: game,
    wallet: liveWalletSource(),
    uid: uid,
    publicNames: names,
    service: service,
    codes: codes,
    initialCode: code,
    onRoomCode: onRoomCode,
    watchRoom: (room) => watchRoomInFirestore(db, room),
    invites: invites,
    connection: RtdbConnectionWatcher(db: FirebaseDatabase.instance),
    pushTokens: DeviceTokenService(
      gateway: FirebaseMessagingGateway(),
      registry: DeviceTokenRegistry(store: FirestoreDeviceTokenStore(db: db)),
    ),
    inviteFeed: liveInviteFeed(),
    loadName: () async => (await loadProfile()).name,
  );
}
