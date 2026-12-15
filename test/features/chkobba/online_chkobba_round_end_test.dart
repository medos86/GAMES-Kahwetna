import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_online.dart';
import 'package:kahwetne/game/chkobba_perspective.dart';
import 'package:kahwetne/game/common.dart';

/// Salle partagée : les coups écrits par un appareil arrivent à tous les autres.
class _SharedStore implements MoveStore {
  final List<MoveRecord> sent = [];
  final StreamController<List<MoveRecord>> _controller =
      StreamController<List<MoveRecord>>.broadcast();

  @override
  Future<void> append(MoveRecord move) async {
    sent.add(move);
    _controller.add(List.of(sent));
  }

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => _controller.stream;
}

const _seats = {'alice': Player.player, 'bob': Player.opponent};

/// Laisse passer les messages en attente, et le clignotement d'une prise manquée (1,2 s).
void _pump(FakeAsync fake) {
  fake.flushMicrotasks();
  fake.elapse(const Duration(seconds: 2));
}

/// Pose la première carte de la main de celui dont c'est le tour.
void _playOne(OnlineChkobbaController alice, OnlineChkobbaController bob) {
  final mover = alice.game.turn == Player.player ? alice : bob;
  final cardId = mover.game.hands[Player.player]!.first.id;
  mover.commitPlayerMove(cardId, null);
}

/// Joue jusqu'à la fin de la première manche : 36 cartes (40 moins les 4 du tapis).
void _playRound(
  FakeAsync fake,
  OnlineChkobbaController alice,
  OnlineChkobbaController bob,
) {
  for (var i = 0; i < 36 && alice.roundSummary == null; i++) {
    _playOne(alice, bob);
    _pump(fake);
  }
}

(OnlineChkobbaController, OnlineChkobbaController) _startRoom(
  _SharedStore store,
) {
  final deck = chkobbaOrderedDeck();
  final start = onlineStartState(deck);
  final seed = onlineRoundSeed(deck);
  OnlineChkobbaController controller(String uid) {
    return OnlineChkobbaController(
      match: OnlineMatch(
        store: store,
        myUid: uid,
        seats: _seats,
        state: start,
        roundSeed: seed,
      ),
      targetScore: 11,
    );
  }

  return (controller('alice'), controller('bob'));
}

void main() {
  group('Chkobba en ligne : la première manche se termine (#1614)', () {
    test('les deux appareils affichent la fin de manche', () {
      fakeAsync((fake) {
        final (alice, bob) = _startRoom(_SharedStore());
        _playRound(fake, alice, bob);

        expect(alice.roundSummary, isNotNull);
        expect(bob.roundSummary, isNotNull);
        expect(alice.roundSummary!.state.round, 1);
        expect(
          flipState(bob.roundSummary!.state).toJson(),
          alice.roundSummary!.state.toJson(),
        );
        alice.dispose();
        bob.dispose();
      });
    });

    test('« Continuer » passe les deux appareils à la manche 2', () {
      fakeAsync((fake) {
        final (alice, bob) = _startRoom(_SharedStore());
        _playRound(fake, alice, bob);

        alice.continueAfterRound();
        bob.continueAfterRound();

        expect(alice.roundSummary, isNull);
        expect(bob.roundSummary, isNull);
        expect(alice.game.round, 2);
        expect(bob.game.round, 2);
        expect(alice.game.hands[Player.player]!.length, 3);
        expect(flipState(bob.game).toJson(), alice.game.toJson());
        alice.dispose();
        bob.dispose();
      });
    });

    test('la manche 2 se joue sans blocage', () {
      fakeAsync((fake) {
        final store = _SharedStore();
        final (alice, bob) = _startRoom(store);
        _playRound(fake, alice, bob);
        alice.continueAfterRound();
        bob.continueAfterRound();

        _playOne(alice, bob);
        _pump(fake);

        expect(store.sent.last.index, 36);
        expect(alice.game.round, 2);
        expect(flipPlayer(bob.game.turn), alice.game.turn);
        alice.dispose();
        bob.dispose();
      });
    });
  });
}
