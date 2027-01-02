// Portage de src/app/game/rami.ts (guide §5.5).
// Dart pur : aucun import Flutter dans lib/game/.
// Mêmes fonctions, même ordre des opérations, mêmes valeurs de retour.
// Une action refusée renvoie l'instance reçue (identical) : le contrôleur s'en sert pour le toast d'erreur.
// Les tris passent par sortedStable : List.sort de Dart n'est pas stable, Array.sort de JS l'est.

import 'dart:math' as math;

import '../core/utils/js_compat.dart';
import 'common.dart';
import 'seeded_random.dart';
export 'common.dart' show AiLevel, Suit;

part 'rami_melds.dart';
part 'rami_round.dart';

part 'rami_ai.dart';
part 'rami_actions.dart';

/// Couleurs ; un joker a suit == null.

enum RamiPhase { draw, play, end }

/// Niveau de l'IA (mêmes valeurs que Difficulty côté interface).

const ramiSeats = [0, 1, 2, 3];
const ramiOpenMin = 51;

/// Seuil de la prochaine ouverture : 51 pour la première, puis strictement plus que la précédente.
int minOpening(RamiState state) =>
    state.lastOpening == 0 ? ramiOpenMin : state.lastOpening + 1;
const _handSize = 14;
const _aceHigh = 14;

/// rank : 1 = As, 11 = Valet, 12 = Dame, 13 = Roi. Le joker a rank 0.
class RamiCard {
  const RamiCard({required this.id, required this.suit, required this.rank});

  factory RamiCard.fromJson(Map<String, dynamic> json) => RamiCard(
        id: json['id'] as String,
        suit: json['suit'] == null
            ? null
            : Suit.values.byName(json['suit'] as String),
        rank: json['rank'] as int,
      );

  final String id;
  final Suit? suit;
  final int rank;

  bool get isJoker => suit == null;

  Map<String, dynamic> toJson() => {'id': id, 'suit': suit?.name, 'rank': rank};

  @override
  bool operator ==(Object other) => other is RamiCard && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Combinaison posée sur la table ; id = id de sa première carte.
class Meld {
  const Meld({required this.id, required this.cards, this.owner = -1});

  factory Meld.fromJson(Map<String, dynamic> json) => Meld(
        id: json['id'] as String,
        cards: _cardsFromJson(json['cards']),
        owner: (json['owner'] as int?) ?? -1,
      );

  final String id;
  final List<RamiCard> cards;

  /// Siège du joueur qui a posé le paquet (0 = moi). -1 : inconnu (sauvegardes anciennes).
  final int owner;

  Map<String, dynamic> toJson() => {
        'id': id,
        'cards': [for (final c in cards) c.toJson()],
        'owner': owner,
      };
}

class RamiRoundResult {
  const RamiRoundResult({required this.winner, required this.penalties});

  factory RamiRoundResult.fromJson(Map<String, dynamic> json) =>
      RamiRoundResult(
        winner: json['winner'] as int?,
        penalties: [for (final p in json['penalties'] as List) p as int],
      );

  /// null = manche sans gagnant (pioche et défausse épuisées).
  final int? winner;
  final List<int> penalties;

  Map<String, dynamic> toJson() => {'winner': winner, 'penalties': penalties};
}

const Object _unset = Object();

/// Joker retiré de son paquet pendant le tour (rami directe, #1392) : une carte l'a remplacé
/// sans le prendre. Il reste caché et reviendra à [index] si le tour est annulé.
class JokerSlot {
  const JokerSlot({required this.card, required this.index});

  factory JokerSlot.fromJson(Map<String, dynamic> json) => JokerSlot(
        card: RamiCard.fromJson(json['card'] as Map<String, dynamic>),
        index: json['index'] as int,
      );

  final RamiCard card;
  final int index;

  Map<String, dynamic> toJson() => {'card': card.toJson(), 'index': index};
}

/// Jokers cachés lus dans une sauvegarde : liste (format actuel) ou objet unique (ancien format).
List<JokerSlot> _hiddenSlotsFromJson(Object? value) {
  if (value is List) {
    return [
      for (final slot in value)
        JokerSlot.fromJson(slot as Map<String, dynamic>),
    ];
  }
  return [JokerSlot.fromJson(value as Map<String, dynamic>)];
}

class RamiState {
  const RamiState({
    required this.targetScore,
    required this.round,
    required this.dealer,
    required this.turn,
    required this.phase,
    required this.stock,
    required this.discard,
    required this.hands,
    required this.table,
    required this.opened,
    required this.staged,
    required this.takenId,
    required this.scores,
    required this.roundResult,
    required this.matchWinner,
    required this.lastOpening,
    this.firstTour = false,
    this.openings = const [0, 0, 0, 0],
    this.recycles = 0,
    this.turnMeldIds = const [],
    this.turnOpenMin = 0,
    this.turnFrozen = 0,
    this.hiddenJokers = const {},
    this.layOffs = const {},
    this.roundHistory = const [],
    this.rounds,
  });

  factory RamiState.fromJson(Map<String, dynamic> json) => RamiState(
        targetScore: json['targetScore'] as int,
        rounds: json['rounds'] as int?,
        round: json['round'] as int,
        dealer: json['dealer'] as int,
        turn: json['turn'] as int,
        phase: RamiPhase.values.byName(json['phase'] as String),
        stock: _cardsFromJson(json['stock']),
        discard: _cardsFromJson(json['discard']),
        hands: [for (final h in json['hands'] as List) _cardsFromJson(h)],
        table: [
          for (final m in json['table'] as List)
            Meld.fromJson(m as Map<String, dynamic>),
        ],
        opened: [for (final o in json['opened'] as List) o as bool],
        staged: [for (final s in json['staged'] as List) _cardsFromJson(s)],
        takenId: json['takenId'] as String?,
        scores: [for (final s in json['scores'] as List) s as int],
        roundResult: json['roundResult'] == null
            ? null
            : RamiRoundResult.fromJson(
                json['roundResult'] as Map<String, dynamic>),
        matchWinner: json['matchWinner'] as int?,
        lastOpening: (json['lastOpening'] as int?) ?? 0,
        firstTour: (json['firstTour'] as bool?) ?? false,
        openings: json['openings'] == null
            ? List.filled((json['hands'] as List).length, 0)
            : [for (final o in json['openings'] as List) o as int],
        recycles: (json['recycles'] as int?) ?? 0,
        turnMeldIds: json['turnMeldIds'] == null
            ? const []
            : [for (final id in json['turnMeldIds'] as List) id as String],
        turnOpenMin: (json['turnOpenMin'] as int?) ?? 0,
        turnFrozen: (json['turnFrozen'] as int?) ?? 0,
        roundHistory: json['roundHistory'] == null
            ? const []
            : [
                for (final r in json['roundHistory'] as List)
                  [for (final p in r as List) p as int],
              ],
        hiddenJokers: json['hiddenJokers'] == null
            ? const {}
            : {
                for (final e in (json['hiddenJokers'] as Map).entries)
                  e.key as String: _hiddenSlotsFromJson(e.value),
              },
        layOffs: json['layOffs'] == null
            ? const {}
            : {
                for (final e in (json['layOffs'] as Map).entries)
                  e.key as String: _cardsFromJson(e.value),
              },
      );

  final int targetScore;

  /// Durée en nombre de manches (3 ou 5, parties en ligne) ; null : score cible.
  final int? rounds;

  /// Nombre de joueurs à la table (2 à 4).
  int get players => hands.length;

  final int round;
  final int dealer;
  final int turn;
  final RamiPhase phase;
  final List<RamiCard> stock;
  final List<RamiCard> discard;
  final List<List<RamiCard>> hands;
  final List<Meld> table;
  final List<bool> opened;
  final List<List<RamiCard>> staged;
  final String? takenId;
  final List<int> scores;
  final RamiRoundResult? roundResult;
  final int? matchWinner;

  /// Points de la dernière ouverture de la manche (0 : personne n'a ouvert).
  final int lastOpening;

  /// Première tournée : jusqu'au passage du donneur. Pas de pose, pas de prise de la défausse.
  final bool firstTour;

  /// Points de la première ouverture de chaque joueur cette manche (0 : pas ouvert).
  final List<int> openings;

  /// Nombre de fois où la défausse a été recyclée en pioche cette manche.
  final int recycles;

  /// Paquets posés pendant le tour courant, avant ou après ouverture (#661).
  /// Seuls ceux-là peuvent être repris ; ils sont vidés à la défausse.
  final List<String> turnMeldIds;

  /// Seuil d'ouverture franchi pendant le tour courant (0 : pas ouvert pendant ce tour).
  /// Une reprise ne doit pas faire retomber le total sous ce seuil (#661).
  final int turnOpenMin;

  /// Total figé quand le joueur pose sur un paquet qui n'est pas à lui (0 : pas figé) (#1094).
  /// Les poses suivantes ne comptent plus dans la mise min du tour.
  final int turnFrozen;

  /// Jokers cachés pendant le tour, par id de paquet (rami directe, #1392). Un paquet peut en
  /// avoir plusieurs (#2036). Tant qu'il y en a, on ne peut ni défausser ni poser ailleurs : il
  /// faut annuler.
  final Map<String, List<JokerSlot>> hiddenJokers;

  /// Cartes posées avant ouverture sur un paquet qui n'a pas été posé ce tour (rami directe),
  /// par id de paquet. Annuler la remise les reprend en main et retire le paquet de ces cartes.
  final Map<String, List<RamiCard>> layOffs;

  /// Points de chaque joueur, manche par manche, dans l'ordre (#1779). Vide au début de partie.
  final List<List<int>> roundHistory;

  /// Les champs nullables (takenId, roundResult, matchWinner) se remettent à null avec une valeur explicite.
  RamiState copyWith({
    RamiPhase? phase,
    List<RamiCard>? stock,
    List<RamiCard>? discard,
    List<List<RamiCard>>? hands,
    List<Meld>? table,
    List<bool>? opened,
    List<List<RamiCard>>? staged,
    Object? takenId = _unset,
    int? turn,
    List<int>? scores,
    Object? roundResult = _unset,
    Object? matchWinner = _unset,
    int? lastOpening,
    bool? firstTour,
    List<int>? openings,
    int? recycles,
    List<String>? turnMeldIds,
    int? turnOpenMin,
    int? turnFrozen,
    Map<String, List<JokerSlot>>? hiddenJokers,
    Map<String, List<RamiCard>>? layOffs,
    List<List<int>>? roundHistory,
  }) {
    return RamiState(
      targetScore: targetScore,
      rounds: rounds,
      round: round,
      dealer: dealer,
      turn: turn ?? this.turn,
      phase: phase ?? this.phase,
      stock: stock ?? this.stock,
      discard: discard ?? this.discard,
      hands: hands ?? this.hands,
      table: table ?? this.table,
      opened: opened ?? this.opened,
      staged: staged ?? this.staged,
      takenId: identical(takenId, _unset) ? this.takenId : takenId as String?,
      scores: scores ?? this.scores,
      roundResult: identical(roundResult, _unset)
          ? this.roundResult
          : roundResult as RamiRoundResult?,
      matchWinner: identical(matchWinner, _unset)
          ? this.matchWinner
          : matchWinner as int?,
      lastOpening: lastOpening ?? this.lastOpening,
      firstTour: firstTour ?? this.firstTour,
      openings: openings ?? this.openings,
      recycles: recycles ?? this.recycles,
      turnMeldIds: turnMeldIds ?? this.turnMeldIds,
      turnOpenMin: turnOpenMin ?? this.turnOpenMin,
      turnFrozen: turnFrozen ?? this.turnFrozen,
      hiddenJokers: hiddenJokers ?? this.hiddenJokers,
      layOffs: layOffs ?? this.layOffs,
      roundHistory: roundHistory ?? this.roundHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'targetScore': targetScore,
        if (rounds != null) 'rounds': rounds,
        'round': round,
        'dealer': dealer,
        'turn': turn,
        'phase': phase.name,
        'stock': [for (final c in stock) c.toJson()],
        'discard': [for (final c in discard) c.toJson()],
        'hands': [
          for (final h in hands) [for (final c in h) c.toJson()],
        ],
        'table': [for (final m in table) m.toJson()],
        'opened': opened,
        'staged': [
          for (final s in staged) [for (final c in s) c.toJson()],
        ],
        'takenId': takenId,
        'scores': scores,
        'roundResult': roundResult?.toJson(),
        'matchWinner': matchWinner,
        'lastOpening': lastOpening,
        'firstTour': firstTour,
        'openings': openings,
        'recycles': recycles,
        'turnMeldIds': turnMeldIds,
        'turnOpenMin': turnOpenMin,
        'turnFrozen': turnFrozen,
        'roundHistory': roundHistory,
        'hiddenJokers': {
          for (final e in hiddenJokers.entries)
            e.key: [for (final s in e.value) s.toJson()],
        },
        'layOffs': {
          for (final e in layOffs.entries)
            e.key: [for (final c in e.value) c.toJson()],
        },
      };
}

List<RamiCard> _cardsFromJson(Object? raw) => [
      for (final c in raw as List) RamiCard.fromJson(c as Map<String, dynamic>),
    ];

// ---------------------------------------------------------------------------
// Utilitaires
// ---------------------------------------------------------------------------

bool isJoker(RamiCard card) => card.isJoker;

int nextSeat(int seat, [int players = 4]) => (seat + 1) % players;

List<RamiCard> _naturalsOf(List<RamiCard> cards) =>
    cards.where((c) => !c.isJoker).toList();

/// Valeur d'une carte en main (fin de manche, #416) : joker 20, as 1, 2 à 9 leur chiffre, figures 10.
int cardValue(RamiCard card) => card.isJoker ? 20 : math.min(card.rank, 10);

/// Points des cartes restées en main (fin de manche).
int handPointsOf(List<RamiCard> cards) =>
    cards.fold<int>(0, (sum, card) => sum + cardValue(card));

/// Valeur d'une position de suite : as haut (14) = 10, as bas (1) = 1, figures 10.
int _valueAtPosition(int pos) => pos == _aceHigh ? 10 : math.min(pos, 10);

/// Points d'un paquet posé sur la table (#422) : selon sa position,
/// l'as vaut 10 côté roi ou dans un brelan d'as, 1 côté 2 ; le joker vaut la carte qu'il remplace.
/// Un ensemble invalide compte ses cartes en main.
int pointsOf(List<RamiCard> cards) {
  if (!isValidMeld(cards)) return handPointsOf(cards);
  if (_isSet(cards)) {
    final rank = _naturalsOf(cards).first.rank;
    final value = rank == 1 ? 10 : math.min(rank, 10);
    return cards.length * value;
  }
  final span = _runSpan(cards)!;
  var sum = 0;
  for (var i = 0; i < span.order.length; i++) {
    sum += _valueAtPosition(span.low + i);
  }
  return sum;
}

List<RamiCard> _createDeck(RandomDouble random) {
  final cards = <RamiCard>[];
  for (var copy = 0; copy < 2; copy++) {
    for (final suit in Suit.values) {
      for (var rank = 1; rank <= 13; rank++) {
        cards.add(
          RamiCard(id: '${suit.name}-$rank-$copy', suit: suit, rank: rank),
        );
      }
    }
  }
  cards.add(const RamiCard(id: 'joker-0', suit: null, rank: 0));
  cards.add(const RamiCard(id: 'joker-1', suit: null, rank: 0));
  cards.add(const RamiCard(id: 'joker-2', suit: null, rank: 0));
  cards.add(const RamiCard(id: 'joker-3', suit: null, rank: 0));
  return shuffled(cards, random);
}

// ---------------------------------------------------------------------------
// Coups du joueur
// ---------------------------------------------------------------------------

/// Nombre maximal de recyclages de la défausse par manche : garde-fou contre une partie
/// qui tournerait indéfiniment (#458, #305).
const int ramiMaxRecycles = 2;

RamiState drawStock(RamiState state, [RandomDouble? random]) {
  if (state.phase != RamiPhase.draw) return state;
  var current = state;
  if (current.stock.isEmpty) {
    // Pioche vide : la défausse (sauf sa carte du dessus) est mélangée et redevient pioche.
    // Fin sans gagnant seulement si rien n'est recyclable ou si le garde-fou est atteint (#458).
    if (current.discard.length < 2 || current.recycles >= ramiMaxRecycles) {
      return _finish(state, null);
    }
    current = _recycleDiscard(current, random ?? defaultRandomDouble);
  }
  final stock = current.stock;
  final card = stock.last;
  return _setHand(
    current.copyWith(
      stock: stock.sublist(0, stock.length - 1),
      phase: RamiPhase.play,
      takenId: null,
    ),
    state.turn,
    [...current.hands[state.turn], card],
  );
}

/// Défausse → pioche : tout sauf la carte du dessus, mélangé.
RamiState _recycleDiscard(RamiState state, RandomDouble random) {
  final top = state.discard.last;
  final pile = shuffled(
    state.discard.sublist(0, state.discard.length - 1),
    random,
  );
  return state.copyWith(
    stock: pile,
    discard: [top],
    recycles: state.recycles + 1,
  );
}

/// Vrai si la carte du dessus peut être posée dès ce tour : sinon on ne peut pas la prendre.
bool canUseDiscardTop(RamiState state) {
  if (state.firstTour || state.discard.isEmpty) return false;
  final seat = state.turn;
  final top = state.discard.last;
  final hand = [...state.hands[seat], top];
  final plan = _usablePlan(hand, top.id);
  final carries = plan.isNotEmpty && plan.first.any((c) => c.id == top.id);
  if (state.opened[seat]) {
    return carries ||
        state.table.any((meld) => isValidMeld([...meld.cards, top]));
  }
  final total = plan.fold<int>(0, (sum, cards) => sum + pointsOf(cards));
  return carries && total >= minOpening(state);
}

/// Le joueur peut toujours prendre la carte du dessus (#315) : il doit ensuite la poser
/// (avant ouverture) ou la remettre, sinon il ne peut rien défausser d'autre.
/// L'IA ne prend que les cartes utiles (voir [canUseDiscardTop] et [_aiDraw]).
RamiState drawDiscard(RamiState state) {
  if (state.phase != RamiPhase.draw ||
      state.firstTour ||
      state.discard.isEmpty) {
    return state;
  }
  final card = state.discard.last;
  return _setHand(
    state.copyWith(
      discard: state.discard.sublist(0, state.discard.length - 1),
      phase: RamiPhase.play,
      takenId: card.id,
    ),
    state.turn,
    [...state.hands[state.turn], card],
  );
}

/// Vrai si la carte prise à la défausse peut encore être remise : aucun paquet déposé ce tour
/// (ni en attente, ni sur la table, ni mise min d'ouverture). Une fois un paquet déposé, la prise
/// est définitive.
bool canReturnTakenCard(RamiState state) {
  if (state.phase != RamiPhase.play || state.takenId == null) return false;
  final nothingLaid = state.staged.isEmpty && state.turnMeldIds.isEmpty;
  return nothingLaid && state.turnOpenMin == 0;
}

/// Remet sur la défausse la carte prise, tant qu'aucun paquet n'a été déposé ce tour.
RamiState returnTaken(RamiState state) {
  if (!canReturnTakenCard(state)) return state;
  final id = state.takenId!;
  final seat = state.turn;
  final hand = state.hands[seat];
  final index = hand.indexWhere((item) => item.id == id);
  if (index < 0) return state;
  return _setHand(
    state.copyWith(
      discard: [...state.discard, hand[index]],
      phase: RamiPhase.draw,
      takenId: null,
    ),
    seat,
    hand.where((item) => item.id != id).toList(),
  );
}

/// Pose une combinaison directement sur la table (#496). Avant ouverture, les points posés
/// pendant le tour s'additionnent : dès que le seuil est atteint, le joueur est ouvert.
/// Une pose ne peut jamais vider la main : il faut toujours défausser sa dernière carte.
RamiState poseMeld(RamiState state, List<String> cardIds) {
  // Rami directe : un joker caché reste sur la table jusqu'à l'annulation ou la victoire (#1551).
  return _poseMeld(state, cardIds);
}

RamiState _poseMeld(RamiState state, List<String> cardIds) {
  if (state.phase != RamiPhase.play ||
      state.firstTour ||
      cardIds.toSet().length != cardIds.length) {
    return state;
  }
  final seat = state.turn;
  final hand = state.hands[seat];
  final picked = <RamiCard>[];
  for (final id in cardIds) {
    final index = hand.indexWhere((item) => item.id == id);
    if (index < 0) return state;
    picked.add(hand[index]);
  }
  if (!isValidMeld(picked)) return state;

  final cards = arrangeMeld(picked);
  final rest = hand.where((card) => !cardIds.contains(card.id)).toList();
  if (rest.isEmpty) return state;
  final meldId = _newMeldId(state.table, cards);
  final placed = _setHand(state, seat, rest).copyWith(
    table: [
      ...state.table,
      Meld(id: meldId, cards: cards, owner: seat),
    ],
    turnMeldIds: [...state.turnMeldIds, meldId],
  );
  if (state.opened[seat]) return placed;

  final turnCards = [...state.staged, cards];
  final total = turnCards.fold<int>(0, (sum, item) => sum + pointsOf(item));
  if (total < minOpening(state)) return placed.copyWith(staged: turnCards);
  return _open(placed, seat, total);
}

/// Ouvre le joueur : ses points d'ouverture sont enregistrés et le compte du tour est remis à zéro.
RamiState _open(RamiState state, int seat, int points) => state.copyWith(
      staged: const [],
      layOffs: const {},
      turnOpenMin: minOpening(state),
      lastOpening: points,
      openings: [
        for (var i = 0; i < state.openings.length; i++)
          i == seat ? points : state.openings[i],
      ],
      opened: [
        for (var i = 0; i < state.opened.length; i++)
          state.opened[i] || i == seat,
      ],
    );

/// Fin de tour (#1054) : le total d'ouverture du tour devient le total de tous ses paquets.
/// Il fixe la mise min suivante (lastOpening + 1).
RamiState _closeOpening(RamiState state, int seat, int points) {
  final openings = [
    for (var i = 0; i < state.openings.length; i++)
      i == seat ? points : state.openings[i],
  ];
  return state.copyWith(lastOpening: points, openings: openings);
}

/// Annule les poses du tour en cours, avant ouverture (#496) : les combinaisons repartent
/// de la table et les cartes reviennent en main. Après ouverture, rien n'est annulé.
RamiState cancelStaged(RamiState state) {
  final seat = state.turn;
  if (state.phase != RamiPhase.play ||
      (state.staged.isEmpty && state.layOffs.isEmpty) ||
      state.opened[seat]) return state;
  final posed = {
    for (final group in state.staged)
      for (final card in group) card.id,
  };
  // Paquet dont un joker a été remplacé (#1392) : le joker reprend sa place, la carte
  // remplaçante revient en main, les autres cartes du paquet restent sur la table.
  final restoredIds = <String>{};
  // Joker d'un paquet posé ce tour (#1549) : le paquet disparaît, le joker revient en main.
  final returnedJokers = <RamiCard>[];
  final table = <Meld>[];
  for (final meld in state.table) {
    final slots = state.hiddenJokers[meld.id] ?? const <JokerSlot>[];
    if (slots.isNotEmpty && _stagedGroupIndex(state, meld.id) >= 0) {
      returnedJokers.addAll(slots.map((slot) => slot.card));
    } else if (slots.isNotEmpty) {
      final cards = [...meld.cards];
      for (final slot in slots) {
        cards[slot.index] = slot.card;
      }
      restoredIds.addAll(cards.map((card) => card.id));
      table.add(Meld(id: meld.id, cards: cards, owner: meld.owner));
    } else if (!meld.cards.every((card) => posed.contains(card.id))) {
      // Paquet existant sur lequel des cartes ont été posées avant ouverture : elles repartent.
      final laid = {
        for (final card in state.layOffs[meld.id] ?? const <RamiCard>[])
          card.id,
      };
      if (laid.isEmpty) {
        table.add(meld);
      } else {
        final remaining = [
          for (final card in meld.cards)
            if (!laid.contains(card.id)) card,
        ];
        table.add(
          Meld(id: meld.id, cards: arrangeMeld(remaining), owner: meld.owner),
        );
      }
    }
  }
  final returned = [
    for (final group in state.staged)
      for (final card in group)
        if (!restoredIds.contains(card.id)) card,
    for (final cards in state.layOffs.values) ...cards,
    ...returnedJokers,
  ];
  return _setHand(
    state.copyWith(
      table: table,
      staged: const [],
      hiddenJokers: const {},
      layOffs: const {},
      turnMeldIds: [
        for (final id in state.turnMeldIds)
          if (table.any((meld) => meld.id == id)) id,
      ],
    ),
    seat,
    [...state.hands[seat], ...returned],
  );
}

/// Indice du paquet posé pendant ce tour (avant ouverture) qui porte [meldId], ou -1.
int _stagedGroupIndex(RamiState state, String meldId) {
  final meldIndex = state.table.indexWhere((item) => item.id == meldId);
  if (meldIndex < 0) return -1;
  final ids = {for (final card in state.table[meldIndex].cards) card.id};
  for (var i = 0; i < state.staged.length; i++) {
    final group = state.staged[i];
    if (group.length == ids.length &&
        group.every((card) => ids.contains(card.id))) {
      return i;
    }
  }
  return -1;
}

/// Vrai si [meldId] a été posé pendant le tour courant (#661).
bool isTurnMeld(RamiState state, String meldId) =>
    state.turnMeldIds.contains(meldId);

/// Vrai si [meldId] est un paquet posé pendant le tour courant, avant ouverture (#660).
bool isStagedMeld(RamiState state, String meldId) =>
    _stagedGroupIndex(state, meldId) >= 0;

/// Joker à remplacer par [card] dans [cards] : celui dont la place correspond à la carte, pour
/// que la suite reste dans son ordre (#1392). Sans ce choix, une suite à deux jokers prenait le
/// premier, et la carte tombait à côté. Null si aucun joker ne convient ; pour un paquet déjà
/// sur le tapis, seule la place exacte est acceptée.
int? _swapJokerIndex(List<RamiCard> cards, RamiCard card, bool onExisting) {
  int? fallback;
  for (var i = 0; i < cards.length; i++) {
    if (!cards[i].isJoker) continue;
    final candidate = [...cards]..[i] = card;
    if (!isValidMeld(candidate)) continue;
    if (_sameOrder(arrangeMeld(candidate), candidate)) return i;
    fallback ??= i;
  }
  return onExisting ? null : fallback;
}

/// Rami directe (#1392) : avant ouverture, une carte posée sur un paquet posé ce tour prend la
/// place du joker, sans le prendre : le joker est caché jusqu'à l'annulation. Null si impossible.
RamiState? _replaceStagedJoker(
    RamiState state, RamiCard card, String meldId, int stagedIndex) {
  final seat = state.turn;
  if (state.opened[seat] || card.isJoker) return null;
  final meldIndex = state.table.indexWhere((item) => item.id == meldId);
  if (meldIndex < 0) return null;
  final meld = state.table[meldIndex];
  // Paquet existant du tapis (non posé ce tour) : la carte doit tomber exactement à la place
  // du joker, sinon le joker bougerait. Dans ce cas la carte est notée comme pose (layOffs).
  final onExisting = stagedIndex < 0;
  final jokerIndex = _swapJokerIndex(meld.cards, card, onExisting);
  if (jokerIndex == null) return null;
  final joker = meld.cards[jokerIndex];
  final replaced = [...meld.cards]..[jokerIndex] = card;

  final table = [
    for (final item in state.table)
      item.id == meldId
          ? Meld(id: item.id, cards: replaced, owner: item.owner)
          : item,
  ];
  final turnCards = [
    for (var i = 0; i < state.staged.length; i++)
      i == stagedIndex ? replaced : state.staged[i],
  ];
  final layOffs = onExisting
      ? {
          ...state.layOffs,
          meldId: [...(state.layOffs[meldId] ?? const <RamiCard>[]), card],
        }
      : state.layOffs;
  final hand = state.hands[seat].where((item) => item.id != card.id).toList();
  return _setHand(
    state.copyWith(
      table: table,
      staged: turnCards,
      layOffs: layOffs,
      hiddenJokers: {
        ...state.hiddenJokers,
        // Plusieurs jokers peuvent être cachés sur un même paquet (#2036).
        meldId: [
          ...?state.hiddenJokers[meldId],
          JokerSlot(card: joker, index: jokerIndex),
        ],
      },
    ),
    seat,
    hand,
  );
}

/// Vrai si les deux listes contiennent les mêmes cartes (ids) dans le même ordre.
bool _sameOrder(List<RamiCard> a, List<RamiCard> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].id != b[i].id) return false;
  }
  return true;
}

/// Pose une carte sur un paquet du tapis. Un joker va à gauche si [left], sinon à droite (#1092).
/// Refusé si le joker ne peut pas tenir du côté demandé (ex. avant l'As bas).
/// Dernière carte en main (phase de jeu) : seule la défausse reste active, les paquets du tapis
/// ne se modifient plus (#1565).
bool _lastCardInHand(RamiState state) =>
    state.phase == RamiPhase.play && state.hands[state.turn].length == 1;

RamiState layOff(RamiState state, String cardId, String meldId,
    {bool left = false}) {
  final seat = state.turn;
  if (state.phase != RamiPhase.play || state.firstTour) return state;
  if (_lastCardInHand(state)) return state;
  // Un paquet posé pendant le tour reste modifiable, avant comme après ouverture (#660).
  final stagedIndex = _stagedGroupIndex(state, meldId);
  // Rami directe : avant ouverture, dès qu'un paquet a été posé ce tour, le reste de la main
  // peut être placé sur n'importe quel paquet du tapis (sans reprise de joker, cf. takeJoker).
  final refused = !state.opened[seat] && state.staged.isEmpty;
  if (refused) return state;
  final hand = state.hands[seat];
  final cardIndex = hand.indexWhere((item) => item.id == cardId);
  final meldIndex = state.table.indexWhere((item) => item.id == meldId);
  if (cardIndex < 0 || meldIndex < 0) return state;
  if (hand.length <= 1) return state; // jamais vider sa main en posant (#496)
  final card = hand[cardIndex];
  final meld = state.table[meldIndex];

  // Rami directe (#1392) : une carte remplace le joker du paquet posé ce tour, sans le prendre.
  final swapped = _replaceStagedJoker(state, card, meldId, stagedIndex);
  if (swapped != null) return swapped;
  // D'abord reprendre un joker du paquet, s'il peut être remplacé (#390).
  // Carte posée du côté opposé au joker en bout de suite : elle étend la suite, le joker
  // garde sa place (#1421), on ne le reprend pas.
  // Un brelan n'a pas de côté : le joker se reprend quel que soit le côté touché.
  // Côté opposé : la pose sans reprise n'est retenue que si elle tient et garde le joker à sa
  // place ; sinon la carte peut tomber à la place du joker, et on le reprend (#1602).
  final isSet = _isSet(meld.cards);
  final awayFromJoker =
      !isSet && (left ? meld.cards.last.isJoker : meld.cards.first.isJoker);
  final extended = arrangeMeld(extendMeld(meld.cards, card, left: left));
  final extendsKeepingJoker = isValidMeld(extended) &&
      (!card.isJoker || _jokerSideOk(extended, card, left)) &&
      jokerKeepsPlace(meld.cards, extended);
  if (!(awayFromJoker && extendsKeepingJoker)) {
    final taken = takeJoker(state, cardId, meldId);
    if (!identical(taken, state)) return taken;
  }

  final cards = extended;
  if (!isValidMeld(cards)) return state;
  if (card.isJoker && !_jokerSideOk(cards, card, left)) return state;
  if (!jokerKeepsPlace(meld.cards, cards)) return state;

  final table = [
    for (final item in state.table)
      item.id == meldId
          ? Meld(id: item.id, cards: cards, owner: item.owner)
          : item,
  ];
  final next = _setHand(
    state.copyWith(table: table),
    seat,
    hand.where((item) => item.id != cardId).toList(),
  );
  if (stagedIndex < 0) {
    final layOffs = {
      ...state.layOffs,
      meldId: [...(state.layOffs[meldId] ?? const <RamiCard>[]), card],
    };
    var recorded = next;
    if (!state.opened[seat]) recorded = next.copyWith(layOffs: layOffs);
    return meld.owner == seat ? recorded : _freezeTurn(state, recorded);
  }

  // Avant ouverture : le paquet compte pour l'ouverture avec sa nouvelle carte.
  final turnCards = [
    for (var i = 0; i < state.staged.length; i++)
      i == stagedIndex ? cards : state.staged[i],
  ];
  final total = turnCards.fold<int>(0, (sum, item) => sum + pointsOf(item));
  if (total < minOpening(state)) return next.copyWith(staged: turnCards);
  return _open(next, seat, total);
}

/// Fige le total du tour quand le joueur pose sur un paquet qui n'est pas à lui : les poses
/// suivantes ne comptent plus dans la mise min (#1094).
RamiState _freezeTurn(RamiState before, RamiState after) {
  if (before.turnFrozen > 0 || before.turnOpenMin == 0) {
    return after.copyWith(turnFrozen: before.turnFrozen);
  }
  return after.copyWith(turnFrozen: _turnPoints(before));
}

/// Total des points des paquets posés pendant le tour (#661).
int _turnPoints(RamiState state) {
  var total = 0;
  for (final meld in state.table) {
    if (state.turnMeldIds.contains(meld.id)) total += pointsOf(meld.cards);
  }
  return total;
}

/// Reprend une carte d'un paquet posé pendant le tour, dans la main (#661).
/// Le paquet restant doit rester valide (3 cartes au moins). Un joker ne se reprend pas ici.
/// Plus aucune reprise en main après ouverture (#1355).
RamiState takeBackFromMeld(RamiState state, String cardId, String meldId) =>
    state.opened[state.turn] ? state : _takeFromMeld(state, cardId, meldId);

/// Sort la carte du paquet, aussi utilisé par le déplacement entre paquets.
RamiState _takeFromMeld(RamiState state, String cardId, String meldId) {
  final seat = state.turn;
  // Joker caché (#1392) : on ne reprend rien tant qu'il n'est pas remis à sa place par l'annulation.
  if (state.phase != RamiPhase.play ||
      state.firstTour ||
      _lastCardInHand(state) ||
      state.hiddenJokers.isNotEmpty ||
      !state.turnMeldIds.contains(meldId)) return state;
  final meldIndex = state.table.indexWhere((item) => item.id == meldId);
  if (meldIndex < 0) return state;
  final meld = state.table[meldIndex];
  final cardIndex = meld.cards.indexWhere((item) => item.id == cardId);
  if (cardIndex < 0 || meld.cards[cardIndex].isJoker) return state;
  final card = meld.cards[cardIndex];
  final remaining = [
    for (final item in meld.cards)
      if (item.id != cardId) item,
  ];
  if (remaining.length < 3 || !isValidMeld(remaining)) return state;
  final cards = arrangeMeld(remaining);

  final stagedIndex = _stagedGroupIndex(state, meldId);
  if (!state.opened[seat] && stagedIndex < 0) return state;
  final table = [
    for (final item in state.table)
      item.id == meldId
          ? Meld(id: item.id, cards: cards, owner: item.owner)
          : item,
  ];
  final next = _setHand(
    state.copyWith(table: table),
    seat,
    [...state.hands[seat], card],
  );
  if (!state.opened[seat]) {
    // Avant ouverture : le paquet du tour est mis à jour (il compte pour l'ouverture).
    final staged = [
      for (var i = 0; i < state.staged.length; i++)
        i == stagedIndex ? cards : state.staged[i],
    ];
    return next.copyWith(staged: staged);
  }
  if (state.turnOpenMin > 0 && _turnPoints(next) < state.turnOpenMin) {
    return state; // l'ouverture du tour ne tiendrait plus
  }
  return next;
}

/// Déplace une carte d'un paquet posé pendant le tour vers un autre paquet (#898).
/// La carte reste sur la table (permis après ouverture). Sans effet si refusé.
RamiState moveBetweenMelds(
  RamiState state,
  String cardId,
  String fromMeldId,
  String toMeldId,
) {
  if (fromMeldId == toMeldId) return state;
  final taken = _takeFromMeld(state, cardId, fromMeldId);
  if (identical(taken, state)) return state;
  final placed = layOff(taken, cardId, toMeldId);
  return identical(placed, taken) ? state : placed;
}

/// Reprend un paquet entier posé pendant le tour, avec toutes ses cartes (#661).
RamiState takeBackMeld(RamiState state, String meldId) {
  final seat = state.turn;
  // Joker caché (#1392) : reprendre le paquet entier ferait perdre le joker.
  if (state.phase != RamiPhase.play ||
      state.opened[seat] ||
      state.firstTour ||
      _lastCardInHand(state) ||
      state.hiddenJokers.isNotEmpty ||
      !state.turnMeldIds.contains(meldId)) return state;
  final meldIndex = state.table.indexWhere((item) => item.id == meldId);
  if (meldIndex < 0) return state;
  final meld = state.table[meldIndex];
  final table = [
    for (final item in state.table)
      if (item.id != meldId) item,
  ];
  var next = state.copyWith(
    table: table,
    turnMeldIds: [
      for (final id in state.turnMeldIds)
        if (id != meldId) id,
    ],
  );
  final stagedIndex = _stagedGroupIndex(state, meldId);
  if (stagedIndex < 0) return state;
  final staged = [...state.staged]..removeAt(stagedIndex);
  next = next.copyWith(staged: staged);
  return _setHand(next, seat, [...state.hands[seat], ...meld.cards]);
}

/// Reprise d'un joker posé sur la table (#390) : la carte naturelle de la main
/// prend sa place dans le paquet, s'il reste valide ; le joker revient en main.
RamiState takeJoker(RamiState state, String cardId, String meldId) {
  final seat = state.turn;
  if (state.phase != RamiPhase.play ||
      state.firstTour ||
      _lastCardInHand(state) ||
      !state.opened[seat] ||
      state.staged.isNotEmpty) return state;
  final hand = state.hands[seat];
  final cardIndex = hand.indexWhere((item) => item.id == cardId);
  final meldIndex = state.table.indexWhere((item) => item.id == meldId);
  if (cardIndex < 0 || meldIndex < 0) return state;
  final card = hand[cardIndex];
  if (card.isJoker) return state;
  final meld = state.table[meldIndex];
  if (!meld.cards.any((item) => item.isJoker)) return state;
  // Un brelan de 3 cartes (joker compris) garde son joker : on ne le reprend qu'à partir de 4 (#443).
  if (meld.cards.length < 4 && _isSet(meld.cards)) return state;

  // Chaque joker d'une suite occupe une seule position connue : la carte ne peut reprendre que
  // le joker situé à sa place, pas un autre joker du même paquet (cas A1 : 9 sur 7-J-J-10).
  for (var jokerIndex = 0; jokerIndex < meld.cards.length; jokerIndex++) {
    final joker = meld.cards[jokerIndex];
    if (!joker.isJoker) continue;

    final replaced = [...meld.cards]..[jokerIndex] = card;
    // La carte doit tomber exactement à la place du joker, sinon le joker bougerait (#1602).
    if (!_sameOrder(arrangeMeld(replaced), replaced)) continue;
    final cards = arrangeMeld(replaced);
    if (!isValidMeld(cards)) continue;

    final table = [
      for (final item in state.table)
        item.id == meldId
            ? Meld(id: item.id, cards: cards, owner: item.owner)
            : item,
    ];
    final newHand = [
      for (final item in hand)
        if (item.id != cardId) item,
      joker,
    ];
    final result = _setHand(state.copyWith(table: table), seat, newHand);
    return meld.owner == seat ? result : _freezeTurn(state, result);
  }
  return state;
}

/// Vrai si le joueur peut défausser maintenant. Avant ouverture, dès qu'un paquet est posé ce
/// tour, la défausse est masquée : elle revient à l'ouverture (mise min atteinte) ou quand il ne
/// reste qu'une carte en main (rami directe). Sinon, il ne lui reste qu'à annuler (cancelStaged).
bool canDiscard(RamiState state) {
  if (state.phase != RamiPhase.play) return false;
  final seat = state.turn;
  // Joker caché (#1551) : seule la dernière carte peut être défaussée (c'est la victoire).
  if (state.hiddenJokers.isNotEmpty) return state.hands[seat].length == 1;
  if (state.opened[seat] || state.firstTour || state.staged.isEmpty) {
    return true;
  }
  return state.hands[seat].length == 1;
}

RamiState discardCard(RamiState state, String cardId) {
  final seat = state.turn;
  if (state.phase != RamiPhase.play) return state;
  final hand = state.hands[seat];
  final index = hand.indexWhere((item) => item.id == cardId);
  if (index < 0) return state;
  final card = hand[index];
  // Avant ouverture (#1329, révisé) : tant qu'un paquet posé reste sous la mise min et qu'il
  // reste plus d'une carte en main, la défausse est refusée (le bouton est masqué).
  if (!canDiscard(state)) return state;
  // La carte prise à la défausse doit être posée ou remise : avant ouverture, on ne défausse
  // rien d'autre tant qu'elle est en main ; après ouverture, elle ne peut pas être défaussée
  // (sauf si c'est la dernière carte).
  final takenInHand =
      state.takenId != null && hand.any((item) => item.id == state.takenId);
  if (takenInHand &&
      hand.length > 1 &&
      (card.id == state.takenId || !state.opened[seat])) {
    return state;
  }

  // Fin de tour : si le joueur a ouvert pendant ce tour, la mise min suivante prend le total de
  // tous les paquets posés depuis le début du tour, et non le total au moment de l'ouverture.
  final closing = state.turnOpenMin > 0
      ? (state.turnFrozen > 0 ? state.turnFrozen : _turnPoints(state))
      : null;
  var next = _setHand(
    state.copyWith(discard: [...state.discard, card], takenId: null),
    seat,
    hand.where((item) => item.id != cardId).toList(),
  );
  if (closing != null) next = _closeOpening(next, seat, closing);
  if (next.hands[seat].isEmpty) return _finish(next, seat);
  return next.copyWith(
    turn: nextSeat(seat, state.players),
    phase: RamiPhase.draw,
    firstTour: state.firstTour && seat != state.dealer,
    staged: const [],
    layOffs: const {},
    turnMeldIds: const [],
    turnOpenMin: 0,
    turnFrozen: 0,
  );
}
