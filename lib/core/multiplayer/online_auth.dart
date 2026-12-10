/// Connexion anonyme au lancement du mode en ligne (issue #1341).
///
/// La source de connexion est injectée : le vrai Firebase n'est pas utilisé
/// dans les tests (voir firebase_anonymous.dart pour la version réelle).

/// Connexion anonyme : renvoie l'identifiant de l'utilisateur, ou null.
typedef AnonymousSignIn = Future<String?> Function();

class OnlineAuth {
  OnlineAuth({required AnonymousSignIn signIn}) : _signIn = signIn;

  final AnonymousSignIn _signIn;
  String? _uid;

  /// Identifiant connu, ou null si la connexion n'a pas encore réussi.
  String? get uid => _uid;

  /// Connecte une seule fois, puis réutilise l'identifiant.
  /// Renvoie null si la connexion échoue ; ne lève jamais d'exception.
  Future<String?> ensureSignedIn() async {
    if (_uid != null) return _uid;
    try {
      _uid = await _signIn();
    } catch (_) {
      _uid = null;
    }
    return _uid;
  }
}
