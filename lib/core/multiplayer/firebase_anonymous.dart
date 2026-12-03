import 'package:firebase_auth/firebase_auth.dart';

/// Connexion anonyme réelle avec Firebase Auth (issue #1341).
/// Réutilise l'utilisateur déjà connecté, sinon en crée un anonyme.
Future<String?> firebaseAnonymousSignIn() async {
  final auth = FirebaseAuth.instance;
  final current = auth.currentUser;
  if (current != null) return current.uid;
  final credential = await auth.signInAnonymously();
  return credential.user?.uid;
}
