import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/multiplayer/friend_code_store.dart';
import '../../core/multiplayer/friend_request_service.dart';
import 'friends_screen.dart';

/// Écran Amis branché sur les données réelles (issue #1741). Les dépendances
/// sont injectées pour que le widget soit testable sans Firebase.
class LiveFriendsScreen extends StatefulWidget {
  const LiveFriendsScreen({
    super.key,
    required this.uid,
    required this.service,
    required this.codes,
    required this.initialCode,
  });

  final String uid;
  final FriendRequestService service;
  final FriendCodeStore codes;
  final String initialCode;

  @override
  State<LiveFriendsScreen> createState() => _LiveFriendsScreenState();
}

class _LiveFriendsScreenState extends State<LiveFriendsScreen> {
  late String _code;
  late final Stream<List<String>> _friends;
  late final Stream<List<String>> _incoming;

  @override
  void initState() {
    super.initState();
    _code = widget.initialCode;
    _friends = widget.service.graph.friendsOf(widget.uid);
    _incoming = widget.service.graph.incomingFrom(widget.uid);
  }

  Future<void> _regenerate() async {
    final next = await widget.codes.regenerate(widget.uid);
    if (!mounted) return;
    setState(() => _code = next);
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.uid;
    final service = widget.service;
    return FriendsScreen(
      friends: _friends,
      incoming: _incoming,
      code: _code,
      onRegenerate: _regenerate,
      onRemove: (friend) => unawaited(
        service.removeFriend(uid: uid, friendUid: friend),
      ),
      onAccept: (from) => unawaited(service.accept(uid: uid, fromUid: from)),
      onDecline: (from) => unawaited(service.decline(uid: uid, fromUid: from)),
    );
  }
}

/// Construit l'écran Amis avec Firebase : connexion anonyme, code d'ami, flux.
Future<Widget> buildLiveFriendsScreen() async {
  final db = FirebaseFirestore.instance;
  final uid = await firebaseAnonymousSignIn();
  if (uid == null) {
    return const Scaffold(
      body: Center(
        child: Text(
          'Connexion impossible. Réessayez plus tard.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
  final service = FriendRequestService(
    graph: FirestoreFriendGraph(db: db),
  );
  final codes = FriendCodeStore(
    repo: FirestoreFriendCodeRepository(db: db),
  );
  final code = await codes.ensure(uid);
  return LiveFriendsScreen(
    uid: uid,
    service: service,
    codes: codes,
    initialCode: code,
  );
}
