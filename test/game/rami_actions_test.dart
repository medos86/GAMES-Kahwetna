import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';
import 'package:kahwetne/game/seeded_random.dart';

/// Joue une partie en ligne entre bots et rend les actions publiées.
({RamiState state, List<RamiAction> actions}) playMatch(
  int seed, {
  int players = 4,
  int? rounds = 3,
}) {
  var state = newSeededMatch(seed, players: players, rounds: rounds);
  final botRandom = seededRandom(seed, const [99]);
  final actions = <RamiAction>[];
  var guard = 0;
  while (state.matchWinner == null && guard++ < 20000) {
    final next = state.phase == RamiPhase.end
        ? const <RamiAction>[RamiNextRound()]
        : aiActions(state, AiLevel.moyen, botRandom);
    if (next.isEmpty) break;
    for (final action in next) {
      final after = applySeededRamiAction(state, action, seed);
      expect(identical(after, state), isFalse, reason: '${action.toJson()}');
      state = after;
      actions.add(action);
    }
  }
  return (state: state, actions: actions);
}

/// Rejoue des actions reçues du réseau (passées par JSON).
RamiState replay(
  int seed,
  List<RamiAction> actions, {
  int players = 4,
  int? rounds = 3,
}) {
  var state = newSeededMatch(seed, players: players, rounds: rounds);
  for (final action in actions) {
    final sent = jsonDecode(jsonEncode(action.toJson()));
    state = applySeededRamiAction(
      state,
      RamiAction.fromJson(sent as Map<String, dynamic>),
      seed,
    );
  }
  return state;
}

void main() {
  for (final players in [2, 3, 4]) {
    test('Rami à $players : partie complète, même état après rejeu', () {
      final played = playMatch(players * 7, players: players);
      final state = played.state;

      expect(state.matchWinner, isNotNull);
      expect(state.players, players);
      expect(state.scores, hasLength(players));
      expect(state.roundHistory.length, greaterThanOrEqualTo(3));
      expect(
        replay(players * 7, played.actions, players: players).toJson(),
        state.toJson(),
      );
    });

    test('Rami à $players : toutes les cartes sont distribuées une fois', () {
      final state = newSeededMatch(5, players: players);
      final ids = [
        for (final hand in state.hands)
          for (final card in hand) card.id,
        for (final card in state.stock) card.id,
      ];
      expect(ids.toSet(), hasLength(108));
      expect(ids, hasLength(108));
      expect(state.stock, hasLength(108 - players * 14));
    });
  }

  test('deux graines donnent deux donnes', () {
    expect(
      newSeededMatch(1).toJson(),
      isNot(newSeededMatch(2).toJson()),
    );
  });

  test('aiStep et aiActions jouent le même coup', () {
    var state = newSeededMatch(3);
    for (var i = 0; i < 60 && state.phase != RamiPhase.end; i++) {
      final step = aiStep(state, AiLevel.moyen, seededRandom(i));
      final random = seededRandom(i);
      var applied = state;
      for (final action in aiActions(state, AiLevel.moyen, random)) {
        applied = applyRamiAction(applied, action, random);
      }
      expect(applied.toJson(), step.toJson());
      state = step;
    }
  });

  group('durée en manches', () {
    RamiState lastDiscard(int round, List<int> scores, int rounds) {
      final base = newSeededMatch(8, players: 2, rounds: rounds);
      final json = base.toJson()
        ..['round'] = round
        ..['scores'] = scores
        ..['phase'] = 'play'
        ..['firstTour'] = false
        ..['opened'] = [true, true]
        ..['hands'] = [
          [const RamiCard(id: 'a', suit: Suit.deniers, rank: 5).toJson()],
          [const RamiCard(id: 'b', suit: Suit.coupes, rank: 5).toJson()],
        ]
        ..['turn'] = 0;
      return applyRamiAction(RamiState.fromJson(json), const RamiDiscard('a'));
    }

    for (final rounds in ramiRoundChoices) {
      test('$rounds manches : le moins de points gagne à la dernière', () {
        expect(lastDiscard(rounds - 1, [0, 0], rounds).matchWinner, isNull);
        expect(lastDiscard(rounds, [200, 0], rounds).matchWinner, 1);
      });
    }

    test('le score cible ne finit pas une partie en manches', () {
      expect(lastDiscard(1, [0, 500], 3).matchWinner, isNull);
    });

    test('égalité : une manche de plus', () {
      // Scores finaux : 5 - 10 = -5 et -10 + 5 = -5.
      final tied = lastDiscard(3, [5, -10], 3);
      expect(tied.scores, [-5, -5]);
      expect(tied.matchWinner, isNull);
      expect(applySeededRamiAction(tied, const RamiNextRound(), 8).round, 4);
    });

    test('une ancienne sauvegarde garde le score cible', () {
      final json = newMatch(150, seededRandom(1)).toJson();
      expect(json.containsKey('rounds'), isFalse);
      final back = RamiState.fromJson(json);
      expect(back.rounds, isNull);
      expect(back.targetScore, 150);
    });

    test('durée ou nombre de joueurs refusés', () {
      expect(() => newMatchFor(rounds: 4), throwsArgumentError);
      expect(() => newMatchFor(players: 5), throwsArgumentError);
      expect(() => newMatchFor(players: 1), throwsArgumentError);
    });
  });

  test('action inconnue ou incomplète refusée', () {
    expect(() => RamiAction.fromJson({'type': 'x'}), throwsFormatException);
    expect(
      () => RamiAction.fromJson({'type': 'discard'}),
      throwsFormatException,
    );
  });
}
