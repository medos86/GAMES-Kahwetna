import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

/// Présence en ligne via Realtime Database (issue #1688).
///
/// Chaque joueur écrit `presence/{salle}/{uid}` = `online`. Le serveur passe la valeur
/// à `offline` dès que la connexion tombe (onDisconnect). La Cloud Function
/// `functions/index.js` lit ce changement et déclare le forfait.

/// Chemin de présence d'un joueur dans une salle.
String presencePath(String roomCode, String uid) => 'presence/$roomCode/$uid';

/// Valeurs écrites dans la base.
const String presenceOnline = 'online';
const String presenceOffline = 'offline';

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

  /// Quitte la partie proprement : plus de forfait à cause de cet appareil.
  Future<void> stop() async {
    await _sub?.cancel();
    await _mine.onDisconnect().cancel();
    await _mine.set(presenceOffline);
  }

}
