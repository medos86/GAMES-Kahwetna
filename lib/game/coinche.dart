// Portage de src/app/game/coinche.ts (guide §5.3).
// Dart pur : aucun import Flutter dans lib/game/.
// Mêmes fonctions, même ordre des opérations, mêmes valeurs de retour.
// Une action refusée renvoie l'instance reçue (identical), comme le source.
// Les tris passent par sortedStable : List.sort de Dart n'est pas stable, Array.sort de JS l'est.

import 'dart:math' as math;

import '../core/utils/js_compat.dart';
import 'common.dart';
export 'common.dart' show AiLevel, Suit;

part 'coinche_ai.dart';

part 'coinche_rules.dart';

part 'coinche_mc.dart';

enum Seat { south, west, north, east }

enum Team { ns, ew }

enum CoinchePhase { bidding, playing, done, redeal }

enum CoincheRank {
  seven('7'),
  eight('8'),
  nine('9'),
  ten('10'),
  valet('V'),
  dame('D'),
  roi('R'),
  ace('A');

  const CoincheRank(this.label);

  /// Libellé du source TS : affichage, id de carte (« deniers-V ») et JSON.
  final String label;
}

CoincheRank rankFromLabel(String label) =>
    CoincheRank.values.firstWhere((r) => r.label == label);

const Object _unset = Object();

const firstDealer = Seat.east;
// Règles tunisiennes (https://9hiwa.tn/rules/belote).
const minBid = 90;
const maxBid = 160;

/// Plafond avec le roi et la dame d'atout en main (170 et 180).
const maxBeloteBid = 180;

/// Valeur de l'annonce « Capot » : les huit plis. C'est aussi ses points.
const capotBid = 500;

/// Points de la défense quand un capot annoncé chute.
const capotFailPoints = 410;

/// Points d'une donne hors capot, après arrondi.
const roundedCardPoints = 160;
const handSize = 8;
const totalCardPoints = 162;
const capotPoints = 250;
const belotePoints = 20;
const dixDeDerPoints = 10;
const bidThreshold = 36;

/// Difficile : seuil abaissé (sait gérer ses atouts, voir règle des trois atouts).
const difficileBidThreshold = 34;

const trumpOrder = [
  CoincheRank.seven,
  CoincheRank.eight,
  CoincheRank.dame,
  CoincheRank.roi,
  CoincheRank.ten,
  CoincheRank.ace,
  CoincheRank.nine,
  CoincheRank.valet,
];

/// Ordre des suites d'annonce (#1456) : 7, 8, 9, 10, valet, dame, roi, as.
const sequenceOrder = [
  CoincheRank.seven,
  CoincheRank.eight,
  CoincheRank.nine,
  CoincheRank.ten,
  CoincheRank.valet,
  CoincheRank.dame,
  CoincheRank.roi,
  CoincheRank.ace,
];

const plainOrder = [
  CoincheRank.seven,
  CoincheRank.eight,
  CoincheRank.nine,
  CoincheRank.valet,
  CoincheRank.dame,
  CoincheRank.roi,
  CoincheRank.ten,
  CoincheRank.ace,
];

int _trumpValue(CoincheRank rank) => switch (rank) {
      CoincheRank.seven => 0,
      CoincheRank.eight => 0,
      CoincheRank.nine => 14,
      CoincheRank.ten => 10,
      CoincheRank.valet => 20,
      CoincheRank.dame => 3,
      CoincheRank.roi => 4,
      CoincheRank.ace => 11,
    };

int _plainValue(CoincheRank rank) => switch (rank) {
      CoincheRank.seven => 0,
      CoincheRank.eight => 0,
      CoincheRank.nine => 0,
      CoincheRank.ten => 10,
      CoincheRank.valet => 2,
      CoincheRank.dame => 3,
      CoincheRank.roi => 4,
      CoincheRank.ace => 11,
    };

// ---------------------------------------------------------------------------
// Types
// ---------------------------------------------------------------------------

class CoincheCard {
  const CoincheCard({required this.suit, required this.rank, required this.id});

  factory CoincheCard.fromJson(Map<String, dynamic> json) => CoincheCard(
        suit: Suit.values.byName(json['suit'] as String),
        rank: rankFromLabel(json['rank'] as String),
        id: json['id'] as String,
      );

  final Suit suit;
  final CoincheRank rank;
  final String id;

  Map<String, dynamic> toJson() => {
        'suit': suit.name,
        'rank': rank.label,
        'id': id,
      };

  @override
  bool operator ==(Object other) => other is CoincheCard && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class Play {
  const Play({required this.seat, required this.card});

  factory Play.fromJson(Map<String, dynamic> json) => Play(
        seat: Seat.values.byName(json['seat'] as String),
        card: CoincheCard.fromJson(json['card'] as Map<String, dynamic>),
      );

  final Seat seat;
  final CoincheCard card;

  Map<String, dynamic> toJson() => {'seat': seat.name, 'card': card.toJson()};
}

class Contract {
  const Contract({
    required this.seat,
    required this.value,
    required this.mode,
    required this.multiplier,
  });

  factory Contract.fromJson(Map<String, dynamic> json) => Contract(
        seat: Seat.values.byName(json['seat'] as String),
        value: json['value'] as int,
        mode: Suit.values.byName(json['mode'] as String),
        multiplier: json['multiplier'] as int,
      );

  final Seat seat;
  final int value;
  final Suit mode;

  /// 1 = normal, 2 = contré, 4 = surcoinché.
  final int multiplier;

  Contract withMultiplier(int multiplier) =>
      Contract(seat: seat, value: value, mode: mode, multiplier: multiplier);

  Map<String, dynamic> toJson() => {
        'seat': seat.name,
        'value': value,
        'mode': mode.name,
        'multiplier': multiplier,
      };
}

/// Action d'enchère : union discriminée du source (type "pass" | "bid" | "contre" | "surcoinche").
sealed class BidAction {
  const BidAction();

  factory BidAction.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
        'pass' => const PassBid(),
        'bid' => ValueBid(
            json['value'] as int,
            Suit.values.byName(json['mode'] as String),
          ),
        'contre' => const ContreBid(),
        'surcoinche' => const SurcoincheBid(),
        _ => throw FormatException('Enchère inconnue : ${json['type']}'),
      };

  Map<String, dynamic> toJson();
}

final class PassBid extends BidAction {
  const PassBid();

  @override
  Map<String, dynamic> toJson() => {'type': 'pass'};
}

final class ValueBid extends BidAction {
  const ValueBid(this.value, this.mode);

  final int value;
  final Suit mode;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'bid',
        'value': value,
        'mode': mode.name,
      };
}

final class ContreBid extends BidAction {
  const ContreBid();

  @override
  Map<String, dynamic> toJson() => {'type': 'contre'};
}

final class SurcoincheBid extends BidAction {
  const SurcoincheBid();

  @override
  Map<String, dynamic> toJson() => {'type': 'surcoinche'};
}

class RoundState {
  const RoundState({
    required this.dealer,
    required this.phase,
    required this.hands,
    required this.turn,
    required this.calls,
    required this.contract,
    required this.passes,
    required this.trick,
    required this.tricksPlayed,
    required this.tricksWon,
    required this.pointsWon,
    required this.lastWinner,
    required this.belote,
    this.played = const <CoincheCard>[],
    this.annonces = const {Team.ns: 0, Team.ew: 0},
    this.annonced = const <Seat>{},
    this.lastTrick = const <Play>[],
  });

  factory RoundState.fromJson(Map<String, dynamic> json) => RoundState(
        dealer: Seat.values.byName(json['dealer'] as String),
        phase: CoinchePhase.values.byName(json['phase'] as String),
        hands: {
          for (final e in (json['hands'] as Map<String, dynamic>).entries)
            Seat.values.byName(e.key): _cardsFromJson(e.value),
        },
        turn: _seatOrNull(json['turn']),
        calls: {
          for (final e in (json['calls'] as Map<String, dynamic>).entries)
            Seat.values.byName(e.key): BidAction.fromJson(
              e.value as Map<String, dynamic>,
            ),
        },
        contract: json['contract'] == null
            ? null
            : Contract.fromJson(json['contract'] as Map<String, dynamic>),
        passes: json['passes'] as int,
        trick: [
          for (final p in json['trick'] as List)
            Play.fromJson(p as Map<String, dynamic>),
        ],
        tricksPlayed: json['tricksPlayed'] as int,
        tricksWon: _teamCountsFromJson(json['tricksWon']),
        pointsWon: _teamCountsFromJson(json['pointsWon']),
        lastWinner: _seatOrNull(json['lastWinner']),
        belote: _teamOrNull(json['belote']),
        played: json['played'] == null
            ? const <CoincheCard>[]
            : _cardsFromJson(json['played']),
        annonces: json['annonces'] == null
            ? const {Team.ns: 0, Team.ew: 0}
            : _teamCountsFromJson(json['annonces']),
        annonced: _seatSetFromJson(json['annonced']),
        lastTrick: _playsFromJson(json['lastTrick']),
      );

  final Seat dealer;
  final CoinchePhase phase;
  final Map<Seat, List<CoincheCard>> hands;
  final Seat? turn;
  final Map<Seat, BidAction> calls;
  final Contract? contract;
  final int passes;
  final List<Play> trick;
  final int tricksPlayed;
  final Map<Team, int> tricksWon;
  final Map<Team, int> pointsWon;
  final Seat? lastWinner;
  final Team? belote;

  /// Cartes des plis terminés (#440 : compte des atouts tombés). Vide si absent du JSON.
  final List<CoincheCard> played;

  /// Points d'annonces (tierce, carrés...) par équipe (#1456). Ils comptent pour le contrat.
  final Map<Team, int> annonces;

  /// Sièges ayant déjà annoncé (une seule annonce par siège et par manche).
  final Set<Seat> annonced;

  /// Dernier pli terminé, avec les sièges : sert à répondre aux appels du partenaire (#1472).
  /// Voyage dans l'état de manche déjà envoyé à chaque coup, sans requête réseau en plus.
  final List<Play> lastTrick;

  /// Les champs nullables (turn, contract, lastWinner, belote) se remettent à null
  /// avec une valeur explicite ; omis, ils gardent leur valeur.
  RoundState copyWith({
    CoinchePhase? phase,
    Map<Seat, List<CoincheCard>>? hands,
    Object? turn = _unset,
    Map<Seat, BidAction>? calls,
    Object? contract = _unset,
    int? passes,
    List<Play>? trick,
    int? tricksPlayed,
    Map<Team, int>? tricksWon,
    Map<Team, int>? pointsWon,
    Object? lastWinner = _unset,
    Object? belote = _unset,
    List<CoincheCard>? played,
    Map<Team, int>? annonces,
    Set<Seat>? annonced,
    List<Play>? lastTrick,
  }) {
    return RoundState(
      dealer: dealer,
      phase: phase ?? this.phase,
      hands: hands ?? this.hands,
      turn: identical(turn, _unset) ? this.turn : turn as Seat?,
      calls: calls ?? this.calls,
      contract:
          identical(contract, _unset) ? this.contract : contract as Contract?,
      passes: passes ?? this.passes,
      trick: trick ?? this.trick,
      tricksPlayed: tricksPlayed ?? this.tricksPlayed,
      tricksWon: tricksWon ?? this.tricksWon,
      pointsWon: pointsWon ?? this.pointsWon,
      lastWinner:
          identical(lastWinner, _unset) ? this.lastWinner : lastWinner as Seat?,
      belote: identical(belote, _unset) ? this.belote : belote as Team?,
      played: played ?? this.played,
      annonces: annonces ?? this.annonces,
      annonced: annonced ?? this.annonced,
      lastTrick: lastTrick ?? this.lastTrick,
    );
  }

  Map<String, dynamic> toJson() => {
        'dealer': dealer.name,
        'phase': phase.name,
        'hands': {
          for (final e in hands.entries)
            e.key.name: [for (final c in e.value) c.toJson()],
        },
        'turn': turn?.name,
        'calls': {for (final e in calls.entries) e.key.name: e.value.toJson()},
        'contract': contract?.toJson(),
        'passes': passes,
        'trick': [for (final p in trick) p.toJson()],
        'tricksPlayed': tricksPlayed,
        'tricksWon': _teamCountsToJson(tricksWon),
        'pointsWon': _teamCountsToJson(pointsWon),
        'lastWinner': lastWinner?.name,
        'belote': belote?.name,
        'played': [for (final c in played) c.toJson()],
        'annonces': _teamCountsToJson(annonces),
        'annonced': [for (final s in annonced) s.name],
        'lastTrick': [for (final p in lastTrick) p.toJson()],
      };
}

class CoincheRoundResult {
  const CoincheRoundResult({
    required this.contract,
    required this.made,
    required this.capot,
    required this.points,
    required this.awarded,
  });

  factory CoincheRoundResult.fromJson(Map<String, dynamic> json) =>
      CoincheRoundResult(
        contract: Contract.fromJson(json['contract'] as Map<String, dynamic>),
        made: json['made'] as bool,
        capot: json['capot'] as bool,
        points: _teamCountsFromJson(json['points']),
        awarded: _teamCountsFromJson(json['awarded']),
      );

  final Contract contract;
  final bool made;
  final bool capot;
  final Map<Team, int> points;
  final Map<Team, int> awarded;

  Map<String, dynamic> toJson() => {
        'contract': contract.toJson(),
        'made': made,
        'capot': capot,
        'points': _teamCountsToJson(points),
        'awarded': _teamCountsToJson(awarded),
      };
}

class CoincheMatch {
  const CoincheMatch({
    required this.target,
    required this.scores,
    required this.round,
    required this.winner,
    this.roundHistory = const [],
  });

  factory CoincheMatch.fromJson(Map<String, dynamic> json) => CoincheMatch(
        target: json['target'] as int,
        scores: _teamCountsFromJson(json['scores']),
        round: json['round'] as int,
        winner: _teamOrNull(json['winner']),
        roundHistory: json['roundHistory'] == null
            ? const []
            : [
                for (final r in json['roundHistory'] as List)
                  _teamCountsFromJson(r),
              ],
      );

  final int target;
  final Map<Team, int> scores;
  final int round;
  final Team? winner;

  /// Points gagnés par chaque équipe, manche par manche, dans l'ordre (#1780).
  final List<Map<Team, int>> roundHistory;

  Map<String, dynamic> toJson() => {
        'target': target,
        'scores': _teamCountsToJson(scores),
        'round': round,
        'winner': winner?.name,
        'roundHistory': [for (final r in roundHistory) _teamCountsToJson(r)],
      };
}

// ---------------------------------------------------------------------------
// Helpers JSON
// ---------------------------------------------------------------------------

List<Play> _playsFromJson(Object? raw) {
  if (raw == null) return const <Play>[];
  return [
    for (final p in raw as List) Play.fromJson(p as Map<String, dynamic>),
  ];
}

Set<Seat> _seatSetFromJson(Object? raw) {
  if (raw == null) return const <Seat>{};
  return {for (final n in raw as List) Seat.values.byName(n as String)};
}

List<CoincheCard> _cardsFromJson(Object? raw) => [
      for (final c in raw as List)
        CoincheCard.fromJson(c as Map<String, dynamic>),
    ];

Seat? _seatOrNull(Object? raw) =>
    raw == null ? null : Seat.values.byName(raw as String);

Team? _teamOrNull(Object? raw) =>
    raw == null ? null : Team.values.byName(raw as String);

Map<String, dynamic> _teamCountsToJson(Map<Team, int> counts) => {
      for (final t in Team.values) t.name: counts[t],
    };

Map<Team, int> _teamCountsFromJson(Object? raw) {
  final json = raw as Map<String, dynamic>;
  return {for (final t in Team.values) t: json[t.name] as int};
}
