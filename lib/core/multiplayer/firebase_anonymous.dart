import 'package:firebase_auth/firebase_auth.dart';

import 'single_flight.dart';

/// Au premier lancement, présence, solde, invitations et pseudo se connectent en
/// même temps : sans partage, chacun peut créer son propre compte anonyme.
final Future<String?> Function() _createAnonymousUser = singleFlight(() async {
  final credential = await FirebaseAuth.instance.signInAnonymously();
  return credential.user?.uid;
});

/// Connexion anonyme réelle avec Firebase Auth (issue #1341).
/// Réutilise l'utilisateur déjà connecté, sinon en crée un anonyme.
Future<String?> firebaseAnonymousSignIn() async {
  final current = FirebaseAuth.instance.currentUser;
  if (current != null) return current.uid;
  return _createAnonymousUser();
}
