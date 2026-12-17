part of 'rami.dart';

// Donne et fin de manche de Rami (partie de rami.dart, #1489).

// ---------------------------------------------------------------------------
// Donne, fin de manche
// ---------------------------------------------------------------------------

RamiState _setHand(RamiState state, int seat, List<RamiCard> hand) =>
    state.copyWith(
      hands: [
        for (var i = 0; i < state.hands.length; i++)
          i == seat ? hand : state.hands[i],
      ],
    );

RamiState dealRound(
  List<int> scores,
  int dealer,
  int round,
  int targetScore, [
  RandomDouble? random,
  List<List<int>> roundHistory = const [],
]) {
  final deck = _createDeck(random ?? defaultRandomDouble);
  // La défausse commence vide : le premier joueur pioche forcément dans la pioche.
  final stock = deck.sublist(ramiSeats.length * _handSize);
  return RamiState(
    targetScore: targetScore,
    round: round,
    dealer: dealer,
    turn: nextSeat(dealer),
    phase: RamiPhase.draw,
    stock: stock,
    discard: const [],
    hands: [
      for (final seat in ramiSeats)
        deck.sublist(seat * _handSize, (seat + 1) * _handSize),
    ],
    table: const [],
    opened: [for (final _ in ramiSeats) false],
    staged: const [],
    takenId: null,
    scores: [...scores],
    roundHistory: roundHistory,
    roundResult: null,
    matchWinner: null,
    lastOpening: 0,
    firstTour: true,
    openings: [for (final _ in ramiSeats) 0],
  );
}

RamiState newMatch([int targetScore = 100, RandomDouble? random]) =>
    dealRound([0, 0, 0, 0], 3, 1, targetScore, random);

RamiState nextRound(RamiState state, [RandomDouble? random]) {
  if (state.phase != RamiPhase.end || state.matchWinner != null) return state;
  return dealRound(
    state.scores,
    nextSeat(state.dealer),
    state.round + 1,
    state.targetScore,
    random,
    state.roundHistory,
  );
}

RamiState _finish(RamiState state, int? winner) {
  // Gagnant : -10. Perdant sans paquet posé : +100. Perdant ayant posé : points des cartes en main (#416).
  final penalties = [
    for (final seat in ramiSeats)
      if (seat == winner)
        -10
      else if (!state.opened[seat])
        100
      else
        handPointsOf(state.hands[seat]),
  ];
  final scores = [
    for (final seat in ramiSeats) state.scores[seat] + penalties[seat],
  ];
  final lowest = scores.reduce(math.min);
  final leaders = [
    for (final seat in ramiSeats)
      if (scores[seat] == lowest) seat,
  ];
  final reached = scores.any((score) => score >= state.targetScore);
  return state.copyWith(
    phase: RamiPhase.end,
    scores: scores,
    roundHistory: [...state.roundHistory, penalties],
    roundResult: RamiRoundResult(winner: winner, penalties: penalties),
    matchWinner: reached && leaders.length == 1 ? leaders.first : null,
    staged: const [],
    takenId: null,
  );
}
