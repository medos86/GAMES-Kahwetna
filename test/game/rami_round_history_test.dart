// Historique des manches Rami (#1779) : chaque manche terminée ajoute ses points,
// l'historique survit à la manche suivante et à la sauvegarde JSON.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiState _endedRound() {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  final state = base.copyWith(
    phase: RamiPhase.draw,
    turn: 0,
    stock: const [],
    discard: [
      RamiCard(id: 'epees-2', suit: Suit.epees, rank: 2),
      RamiCard(id: 'coupes-3', suit: Suit.coupes, rank: 3),
      RamiCard(id: 'batons-4', suit: Suit.batons, rank: 4),
    ],
    recycles: ramiMaxRecycles,
  );
  return drawStock(state);
}

void main() {
  group('Rami : historique des manches (#1779)', () {
    test('une manche terminée ajoute ses points', () {
      final ended = _endedRound();

      expect(ended.phase, RamiPhase.end);
      expect(ended.roundHistory, [ended.roundResult!.penalties]);
    });

    test('l\'historique survit à la manche suivante', () {
      final ended = _endedRound();
      final next = nextRound(ended, () => 0.0);

      expect(next.roundHistory, ended.roundHistory);
    });

    test('l\'historique survit à la sauvegarde JSON', () {
      final ended = _endedRound();
      final restored = RamiState.fromJson(ended.toJson());

      expect(restored.roundHistory, ended.roundHistory);
    });

    test('une partie sans manche terminée a un historique vide', () {
      final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);

      expect(base.roundHistory, isEmpty);
    });
  });
}
