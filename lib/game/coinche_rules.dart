part of 'coinche.dart';

// Règles de base de la Coinche : plis, scores, annonces (partie de coinche.dart, #1489).

// ---------------------------------------------------------------------------
// Règles de base
// ---------------------------------------------------------------------------

final _suits = Suit.values;
final _ranks = CoincheRank.values;

Seat nextSeat(Seat seat) => Seat.values[(seat.index + 1) % Seat.values.length];

Team teamOf(Seat seat) =>
    seat == Seat.south || seat == Seat.north ? Team.ns : Team.ew;

Team _otherTeam(Team team) => team == Team.ns ? Team.ew : Team.ns;

bool isTrump(CoincheCard card, Suit mode) => card.suit == mode;

int _power(CoincheCard card, Suit mode) =>
    (isTrump(card, mode) ? trumpOrder : plainOrder).indexOf(card.rank);

int cardPoints(CoincheCard card, Suit mode) =>
    isTrump(card, mode) ? _trumpValue(card.rank) : _plainValue(card.rank);

/// Couleurs rouges (carreau, cœur) : jamais deux rouges côte à côte dans la main.
bool isRedSuit(Suit suit) => suit == Suit.deniers || suit == Suit.coupes;

/// Ordre d'affichage de la main : rouge et noir alternés (carreau, pique, cœur, trèfle).
const handSuitOrder = [
  Suit.deniers,
  Suit.epees,
  Suit.coupes,
  Suit.batons,
];

List<CoincheCard> sortHand(List<CoincheCard> cards) =>
    sortedStable(cards, (a, b) {
      final bySuit =
          handSuitOrder.indexOf(a.suit) - handSuitOrder.indexOf(b.suit);
      return bySuit != 0
          ? bySuit
          : plainOrder.indexOf(a.rank) - plainOrder.indexOf(b.rank);
    });

List<CoincheCard> _createDeck(RandomDouble random) {
  final deck = [
    for (final suit in _suits)
      for (final rank in _ranks)
        CoincheCard(suit: suit, rank: rank, id: '${suit.name}-${rank.label}'),
  ];
  for (var i = deck.length - 1; i > 0; i--) {
    final j = (random() * (i + 1)).floor();
    final tmp = deck[i];
    deck[i] = deck[j];
    deck[j] = tmp;
  }
  return deck;
}

RoundState dealRound(Seat dealer, [RandomDouble? random]) {
  final deck = _createDeck(random ?? defaultRandomDouble);
  return RoundState(
    dealer: dealer,
    phase: CoinchePhase.bidding,
    hands: {
      Seat.south: deck.sublist(0, handSize),
      Seat.west: deck.sublist(handSize, handSize * 2),
      Seat.north: deck.sublist(handSize * 2, handSize * 3),
      Seat.east: deck.sublist(handSize * 3, handSize * 4),
    },
    turn: nextSeat(dealer),
    calls: {},
    contract: null,
    passes: 0,
    trick: const [],
    tricksPlayed: 0,
    tricksWon: {Team.ns: 0, Team.ew: 0},
    pointsWon: {Team.ns: 0, Team.ew: 0},
    lastWinner: null,
    belote: null,
  );
}

CoincheMatch newMatch([int target = 1000]) => CoincheMatch(
      target: target,
      scores: {Team.ns: 0, Team.ew: 0},
      round: 1,
      winner: null,
    );

/// Roi et dame de [mode] dans la même main.
bool holdsBelote(List<CoincheCard> hand, Suit mode) =>
    hand.where((c) => c.suit == mode).any((c) => c.rank == CoincheRank.roi) &&
    hand.where((c) => c.suit == mode).any((c) => c.rank == CoincheRank.dame);

/// Le siège peut-il annoncer [value] à [mode] (tour mis à part) ?
/// Après un contre, plus aucune annonce.
bool canBid(RoundState round, Seat seat, int value, Suit mode) {
  if ((round.contract?.multiplier ?? 1) != 1) return false;
  if (value < minBidValue(round)) return false;
  if (value == capotBid) return true;
  if (value > maxBeloteBid || value % 10 != 0) return false;
  return value <= maxBid || holdsBelote(round.hands[seat]!, mode);
}

int minBidValue(RoundState round) {
  final contract = round.contract;
  return contract == null ? minBid : contract.value + 10;
}

RoundState _startPlay(RoundState round) => round.copyWith(
      phase: CoinchePhase.playing,
      turn: nextSeat(round.dealer),
      passes: 0,
    );

RoundState placeBid(RoundState round, Seat seat, BidAction action) {
  if (round.phase != CoinchePhase.bidding || round.turn != seat) return round;
  final contract = round.contract;
  final calls = {...round.calls, seat: action};

  switch (action) {
    case PassBid():
      final passes = round.passes + 1;
      if (contract != null && passes >= 3) {
        return _startPlay(round.copyWith(calls: calls, passes: passes));
      }
      if (contract == null && passes >= 4) {
        return round.copyWith(
          calls: calls,
          phase: CoinchePhase.redeal,
          turn: null,
        );
      }
      return round.copyWith(calls: calls, passes: passes, turn: nextSeat(seat));
    case ValueBid(:final value, :final mode):
      if (!canBid(round, seat, value, mode)) return round;
      return round.copyWith(
        calls: calls,
        contract: Contract(seat: seat, value: value, mode: mode, multiplier: 1),
        passes: 0,
        turn: nextSeat(seat),
      );
    case ContreBid():
      if (contract == null ||
          contract.multiplier != 1 ||
          teamOf(contract.seat) == teamOf(seat)) {
        return round;
      }
      return round.copyWith(
        calls: calls,
        contract: contract.withMultiplier(2),
        passes: 0,
        turn: nextSeat(seat),
      );
    case SurcoincheBid():
      if (contract == null ||
          contract.multiplier != 2 ||
          teamOf(contract.seat) != teamOf(seat)) {
        return round;
      }
      return _startPlay(
        round.copyWith(
          calls: calls,
          contract: contract.withMultiplier(4),
          passes: 0,
        ),
      );
  }
}

bool beats(
  CoincheCard card,
  CoincheCard current,
  Suit ledSuit,
  Suit mode,
) {
  final cardTrump = isTrump(card, mode);
  if (cardTrump != isTrump(current, mode)) return cardTrump;
  if (cardTrump) return _power(card, mode) > _power(current, mode);
  return card.suit == ledSuit && _power(card, mode) > _power(current, mode);
}

Play winningPlay(List<Play> trick, Suit mode) {
  final ledSuit = trick.first.card.suit;
  var best = trick.first;
  for (final play in trick.skip(1)) {
    if (beats(play.card, best.card, ledSuit, mode)) best = play;
  }
  return best;
}

List<CoincheCard> legalCards(RoundState round, Seat seat) {
  final hand = round.hands[seat]!;
  final contract = round.contract;
  if (contract == null || round.trick.isEmpty) return hand;

  final mode = contract.mode;
  final ledCard = round.trick.first.card;
  final winner = winningPlay(round.trick, mode);
  final best = winner.card;
  List<CoincheCard> overtrump(List<CoincheCard> cards) {
    if (!isTrump(best, mode)) return cards;
    final higher = cards
        .where((c) => isTrump(c, mode) && _power(c, mode) > _power(best, mode))
        .toList();
    return higher.isNotEmpty ? higher : cards;
  }

  final sameSuit = hand.where((c) => c.suit == ledCard.suit).toList();
  if (sameSuit.isNotEmpty)
    return isTrump(ledCard, mode) ? overtrump(sameSuit) : sameSuit;
  if (teamOf(winner.seat) == teamOf(seat)) return hand;

  final trumps = hand.where((c) => isTrump(c, mode)).toList();
  return trumps.isNotEmpty ? overtrump(trumps) : hand;
}

RoundState playCard(RoundState round, Seat seat, String cardId) {
  final contract = round.contract;
  if (round.phase != CoinchePhase.playing ||
      round.turn != seat ||
      contract == null) return round;

  final hand = round.hands[seat]!;
  final index = hand.indexWhere((c) => c.id == cardId);
  if (index < 0) return round;
  final card = hand[index];
  if (!legalCards(round, seat).any((c) => c.id == cardId)) return round;

  final mode = contract.mode;
  final remaining = hand.where((c) => c.id != cardId).toList();
  final beloteCard = card.suit == mode &&
      (card.rank == CoincheRank.roi || card.rank == CoincheRank.dame);
  final partnerRank =
      card.rank == CoincheRank.roi ? CoincheRank.dame : CoincheRank.roi;
  final holdsPair = beloteCard &&
      remaining.any((c) => c.suit == card.suit && c.rank == partnerRank);
  final trick = [...round.trick, Play(seat: seat, card: card)];

  return round.copyWith(
    hands: {...round.hands, seat: remaining},
    trick: trick,
    turn: trick.length == 4 ? null : nextSeat(seat),
    belote: holdsPair && round.belote == null ? teamOf(seat) : round.belote,
  );
}

/// Délai avant de ramasser un pli complet. Le dernier pli d'une manche (mains vides)
/// est ramassé plus vite pour ne pas faire attendre le joueur.
Duration collectDelayFor(RoundState round) {
  final lastTrick = round.hands.values.every((hand) => hand.isEmpty);
  return lastTrick
      ? const Duration(milliseconds: 400)
      : const Duration(milliseconds: 1400);
}

RoundState collectTrick(RoundState round) {
  final contract = round.contract;
  if (round.phase != CoinchePhase.playing ||
      round.trick.length != 4 ||
      contract == null) {
    return round;
  }

  final mode = contract.mode;
  final winner = winningPlay(round.trick, mode);
  final team = teamOf(winner.seat);
  final points = round.trick.fold<int>(
    0,
    (sum, play) => sum + cardPoints(play.card, mode),
  );
  final tricksPlayed = round.tricksPlayed + 1;
  final done = tricksPlayed == handSize;

  return round.copyWith(
    phase: done ? CoinchePhase.done : CoinchePhase.playing,
    trick: const <Play>[],
    tricksPlayed: tricksPlayed,
    turn: done ? null : winner.seat,
    tricksWon: {...round.tricksWon, team: round.tricksWon[team]! + 1},
    pointsWon: {...round.pointsWon, team: round.pointsWon[team]! + points},
    lastWinner: winner.seat,
    played: [...round.played, for (final play in round.trick) play.card],
    lastTrick: round.trick,
  );
}

/// Arrondi à la dizaine, 5 vers le haut.
int roundCardPoints(int points) => (points + 5) ~/ 10 * 10;

/// Score d'une donne, règles tunisiennes : la défense est arrondie, le preneur a le reste
/// de 160. Contrat réussi : le preneur ajoute sa mise. Chute : la défense prend 160 + mise
/// et la belote du preneur. Contre : le gagnant prend tout, multiplié ; la belote et les
/// annonces ne sont jamais multipliées.
CoincheRoundResult? scoreRound(RoundState round) {
  final contract = round.contract;
  if (round.phase != CoinchePhase.done || contract == null) return null;

  final attack = teamOf(contract.seat);
  final defense = _otherTeam(attack);
  int bonusOf(Team team) =>
      (round.belote == team ? belotePoints : 0) + round.annonces[team]!;
  final attackCapot = round.tricksWon[attack] == handSize;
  final defenseCapot = round.tricksWon[defense] == handSize;

  final last = round.lastWinner;
  final defenseRaw = round.pointsWon[defense]! +
      (last != null && teamOf(last) == defense ? dixDeDerPoints : 0);
  final cards = <Team, int>{};
  if (attackCapot || defenseCapot) {
    cards[attack] = attackCapot ? capotPoints : 0;
    cards[defense] = defenseCapot ? capotPoints : 0;
  } else {
    cards[defense] = math.min(roundedCardPoints, roundCardPoints(defenseRaw));
    cards[attack] = roundedCardPoints - cards[defense]!;
  }
  final points = <Team, int>{
    for (final team in Team.values) team: cards[team]! + bonusOf(team),
  };

  final capotContract = contract.value == capotBid;
  final made = capotContract ? attackCapot : points[attack]! >= contract.value;
  final m = contract.multiplier;
  // Mise en jeu pour le gagnant : cartes de la donne + mise annoncée.
  final int stake;
  if (capotContract) {
    stake = made ? capotBid : capotFailPoints;
  } else {
    final capot = attackCapot || defenseCapot;
    stake = (capot ? capotPoints : roundedCardPoints) + contract.value;
  }

  final awarded = <Team, int>{Team.ns: 0, Team.ew: 0};
  if (!made) {
    final lostBelote = round.belote == attack ? belotePoints : 0;
    awarded[defense] = stake * m + bonusOf(defense) + lostBelote;
  } else if (m > 1) {
    awarded[attack] = stake * m + bonusOf(attack);
    awarded[defense] = bonusOf(defense);
  } else {
    awarded[attack] = capotContract
        ? capotBid + bonusOf(attack)
        : points[attack]! + contract.value;
    awarded[defense] = points[defense]!;
  }

  return CoincheRoundResult(
    contract: contract,
    made: made,
    capot: attackCapot,
    points: points,
    awarded: awarded,
  );
}

CoincheMatch applyRound(CoincheMatch match, CoincheRoundResult result) {
  final ns = match.scores[Team.ns]! + result.awarded[Team.ns]!;
  final ew = match.scores[Team.ew]! + result.awarded[Team.ew]!;
  final Team? leader = ns == ew ? null : (ns > ew ? Team.ns : Team.ew);
  final reached = math.max(ns, ew) >= match.target;
  return CoincheMatch(
    target: match.target,
    scores: {Team.ns: ns, Team.ew: ew},
    round: match.round + 1,
    winner: reached ? leader : null,
    roundHistory: [...match.roundHistory, result.awarded],
  );
}

/// Avancement d'une équipe vers son objectif, pendant la manche (#2223).
class TeamProgress {
  const TeamProgress({
    required this.attack,
    required this.points,
    required this.bonus,
    required this.goal,
    required this.reached,
  });

  /// true : équipe qui a pris le contrat.
  final bool attack;

  /// Points qui comptent pour l'objectif : cartes + belote + annonces pour le preneur,
  /// cartes seules pour la défense (son bonus ne fait pas chuter).
  final int points;

  /// Belote et annonces de l'équipe.
  final int bonus;

  /// Valeur du contrat (preneur) ou points à ramasser pour faire chuter (défense).
  final int goal;

  /// Objectif atteint de façon définitive.
  final bool reached;

  int get remaining => math.max(0, goal - points);
}

/// null tant qu'il n'y a pas de contrat ou que le jeu n'a pas commencé.
/// N'utilise que les informations publiques (cartes jouées), jamais les mains.
Map<Team, TeamProgress>? roundProgress(RoundState round) {
  final contract = round.contract;
  if (contract == null ||
      (round.phase != CoinchePhase.playing &&
          round.phase != CoinchePhase.done)) {
    return null;
  }
  final attack = teamOf(contract.seat);
  final defense = _otherTeam(attack);
  int bonusOf(Team team) =>
      (round.belote == team ? belotePoints : 0) + round.annonces[team]!;
  final last = round.phase == CoinchePhase.done ? round.lastWinner : null;
  int cardsOf(Team team) =>
      round.pointsWon[team]! +
      (last != null && teamOf(last) == team ? dixDeDerPoints : 0);

  // Capot annoncé : l'objectif se compte en plis.
  if (contract.value == capotBid) {
    return {
      attack: TeamProgress(
        attack: true,
        points: round.tricksWon[attack]!,
        bonus: 0,
        goal: handSize,
        reached: round.tricksWon[attack] == handSize,
      ),
      defense: TeamProgress(
        attack: false,
        points: round.tricksWon[defense]!,
        bonus: 0,
        goal: 1,
        reached: round.tricksWon[defense]! > 0,
      ),
    };
  }

  final attackPoints = cardsOf(attack) + bonusOf(attack);
  // Avec l'arrondi, le contrat chute dès que la défense a 165 + bonus preneur - valeur.
  final goal = roundedCardPoints + 5 + bonusOf(attack) - contract.value;
  // Une belote reste possible tant que ni le roi ni la dame d'atout ne sont tombés.
  final beloteHidden = round.belote == null &&
      ![...round.played, for (final play in round.trick) play.card].any(
        (c) =>
            c.suit == contract.mode &&
            (c.rank == CoincheRank.roi || c.rank == CoincheRank.dame),
      );
  final safeGoal = goal + (beloteHidden ? belotePoints : 0);

  return {
    attack: TeamProgress(
      attack: true,
      points: attackPoints,
      bonus: bonusOf(attack),
      goal: contract.value,
      reached:
          attackPoints >= contract.value || (scoreRound(round)?.made ?? false),
    ),
    defense: TeamProgress(
      attack: false,
      points: cardsOf(defense),
      bonus: bonusOf(defense),
      goal: goal,
      reached: cardsOf(defense) >= safeGoal,
    ),
  };
}
