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

/// Pose la première carte de la main de celui dont c'est le tour.
void _playOne(OnlineChkobbaController alice, OnlineChkobbaController bob) {
  final mover = alice.game.turn == Player.player ? alice : bob;
  final cardId = mover.game.hands[Player.player]!.first.id;
  mover.commitPlayerMove(cardId, null);
}

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('Chkobba en ligne : accord de fin de manche (#1844, #1845)', () {
    test('la manche suivante attend l\'OK des deux joueurs', () async {
      final store = _SharedStore();
      final acks = _SharedAcks();
      final (alice, bob) = _startRoom(store, acks);
      for (var i = 0; i < 36 && alice.roundSummary == null; i++) {
        _playOne(alice, bob);
        await _settle();
      }
      expect(alice.roundSummary, isNotNull);
      expect(bob.roundSummary, isNotNull);

      alice.continueAfterRound();
      await _settle();

      // Un seul accord : les deux récapitulatifs restent ouverts, aucune donne.
      expect(alice.roundSummary, isNotNull);
      expect(bob.roundSummary, isNotNull);
      expect(alice.game.round, 1);

      bob.continueAfterRound();
      await _settle();

      expect(alice.roundSummary, isNull);
      expect(bob.roundSummary, isNull);
      expect(alice.game.round, 2);
      expect(bob.game.round, 2);
      expect(flipState(bob.game).toJson(), alice.game.toJson());
      alice.dispose();
      bob.dispose();
    });

    test('sans OK, fermeture automatique à 10 secondes', () {
      fakeAsync((fake) {
        void pump() {
          fake.flushMicrotasks();
          fake.elapse(Duration.zero);
        }

        final store = _SharedStore();
        final acks = _SharedAcks();
        final (alice, bob) = _startRoom(store, acks);
        for (var i = 0; i < 36 && alice.roundSummary == null; i++) {
          _playOne(alice, bob);
          pump();
        }
        expect(alice.roundSummary, isNotNull);
        expect(alice.roundContinueLabel, 'OK ($kRoundSummarySeconds)');

        fake.elapse(const Duration(seconds: 3));
        expect(alice.roundContinueLabel, 'OK (7)');
        expect(alice.roundSummary, isNotNull);

        fake.elapse(const Duration(seconds: 7));
        pump();

        expect(alice.roundSummary, isNull);
        expect(bob.roundSummary, isNull);
        expect(alice.game.round, 2);
        expect(bob.game.round, 2);
        alice.dispose();
        bob.dispose();
      });
    });

    test('OK répété : la donne part une seule fois', () async {
      final store = _SharedStore();
      final acks = _SharedAcks();
      final (alice, bob) = _startRoom(store, acks);
      for (var i = 0; i < 36 && alice.roundSummary == null; i++) {
        _playOne(alice, bob);
        await _settle();
      }

      alice.continueAfterRound();
      alice.continueAfterRound();
      await _settle();
      bob.continueAfterRound();
      await _settle();

      expect(alice.game.round, 2);
      expect(alice.game.hands[Player.player]!.length, 3);
      alice.dispose();
      bob.dispose();
    });
  });
}
