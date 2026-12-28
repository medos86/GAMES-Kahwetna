part of 'rami.dart';

// Combinaisons de Rami : validité, rangement et ajout aux combinaisons (partie de rami.dart, #1489).

// ---------------------------------------------------------------------------
// Combinaisons
// ---------------------------------------------------------------------------

/// Suite : une seule couleur, rangs distincts qui se suivent (As bas ou haut, sans boucler).
/// Les jokers comblent les trous. Renvoie l'ordre des cartes, ou null.
List<RamiCard>? _runOrder(List<RamiCard> cards) => _runSpan(cards)?.order;

/// Ordre d'une suite et position (1 à 14) de sa première carte.
({List<RamiCard> order, int low})? _runSpan(List<RamiCard> cards) {
  final naturals = _naturalsOf(cards);
  final jokers = cards.where((c) => c.isJoker).toList();
  if (naturals.length < 2 ||
      naturals.any((card) => card.suit != naturals.first.suit)) return null;

  for (final aceHigh in [false, true]) {
    final slots = sortedStable([
      for (final card in naturals)
        (card: card, pos: card.rank == 1 && aceHigh ? _aceHigh : card.rank),
    ], (a, b) => a.pos - b.pos);
    for (var i = 1; i < slots.length; i++) {
      if (slots[i].pos == slots[i - 1].pos) return null;
    }

    final len = cards.length;
    final lowest = math.max(1, slots.last.pos - len + 1);
    final highest = math.min(slots.first.pos, _aceHigh + 1 - len);
    if (lowest > highest) continue;
    // Joker posé à droite de la suite (dernier de la liste) : il prend la place la plus haute (#838),
    // sauf si l'ordre reçu forme déjà la suite : les jokers gardent alors leur place (#2292).
    final low =
        cards.last.isJoker ? _orderedLow(cards, lowest, highest) : lowest;

    final order = <RamiCard>[];
    var joker = 0;
    for (var pos = low; pos < low + len; pos++) {
      RamiCard? slotCard;
      for (final slot in slots) {
        if (slot.pos == pos) slotCard = slot.card;
      }
      order.add(slotCard ?? jokers[joker++]);
    }
    return (order: order, low: low);
  }
  return null;
}

/// Position de la première carte si [cards] est déjà dans l'ordre d'une suite, sinon [highest].
int _orderedLow(List<RamiCard> cards, int lowest, int highest) {
  int? low;
  for (var i = 0; i < cards.length; i++) {
    final card = cards[i];
    if (card.isJoker) continue;
    // Un As placé après la tête de suite est un As haut.
    var start = card.rank - i;
    if (card.rank == 1 && start < 1) start = _aceHigh - i;
    if (low != null && start != low) return highest;
    low = start;
  }
  return low != null && low >= lowest && low <= highest ? low : highest;
}

/// Vrai si le joker posé est bien du côté demandé, ou comble un trou au milieu (#1092).
/// Les jokers déjà sur le paquet ne comptent pas (#2292).
bool _jokerSideOk(List<RamiCard> arranged, RamiCard joker, bool left) {
  final at = arranged.indexWhere((c) => c.id == joker.id);
  if (at < 0) return true;
  if (at == 0) return left;
  if (at == arranged.length - 1) return !left;
  return true;
}

/// Positions absolues (1 à 14) de tous les jokers d'une suite, liste vide si pas de joker ou suite invalide.
List<int> _jokerPositions(List<RamiCard> cards) {
  final span = _runSpan(cards);
  if (span == null) return const [];
  return [
    for (var i = 0; i < span.order.length; i++)
      if (span.order[i].isJoker) span.low + i,
  ];
}

/// Vrai si, après ajout, chaque joker de la suite garde sa position (issue #1518).
/// Un joker en bout de suite ne doit pas glisser vers un trou intérieur.
/// Chaque joker occupe une position connue : tous doivent rester à leur place.
bool jokerKeepsPlace(List<RamiCard> before, List<RamiCard> after) {
  final was = _jokerPositions(before);
  if (was.isEmpty) return true;
  final now = _jokerPositions(after);
  return was.every(now.contains);
}

/// Brelan ou carré : même valeur, couleurs différentes.
bool _isSet(List<RamiCard> cards) {
  final naturals = _naturalsOf(cards);
  if (naturals.isEmpty) return true;
  return naturals.every((card) => card.rank == naturals.first.rank);
}

bool isValidMeld(List<RamiCard> cards) {
  final naturals = _naturalsOf(cards);
  if (cards.length < 3 || cards.length > 13 || naturals.length < 2)
    return false;
  if (_isSet(cards)) {
    return cards.length <= 4 &&
        naturals.map((c) => c.suit).toSet().length == naturals.length;
  }
  return _runOrder(cards) != null;
}

/// Couleurs rouges : carreau (deniers) et cœur (coupes).
bool _isRedSuit(Suit? suit) => suit == Suit.deniers || suit == Suit.coupes;

/// Brelan sans joker : si une seule carte a la couleur unique (rouge ou noire, les autres étant de
/// l'autre couleur), elle passe à droite (dernière position), là où elle est vue en entier.
/// Avec un joker, l'ordre reste inchangé pour ne pas déplacer le joker.
List<RamiCard> _uniqueColourLast(List<RamiCard> cards) {
  if (cards.any((c) => c.isJoker)) return cards;
  final reds = cards.where((c) => _isRedSuit(c.suit)).toList();
  final blacks = cards.where((c) => !_isRedSuit(c.suit)).toList();
  if (reds.length == 1 && blacks.length >= 2) {
    return [...blacks, reds.single];
  }
  if (blacks.length == 1 && reds.length >= 2) {
    return [...reds, blacks.single];
  }
  return cards;
}

List<RamiCard> arrangeMeld(List<RamiCard> cards) =>
    _isSet(cards) ? _uniqueColourLast(cards) : (_runOrder(cards) ?? cards);

/// Liste à passer à [arrangeMeld] quand on ajoute [card] à [cards] : un joker resté à droite
/// garde sa place la plus haute, la nouvelle carte se glisse avant lui (#838).
///
/// [left] : la carte part en tête, ce qui permet de poser un joker à gauche (#1092).
List<RamiCard> extendMeld(List<RamiCard> cards, RamiCard card,
        {bool left = false}) =>
    left
        ? [card, ...cards]
        : cards.isNotEmpty && cards.last.isJoker
            ? [...cards.sublist(0, cards.length - 1), card, cards.last]
            : [...cards, card];

/// Paquets valides formés par des cartes voisines dans l'ordre de la main.
List<List<RamiCard>> meldGroups(List<RamiCard> hand) {
  final groups = <List<RamiCard>>[];
  var start = 0;
  while (start < hand.length) {
    var end = math.min(hand.length, start + 13);
    while (end >= start + 3 && !isValidMeld(hand.sublist(start, end))) {
      end--;
    }
    if (end < start + 3) {
      start++;
      continue;
    }
    groups.add(hand.sublist(start, end));
    start = end;
  }
  return groups;
}

/// Positions possibles (1 à 14) du joker posé à gauche ou à droite d'une suite (issue #1687).
/// Une seule option : pas de choix à proposer. Deux options : le joueur doit trancher.
List<List<int>> jokerPositionChoices(List<RamiCard> cards, RamiCard joker) {
  final options = <List<int>>[];
  final seen = <String>{};
  for (final left in [true, false]) {
    final cand = arrangeMeld(extendMeld(cards, joker, left: left));
    if (!isValidMeld(cand) || !jokerKeepsPlace(cards, cand)) continue;
    final pos = _jokerPositions(cand);
    if (seen.add(pos.join(','))) options.add(pos);
  }
  return options;
}

/// Vrai si un joker posé au milieu d'une suite ne comble aucun trou : la pose est refusée (#1708).
/// Un joker en bout de suite, ou qui comble un vrai trou (5 J 7), reste valide.
bool jokerMisplaced(List<RamiCard> picked) {
  if (_isSet(picked)) return false;
  final at = picked.indexWhere((c) => c.isJoker);
  if (at <= 0 || at >= picked.length - 1) return false;
  final arranged = arrangeMeld(picked);
  final now = arranged.indexWhere((c) => c.isJoker);
  return now == 0 || now == arranged.length - 1;
}

/// Vrai si le paquet est un brelan ou un carré (même valeur). Sert à l'affichage des zones joker (#1935).
bool meldIsSet(List<RamiCard> cards) => _isSet(cards);
