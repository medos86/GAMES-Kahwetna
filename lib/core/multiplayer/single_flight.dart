/// Partage l'appel en cours : des demandes simultanées obtiennent le même
/// résultat. Une fois l'appel terminé (ou en échec), le suivant repart de zéro.
Future<T> Function() singleFlight<T>(Future<T> Function() action) {
  Future<T>? pending;
  return () => pending ??= action().whenComplete(() {
        pending = null;
      });
}
