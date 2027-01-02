part of 'coinche.dart';

// Actions de la Coinche (#2362) : tout changement de la partie est un objet
// sérialisable appliqué par le moteur. Même graine et mêmes actions donnent le même état.

sealed class CoincheAction {
  const CoincheAction();

  Map<String, Object?> toJson();

  /// Lève [FormatException] sur une action inconnue ou incomplète.
  static CoincheAction fromJson(Map<String, dynamic> json) {
    switch (json['type']) {
      case 'bid':
        final bid = json['bid'];
        if (bid is Map) {
          return CoincheCall(
            BidAction.fromJson(Map<String, dynamic>.from(bid)),
          );
        }
      case 'play':
        final card = json['card'];
        if (card is String) return CoinchePlayCard(card);
      case 'collect':
        return const CoincheCollect();
      case 'deal':
        return const CoincheDeal();
    }
    throw FormatException('action Coinche inconnue ou incomplète', json);
  }

  @override
  bool operator ==(Object other) =>
      other is CoincheAction &&
      other.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

/// Annonce du joueur dont c'est le tour.
final class CoincheCall extends CoincheAction {
  const CoincheCall(this.bid);

  final BidAction bid;

  @override
  Map<String, Object?> toJson() => {'type': 'bid', 'bid': bid.toJson()};
}

/// Carte jouée par le joueur dont c'est le tour.
final class CoinchePlayCard extends CoincheAction {
  const CoinchePlayCard(this.cardId);

  final String cardId;

  @override
  Map<String, Object?> toJson() => {'type': 'play', 'card': cardId};
}

/// Ramassage du pli complet.
final class CoincheCollect extends CoincheAction {
  const CoincheCollect();

  @override
  Map<String, Object?> toJson() => {'type': 'collect'};
}

/// Donne suivante, après une manche finie ou quatre passes.
final class CoincheDeal extends CoincheAction {
  const CoincheDeal();

  @override
  Map<String, Object?> toJson() => {'type': 'deal'};
}

/// Applique [action] à la manche. Une action refusée renvoie [round] tel quel
/// (identical). [random] ne sert qu'à la donne.
RoundState applyCoincheAction(
  RoundState round,
  CoincheAction action, [
  RandomDouble? random,
]) {
  final turn = round.turn;
  switch (action) {
    case CoincheCall(:final bid):
      return turn == null ? round : placeBid(round, turn, bid);
    case CoinchePlayCard(:final cardId):
      return turn == null ? round : playCard(round, turn, cardId);
    case CoincheCollect():
      return collectTrick(round);
    case CoincheDeal():
      final over = round.phase == CoinchePhase.done ||
          round.phase == CoinchePhase.redeal;
      return over ? dealRound(nextSeat(round.dealer), random) : round;
  }
}

/// Partie complète telle que la rejoue chaque appareil d'une table en ligne : la
/// graine commune fixe toutes les donnes, le score suit la fin de chaque manche.
class CoincheGame {
  const CoincheGame._({
    required this.seed,
    required this.deals,
    required this.match,
    required this.round,
  });

  factory CoincheGame.start(int seed, {int target = 1000}) => CoincheGame._(
        seed: seed,
        deals: 1,
        match: newMatch(target),
        round: dealRound(firstDealer, seededRandom(seed, const [1])),
      );

  final int seed;

  /// Nombre de donnes distribuées, donnes annulées comprises.
  final int deals;
  final CoincheMatch match;
  final RoundState round;

  /// Une action refusée renvoie cette même partie (identical).
  CoincheGame apply(CoincheAction action) {
    final deal = action is CoincheDeal;
    if (match.winner != null) return this;
    final next = applyCoincheAction(
      round,
      action,
      deal ? seededRandom(seed, [deals + 1]) : null,
    );
    if (identical(next, round)) return this;
    final finished =
        next.phase == CoinchePhase.done && round.phase != CoinchePhase.done;
    final result = finished ? scoreRound(next) : null;
    return CoincheGame._(
      seed: seed,
      deals: deal ? deals + 1 : deals,
      match: result == null ? match : applyRound(match, result),
      round: next,
    );
  }
}
