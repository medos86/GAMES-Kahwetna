part of 'coinche.dart';

// Bot difficile : simulation de donnes possibles (Monte-Carlo). Les mains cachées sont
// tirées d'après les seules informations publiques : le bot ne triche jamais.

/// Donnes simulées par décision de carte et par enchère. Réductibles dans les tests.
int coincheMcSamples = 40;
int coincheMcBidSamples = 30;

/// Graine tirée de ce que [seat] voit : même situation, même décision.
math.Random _mcRandom(RoundState round, Seat seat) {
  var h = 17 + seat.index;
  for (final c in [
    ...?round.hands[seat],
    ...round.played,
    for (final p in round.trick) p.card,
  ]) {
    h = (h * 31 + c.suit.index * 8 + c.rank.index) & 0x3fffffff;
  }
  return math.Random(h);
}

/// Ce que les plis joués apprennent : cartes qu'un siège ne peut pas avoir.
Map<Seat, bool Function(CoincheCard)> _exclusions(RoundState round) {
  final mode = round.contract!.mode;
  final suits = {for (final s in Seat.values) s: <Suit>{}};
  final maxTrump = {for (final s in Seat.values) s: trumpOrder.length};

  void read(List<Play> trick) {
    if (trick.isEmpty) return;
    final led = trick.first.card.suit;
    for (var i = 1; i < trick.length; i++) {
      final play = trick[i];
      final best = winningPlay(trick.sublist(0, i), mode);
      final followed = play.card.suit == led;
      if (!followed) suits[play.seat]!.add(led);
      final mustCut = !followed && teamOf(best.seat) != teamOf(play.seat);
      if (mustCut && !isTrump(play.card, mode)) suits[play.seat]!.add(mode);
      // Atout plus faible alors qu'il fallait monter : aucun atout plus fort.
      if ((led == mode || mustCut) &&
          isTrump(play.card, mode) &&
          isTrump(best.card, mode) &&
          _power(play.card, mode) < _power(best.card, mode)) {
        maxTrump[play.seat] =
            math.min(maxTrump[play.seat]!, _power(best.card, mode));
      }
    }
  }

  var leader = nextSeat(round.dealer);
  for (var t = 0; t + 4 <= round.played.length; t += 4) {
    var seat = leader;
    final trick = <Play>[];
    for (final card in round.played.sublist(t, t + 4)) {
      trick.add(Play(seat: seat, card: card));
      seat = nextSeat(seat);
    }
    read(trick);
    leader = winningPlay(trick, mode).seat;
  }
  read(round.trick);

  return {
    for (final s in Seat.values)
      s: (CoincheCard c) =>
          suits[s]!.contains(c.suit) ||
          (c.suit == mode && _power(c, mode) > maxTrump[s]!),
  };
}

/// Une répartition possible des cartes que [seat] ne voit pas.
/// [favored] a plus de chances d'avoir les gros atouts de [trump] (il a annoncé).
Map<Seat, List<CoincheCard>> sampleHands(
  RoundState round,
  Seat seat,
  math.Random random, {
  Suit? trump,
  Seat? favored,
}) {
  final own = round.hands[seat]!;
  final seen = <CoincheCard>{
    ...own,
    ...round.played,
    for (final p in round.trick) p.card,
  };
  final unseen = [
    for (final suit in _suits)
      for (final rank in _ranks)
        CoincheCard(suit: suit, rank: rank, id: '${suit.name}-${rank.label}'),
  ]..removeWhere(seen.contains);
  final excluded = round.contract == null ? null : _exclusions(round);
  final others = [
    for (final s in Seat.values)
      if (s != seat) s,
  ];
  bool may(Seat s, CoincheCard c) => !(excluded?[s]!(c) ?? false);

  for (var attempt = 0; attempt < 30; attempt++) {
    final hands = {for (final s in others) s: <CoincheCard>[]};
    final room = {for (final s in others) s: round.hands[s]!.length};
    final cards = [...unseen]..shuffle(random);
    // Les cartes les plus contraintes d'abord.
    final order = sortedStable(
      cards,
      (a, b) =>
          others.where((s) => may(s, a)).length -
          others.where((s) => may(s, b)).length,
    );
    var ok = true;
    for (final card in order) {
      final weights = <Seat, double>{};
      for (final s in others) {
        if (room[s]! == 0 || !may(s, card)) continue;
        final big = card.suit == trump && _trumpValue(card.rank) >= 10;
        weights[s] = room[s]! * (big && s == favored ? 3.0 : 1.0);
      }
      if (weights.isEmpty) {
        ok = false;
        break;
      }
      var draw =
          random.nextDouble() * weights.values.fold(0.0, (a, b) => a + b);
      var chosen = weights.keys.first;
      for (final e in weights.entries) {
        chosen = e.key;
        draw -= e.value;
        if (draw <= 0) break;
      }
      hands[chosen]!.add(card);
      room[chosen] = room[chosen]! - 1;
    }
    if (ok) return {...hands, seat: own};
  }
  // Contraintes impossibles à satisfaire : répartition libre.
  final cards = [...unseen]..shuffle(random);
  var from = 0;
  return {
    for (final s in others)
      s: cards.sublist(from, from += round.hands[s]!.length),
    seat: own,
  };
}

/// Termine la donne avec le jeu simple pour les quatre sièges.
RoundState _rollout(RoundState round) {
  var current = round;
  while (current.phase == CoinchePhase.playing) {
    if (current.trick.length == 4) {
      current = collectTrick(current);
      continue;
    }
    final seat = current.turn!;
    final next = playCard(current, seat, _heuristicCard(current, seat));
    if (identical(next, current)) break;
    current = next;
  }
  return current;
}

/// Vrai si la donne est complète (32 cartes connues ou cachées) : simulation possible.
bool _completeDeal(RoundState round) =>
    round.hands.values.fold<int>(0, (n, h) => n + h.length) +
        round.played.length +
        round.trick.length ==
    32;

/// Carte au meilleur écart de points moyen. [fallback] (jeu simple) est gardée
/// tant qu'aucune autre ne fait nettement mieux.
String _mcCard(RoundState round, Seat seat, String fallback) {
  final moves = legalCards(round, seat);
  if (moves.length == 1) return moves.first.id;
  final random = _mcRandom(round, seat);
  final team = teamOf(seat);
  final total = {for (final c in moves) c.id: 0};
  for (var i = 0; i < coincheMcSamples; i++) {
    final world = round.copyWith(
      hands: sampleHands(
        round,
        seat,
        random,
        trump: round.contract!.mode,
        favored: round.contract!.seat,
      ),
    );
    for (final card in moves) {
      final result = scoreRound(_rollout(playCard(world, seat, card.id)));
      if (result == null) continue;
      total[card.id] = total[card.id]! +
          result.awarded[team]! -
          result.awarded[_otherTeam(team)]!;
    }
  }
  var best = fallback;
  for (final e in total.entries) {
    if (e.value > total[best]! + coincheMcSamples) best = e.key;
  }
  return best;
}

/// Points du preneur (arrondis, belote comprise) sur des donnes simulées où
/// [bidder] prend à [mode]. Capot : 1000.
List<int> _simulateContract(
  RoundState round,
  Seat viewer,
  Seat bidder,
  Suit mode,
) {
  final random = _mcRandom(round, viewer);
  final points = <int>[];
  for (var i = 0; i < coincheMcBidSamples; i++) {
    final hands = sampleHands(
      round.copyWith(contract: null),
      viewer,
      random,
      trump: mode,
      favored: bidder == viewer ? null : bidder,
    );
    final world = _startPlay(
      round.copyWith(
        hands: hands,
        contract: Contract(
          seat: bidder,
          value: minBid,
          mode: mode,
          multiplier: 1,
        ),
      ),
    );
    final result = scoreRound(_rollout(world))!;
    points.add(result.capot ? 1000 : result.points[teamOf(bidder)]!);
  }
  return points;
}

/// Gain moyen attendu (écart de points) d'une annonce [value] d'après les simulations.
double _expectedScore(List<int> points, int value) {
  var total = 0;
  for (final p in points) {
    if (value == capotBid) {
      total += p == 1000 ? capotBid : -capotFailPoints;
    } else if (p >= value) {
      final cards = math.min(p, capotPoints);
      total += cards + value - math.max(0, roundedCardPoints - cards);
    } else {
      total -= roundedCardPoints + value;
    }
  }
  return total / points.length;
}

/// Gain moyen minimal pour prendre la main.
const _mcBidMargin = 40;

/// Enchère du bot difficile : la couleur et la valeur au meilleur gain attendu.
BidAction _mcBid(RoundState round, Seat seat) {
  final hand = round.hands[seat]!;
  final contract = round.contract;
  final partnerSuit = contract != null && teamOf(contract.seat) == teamOf(seat)
      ? contract.mode
      : null;
  BidAction best = const PassBid();
  var bestScore = _mcBidMargin.toDouble();
  for (final suit in _suits) {
    // Soutien du partenaire dans sa couleur, sinon au moins trois atouts.
    if (partnerSuit != null) {
      if (suit != partnerSuit) continue;
    } else if (hand.where((c) => c.suit == suit).length < 3) {
      continue;
    }
    final bidder = partnerSuit != null ? contract!.seat : seat;
    final points = _simulateContract(round, seat, bidder, suit);
    // Relancer le partenaire doit rapporter nettement plus que le laisser.
    if (partnerSuit != null) {
      bestScore = _expectedScore(points, contract!.value) + _mcBidMargin / 2;
    }
    for (var v = minBidValue(round); v <= maxBeloteBid; v += 10) {
      if (!canBid(round, seat, v, suit)) continue;
      final score = _expectedScore(points, v);
      if (score > bestScore) {
        bestScore = score;
        best = ValueBid(v, suit);
      }
    }
    if (canBid(round, seat, capotBid, suit) &&
        _expectedScore(points, capotBid) > bestScore) {
      bestScore = _expectedScore(points, capotBid);
      best = ValueBid(capotBid, suit);
    }
  }
  return best;
}

/// Contre si le contrat adverse chute le plus souvent, surcontre s'il passe presque toujours.
BidAction _mcCounter(RoundState round, Seat seat) {
  final contract = round.contract!;
  final defending = teamOf(contract.seat) != teamOf(seat);
  if (contract.multiplier != (defending ? 1 : 2)) return const PassBid();
  final points = _simulateContract(round, seat, contract.seat, contract.mode);
  final made = points
          .where(
            (p) => contract.value == capotBid ? p == 1000 : p >= contract.value,
          )
          .length /
      points.length;
  if (defending) return made <= 0.3 ? const ContreBid() : const PassBid();
  return made >= 0.85 ? const SurcoincheBid() : const PassBid();
}
