import 'dart:math' as math;

/// Reconnexion après coupure Bluetooth (issue #1274).
///
/// La machine ne touche à aucun lien radio : elle reçoit les événements
/// (coupure, tentative échouée, rétablissement) et indique quand réessayer.
/// Le temps est passé en paramètre, ce qui rend les tests déterministes.

/// Message affiché quand la reprise automatique a échoué.
const String kReconnectFailedMessage =
    'La connexion avec l\'autre joueur est perdue. Réessayer ?';

/// Paramètres de reprise : la connexion doit revenir avant [deadline], avec
/// des tentatives espacées selon [delays] (la dernière valeur se répète).
class ReconnectPolicy {
  const ReconnectPolicy({
    this.deadline = const Duration(seconds: 10),
    this.delays = const [
      Duration.zero,
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
  });

  final Duration deadline;
  final List<Duration> delays;
}

/// État du lien entre deux téléphones.
enum LinkState { connected, reconnecting, failed }

/// Suit la reprise de connexion après une coupure.
class ReconnectMachine {
  ReconnectMachine({this.policy = const ReconnectPolicy()}) {
    if (policy.delays.isEmpty) {
      throw ArgumentError.value(policy.delays, 'delays', 'au moins un délai');
    }
  }

  final ReconnectPolicy policy;
  LinkState _state = LinkState.connected;
  Duration _lostAt = Duration.zero;
  int _attempts = 0;

  LinkState get state => _state;

  /// Nombre de tentatives échouées depuis la dernière coupure.
  int get attempts => _attempts;

  /// Message à afficher à l'utilisateur, ou `null` si rien à signaler.
  String? get userMessage {
    return _state == LinkState.failed ? kReconnectFailedMessage : null;
  }

  /// Coupure détectée à l'instant [now]. Sans effet si une reprise est déjà
  /// en cours : la fenêtre de [ReconnectPolicy.deadline] ne repart pas.
  void onLinkLost(Duration now) {
    if (_state != LinkState.connected) return;
    _state = LinkState.reconnecting;
    _lostAt = now;
    _attempts = 0;
  }

  /// Délai avant la prochaine tentative, ou `null` si aucune tentative n'est
  /// plus possible. Le délai est raccourci pour ne pas dépasser la fenêtre de
  /// reprise. Quand la fenêtre est écoulée, la machine passe en
  /// [LinkState.failed].
  Duration? nextAttemptDelay(Duration now) {
    if (_state != LinkState.reconnecting) return null;
    final remaining = policy.deadline - (now - _lostAt);
    if (remaining <= Duration.zero) {
      _state = LinkState.failed;
      return null;
    }
    final index = math.min(_attempts, policy.delays.length - 1);
    final wanted = policy.delays[index];
    return wanted < remaining ? wanted : remaining;
  }

  /// Une tentative de reconnexion vient d'échouer.
  void onAttemptFailed() {
    if (_state == LinkState.reconnecting) {
      _attempts++;
    }
  }

  /// La connexion est rétablie : la machine revient à l'état initial.
  void onRecovered() {
    _state = LinkState.connected;
    _attempts = 0;
  }
}
