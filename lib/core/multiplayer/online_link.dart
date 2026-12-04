import 'reconnect_machine.dart';

/// Lien de la partie en ligne (issue #1347), branché sur Firestore.
///
/// Firestore sert les données du cache quand le réseau tombe : une lecture
/// « depuis le cache » signale donc la coupure. Quand les données viennent
/// du serveur à nouveau, le lien est rétabli et les coups manqués sont rattrapés
/// par OnlineMatch.receive (voir resumeMatch).
class OnlineLink {
  OnlineLink({ReconnectPolicy? policy}) {
    machine = ReconnectMachine(policy: policy ?? const ReconnectPolicy());
  }

  late final ReconnectMachine machine;

  /// Ce qu'indiquent les métadonnées Firestore : `fromCache` vaut vrai hors ligne.
  void onSnapshot({required bool fromCache, required Duration now}) {
    if (fromCache) {
      machine.onLinkLost(now);
    } else {
      machine.onRecovered();
    }
  }

  /// Délai avant la prochaine tentative, ou null : la partie est abandonnée.
  Duration? nextRetry(Duration now) => machine.nextAttemptDelay(now);

  /// Une tentative de reprise vient d'échouer.
  void onRetryFailed() => machine.onAttemptFailed();

  /// La reprise est épuisée : la partie est abandonnée.
  bool get abandoned => machine.state == LinkState.failed;

  /// Message à afficher quand la reprise échoue, sinon null.
  String? get userMessage => machine.userMessage;
}
