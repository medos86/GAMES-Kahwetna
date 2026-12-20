// Contrat OnlineGameRules et adaptateur Chkobba (#2045).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/chkobba_online_rules.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/online_game_rules.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Jeu factice : un compteur qui ne doit jamais devenir négatif et se termine à 3.
class _CounterRules implements OnlineGameRules<int, int, String, int> {
  @override
  String? validate(int state, int move) => state + move < 0 ? 'négatif' : null;

  @override
  int apply(int state, int move) => state + move;

  @override
  int stateOf(int result) => result;

  @override
  bool isOver(int state) => state >= 3;
}

void main() {
  group('contrat générique (jeu factice)', () {
    final rules = _CounterRules();

    test('un coup légal est accepté', () {
      expect(rules.validate(1, 1), isNull);
    });

    test('un coup illégal renvoie la raison', () {
      expect(rules.validate(0, -1), 'négatif');
    });

    test('apply produit le nouvel état', () {
      expect(rules.apply(1, 2), 3);
    });

    test('isOver détecte la fin de partie', () {
      expect(rules.isOver(2), isFalse);
      expect(rules.isOver(3), isTrue);
    });
  });

  group('ChkobbaOnlineRules', () {
    const rules = ChkobbaOnlineRules();

    test('un coup hors tour est refusé', () {
      final state = newMatch();
      final notTurn =
          state.turn == Player.player ? Player.opponent : Player.player;
      final card = state.hands[notTurn]!.first.id;
      expect(
        rules.validate(
          state,
          ChkobbaMove(who: notTurn, cardId: card, tableIds: const []),
        ),
        MoveRejection.notYourTurn,
      );
    });

    test('une pose légale est acceptée et retire la carte de la main', () {
      final state = newMatch();
      final who = state.turn;
      final card = state.hands[who]!.first.id;
      final move = ChkobbaMove(who: who, cardId: card, tableIds: const []);

      expect(rules.validate(state, move), isNull);
      final next = rules.apply(state, move).state;
      expect(next.hands[who]!.length, state.hands[who]!.length - 1);
      expect(next.hands[who]!.any((c) => c.id == card), isFalse);
    });

    test('une partie neuve n\'est pas terminée', () {
      expect(rules.isOver(newMatch()), isFalse);
    });

    test('une partie avec un vainqueur est terminée', () {
      final state = newMatch().copyWith(winner: Player.player);
      expect(rules.isOver(state), isTrue);
    });
  });
}
