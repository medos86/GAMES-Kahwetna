import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

/// Présence en ligne via Realtime Database (issue #1688).
///
/// Chaque joueur écrit `presence/{salle}/{uid}` = `online`. Le serveur passe la valeur
/// à `offline` dès que la connexion tombe (onDisconnect). La Cloud Function
/// `functions/index.js` lit ce changement et déclare le forfait.

/// Chemin de présence d'un joueur dans une salle.
String presencePath(String roomCode, String uid) => 'presence/$roomCode/$uid';

/// Chemin de la présence globale d'un utilisateur, hors salle (#1974).
String globalPresencePath(String uid) => 'status/$uid';

/// Valeurs écrites dans la base.
const String presenceOnline = 'online';
const String presenceOffline = 'offline';

/// Sortie volontaire de la partie (#2034) : forfait immédiat, sans fenêtre de reconnexion.
const String presenceLeft = 'left';

/// Suit la connexion de cet appareil et publie sa présence.
class RtdbPresence {
  RtdbPresence({required this.db, required this.roomCode, required this.uid});

  final FirebaseDatabase db;
  final String roomCode;
  final String uid;

  StreamSubscription<DatabaseEvent>? _sub;

  DatabaseReference get _mine => db.ref(presencePath(roomCode, uid));

  /// À appeler une fois la partie lancée. Se réinscrit à chaque reconnexion.
  Future<void> start() async {
    final connected = db.ref('.info/connected');
    _sub = connected.onValue.listen((event) async {
      if (event.snapshot.value != true) return;
      // onDisconnect est enregistré avant d'annoncer « online » : sans cela, une coupure
      // entre les deux écritures laisserait le joueur marqué présent à tort.
      await _mine.onDisconnect().set(presenceOffline);
      await _mine.set(presenceOnline);
    });
  }

  /// Quitte la partie proprement : forfait immédiat pour l'adversaire (#2034).
  Future<void> stop() async {
    await _sub?.cancel();
    await _mine.onDisconnect().cancel();
    await _mine.set(presenceLeft);
  }
}

/// Accès minimal à la base de présence (#1974). L'interface permet de tester
/// l'ordre des écritures sans le vrai SDK.
abstract interface class PresenceStore {
  /// Vrai quand la connexion de cet appareil est établie.
  Stream<bool> get connected;

  /// Écrit [value] à [path] si la connexion tombe.
  Future<void> onDisconnectSet(String path, String value);

  /// Écrit [value] à [path] maintenant.
  Future<void> set(String path, String value);
}

/// Présence globale : `status/{uid}` = online tant que l'app est connectée (#1974).
///
/// `onDisconnect` est enregistré AVANT d'écrire `online` : une coupure entre les
/// deux écritures ne laisse pas le joueur marqué présent à tort.
class GlobalPresence {
  GlobalPresence({required this.store, required this.uid});

  final PresenceStore store;
  final String uid;

  StreamSubscription<bool>? _sub;

  String get path => globalPresencePath(uid);

  /// Publie la présence et se réinscrit à chaque reconnexion.
  Future<void> start() async {
    await _sub?.cancel();
    _sub = store.connected.listen((isConnected) async {
      if (!isConnected) return;
      await store.onDisconnectSet(path, presenceOffline);
      await store.set(path, presenceOnline);
    });
  }

  /// Cesse de publier sans rien écrire (compte supprimé).
  Future<void> detach() async {
    await _sub?.cancel();
    _sub = null;
  }

  /// Passe hors ligne proprement (déconnexion volontaire).
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    await store.set(path, presenceOffline);
  }
}

/// Implémentation Realtime Database de [PresenceStore].
class RtdbPresenceStore implements PresenceStore {
  RtdbPresenceStore({required this.db});

  final FirebaseDatabase db;

  @override
  Stream<bool> get connected => db
      .ref('.info/connected')
      .onValue
      .map((event) => event.snapshot.value == true);

  @override
  Future<void> onDisconnectSet(String path, String value) =>
      db.ref(path).onDisconnect().set(value);

  @override
  Future<void> set(String path, String value) => db.ref(path).set(value);
}
