// #1146 : la dernière carte est jouée seule après 2 s, pas avant.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/game/coinche.dart';

/// Avance la partie jusqu'au tour du joueur avec une seule carte en main.
void reachLastCard(FakeAsync async, CoincheController c) {
  for (var ms = 0; ms < 300000; ms++) {
    if (c.isHumanPlayTurn && c.hand.length == 1) return;
    if (c.isBiddingTurn) {
      if (c.canChooseValue(90)) {
        c.callBid(const ValueBid(90, Suit.coupes));
      } else {
        c.callBid(const PassBid());
      }
    } else if (c.isHumanPlayTurn && c.hand.length > 1) {
      c.playHuman(c.legalIds.first);
    }
    async.elapse(const Duration(milliseconds: 1));
  }
  fail('dernière carte jamais atteinte');
}

void main() {
  test('la dernière carte part après 2 s, pas avant', () {
    fakeAsync((async) {
      final c = CoincheController(
        target: 1000,
        difficulty: Difficulty.moyen,
        random: () => 0.5,
      );
      reachLastCard(async, c);
      // Le tour du joueur a commencé à cet instant (pas de 1 ms).
      async.elapse(const Duration(milliseconds: 1998));
      expect(c.round.hands[Seat.south], hasLength(1));
      async.elapse(const Duration(milliseconds: 2));
      expect(c.round.hands[Seat.south], isEmpty);
      c.dispose();
    });
  });
}
