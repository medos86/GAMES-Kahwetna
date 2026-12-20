// Belote : animation des passes et annonces, et attente des bots et du panneau (#2102).
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/game/coinche.dart';

CoincheController _make() => CoincheController(
      target: 1000,
      difficulty: Difficulty.facile,
      random: () => 0.37,
    );

/// Fait avancer le temps par pas de 50 ms jusqu'à [done] ; renvoie false si jamais atteint.
bool _runUntil(FakeAsync async, bool Function() done) {
  for (var i = 0; i < 1200; i++) {
    if (done()) return true;
    async.elapse(const Duration(milliseconds: 50));
  }
  return done();
}

void main() {
  const fx = CoincheController.callFxDuration;

  test('l\'annonce d\'un bot crée une animation sur sa place', () {
    fakeAsync((async) {
      final c = _make();
      expect(_runUntil(async, () => c.activeCallFx != null), isTrue);
      final active = c.activeCallFx!;
      expect(active.seat, isNot(Seat.south));
      expect(c.round.calls[active.seat], active.action);
      expect(c.callsBusy, isTrue);
    });
  });

  test('le bot attend la fin de l\'animation avant sa prochaine annonce', () {
    fakeAsync((async) {
      final c = _make();
      expect(_runUntil(async, () => c.activeCallFx != null), isTrue);
      final callsDuring = c.round.calls.length;
      final turnDuring = c.round.turn;

      async.elapse(fx - const Duration(milliseconds: 1));
      expect(c.activeCallFx, isNotNull);
      expect(c.round.calls.length, callsDuring);
      expect(c.round.turn, turnDuring);

      async.elapse(const Duration(milliseconds: 1));
      expect(c.activeCallFx, isNull);
      expect(c.callsBusy, isFalse);
    });
  });

  test('les annonces s\'animent une à une, dans l\'ordre', () {
    fakeAsync((async) {
      final c = _make();
      final ids = <int>[];
      for (var i = 0; i < 1200; i++) {
        final active = c.activeCallFx;
        if (active != null && (ids.isEmpty || ids.last != active.id)) {
          ids.add(active.id);
        }
        async.elapse(const Duration(milliseconds: 50));
      }
      expect(ids.length, greaterThanOrEqualTo(2));
      expect(ids, List.generate(ids.length, (i) => i + 1));
    });
  });

  test('l\'annonce du joueur est animée et son tour attend la fin', () {
    fakeAsync((async) {
      final c = _make();
      expect(
        _runUntil(async, () => c.isBiddingTurn && !c.callsBusy),
        isTrue,
      );
      c.callBid(const PassBid());
      expect(c.activeCallFx?.seat, Seat.south);
      expect(c.activeCallFx?.action, const PassBid());
      expect(c.callsBusy, isTrue);
      async.elapse(fx);
      expect(c.callsBusy, isFalse);
    });
  });
}
