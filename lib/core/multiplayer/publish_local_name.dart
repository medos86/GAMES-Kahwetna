import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_anonymous.dart';
import 'public_names.dart';

/// Publie le pseudo [name] de l'utilisateur connecté (issue « Joueur » affiché
/// à la place du pseudo). Sans uid, ou pseudo vide, rien n'est publié.
Future<void> publishNameFor({
  required Future<String?> Function() signIn,
  required PublicNames names,
  required String name,
}) async {
  final uid = await signIn();
  if (uid == null) return;
  await names.publish(uid, name);
}

/// Publication best effort du pseudo local : n'échoue jamais, pour ne pas
/// bloquer l'écran appelant (profil, menu) si Firebase est indisponible.
Future<void> publishLocalName(String name) async {
  try {
    await publishNameFor(
      signIn: firebaseAnonymousSignIn,
      names: FirestorePublicNames(db: FirebaseFirestore.instance),
      name: name,
    );
  } catch (_) {
    // Firebase indisponible : le pseudo sera publié à la prochaine tentative.
  }
}

/// Publie [name] (ce qui attribue le tag au besoin) puis renvoie le tag.
/// Best effort : null si Firebase est indisponible.
Future<String?> loadOwnTag(String name) async {
  try {
    final uid = await firebaseAnonymousSignIn();
    if (uid == null) return null;
    final names = FirestorePublicNames(db: FirebaseFirestore.instance);
    await names.publish(uid, name);
    return await names.tagOf(uid);
  } catch (_) {
    return null;
  }
}
