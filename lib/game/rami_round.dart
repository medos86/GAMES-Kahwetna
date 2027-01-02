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
  int? rounds,
]) {
  final players = scores.length;
  final deck = _createDeck(random ?? defaultRandomDouble);
  // La défausse commence vide : le premier joueur pioche forcément dans la pioche.
  final stock = deck.sublist(players * _handSize);
  return RamiState(
    targetScore: targetScore,
    rounds: rounds,
    round: round,
    dealer: dealer,
    turn: nextSeat(dealer, players),
    phase: RamiPhase.draw,
    stock: stock,
    discard: const [],
    hands: [
      for (var seat = 0; seat < players; seat++)
        deck.sublist(seat * _handSize, (seat + 1) * _handSize),
    ],
    table: const [],
    opened: List.filled(players, false),
    staged: const [],
    takenId: null,
    scores: [...scores],
    roundHistory: roundHistory,
    roundResult: null,
    matchWinner: null,
    lastOpening: 0,
    firstTour: true,
    openings: List.filled(players, 0),
  );
}

/// Durées possibles d'une partie en nombre de manches (parties en ligne).
const ramiRoundChoices = [3, 5];

/// Nouvelle partie à [players] joueurs (2 à 4). Avec [rounds], la partie dure ce nombre
/// de manches et [targetScore] est ignoré ; à égalité, une manche de plus est jouée.
RamiState newMatchFor({
  int players = 4,
  int targetScore = 100,
  int? rounds,
  RandomDouble? random,
}) {
  if (players < 2 || players > ramiSeats.length) {
    throw ArgumentError.value(players, 'players', 'de 2 à 4 joueurs');
  }
  if (rounds != null && !ramiRoundChoices.contains(rounds)) {
    throw ArgumentError.value(rounds, 'rounds', '3 ou 5 manches');
  }
  return dealRound(
    List.filled(players, 0),
    players - 1,
    1,
    targetScore,
    random,
    const [],
    rounds,
  );
}

RamiState newMatch([int targetScore = 100, RandomDouble? random]) =>
    newMatchFor(targetScore: targetScore, random: random);

RamiState nextRound(RamiState state, [RandomDouble? random]) {
  if (state.phase != RamiPhase.end || state.matchWinner != null) return state;
  return dealRound(
    state.scores,
    nextSeat(state.dealer, state.players),
    state.round + 1,
    state.targetScore,
    random,
    state.roundHistory,
    state.rounds,
  );
}

RamiState _finish(RamiState state, int? winner) {
  // Gagnant : -10. Perdant sans paquet posé : +100. Perdant ayant posé : points des cartes en main (#416).
  final penalties = [
    for (var seat = 0; seat < state.players; seat++)
      if (seat == winner)
        -10
      else if (!state.opened[seat])
        100
      else
        handPointsOf(state.hands[seat]),
  ];
  final scores = [
    for (var seat = 0; seat < state.players; seat++)
      state.scores[seat] + penalties[seat],
  ];
  final lowest = scores.reduce(math.min);
  final leaders = [
    for (var seat = 0; seat < state.players; seat++)
      if (scores[seat] == lowest) seat,
  ];
  final rounds = state.rounds;
  final reached = rounds == null
      ? scores.any((score) => score >= state.targetScore)
      : state.round >= rounds;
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
