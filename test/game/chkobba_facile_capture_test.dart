// Issue #1860 : le niveau facile ne capture qu'environ 60 % du temps quand une prise existe.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Table : un 7 de deniers. Main de l'adversaire : un 7 (capture possible) et un 2 (pas de prise).
ChkobbaState _capturableState() {
  final base = newMatch(targetScore: 11, random: () => 0.5);
  return base.copyWith(
    table: const [ChkobbaCard(suit: Suit.deniers, rank: 7, id: 'table-7')],
    hands: {
      Player.player: const [ChkobbaCard(suit: Suit.coupes, rank: 3, id: 'p-3')],
      Player.opponent: const [
        ChkobbaCard(suit: Suit.epees, rank: 7, id: 'o-7'),
        ChkobbaCard(suit: Suit.batons, rank: 2, id: 'o-2'),
      ],
    },
    deck: const [],
    turn: Player.opponent,
  );
}

void main() {
  group('Chkobba : niveau facile, capture à environ 60 %', () {
    test('avec un tirage bas, le facile capture', () {
      final move = chooseOpponentMove(
        _capturableState(),
        AiLevel.facile,
        random: () => 0.0,
      );
      expect(move.capture, isTrue);
      expect(move.cardId, 'o-7');
    });

    test('avec un tirage haut, le facile ne capture pas et joue une autre carte', () {
      final move = chooseOpponentMove(
        _capturableState(),
        AiLevel.facile,
        random: () => 0.99,
      );
      expect(move.capture, isFalse);
      expect(['o-7', 'o-2'], contains(move.cardId));
    });

    test('taux de capture mesuré proche de 60 %', () {
      final state = _capturableState();
      final rnd = _lcg(42);
      var captures = 0;
      const n = 4000;
      for (var i = 0; i < n; i++) {
        if (chooseOpponentMove(state, AiLevel.facile, random: rnd).capture) {
          captures++;
        }
      }
      final rate = captures / n;
      expect(rate, greaterThan(0.55));
      expect(rate, lessThan(0.65));
    });
  });
}

RandomDouble _lcg(int seed) {
  var s = seed;
  return () {
    s = (s * 1103515245 + 12345) & 0x7fffffff;
    return s / 0x80000000;
  };
}
