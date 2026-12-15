import 'package:cloud_firestore/cloud_firestore.dart';

import 'friend_code.dart';

/// Accès aux codes d'ami (issue #1736). Les règles de firestore/firestore.rules
/// font foi : création par le propriétaire, désactivation seulement.
abstract interface class FriendCodeRepository {
  /// Code actif du joueur, ou null s'il n'en a pas encore.
  Future<String?> readOwn(String uid);

  /// Réserve [code] pour [uid]. Renvoie false si le code est déjà pris.
  Future<bool> claim(String code, String uid);

  /// Mémorise le code du joueur dans son espace privé.
  Future<void> writeOwn(String uid, String code);

  /// Désactive un code : il ne permet plus d'ajouter quelqu'un.
  Future<void> deactivate(String code);
}

/// Logique des codes d'ami : obtenir, générer une fois, régénérer.
class FriendCodeStore {
  FriendCodeStore({required this.repo, String Function()? generate})
      : generate = generate ?? generateFriendCode;

  final FriendCodeRepository repo;
  final String Function() generate;

  static const int maxAttempts = 5;

  /// Renvoie le code du joueur, en le créant s'il n'existe pas encore.
  Future<String> ensure(String uid) async {
    final existing = await repo.readOwn(uid);
    if (existing != null) return existing;
    return _issue(uid);
  }

  /// Crée un nouveau code, puis désactive l'ancien.
  Future<String> regenerate(String uid) async {
    final old = await repo.readOwn(uid);
    final fresh = await _issue(uid);
    if (old != null) await repo.deactivate(old);
    return fresh;
  }

  Future<String> _issue(String uid) async {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final code = generate();
      if (await repo.claim(code, uid)) {
        await repo.writeOwn(uid, code);
        return code;
      }
    }
    throw StateError("Aucun code d'ami libre après $maxAttempts essais");
  }
}

/// Dépôt Firestore des codes d'ami.
class FirestoreFriendCodeRepository implements FriendCodeRepository {
  FirestoreFriendCodeRepository({required this.db});

  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> _own(String uid) {
    return db
        .collection('users')
        .doc(uid)
        .collection('private')
        .doc('friendCode');
  }

  @override
  Future<String?> readOwn(String uid) async {
    final snap = await _own(uid).get();
    return snap.data()?['code'] as String?;
  }

  @override
  Future<bool> claim(String code, String uid) async {
    try {
      // set sur un code existant est une mise à jour, refusée par les règles.
      await db.collection('friendCodes').doc(code).set({
        'ownerUid': uid,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException {
      return false;
    }
  }

  @override
  Future<void> writeOwn(String uid, String code) {
    return _own(uid).set({'code': code});
  }

  @override
  Future<void> deactivate(String code) async {
    try {
      await db.collection('friendCodes').doc(code).update({'active': false});
    } on FirebaseException {
      // Déjà désactivé ou introuvable : rien à faire.
    }
  }
}
