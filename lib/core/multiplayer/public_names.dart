import 'package:cloud_firestore/cloud_firestore.dart';

/// Pseudo public d'un joueur (issue #1802) : lu par ses amis, écrit par lui seul.
abstract interface class PublicNames {
  /// Publie le pseudo de [uid]. Un pseudo vide n'est pas publié.
  Future<void> publish(String uid, String name);

  /// Pseudo publié de [uid], ou null s'il n'en a pas publié.
  Future<String?> nameOf(String uid);
}

/// Dépôt Firestore : un document `publicProfiles/{uid}` contenant `name`.
class FirestorePublicNames implements PublicNames {
  FirestorePublicNames({required this.db});

  final FirebaseFirestore db;

  @override
  Future<void> publish(String uid, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await db.collection('publicProfiles').doc(uid).set({'name': trimmed});
  }

  @override
  Future<String?> nameOf(String uid) async {
    final snap = await db.collection('publicProfiles').doc(uid).get();
    final name = snap.data()?['name'];
    return name is String && name.isNotEmpty ? name : null;
  }
}
