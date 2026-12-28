import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import 'in_game_status.dart';
import 'presence_rtdb.dart';

/// Lecture de la présence globale d'un joueur (#1973, #1974).
///
/// Chaque utilisateur connecté écrit `status/{uid}` (voir #1974). Cette lecture
/// sert à refuser un défi quand l'ami est hors ligne.
abstract interface class PresenceReader {
  /// Vrai si [uid] est connecté en ce moment.
  Future<bool> isOnline(String uid);

  /// Vrai si [uid] est en partie (#2137).
  Future<bool> isBusy(String uid);
}

/// Implémentation Realtime Database. Une erreur réseau remonte à l'appelant :
/// on ne suppose jamais « hors ligne » sans preuve.
class RtdbPresenceReader implements PresenceReader {
  RtdbPresenceReader({required this.db});

  final FirebaseDatabase db;

  @override
  Future<bool> isOnline(String uid) async {
    final snap = await db.ref(globalPresencePath(uid)).get();
    return snap.value == presenceOnline;
  }

  @override
  Future<bool> isBusy(String uid) async {
    try {
      final snap = await db.ref(busyPath(uid)).get();
      return snap.value == busyPlaying;
    } on FirebaseException {
      // Règle pas encore déployée ou lecture refusée : le défi reste possible.
      return false;
    }
  }
}
