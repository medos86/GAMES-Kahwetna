import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:kahwetne/game/seeded_random.dart';

void main() {
  test('même graine et mêmes actions : même partie complète', () {
    var game = CoincheGame.start(42, target: 500);
    final botRandom = seededRandom(42, const [99]);
    final actions = <CoincheAction>[];
    var guard = 0;
    while (game.match.winner == null && guard++ < 5000) {
      final round = game.round;
      final action = switch (round.phase) {
        CoinchePhase.done || CoinchePhase.redeal => const CoincheDeal(),
        _ when round.trick.length == 4 => const CoincheCollect(),
        _ => coincheAiAction(round, random: botRandom)!,
      };
      final next = game.apply(action);
      expect(identical(next, game), isFalse, reason: '${action.toJson()}');
      game = next;
      actions.add(action);
    }
    expect(game.match.winner, isNotNull);

    var replayed = CoincheGame.start(42, target: 500);
    for (final action in actions) {
      final sent = jsonDecode(jsonEncode(action.toJson()));
      replayed = replayed.apply(
        CoincheAction.fromJson(sent as Map<String, dynamic>),
      );
    }
    expect(replayed.match.toJson(), game.match.toJson());
    expect(replayed.round.toJson(), game.round.toJson());
    expect(replayed.deals, game.deals);
    // Partie finie : plus rien n'est accepté.
    expect(identical(game.apply(const CoincheDeal()), game), isTrue);
  });

  test('un coup illégal rend la même partie', () {
    final game = CoincheGame.start(1);
    for (final action in const <CoincheAction>[
      CoinchePlayCard('absente'),
      CoincheCollect(),
      CoincheDeal(),
    ]) {
      expect(identical(game.apply(action), game), isTrue);
    }
  });

  test('action inconnue ou incomplète refusée', () {
    expect(() => CoincheAction.fromJson({'type': 'x'}), throwsFormatException);
    expect(
      () => CoincheAction.fromJson({'type': 'play'}),
      throwsFormatException,
    );
  });
}
