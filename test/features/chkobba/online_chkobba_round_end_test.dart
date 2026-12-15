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
  group('Chkobba en ligne : la première manche se termine (#1614)', () {
    late _SharedStore store;
    late OnlineChkobbaController alice;
    late OnlineChkobbaController bob;

    setUp(() {
      store = _SharedStore();
      final deck = chkobbaOrderedDeck();
      final start = onlineStartState(deck);
      final seed = onlineRoundSeed(deck);
      alice = OnlineChkobbaController(
        match: OnlineMatch(
          store: store,
          myUid: 'alice',
          seats: _seats,
          state: start,
          roundSeed: seed,
        ),
        targetScore: 11,
      );
      bob = OnlineChkobbaController(
        match: OnlineMatch(
          store: store,
          myUid: 'bob',
          seats: _seats,
          state: start,
          roundSeed: seed,
        ),
        targetScore: 11,
      );
    });

    tearDown(() {
      alice.dispose();
      bob.dispose();
    });

    // Pose la première carte de la main de celui dont c'est le tour.
    Future<void> playOne() async {
      final mover = alice.game.turn == Player.player ? alice : bob;
      final cardId = mover.game.hands[Player.player]!.first.id;
      mover.commitPlayerMove(cardId, null);
      await _settle();
    }

    Future<void> playRound() async {
      // 36 cartes se jouent dans une manche (40 moins les 4 du tapis).
      for (var i = 0; i < 36 && alice.roundSummary == null; i++) {
        await playOne();
      }
    }

    test('les deux appareils affichent la fin de manche', () async {
      await playRound();

      expect(alice.roundSummary, isNotNull);
      expect(bob.roundSummary, isNotNull);
      expect(alice.roundSummary!.state.round, 1);
      expect(
        flipState(bob.roundSummary!.state).toJson(),
        alice.roundSummary!.state.toJson(),
      );
    });

    test('« Continuer » passe les deux appareils à la manche 2', () async {
      await playRound();

      alice.continueAfterRound();
      bob.continueAfterRound();

      expect(alice.roundSummary, isNull);
      expect(bob.roundSummary, isNull);
      expect(alice.game.round, 2);
      expect(bob.game.round, 2);
      expect(alice.game.hands[Player.player]!.length, 3);
      expect(flipState(bob.game).toJson(), alice.game.toJson());
    });

    test('la manche 2 se joue sans blocage', () async {
      await playRound();
      alice.continueAfterRound();
      bob.continueAfterRound();

      await playOne();

      expect(store.sent.last.index, 36);
      expect(alice.game.round, 2);
      expect(flipPlayer(bob.game.turn), alice.game.turn);
    });
  });
}
