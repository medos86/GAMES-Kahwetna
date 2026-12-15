import 'dart:async';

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

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('Chkobba en ligne : redonne après la première manche de cartes', () {
    late _SharedStore store;
    late OnlineChkobbaController alice;
    late OnlineChkobbaController bob;

    setUp(() {
      store = _SharedStore();
      final start = onlineStartState(chkobbaOrderedDeck());
      alice = OnlineChkobbaController(
        match: OnlineMatch(
          store: store,
          myUid: 'alice',
          seats: _seats,
          state: start,
        ),
        targetScore: 11,
      );
      bob = OnlineChkobbaController(
        match: OnlineMatch(
          store: store,
          myUid: 'bob',
          seats: _seats,
          state: start,
        ),
        targetScore: 11,
      );
    });

    tearDown(() {
      alice.dispose();
      bob.dispose();
    });

    // Pose la première carte de sa main (sans prise : toujours légal).
    Future<void> playOne() async {
      final mover = alice.game.turn == Player.player ? alice : bob;
      final cardId = mover.game.hands[Player.player]!.first.id;
      mover.commitPlayerMove(cardId, null);
      await _settle();
    }

    test('les deux appareils reçoivent la même nouvelle main', () async {
      for (var i = 0; i < 6; i++) {
        await playOne();
      }
      expect(store.sent.length, 6);
      expect(alice.game.hands[Player.player]!.length, 3);
      expect(alice.game.hands[Player.opponent]!.length, 3);
      expect(
        flipState(bob.game).toJson(),
        alice.game.toJson(),
        reason: 'la redonne doit être identique sur les deux appareils',
      );
    });

    test('après la redonne, les coups sont acceptés et restent synchronisés',
        () async {
      for (var i = 0; i < 8; i++) {
        await playOne();
      }
      expect(store.sent.length, 8, reason: 'chaque coup doit partir');
      expect(
        flipState(bob.game).toJson(),
        alice.game.toJson(),
      );
    });
  });
}
