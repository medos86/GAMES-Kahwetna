import 'package:firebase_database/firebase_database.dart';

import 'presence_rtdb.dart';

/// Lecture de la présence globale d'un joueur (#1973, #1974).
///
/// Chaque utilisateur connecté écrit `status/{uid}` (voir #1974). Cette lecture
/// sert à refuser un défi quand l'ami est hors ligne.
abstract interface class PresenceReader {
  /// Vrai si [uid] est connecté en ce moment.
  Future<bool> isOnline(String uid);
}

/// Chemin de la présence globale d'un utilisateur.
String globalPresencePath(String uid) => 'status/$uid';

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
}
