import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/round_ack_sync.dart';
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

/// Accords partagés, comme la salle : chaque écoute reçoit l'état courant d'emblée.
class _SharedAcks implements RoundAckStore {
  final Map<int, Set<String>> _acked = {};
  final List<(int, StreamController<Set<String>>)> _watchers = [];

  @override
  Future<void> publish(RoundAckRecord ack) async {
    final set = _acked.putIfAbsent(ack.round, () => <String>{});
    set.add(ack.playerId);
    for (final (round, controller) in _watchers) {
      if (round == ack.round) controller.add(Set.of(set));
    }
  }

  @override
  Stream<Set<String>> watchAcks(int round) {
    late final StreamController<Set<String>> controller;
    controller = StreamController<Set<String>>(
      onListen: () => controller.add(Set.of(_acked[round] ?? const <String>{})),
    );
    _watchers.add((round, controller));
    return controller.stream;
  }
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
  _SharedAcks acks,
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
        acks: acks,
      ),
      targetScore: 11,
    );
  }

  return (controller('alice'), controller('bob'));
}

void main() {
  group('Chkobba en ligne : accord de fin de manche (#1844, #1845)', () {
    test('la manche suivante attend l\'OK des deux joueurs', () {
      fakeAsync((fake) {
        final (alice, bob) = _startRoom(_SharedStore(), _SharedAcks());
        _playRound(fake, alice, bob);
        expect(alice.roundSummary, isNotNull);
        expect(bob.roundSummary, isNotNull);

        alice.continueAfterRound();
        fake.flushMicrotasks();

        // Un seul OK : les deux récapitulatifs restent ouverts, aucune donne.
        expect(alice.roundSummary, isNotNull);
        expect(bob.roundSummary, isNotNull);
        expect(alice.game.round, 1);

        bob.continueAfterRound();
        fake.flushMicrotasks();

        expect(alice.roundSummary, isNull);
        expect(bob.roundSummary, isNull);
        expect(alice.game.round, 2);
        expect(bob.game.round, 2);
        expect(flipState(bob.game).toJson(), alice.game.toJson());
        alice.dispose();
        bob.dispose();
      });
    });

    test('sans OK, fermeture automatique à 10 secondes', () {
      fakeAsync((fake) {
        final (alice, bob) = _startRoom(_SharedStore(), _SharedAcks());
        _playRound(fake, alice, bob);

        // 10 secondes à l'ouverture, moins les 2 secondes laissées passer.
        expect(alice.roundContinueLabel, 'OK (8)');

        fake.elapse(const Duration(seconds: 3));
        expect(alice.roundContinueLabel, 'OK (5)');
        expect(alice.roundSummary, isNotNull);

        fake.elapse(const Duration(seconds: 5));
        fake.flushMicrotasks();

        expect(alice.roundSummary, isNull);
        expect(bob.roundSummary, isNull);
        expect(alice.game.round, 2);
        expect(bob.game.round, 2);
        alice.dispose();
        bob.dispose();
      });
    });

    test('OK répété : la donne part une seule fois', () {
      fakeAsync((fake) {
        final (alice, bob) = _startRoom(_SharedStore(), _SharedAcks());
        _playRound(fake, alice, bob);

        alice.continueAfterRound();
        alice.continueAfterRound();
        fake.flushMicrotasks();
        bob.continueAfterRound();
        fake.flushMicrotasks();

        expect(alice.game.round, 2);
        expect(alice.game.hands[Player.player]!.length, 3);
        alice.dispose();
        bob.dispose();
      });
    });
  });
}
