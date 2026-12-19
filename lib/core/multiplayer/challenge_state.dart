// Machine d'états d'un défi envoyé (#1984). Logique pure, sans Firebase :
// elle décrit les transitions autorisées. Toute transition non prévue est refusée.
// Voir docs/online-challenge-flow.md pour le détail et qui écrit quoi.

/// États d'un défi, vus par l'expéditeur.
enum ChallengeState {
  idle,
  sending,
  waiting,
  accepted,
  declined,
  cancelled,
  expired,
  failed,
}

/// Événements qui font avancer un défi.
enum ChallengeEvent {
  startSend,
  sendConfirmed,
  sendRefused,
  sendUnconfirmed,
  friendAccepted,
  friendDeclined,
  userCancelled,
  timedOut,
  reset,
}

/// Transition non prévue : l'appelant a une erreur de logique, à corriger.
class IllegalChallengeTransition implements Exception {
  const IllegalChallengeTransition(this.from, this.event);
  final ChallengeState from;
  final ChallengeEvent event;

  @override
  String toString() => 'Transition interdite : ${from.name} + ${event.name}';
}

/// Transitions prévues, état par état.
const Map<ChallengeState, Map<ChallengeEvent, ChallengeState>> _transitions = {
  ChallengeState.idle: {ChallengeEvent.startSend: ChallengeState.sending},
  ChallengeState.sending: {
    ChallengeEvent.sendConfirmed: ChallengeState.waiting,
    ChallengeEvent.sendRefused: ChallengeState.failed,
    ChallengeEvent.sendUnconfirmed: ChallengeState.failed,
  },
  ChallengeState.waiting: {
    ChallengeEvent.friendAccepted: ChallengeState.accepted,
    ChallengeEvent.friendDeclined: ChallengeState.declined,
    ChallengeEvent.userCancelled: ChallengeState.cancelled,
    ChallengeEvent.timedOut: ChallengeState.expired,
  },
};

const Set<ChallengeState> _terminal = {
  ChallengeState.accepted,
  ChallengeState.declined,
  ChallengeState.cancelled,
  ChallengeState.expired,
  ChallengeState.failed,
};

/// Vrai si le défi est fini : plus de transition, sauf la remise à zéro.
bool isChallengeTerminal(ChallengeState state) => _terminal.contains(state);

/// Vrai si la réservation de pièces doit être levée dans cet état. Chaque état terminal
/// la lève : refus, annulation, expiration, échec d'envoi, ou démarrage de la partie.
bool challengeReleasesHold(ChallengeState state) => isChallengeTerminal(state);

/// État suivant, ou [IllegalChallengeTransition] si la transition n'est pas prévue.
ChallengeState nextChallengeState(ChallengeState from, ChallengeEvent event) {
  final next = _transitions[from]?[event];
  if (next != null) return next;
  if (event == ChallengeEvent.reset && isChallengeTerminal(from)) {
    return ChallengeState.idle;
  }
  throw IllegalChallengeTransition(from, event);
}
