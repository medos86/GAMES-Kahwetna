import 'dart:async';

/// Délai maximal d'un appel serveur (#1982). Au-delà, on considère la connexion perdue
/// plutôt que de laisser l'écran attendre indéfiniment.
const Duration kCallTimeout = Duration(seconds: 10);

/// Appel serveur sans réponse dans le délai : la connexion est perdue ou très lente.
class ConnectionLostException implements Exception {
  const ConnectionLostException();
}

/// Borne la durée d'un appel réseau. Renvoie la valeur, ou lève
/// [ConnectionLostException] si le délai est dépassé.
Future<T> withNetworkTimeout<T>(
  Future<T> call, {
  Duration timeout = kCallTimeout,
}) {
  return call.timeout(
    timeout,
    onTimeout: () => throw const ConnectionLostException(),
  );
}
