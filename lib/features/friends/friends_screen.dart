import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/multiplayer/invite_service.dart';
import '../../core/multiplayer/friend_request_service.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../../widgets/comic/halftone_overlay.dart';
import 'add_friend_field.dart';
import 'friend_code_card.dart';
import 'friends_tab.dart';
import 'invites_tab.dart';
import 'replay_stream.dart';
import 'requests_tab.dart';
import 'sent_requests_section.dart';

void _noopInvite(FriendInvite _) {}

/// Écran Amis unique (issue #1741) : onglets Amis, Demandes et Invitations,
/// avec la carte du code d'ami au-dessus de la liste. Les données arrivent par
/// flux et par callbacks, pour que l'écran reste sans Firebase et testable.
/// Style BD (issue #1816) : fond jaune à trame de points, titre Bangers.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({
    super.key,
    required this.friends,
    required this.incoming,
    required this.onRemove,
    required this.onAccept,
    required this.onDecline,
    this.code,
    this.onRegenerate,
    this.onInvite,
    this.invites,
    this.onAcceptInvite,
    this.onDeclineInvite,
    this.onAddByCode,
    this.nameOf,
    this.sent,
    this.onCancelSent,
  });

  /// Pseudo d'un ami (issue #1802). Null : « Joueur » à la place.
  final Future<String?> Function(String uid)? nameOf;

  final Stream<List<String>> friends;
  final Stream<List<String>> incoming;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onDecline;

  /// Code d'ami affiché dans la carte, ou null tant qu'il n'est pas prêt.
  final String? code;
  final VoidCallback? onRegenerate;

  /// Invitation d'un ami à jouer (Chkobba pour l'instant). Null : pas de bouton.
  final ValueChanged<String>? onInvite;

  /// Invitations reçues et leurs actions. Null : l'onglet reste vide.
  final Stream<List<FriendInvite>>? invites;
  final ValueChanged<FriendInvite>? onAcceptInvite;
  final ValueChanged<FriendInvite>? onDeclineInvite;

  /// Envoi d'une demande par code d'ami. Null : pas de champ.
  final Future<SendOutcome> Function(String code)? onAddByCode;

  /// Demandes envoyées en attente et leur annulation. Null : pas de section.
  final Stream<List<String>>? sent;
  final ValueChanged<String>? onCancelSent;

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  /// Demandes reçues partagées entre la pastille de l'onglet et la liste (#1840).
  late final ReplayStream<List<String>> _requests;

  /// Demandes envoyées partagées : même raison que _requests (flux à écoute unique).
  ReplayStream<List<String>>? _sentReplay;

  @override
  void initState() {
    super.initState();
    _requests = ReplayStream(widget.incoming);
    final sent = widget.sent;
    _sentReplay = sent == null ? null : ReplayStream(sent);
  }

  @override
  void dispose() {
    unawaited(_requests.dispose());
    final sentReplay = _sentReplay;
    if (sentReplay != null) unawaited(sentReplay.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fond en dégradé jaune → orange (style de la bannière Chkobba).
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: GameStyle.current.chkobbaGradient,
        ),
      ),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: ComicPalette.transparent,
          appBar: AppBar(
            backgroundColor: ComicPalette.transparent,
            foregroundColor: ComicPalette.ink,
            elevation: 0,
            title: const Text(
              'Amis',
              key: Key('friends-title'),
              style: TextStyle(
                fontFamily: 'Bangers',
                fontSize: 30,
                letterSpacing: 1,
                color: ComicPalette.ink,
              ),
            ),
            bottom: TabBar(
              labelColor: ComicPalette.ink,
              unselectedLabelColor: ComicPalette.ink,
              indicatorColor: ComicPalette.ink,
              labelStyle: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 18,
                letterSpacing: 0.8,
              ),
              tabs: [
                const Tab(key: Key('tab-friends'), text: 'Amis'),
                Tab(
                  key: const Key('tab-requests'),
                  child: _RequestsLabel(requests: _requests.stream),
                ),
                const Tab(key: Key('tab-invites'), text: 'Invitations'),
              ],
            ),
          ),
          body: HalftoneBackground(
            child: TabBarView(
              children: [
                Column(
                  children: [
                    if (widget.code != null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: FriendCodeCard(
                          code: widget.code!,
                          onRegenerate: widget.onRegenerate ?? () {},
                        ),
                      ),
                    if (widget.onAddByCode != null)
                      AddFriendField(onSubmit: widget.onAddByCode!),
                    Expanded(
                      child: FriendsTab(
                        friends: widget.friends,
                        onRemove: widget.onRemove,
                        onInvite: widget.onInvite,
                        nameOf: widget.nameOf,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    if (_sentReplay != null && widget.onCancelSent != null)
                      SentRequestsSection(
                        sent: _sentReplay!.stream,
                        onCancel: widget.onCancelSent!,
                      ),
                    Expanded(
                      child: RequestsTab(
                        incoming: _requests.stream,
                        onAccept: widget.onAccept,
                        onDecline: widget.onDecline,
                      ),
                    ),
                  ],
                ),
                InvitesTab(
                  invites: widget.invites,
                  onAccept: widget.onAcceptInvite ?? _noopInvite,
                  onDecline: widget.onDeclineInvite ?? _noopInvite,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Libellé de l'onglet « Demandes » avec la pastille rouge du nombre de
/// demandes en attente (#1840). Pas de pastille quand il n'y en a aucune.
class _RequestsLabel extends StatelessWidget {
  const _RequestsLabel({required this.requests});

  final Stream<List<String>> requests;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: requests,
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Le libellé rétrécit si l'onglet est étroit (Android, police plus large) :
            // la pastille ne doit jamais déborder de l'onglet (issue #1864).
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: const Text(
                  'Demandes',
                  style: TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 18,
                    letterSpacing: 0.8,
                    color: ComicPalette.ink,
                  ),
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                key: const Key('requests-badge'),
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ComicPalette.red,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: ComicPalette.ink, width: 2),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 14,
                    color: ComicPalette.white,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
