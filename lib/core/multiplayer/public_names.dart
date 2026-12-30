import 'package:cloud_firestore/cloud_firestore.dart';

import 'pseudo_tag.dart';

/// Pseudo public d'un joueur (issue #1802) : lu par ses amis, écrit par lui seul.
abstract interface class PublicNames {
  /// Publie le pseudo de [uid]. Un pseudo vide n'est pas publié.
  Future<void> publish(String uid, String name);

  /// Pseudo publié de [uid], ou null s'il n'en a pas publié.
  Future<String?> nameOf(String uid);
}

/// Tag publié à côté du pseudo.
abstract interface class PseudoTags {
  /// Tag de [uid], ou null s'il n'en a pas encore.
  Future<String?> tagOf(String uid);
}

/// Document `publicProfiles/{uid}`.
typedef PublicProfile = ({String? name, String? tag});

/// Accès Firestore nécessaire aux profils publics.
abstract interface class PublicProfileRepository {
  Future<PublicProfile> read(String uid);

  /// Réserve [key] pour [uid]. Renvoie false si un autre joueur la détient.
  Future<bool> claim(String key, String uid);

  Future<void> write(String uid, String name, String? tag);
}

/// Publication du pseudo et attribution unique du tag.
class TaggedPublicNames implements PublicNames, PseudoTags {
  TaggedPublicNames({required this.repo, String Function()? generate})
      : generate = generate ?? generatePseudoTag;

  final PublicProfileRepository repo;
  final String Function() generate;

  static const int maxAttempts = 5;

  @override
  Future<void> publish(String uid, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final current = await repo.read(uid);
    if (current.name == trimmed && current.tag != null) return;
    final tag = await _reserve(uid, trimmed, current.tag);
    await repo.write(uid, trimmed, tag);
  }

  /// Le tag déjà attribué est conservé. Null si la réservation est impossible
  /// (règles pas encore déployées, réseau) : le pseudo reste publié.
  Future<String?> _reserve(String uid, String name, String? current) async {
    try {
      if (current != null) {
        return await repo.claim(pseudoTagKey(name, current), uid)
            ? current
            : null;
      }
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        final tag = generate();
        if (await repo.claim(pseudoTagKey(name, tag), uid)) return tag;
      }
    } catch (_) {
      // Nouvelle tentative à la prochaine publication.
    }
    return null;
  }

  @override
  Future<String?> nameOf(String uid) async => (await repo.read(uid)).name;

  @override
  Future<String?> tagOf(String uid) async => (await repo.read(uid)).tag;
}

/// Dépôt Firestore : `publicProfiles/{uid}` et `pseudoTags/{pseudo#tag}`.
class FirestorePublicProfileRepository implements PublicProfileRepository {
  FirestorePublicProfileRepository({required this.db});

  final FirebaseFirestore db;

  @override
  Future<PublicProfile> read(String uid) async {
    final data = (await db.collection('publicProfiles').doc(uid).get()).data();
    final name = data?['name'];
    final tag = data?['tag'];
    return (
      name: name is String && name.isNotEmpty ? name : null,
      tag: tag is String && tag.isNotEmpty ? tag : null,
    );
  }

  @override
  Future<bool> claim(String key, String uid) {
    final ref = db.collection('pseudoTags').doc(key);
    return db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) return snap.data()?['ownerUid'] == uid;
      tx.set(ref, {'ownerUid': uid});
      return true;
    });
  }

  @override
  Future<void> write(String uid, String name, String? tag) => db
      .collection('publicProfiles')
      .doc(uid)
      .set({'name': name, if (tag != null) 'tag': tag});
}

/// Profils publics branchés sur Firestore.
class FirestorePublicNames extends TaggedPublicNames {
  FirestorePublicNames({required FirebaseFirestore db})
      : super(repo: FirestorePublicProfileRepository(db: db));
}
