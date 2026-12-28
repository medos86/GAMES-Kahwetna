import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'presence_rtdb.dart';

/// État « en partie » (#2137) : `busy/{uid}` = playing tant qu'un écran de jeu est ouvert.
String busyPath(String uid) => 'busy/$uid';

const String busyPlaying = 'playing';
const String busyFree = 'free';

/// Compte les écrans de jeu ouverts et publie l'état. Une écriture refusée ou
/// sans réseau est ignorée : le jeu ne doit jamais en dépendre.
class InGameStatus {
  static final InGameStatus instance = InGameStatus();

  int _games = 0;
  PresenceStore? _store;
  String? _uid;
  StreamSubscription<bool>? _sub;

  /// Publie pour [uid] et republie à chaque reconnexion.
  Future<void> attach(PresenceStore store, String uid) async {
    await detach();
    _store = store;
    _uid = uid;
    _sub = store.connected.listen((isConnected) {
      if (isConnected) unawaited(_publish());
    });
  }

  Future<void> detach() async {
    final sub = _sub;
    _sub = null;
    _store = null;
    _uid = null;
    await sub?.cancel();
  }

  void enter() {
    if (_games++ == 0) unawaited(_publish());
  }

  void leave() {
    if (_games == 0) return;
    if (--_games == 0) unawaited(_publish());
  }

  Future<void> _publish() async {
    final store = _store;
    final uid = _uid;
    if (store == null || uid == null) return;
    final path = busyPath(uid);
    try {
      // Coupure : le serveur libère le joueur.
      await store.onDisconnectSet(path, busyFree);
      // Valeur relue ici : la partie a pu finir pendant l'attente.
      await store.set(path, _games > 0 ? busyPlaying : busyFree);
    } catch (_) {
      return;
    }
  }
}

/// Entoure un écran de jeu : le joueur est « en partie » tant qu'il est monté.
class InGame extends StatefulWidget {
  const InGame({super.key, required this.child, this.status});

  final Widget child;
  final InGameStatus? status;

  @override
  State<InGame> createState() => _InGameState();
}

class _InGameState extends State<InGame> {
  late final InGameStatus _status = widget.status ?? InGameStatus.instance;

  @override
  void initState() {
    super.initState();
    _status.enter();
  }

  @override
  void dispose() {
    _status.leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
