// Belote : rien ne joue ni ne s'annonce pendant l'animation de distribution (#2110).
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/game/coinche.dart';

CoincheController makeController() => CoincheController(
      target: 1000,
      difficulty: Difficulty.moyen,
      random: () => 0.5,
    );

void main() {
  test('pendant la distribution, aucun bot ne joue ni n\'annonce', () {
    fakeAsync((async) {
      final c = makeController();
      c.setDealing(true);
      expect(c.dealing, isTrue);
      expect(c.callsBusy, isTrue);
      c.callBid(const PassBid()); // l'humain passe : tour de l'ouest
      expect(c.round.turn, Seat.west);
      // Seule l'animation de l'annonce de l'humain tourne : aucun bot ne joue.
      async.elapse(const Duration(seconds: 5));
      expect(c.round.calls[Seat.west], isNull);
      expect(c.round.turn, Seat.west);
      c.dispose();
    });
  });

  test('à la fin de la distribution, le bot reprend son tour', () {
    fakeAsync((async) {
      final c = makeController();
      c.setDealing(true);
      c.callBid(const PassBid());
      c.setDealing(false);
      expect(c.dealing, isFalse);
      expect(async.pendingTimers, isNotEmpty);
      async.elapse(const Duration(milliseconds: 900));
      expect(c.round.calls[Seat.west], isNotNull);
      c.dispose();
    });
  });

  test('le joueur ne peut pas jouer tant que la distribution dure', () {
    fakeAsync((async) {
      final c = makeController();
      c.setDealing(true);
      expect(c.legalIds, isEmpty);
      c.dispose();
    });
  });
}
