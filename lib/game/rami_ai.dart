part of 'rami.dart';

// Choix des coups de l'IA Rami (partie de la bibliothèque rami.dart, #1489).

// ---------------------------------------------------------------------------
// IA
// ---------------------------------------------------------------------------

RamiCard? _firstWhereOrNull(
  Iterable<RamiCard> cards,
  bool Function(RamiCard) test,
) {
  for (final card in cards) {
    if (test(card)) return card;
  }
  return null;
}

/// Recherche gloutonne de brelans et carrés.
List<List<RamiCard>> _setCandidates(List<RamiCard> hand) {
  final jokers = hand.where((c) => c.isJoker).toList();
  final candidates = <List<RamiCard>>[];
  for (var rank = 1; rank <= 13; rank++) {
    final ofRank = <RamiCard>[
      for (final suit in Suit.values)
        if (_firstWhereOrNull(
          hand,
          (item) => item.suit == suit && item.rank == rank,
        )
            case final card?)
          card,
    ];
    if (ofRank.length >= 3) candidates.add(ofRank);
    if (ofRank.length >= 2 && ofRank.length < 4 && jokers.isNotEmpty) {
      candidates.add([...ofRank, jokers.first]);
    }
  }
  return candidates;
}

/// Recherche de suites dans chaque couleur, avec jokers pour les trous.
List<List<RamiCard>> _runCandidates(List<RamiCard> hand) {
  final jokers = hand.where((c) => c.isJoker).toList();
  final candidates = <List<RamiCard>>[];
  for (final suit in Suit.values) {
    RamiCard? cardAt(int pos) => _firstWhereOrNull(
          hand,
          (card) =>
              card.suit == suit && card.rank == (pos == _aceHigh ? 1 : pos),
        );
    for (var low = 1; low <= _aceHigh; low++) {
      for (var len = 3; len <= 13 && low + len - 1 <= _aceHigh; len++) {
        final parts = <RamiCard>[];
        var missing = 0;
        for (var pos = low; pos < low + len; pos++) {
          final card = cardAt(pos);
          if (card != null) {
            parts.add(card);
          } else {
            missing++;
          }
        }
        if (parts.length < 2 || missing > jokers.length) continue;
        final candidate = [...parts, ...jokers.take(missing)];
        if (isValidMeld(candidate)) candidates.add(candidate);
      }
    }
  }
  return candidates;
}

/// Plan jouable : une pose ne peut pas vider la main (#496). Si le plan couvre toute la main,
/// on retire sa dernière combinaison pour garder une carte à défausser.
List<List<RamiCard>> _usablePlan(
  List<RamiCard> hand, [
  String? firstId,
  bool saveJokers = false,
]) {
  final plan = _planMelds(hand, firstId, saveJokers);
  final covered = plan.fold<int>(0, (sum, cards) => sum + cards.length);
  if (plan.isEmpty || covered < hand.length) return plan;
  return plan.sublist(0, plan.length - 1);
}

List<List<RamiCard>> _planMelds(
  List<RamiCard> hand, [
  String? firstId,
  bool saveJokers = false,
]) {
  final sorted = sortedStable(
    [
      for (final cards in [..._setCandidates(hand), ..._runCandidates(hand)])
        if (!saveJokers || !_redundantJoker(cards)) cards,
    ],
    // À points égaux, la combinaison avec le moins de jokers passe en premier (#1533).
    (a, b) => pointsOf(b) - pointsOf(a) != 0
        ? pointsOf(b) - pointsOf(a)
        : _jokerCount(a) - _jokerCount(b) != 0
            ? _jokerCount(a) - _jokerCount(b)
            : b.length - a.length,
  );
  // La carte prise à la défausse est placée en premier si elle doit être posée.
  bool carries(List<RamiCard> cards) =>
      firstId != null && cards.any((card) => card.id == firstId);
  final candidates = [
    ...sorted.where(carries),
    ...sorted.where((cards) => !carries(cards)),
  ];
  final used = <String>{};
  final plan = <List<RamiCard>>[];
  for (final cards in candidates) {
    if (cards.any((card) => used.contains(card.id))) continue;
    for (final card in cards) {
      used.add(card.id);
    }
    plan.add(cards);
  }
  return plan;
}

int _jokerCount(List<RamiCard> cards) => cards.where((c) => c.isJoker).length;

/// Vrai si la combinaison reste valide sans son joker : il n'y sert à rien.
bool _redundantJoker(List<RamiCard> cards) =>
    _jokerCount(cards) > 0 &&
    isValidMeld([
      for (final card in cards)
        if (!card.isJoker) card,
    ]);

/// Difficile (#2290): un adversaire avec ce nombre de cartes ou moins menace de finir.
const int ramiJokerDangerHand = 3;

/// Vrai si l'IA garde ses jokers : en difficile, hors fin de manche et hors menace adverse,
/// où un joker resté en main coûte 20 points.
bool _savesJokers(RamiState state, int seat, AiLevel level) {
  if (level != AiLevel.difficile || state.hands[seat].length <= 2) return false;
  for (var i = 0; i < state.hands.length; i++) {
    final size = state.hands[i].length;
    if (i != seat && size > 0 && size <= ramiJokerDangerHand) return false;
  }
  return true;
}

/// Plan de pose selon le niveau. Le difficile ne complète pas avec un joker une combinaison
/// déjà valide, sauf si l'ouverture n'est pas possible sans lui.
List<List<RamiCard>> _aiPlan(
  RamiState state,
  AiLevel level,
  List<RamiCard> hand, [
  String? firstId,
]) {
  final full = _usablePlan(hand, firstId);
  if (!_savesJokers(state, state.turn, level)) return full;
  final frugal = _usablePlan(hand, firstId, true);
  bool carries(List<List<RamiCard>> plan) =>
      plan.any((cards) => cards.any((card) => card.id == firstId));
  // La carte prise à la défausse doit rester posable.
  if (carries(full) && !carries(frugal)) return full;
  if (state.opened[state.turn]) return frugal;
  final total = frugal.fold<int>(0, (sum, cards) => sum + pointsOf(cards));
  return total >= _aiOpenMin(state, level) ? frugal : full;
}

int _planValue(List<RamiCard> cards) =>
    _planMelds(cards).fold<int>(0, (sum, meld) => sum + pointsOf(meld));

/// Vrai si [card] se pose sur une combinaison du tapis (#1594).
bool _fitsTable(RamiCard card, List<Meld> table) =>
    table.any((meld) => isValidMeld([...meld.cards, card]));

/// Vrai si la main contient une autre copie identique de [card] (même couleur et valeur) (#1594).
bool _hasDouble(RamiCard card, List<RamiCard> hand) => hand.any(
      (other) =>
          other.id != card.id &&
          !other.isJoker &&
          other.suit == card.suit &&
          other.rank == card.rank,
    );

/// Première combinaison de la table portant cet id (celle que layOff cible).
Meld? _firstWithId(List<Meld> table, String id) {
  for (final meld in table) {
    if (meld.id == id) return meld;
  }
  return null;
}

/// Id unique pour une nouvelle combinaison : première carte pas encore utilisée comme id (#450).
/// Un joker repris peut garder un id déjà utilisé sur la table : on ne le réutilise pas.
String _newMeldId(List<Meld> table, List<RamiCard> cards) {
  final used = {for (final meld in table) meld.id};
  for (final card in cards) {
    if (!used.contains(card.id)) return card.id;
  }
  var n = table.length;
  while (used.contains('meld-$n')) {
    n++;
  }
  return 'meld-$n';
}

({String cardId, String meldId})? _findLayOff(
  RamiState state,
  int seat,
  String? onlyCardId, {
  bool saveJokers = false,
}) {
  // Les combinaisons avec un joker passent en premier : reprendre le joker est prioritaire (#1594).
  for (final withJoker in const [true, false]) {
    for (final card in state.hands[seat]) {
      if (onlyCardId != null && card.id != onlyCardId) continue;
      // Un joker pris à la défausse doit être posé ce tour.
      if (saveJokers && card.isJoker && card.id != state.takenId) continue;
      for (final meld in state.table) {
        if (meld.cards.any((item) => item.isJoker) != withJoker) continue;
        // Même test que layOff (arrangeMeld), et seulement sur la combinaison que layOff retrouve par son id (#450).
        if (!identical(_firstWithId(state.table, meld.id), meld)) continue;
        final cards = arrangeMeld(extendMeld(meld.cards, card));
        final extendsKeepingJokers =
            isValidMeld(cards) && jokerKeepsPlace(meld.cards, cards);
        // Une carte qui reprend le joker à sa place est un coup valable (cas A1 : 9 sur 7-J-J-10).
        final takesJoker = !identical(
          takeJoker(state, card.id, meld.id),
          state,
        );
        if (extendsKeepingJokers || takesJoker)
          return (cardId: card.id, meldId: meld.id);
      }
    }
  }
  return null;
}

int _keepValue(RamiCard card, List<RamiCard> hand) {
  if (card.isJoker) return 100;
  var total = 0;
  for (final other in hand) {
    if (other.id == card.id || other.isJoker) continue;
    if (other.rank == card.rank) {
      total += 3;
    } else if (other.suit == card.suit) {
      final gap = (other.rank - card.rank).abs();
      if (gap == 1) total += 2;
      if (gap == 2) total += 1;
    }
  }
  return total;
}

/// Défausses classées de la meilleure à la moins bonne (score croissant, ordre stable).
List<String> _rankDiscards(RamiState state, int seat, AiLevel level) {
  final hand = state.hands[seat];
  final pool = hand.where((card) => card.id != state.takenId).toList();
  final candidates = pool.isNotEmpty ? pool : hand;
  // Le joker ne se défausse jamais tant qu'une autre carte peut partir (#1356).
  final nonJokers = candidates.where((card) => !card.isJoker).toList();
  final base = nonJokers.isNotEmpty ? nonJokers : candidates;
  // Une carte posable sur le tapis reste en main, sauf si l'IA en a un double (#1594, tous niveaux).
  final kept = [
    for (final card in base)
      if (!_fitsTable(card, state.table) || _hasDouble(card, hand)) card,
  ];
  final options = kept.isNotEmpty ? kept : base;

  double score(RamiCard card) {
    // Facile : évaluation simple, sans défausse ni notion de cartes utiles à la table (#281).
    if (level == AiLevel.facile) return _keepValue(card, hand).toDouble();
    // Difficile : évite de jeter une carte que les autres peuvent poser sur la table.
    final useful = level == AiLevel.difficile &&
        state.table.any((meld) => isValidMeld([...meld.cards, card]));
    // Difficile : une carte qui se combine avec la défausse (que le joueur a pu laisser passer) est gardée.
    final pile =
        level == AiLevel.difficile ? _keepValue(card, state.discard) : 0;
    return _keepValue(card, hand) * 2 +
        pile -
        cardValue(card) * 0.5 +
        (useful ? 4 : 0);
  }

  final scores = [for (final card in options) score(card)];
  // Tri stable : à score égal, l'ordre de la main est conservé.
  final order = List<int>.generate(options.length, (i) => i)
    ..sort((a, b) {
      final byScore = scores[a].compareTo(scores[b]);
      return byScore != 0 ? byScore : a.compareTo(b);
    });
  return [for (final i in order) options[i].id];
}

String _chooseDiscard(RamiState state, int seat, AiLevel level) {
  return _rankDiscards(state, seat, level).first;
}

/// Seuil d'ouverture de l'IA : le facile ouvre plus tard que la règle (#281).
int _aiOpenMin(RamiState state, AiLevel level) =>
    minOpening(state) + (level == AiLevel.facile ? 15 : 0);

/// L'IA ne prend la carte de la défausse que si elle peut la poser ce tour, au seuil de son niveau.
/// Sinon elle resterait en main sans pouvoir être défaussée (blocage).
bool _aiCanUseTop(RamiState state, RamiCard top, AiLevel level) {
  if (state.opened[state.turn]) return true;
  final hand = state.hands[state.turn];
  final plan = _aiPlan(state, level, [...hand, top], top.id);
  final total = plan.fold<int>(0, (sum, cards) => sum + pointsOf(cards));
  return total >= _aiOpenMin(state, level);
}

/// Difficile (#304) : nombre de défausses candidates évaluées par simulation, et de parties simulées.
const int ramiMcCandidates = 3;
const int ramiMcRollouts = 4;
const int ramiMcHorizon = 60;

/// Simulation courte de la suite de la manche (coups moyens), puis valeur pour [seat] : plus bas = mieux.
double _rolloutValue(RamiState start, int seat, int seed) {
  var s = start;
  var x = seed;
  RandomDouble rnd = () {
    x = (x * 1103515245 + 12345) & 0x7fffffff;
    return x / 0x80000000;
  };
  for (var i = 0; i < ramiMcHorizon && s.phase != RamiPhase.end; i++) {
    final next = aiStep(s, AiLevel.moyen, rnd);
    if (identical(next, s)) break;
    s = next;
  }
  final points = handPointsOf(s.hands[seat]).toDouble();
  if (s.phase == RamiPhase.end) {
    return s.roundResult?.winner == seat ? -50 : points;
  }
  return points + (s.opened[seat] ? 0 : 30);
}

/// Défausse du difficile : parmi les meilleures candidates, celle qui laisse la meilleure moyenne de simulations.
String _mcDiscard(RamiState state, int seat) {
  final ranked = _rankDiscards(state, seat, AiLevel.difficile);
  final candidates = ranked.take(ramiMcCandidates);
  var best = candidates.first;
  var bestValue = double.infinity;
  var seedBase = state.round * 131 + seat * 17 + state.discard.length;
  for (final id in candidates) {
    final after = discardCard(state, id);
    if (identical(after, state)) continue;
    var total = 0.0;
    for (var k = 0; k < ramiMcRollouts; k++) {
      total += _rolloutValue(after, seat, seedBase + k * 7919 + 1);
    }
    if (total < bestValue) {
      bestValue = total;
      best = id;
    }
    seedBase += 1;
  }
  return best;
}

/// Défausse de l'IA. Ne doit jamais rester bloquée : si la carte choisie est refusée,
/// on remet d'abord la carte prise, puis on tente une autre carte légale.
List<RamiAction> _aiDiscard(RamiState state, int seat, AiLevel level) {
  final pick = level == AiLevel.difficile
      ? _mcDiscard(state, seat)
      : _chooseDiscard(state, seat, level);
  if (!identical(discardCard(state, pick), state)) return [RamiDiscard(pick)];
  if (state.takenId != null && !identical(returnTaken(state), state)) {
    return const [RamiReturnTaken()];
  }
  for (final card in state.hands[seat]) {
    if (!identical(discardCard(state, card.id), state)) {
      return [RamiDiscard(card.id)];
    }
  }
  return const [];
}

/// Probabilité, pour le facile, de prendre la défausse quand elle est utile (#439).
const double ramiEasyDrawAccuracy = 0.8;

RamiAction _aiDraw(RamiState state, AiLevel level, RandomDouble random) {
  final seat = state.turn;
  if (state.discard.isEmpty) return const RamiDraw();
  final top = state.discard.last;
  final hand = state.hands[seat];
  final improves = _planValue([...hand, top]) > _planValue(hand);
  final layable = state.opened[seat] &&
      state.table.any((meld) => isValidMeld([...meld.cards, top]));
  final useful = isJoker(top) || improves || layable;
  // Facile : prend une carte utile seulement dans la proportion ci-dessous, sans piocher au hasard (#439).
  final take = level == AiLevel.facile
      ? useful && random() < ramiEasyDrawAccuracy
      : useful;
  if (take && canUseDiscardTop(state) && _aiCanUseTop(state, top, level)) {
    return const RamiTakeDiscard();
  }
  return const RamiDraw();
}

/// Poses du plan que le moteur accepte, dans l'ordre.
List<RamiAction> _poseAll(RamiState state, List<List<RamiCard>> plan) =>
    _accepted(state, [
      for (final cards in plan) RamiPose([for (final card in cards) card.id]),
    ]);

/// Les actions de [actions] qui changent l'état quand on les enchaîne.
List<RamiAction> _accepted(RamiState state, List<RamiAction> actions) {
  final kept = <RamiAction>[];
  var current = state;
  for (final action in actions) {
    final next = applyRamiAction(current, action);
    if (identical(next, current)) continue;
    kept.add(action);
    current = next;
  }
  return kept;
}

RamiState _applyAll(
  RamiState state,
  List<RamiAction> actions, [
  RandomDouble? random,
]) =>
    actions.fold(
      state,
      (current, action) => applyRamiAction(current, action, random),
    );

/// Premier coup qui modifie l'état ; liste vide si aucun ne progresse.
List<RamiAction> _firstChange(
  RamiState state,
  List<List<RamiAction> Function()> moves,
) {
  for (final move in moves) {
    final actions = _accepted(state, move());
    if (actions.isNotEmpty) return actions;
  }
  return const [];
}

/// Rami directe (#1555) : un coup vers la victoire, sans seuil de mise min. Pose un paquet du
/// plan, puis place les cartes restantes sur le tapis, et défausse la dernière carte.
/// Null si aucun de ces coups ne progresse.
RamiAction? _directNext(RamiState state, int seat) {
  final hand = state.hands[seat];
  if (hand.length == 1) {
    // Sans aucun paquet posé, défausser la dernière carte ne fait pas une rami directe.
    if (!state.opened[seat] && state.staged.isEmpty) return null;
    final out = RamiDiscard(hand.first.id);
    return identical(applyRamiAction(state, out), state) ? null : out;
  }
  for (final cards in _planMelds(hand, state.takenId)) {
    final pose = RamiPose([for (final card in cards) card.id]);
    if (!identical(applyRamiAction(state, pose), state)) return pose;
  }
  for (final card in hand) {
    for (final meld in state.table) {
      final lay = RamiLayOff(card.id, meld.id);
      if (!identical(applyRamiAction(state, lay), state)) return lay;
    }
  }
  return null;
}

/// Vrai si l'IA peut gagner la manche en rami directe en enchaînant les coups de [_directNext].
/// Le jeu n'est posé que si cette suite de coups aboutit : pas de pose partielle qui bloquerait.
bool _directWinnable(RamiState state, int seat) {
  var current = state;
  for (var step = 0; step < 40; step++) {
    if (current.phase == RamiPhase.end) {
      return current.roundResult?.winner == seat;
    }
    final next = _directNext(current, seat);
    if (next == null) return false;
    current = applyRamiAction(current, next);
  }
  return false;
}

/// Une action atomique de l'IA (pioche, pose, ajout, défausse). Le contrôleur la rappelle tant que ce n'est pas son tour.
/// Ne se bloque jamais : si une action est refusée, l'IA tente la suivante, la défausse étant le dernier recours.
RamiState aiStep(RamiState state, AiLevel level, [RandomDouble? random]) {
  final draw = random ?? defaultRandomDouble;
  return _applyAll(state, aiActions(state, level, draw), draw);
}

/// Les mêmes coups sous forme d'actions, pour les publier dans une partie en ligne.
/// Liste vide quand l'IA ne peut rien faire.
List<RamiAction> aiActions(
  RamiState state,
  AiLevel level, [
  RandomDouble? random,
]) {
  final draw = random ?? defaultRandomDouble;
  if (state.phase == RamiPhase.draw) return [_aiDraw(state, level, draw)];
  if (state.phase != RamiPhase.play) return const [];

  final seat = state.turn;
  if (state.firstTour) return _aiDiscard(state, seat, level);
  // Rami directe (#1555) : si le jeu peut être entièrement posé, l'IA le pose et gagne, sans mise min.
  if (!state.opened[seat] && _directWinnable(state, seat)) {
    final direct = _directNext(state, seat);
    if (direct != null) return [direct];
  }
  final plan = _aiPlan(state, level, state.hands[seat], state.takenId);
  final planTotal = plan.fold<int>(0, (sum, cards) => sum + pointsOf(cards));
  final openMin = _aiOpenMin(state, level);
  final taken = state.takenId;

  List<RamiAction> layOffOne(String? cardId, {bool saveJokers = false}) {
    final lay = _findLayOff(state, seat, cardId, saveJokers: saveJokers);
    return lay == null ? const [] : [RamiLayOff(lay.cardId, lay.meldId)];
  }

  return _firstChange(state, [
    // Ouverture : pose tout le plan puis valide l'ouverture ; sinon on ne garde rien en attente.
    if (!state.opened[seat] && planTotal >= openMin)
      () {
        final poses = _poseAll(state, plan);
        return _applyAll(state, poses).opened[seat] ? poses : const [];
      },
    if (state.opened[seat] && plan.isNotEmpty) () => _poseAll(state, plan),
    // La carte prise à la défausse doit être posée ce tour.
    if (state.opened[seat] && taken != null) () => layOffOne(taken),
    if (state.opened[seat])
      // Le facile pose toujours quand c'est légal : pas d'oubli volontaire (#281).
      () => layOffOne(null, saveJokers: _savesJokers(state, seat, level)),
    () => _aiDiscard(state, seat, level),
  ]);
}
