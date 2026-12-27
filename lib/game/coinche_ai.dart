part of 'coinche.dart';

// IA Coinche : enchères, annonces et choix des cartes (partie de la bibliothèque coinche.dart, #1489).

// ---------------------------------------------------------------------------
// IA (même logique que le source ; seul le jeu de carte change avec la difficulté)
// ---------------------------------------------------------------------------

/// Niveau de l'IA Coinche (même valeurs que Difficulty côté interface).

/// Profil de jeu d'un bot (#1459). Décale les seuils d'enchère et de contre.
/// prudent : annonce et contre moins ; risque : annonce et contre plus ; bluffeur : comme équilibré
/// pour l'instant (le bluff est traité à part, #1460).
enum CoincheProfile { prudent, equilibre, risque, bluffeur }

/// Bluff du bluffeur (#1460) : marge sous le seuil et probabilité par main.
const coincheBluffMargin = 12;
const coincheBluffChance = 0.15;

/// Décalage du seuil d'enchère selon le profil (points de force).
int _bidThresholdShift(CoincheProfile profile) => switch (profile) {
      CoincheProfile.prudent => 6,
      CoincheProfile.risque => -4,
      _ => 0,
    };

/// Décalage du plafond de points de contre selon le profil.
int _counterPointsShift(CoincheProfile profile) => switch (profile) {
      CoincheProfile.prudent => -6,
      CoincheProfile.risque => 6,
      _ => 0,
    };

/// Valeur hors atout d'une main pour enchérir (#1642) : as, dix et honneurs des autres couleurs
/// que [trumpSuit], comptés au quart (on ne maîtrise pas ces cartes sans les atouts).
/// Les seuils d'enchère restent inchangés ; seule la force estimée augmente.
int sideBidValue(List<CoincheCard> hand, Suit trumpSuit) {
  var total = 0;
  for (final c in hand) {
    if (c.suit == trumpSuit) continue;
    total += _plainValue(c.rank);
  }
  return total ~/ 4;
}

/// Enchères. Facile : seuil de force relevé (annonce plus rarement). Moyen et difficile : même règle.
BidAction chooseBid(
  RoundState round,
  Seat seat, [
  AiLevel level = AiLevel.moyen,
  CoincheProfile profile = CoincheProfile.equilibre,
  RandomDouble? random,
]) {
  final contract = round.contract;
  if (contract != null &&
      (contract.multiplier != 1 || teamOf(contract.seat) == teamOf(seat))) {
    return const PassBid();
  }

  final hand = round.hands[seat]!;
  // Difficile : avec une main complète, on simule.
  if (level == AiLevel.difficile && hand.length == handSize) {
    return _mcBid(round, seat);
  }
  Suit? bestSuit;
  var bestStrength = 0;
  for (final suit in _suits) {
    final trumpPoints = hand
        .where((c) => c.suit == suit)
        .fold<int>(0, (sum, c) => sum + _trumpValue(c.rank));
    final strength = trumpPoints + sideBidValue(hand, suit);
    if (strength > bestStrength) {
      bestStrength = strength;
      bestSuit = suit;
    }
  }
  final baseThreshold = switch (level) {
    AiLevel.facile => bidThreshold + 10,
    AiLevel.difficile => difficileBidThreshold,
    AiLevel.moyen => bidThreshold,
  };
  final threshold = baseThreshold + _bidThresholdShift(profile);
  // Bluff (#1460) : le bluffeur ouvre parfois au minimum avec une main un peu faible.
  if (profile == CoincheProfile.bluffeur &&
      contract == null &&
      bestSuit != null &&
      bestStrength < threshold &&
      bestStrength >= threshold - coincheBluffMargin) {
    final draw = random ?? defaultRandomDouble;
    if (draw() < coincheBluffChance) {
      return ValueBid(minBidValue(round), bestSuit);
    }
  }
  if (bestSuit == null || bestStrength < threshold) return const PassBid();
  // Difficile : annonce seulement avec au moins trois atouts (maîtrise), pour ne pas surenchérir à tort.
  if (level == AiLevel.difficile &&
      hand.where((c) => c.suit == bestSuit).length < 3) {
    return const PassBid();
  }

  // La valeur vient de la force de la main : on ne surenchérit jamais au-delà
  // de ce que la main justifie (sinon boucle jusqu'à 160 sans les moyens).
  final minValue = minBidValue(round);
  final strengthValue = math.min(
    maxBid,
    minBid + ((bestStrength - threshold) / 8).floor() * 10,
  );
  if (strengthValue < minValue || strengthValue > maxBid) {
    return const PassBid();
  }
  return ValueBid(strengthValue, bestSuit);
}

/// Valeur de l'annonce la plus forte d'une main (#1456) : carrés (valets 200, neuf 150,
/// autres 100) puis suite de même couleur (3 : 20, 4 : 50, 5 : 100, 6 et plus : 150).
int annonceValue(List<CoincheCard> hand) {
  var best = 0;
  for (final rank in CoincheRank.values) {
    if (hand.where((c) => c.rank == rank).length != 4) continue;
    final value = switch (rank) {
      CoincheRank.valet => 200,
      CoincheRank.nine => 150,
      _ => 100,
    };
    best = math.max(best, value);
  }
  for (final suit in _suits) {
    final ranks = {
      for (final c in hand)
        if (c.suit == suit) c.rank
    };
    var run = 0;
    var longest = 0;
    int? previous;
    for (var i = 0; i < sequenceOrder.length; i++) {
      if (!ranks.contains(sequenceOrder[i])) continue;
      run = previous != null && i == previous + 1 ? run + 1 : 1;
      previous = i;
      longest = math.max(longest, run);
    }
    final value = switch (longest) {
      >= 6 => 150,
      5 => 100,
      4 => 50,
      3 => 20,
      _ => 0,
    };
    best = math.max(best, value);
  }
  return best;
}

/// Le siège peut-il annoncer maintenant (#1473) : son tour, premier pli, pas encore annoncé,
/// et une annonce possible dans sa main.
bool canDeclareAnnonce(RoundState round, Seat seat) {
  if (round.phase != CoinchePhase.playing || round.tricksPlayed != 0) {
    return false;
  }
  if (round.turn != seat || round.annonced.contains(seat)) return false;
  return annonceValue(round.hands[seat] ?? const <CoincheCard>[]) > 0;
}

/// Annonce du siège (#1456) : ajoute la valeur de sa meilleure annonce à son équipe.
/// Une seule fois par siège, et seulement pendant le premier pli.
RoundState declareAnnonce(RoundState round, Seat seat) {
  if (round.phase != CoinchePhase.playing || round.tricksPlayed != 0) {
    return round;
  }
  if (round.annonced.contains(seat)) return round;
  final team = teamOf(seat);
  final value = annonceValue(round.hands[seat] ?? const <CoincheCard>[]);
  return round.copyWith(
    annonced: {...round.annonced, seat},
    annonces: {...round.annonces, team: round.annonces[team]! + value},
  );
}

/// Contre et surcoinche des bots (#1455).
/// Contre : contrat d'au moins [coincheMinValue] et main de l'adversaire pauvre en points.
/// Surcoinche : notre équipe est coinchée et la main a assez d'atouts pour tenir.
const coincheMinValue = 100;

BidAction chooseCounterBid(
  RoundState round,
  Seat seat, [
  AiLevel level = AiLevel.moyen,
  CoincheProfile profile = CoincheProfile.equilibre,
]) {
  final contract = round.contract;
  if (contract == null || round.phase != CoinchePhase.bidding) {
    return const PassBid();
  }
  if (level == AiLevel.difficile &&
      round.hands[seat]?.length == handSize &&
      contract.value >= minBid) {
    return _mcCounter(round, seat);
  }
  final hand = round.hands[seat] ?? const <CoincheCard>[];
  final mode = contract.mode;

  if (teamOf(contract.seat) == teamOf(seat)) {
    if (contract.multiplier != 2) return const PassBid();
    final trumpStrength = hand
        .where((c) => c.suit == mode)
        .fold<int>(0, (sum, c) => sum + _trumpValue(c.rank));
    final needed = switch (level) {
      AiLevel.facile => 40,
      AiLevel.moyen => 40,
      AiLevel.difficile => 48,
    };
    return trumpStrength >= needed ? const SurcoincheBid() : const PassBid();
  }

  if (contract.multiplier != 1 || contract.value < coincheMinValue) {
    return const PassBid();
  }
  final handPoints = hand.fold<int>(0, (sum, c) => sum + cardPoints(c, mode));
  final baseMax = switch (level) {
    AiLevel.facile => 30,
    AiLevel.moyen => 30,
    AiLevel.difficile => 24,
  };
  final maxPoints = baseMax + _counterPointsShift(profile);
  return handPoints <= maxPoints ? const ContreBid() : const PassBid();
}

/// Atouts non encore joués et hors de la main de [seat] (#440, compte des atouts tombés).
/// Les cartes du pli en cours sont considérées comme jouées.
List<CoincheCard> unseenTrumps(RoundState round, Seat seat, Suit mode) {
  final seen = <(Suit, CoincheRank)>{
    for (final c in round.played) (c.suit, c.rank),
    for (final p in round.trick) (p.card.suit, p.card.rank),
    for (final c in round.hands[seat] ?? const <CoincheCard>[])
      (c.suit, c.rank),
  };
  return [
    for (final rank in trumpOrder)
      if (!seen.contains((mode, rank)))
        CoincheCard(suit: mode, rank: rank, id: '${mode.name}-${rank.label}'),
  ];
}

/// Atout maître de [seat] (#440) : carte d'atout de la main qu'aucun atout plus fort
/// ne peut battre (tous les atouts supérieurs sont tombés ou dans la main).
CoincheCard? masterTrump(RoundState round, Seat seat, Suit mode) {
  final hand = round.hands[seat] ?? const <CoincheCard>[];
  final unseen = unseenTrumps(round, seat, mode);
  CoincheCard? best;
  for (final card in hand) {
    if (!isTrump(card, mode)) continue;
    final power = _power(card, mode);
    final higherUnseen = unseen.any((c) => _power(c, mode) > power);
    if (higherUnseen) continue;
    if (best == null || power > _power(best, mode)) best = card;
  }
  return best;
}

/// Réponse à l'appel du partenaire (#1472). Le bot a remporté le dernier pli ; son partenaire
/// n'a pas fourni la couleur demandée (défausse = appel direct), on rejoue cette couleur.
CoincheCard? _answerCallLead(
  RoundState round,
  Seat seat,
  List<CoincheCard> moves,
  Suit mode,
) {
  if (round.lastWinner != seat || round.lastTrick.length != 4) return null;
  final partner = round.lastTrick.where(
    (p) => p.seat != seat && teamOf(p.seat) == teamOf(seat),
  );
  if (partner.isEmpty) return null;
  final ledSuit = round.lastTrick.first.card.suit;
  final call = partner.first.card.suit;
  if (call == ledSuit || call == mode) return null;
  final cards = moves.where((c) => c.suit == call).toList();
  if (cards.isEmpty) return null;
  var best = cards.first;
  for (final c in cards) {
    if (cardPoints(c, mode) > cardPoints(best, mode)) best = c;
  }
  return best;
}

/// Impasse (#1458) : roi d'une couleur dont l'as n'est ni joué ni en main.
CoincheCard? _impasseLead(
  RoundState round,
  Seat seat,
  List<CoincheCard> moves,
  Suit mode,
) {
  final hand = round.hands[seat] ?? const <CoincheCard>[];
  final seen = <(Suit, CoincheRank)>{
    for (final c in round.played) (c.suit, c.rank),
    for (final p in round.trick) (p.card.suit, p.card.rank),
  };
  for (final card in moves) {
    if (isTrump(card, mode) || card.rank != CoincheRank.roi) continue;
    final aceGone = seen.contains((card.suit, CoincheRank.ace));
    final aceInHand = hand.any(
      (c) => c.suit == card.suit && c.rank == CoincheRank.ace,
    );
    if (!aceGone && !aceInHand) return card;
  }
  return null;
}

/// Entame d'une carte seule (#1458) : pour pouvoir couper ensuite, si on a au moins un atout.
CoincheCard? _singletonLead(
  RoundState round,
  Seat seat,
  List<CoincheCard> moves,
  Suit mode,
) {
  final hand = round.hands[seat] ?? const <CoincheCard>[];
  if (!hand.any((c) => isTrump(c, mode))) return null;
  CoincheCard? best;
  for (final card in moves) {
    if (isTrump(card, mode)) continue;
    if (hand.where((c) => c.suit == card.suit).length != 1) continue;
    if (best == null || cardPoints(card, mode) < cardPoints(best, mode)) {
      best = card;
    }
  }
  return best;
}

/// Probabilité, pour le niveau facile, de jouer une carte au hasard au lieu de l'heuristique (#282).
const double coincheEasyNoise = 0.35;

/// Renvoie l'id de la carte choisie. `randomPlay` = bruit du facile (voir coincheEasyNoise).
/// Difficile : quand le partenaire tient le pli, il lui donne la carte la plus chère (points).
String chooseCard(
  RoundState round,
  Seat seat, [
  bool randomPlay = false,
  RandomDouble? random,
  AiLevel level = AiLevel.moyen,
]) {
  final moves = legalCards(round, seat);
  final contract = round.contract;
  final draw = random ?? defaultRandomDouble;
  if (contract == null) {
    return moves[(draw() * moves.length).floor()].id;
  }
  // Facile (#282) : avec probabilité coincheEasyNoise, carte légale au hasard ; sinon l'heuristique simple.
  if (randomPlay && draw() < coincheEasyNoise) {
    return moves[(draw() * moves.length).floor()].id;
  }

  final simple = _heuristicCard(round, seat, level);
  if (level == AiLevel.difficile && _completeDeal(round)) {
    return _mcCard(round, seat, simple);
  }
  return simple;
}

/// Jeu simple : règles de bon sens, sans simulation.
String _heuristicCard(
  RoundState round,
  Seat seat, [
  AiLevel level = AiLevel.moyen,
]) {
  final moves = legalCards(round, seat);
  final mode = round.contract!.mode;
  int compare(CoincheCard a, CoincheCard b) {
    final byPoints = cardPoints(a, mode) - cardPoints(b, mode);
    return byPoints != 0 ? byPoints : _power(a, mode) - _power(b, mode);
  }

  CoincheCard cheapest(List<CoincheCard> cards) =>
      sortedStable(cards, compare).first;
  CoincheCard priciest(List<CoincheCard> cards) =>
      sortedStable(cards, compare).last;

  if (round.trick.isEmpty) {
    // Difficile (#440) : atout maître en main, avec des atouts encore dehors : on joue le maître
    // pour les faire tomber et prendre le pli.
    if (level == AiLevel.difficile &&
        unseenTrumps(round, seat, mode).isNotEmpty) {
      final master = masterTrump(round, seat, mode);
      if (master != null && moves.any((c) => c.id == master.id)) {
        return master.id;
      }
    }
    if (level == AiLevel.difficile) {
      final answer = _answerCallLead(round, seat, moves, mode);
      if (answer != null) return answer.id;
      final impasse = _impasseLead(round, seat, moves, mode);
      if (impasse != null) return impasse.id;
      final single = _singletonLead(round, seat, moves, mode);
      if (single != null) return single.id;
    }
    final plain = moves.where((c) => !isTrump(c, mode)).toList();
    if (plain.isNotEmpty) {
      final top = priciest(plain);
      if (cardPoints(top, mode) >= 10) return top.id;
    }
    return cheapest(moves).id;
  }

  final winner = winningPlay(round.trick, mode);
  // Difficile : dernier pli (dix de der, 10 points) : prendre avec la carte la plus chère qui gagne.
  if (level == AiLevel.difficile &&
      round.tricksPlayed == 7 &&
      teamOf(winner.seat) != teamOf(seat)) {
    final ledSuit = round.trick.first.card.suit;
    final winning =
        moves.where((c) => beats(c, winner.card, ledSuit, mode)).toList();
    if (winning.isNotEmpty) return priciest(winning).id;
  }
  if (teamOf(winner.seat) == teamOf(seat)) {
    // Appel direct (#1457) : sans la couleur demandée, le partenaire tient le pli.
    // On défausse la carte la plus chère hors atout pour lui indiquer cette couleur.
    final canFollow = moves.any((c) => c.suit == round.trick.first.card.suit);
    if (!canFollow) {
      final plain = moves.where((c) => !isTrump(c, mode)).toList();
      if (plain.isNotEmpty) {
        final call = priciest(plain);
        if (cardPoints(call, mode) >= 10) return call.id;
      }
    }
    if (level == AiLevel.difficile) {
      final gift = priciest(moves);
      if (cardPoints(gift, mode) >= 10) return gift.id;
    }
    return cheapest(moves).id;
  }

  final ledSuit = round.trick.first.card.suit;
  final winners =
      moves.where((c) => beats(c, winner.card, ledSuit, mode)).toList();
  return (winners.isNotEmpty ? cheapest(winners) : cheapest(moves)).id;
}
