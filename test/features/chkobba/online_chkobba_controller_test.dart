import 'dart:async';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_perspective.dart';
import 'package:kahwetne/game/chkobba_turn_clock.dart';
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
  Stream<List<MoveRecord>> watchMoves() => _controller.stream;
}

/// Le créateur de la salle est la place [Player.player] ; le second est [Player.opponent].
const _seats = {'alice': Player.player, 'bob': Player.opponent};

/// Laisse passer les événements asynchrones (envoi, réception).
Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  turnTimerTests();
  group('Chkobba en ligne : deux appareils (#1570)', () {
    late _SharedStore store;
    late OnlineChkobbaController alice;
    late OnlineChkobbaController bob;

    OnlineChkobbaController controllerFor(String uid) =>
        OnlineChkobbaController(
          match: OnlineMatch(
            store: store,
            myUid: uid,
            seats: _seats,
            state: chkobbaDemoChoiceState(),
          ),
          targetScore: 11,
        );

    setUp(() {
      store = _SharedStore();
      alice = controllerFor('alice');
      bob = controllerFor('bob');
    });

    tearDown(() {
      alice.dispose();
      bob.dispose();
    });

    test('créateur : voit la partie dans le repère de la salle', () {
      expect(alice.game.toJson(), chkobbaDemoChoiceState().toJson());
    });

    test('second arrivé : voit la partie avec les joueurs échangés', () {
      expect(
        bob.game.toJson(),
        flipState(chkobbaDemoChoiceState()).toJson(),
      );
    });

    test('coup du créateur : le second le voit, du bon côté', () async {
      alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
      await _settle();
      expect(bob.game.toJson(), flipState(alice.game).toJson());
      expect(alice.game.turn, Player.opponent);
      expect(bob.game.turn, Player.player);
    });

    test('messages selon la place', () async {
      alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
      await _settle();
      expect(alice.feedback, contains('Tu'));
      expect(bob.feedback, contains('adversaire'));
    });

    test('coup hors de son tour : refusé, rien n\'est envoyé', () async {
      alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
      await _settle();
      alice.commitPlayerMove('batons-10', const []);
      await _settle();
      expect(store.sent.length, 1);
      expect(alice.feedback, rejectionText(MoveRejection.notYourTurn));
    });
  });
}

/// Minuteur de tour : à 15 secondes sans coup, le coup au hasard part de l'appareil du joueur.
void turnTimerTests() {
  group('Chkobba en ligne : minuteur de tour (15 s)', () {
    test('temps écoulé : seul le joueur en retard joue le coup automatique',
        () {
      fakeAsync((async) {
        final store = _SharedStore();
        OnlineChkobbaController controllerFor(String uid, int seed) =>
            OnlineChkobbaController(
              match: OnlineMatch(
                store: store,
                myUid: uid,
                seats: _seats,
                state: chkobbaDemoChoiceState(),
              ),
              targetScore: 11,
              random: Random(seed),
            );
        final alice = controllerFor('alice', 1);
        final bob = controllerFor('bob', 2);
        expect(alice.isMyTurn, isTrue);
        expect(bob.isMyTurn, isFalse);

        async.elapse(chkobbaTurnLimit);
        async.flushMicrotasks();

        expect(store.sent.length, 1);
        expect(store.sent.single.playerId, 'alice');
        expect(store.sent.single.auto, isTrue);
        // Le second voit le tour passer, sans avoir joué à la place d'Alice.
        expect(bob.game.turn, Player.player);
        // Les deux appareils reçoivent le même message, selon leur place.
        expect(alice.feedback, contains('Temps écoulé'));
        expect(bob.feedback, contains('adversaire'));

        alice.dispose();
        bob.dispose();
      });
    });

    test('un coup joué à temps relance le minuteur, sans coup automatique',
        () {
      fakeAsync((async) {
        final store = _SharedStore();
        final alice = OnlineChkobbaController(
          match: OnlineMatch(
            store: store,
            myUid: 'alice',
            seats: _seats,
            state: chkobbaDemoChoiceState(),
          ),
          targetScore: 11,
          random: Random(3),
        );
        async.elapse(const Duration(seconds: 10));
        alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 10));
        async.flushMicrotasks();

        // Le coup manuel est parti ; aucun coup automatique n'a suivi.
        expect(store.sent.length, 1);
        expect(store.sent.single.auto, isFalse);
        alice.dispose();
      });
    });
  });
}
