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

/// Salle injoignable : toute écriture échoue.
class _FailingMoveStore implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async => throw StateError('réseau');

  @override
  Stream<List<MoveRecord>> watchMoves() => const Stream.empty();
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
  opponentPauseTests();
  motionWaitTests();
  forfeitDisplayTests();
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

    test('envoi refusé : le plateau revient à l\'état de la salle', () async {
      final failing = OnlineChkobbaController(
        match: OnlineMatch(
          store: _FailingMoveStore(),
          myUid: 'alice',
          seats: _seats,
          state: chkobbaDemoChoiceState(),
        ),
        targetScore: 11,
      );
      failing.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
      await _settle();
      expect(failing.game.toJson(), chkobbaDemoChoiceState().toJson());
      expect(failing.feedback, 'Coup non envoyé, réessaie');
      failing.dispose();
    });

    test('redonne d\'un coup non envoyé : animée au coup, pas rejouée au retour (#1689)',
        () async {
      // Dernière carte du joueur, paquet non vide, adversaire sans carte : le coup déclenche une redonne.
      final state = ChkobbaState(
        targetScore: 11,
        deck: [
          for (var rank = 1; rank <= 6; rank++)
            ChkobbaCard(suit: Suit.coupes, rank: rank, id: 'coupes-$rank'),
        ],
        hands: {
          Player.player: [
            const ChkobbaCard(suit: Suit.epees, rank: 7, id: 'epees-7'),
          ],
          Player.opponent: [],
        },
        table: [
          const ChkobbaCard(suit: Suit.epees, rank: 3, id: 'epees-3'),
          const ChkobbaCard(suit: Suit.batons, rank: 4, id: 'batons-4'),
        ],
        won: {Player.player: [], Player.opponent: []},
        chkobbas: {Player.player: 0, Player.opponent: 0},
        scores: {Player.player: 0, Player.opponent: 0},
        lastCapturer: null,
        turn: Player.player,
        starter: Player.player,
        round: 1,
        winner: null,
      );
      final failing = OnlineChkobbaController(
        match: OnlineMatch(
          store: _FailingMoveStore(),
          myUid: 'alice',
          seats: _seats,
          state: state,
        ),
        targetScore: 11,
      );
      // Comme l'écran : chaque notification consomme le drapeau de redonne.
      var deals = 0;
      failing.addListener(() {
        if (failing.takeDeal()) deals++;
      });
      failing.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
      expect(deals, 1, reason: 'la donne est animée avec le coup');
      await _settle();
      expect(deals, 1, reason: 'le retour arrière ne rejoue pas la donne');
      failing.dispose();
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
    test('temps écoulé : coup auto du joueur en retard', () {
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

    test('coup à temps : pas de coup automatique', () {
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

/// Affichage immédiat du coup adverse (#1685) : plus de délai de lecture.
void opponentPauseTests() {
  group('Chkobba en ligne : affichage immédiat du coup adverse (#1685)', () {
    test('le coup adverse s\'affiche dès réception, sans délai', () {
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
          opponentMoveDelay: kOpponentMoveDelay,
        );
        final bob = OnlineChkobbaController(
          match: OnlineMatch(
            store: store,
            myUid: 'bob',
            seats: _seats,
            state: chkobbaDemoChoiceState(),
          ),
          targetScore: 11,
          opponentMoveDelay: kOpponentMoveDelay,
        );

        alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
        async.flushMicrotasks();
        expect(kOpponentMoveDelay, Duration.zero);
        expect(bob.game.turn, Player.player);
        expect(bob.game.toJson(), flipState(alice.game).toJson());

        alice.dispose();
        bob.dispose();
      });
    });

    test('le coup local reste immédiat', () {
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
          opponentMoveDelay: kOpponentMoveDelay,
        );
        alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
        async.flushMicrotasks();
        expect(alice.game.turn, Player.opponent);
        alice.dispose();
      });
    });
  });
}

/// Animations (#1678) : un coup adverse ne s'affiche pas tant qu'une animation tourne.
void motionWaitTests() {
  group('Chkobba en ligne : attente des animations (#1678)', () {
    test('le coup adverse attend la fin de l\'animation en cours', () {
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
        );
        final bob = OnlineChkobbaController(
          match: OnlineMatch(
            store: store,
            myUid: 'bob',
            seats: _seats,
            state: chkobbaDemoChoiceState(),
          ),
          targetScore: 11,
          opponentMoveDelay: kOpponentMoveDelay,
        );
        final before = bob.game.toJson();

        bob.beginMotion();
        alice.commitPlayerMove('epees-7', ['epees-3', 'batons-4']);
        async.elapse(kOpponentMoveDelay + const Duration(seconds: 2));
        expect(bob.game.toJson(), before, reason: 'animation en cours');

        bob.endMotion();
        async.elapse(const Duration(milliseconds: 100));
        expect(bob.game.turn, Player.player);

        alice.dispose();
        bob.dispose();
      });
    });
  });
}

/// Forfait annoncé par la salle (#1688) : message selon la place, une seule fois.
void forfeitDisplayTests() {
  group('Chkobba en ligne : affichage du forfait (#1688)', () {
    OnlineChkobbaController controllerFor(String uid) {
      return OnlineChkobbaController(
        match: OnlineMatch(
          store: _SharedStore(),
          myUid: uid,
          seats: _seats,
          state: chkobbaDemoChoiceState(),
        ),
        targetScore: 11,
      );
    }

    test('le gagnant voit la fin de partie avec la victoire', () {
      final alice = controllerFor('alice');
      alice.onForfeit('alice');
      expect(alice.roundSummary?.state.winner, Player.player);
      expect(alice.game.winner, Player.player);
      alice.dispose();
    });

    test('le perdant voit la fin de partie avec la défaite', () {
      final alice = controllerFor('alice');
      alice.onForfeit('bob');
      expect(alice.roundSummary?.state.winner, Player.opponent);
      expect(alice.game.winner, Player.opponent);
      alice.dispose();
    });

    test('le forfait ne s\'applique qu\'une fois', () {
      final alice = controllerFor('alice');
      alice.onForfeit('alice');
      alice.onForfeit('bob');
      expect(alice.roundSummary?.state.winner, Player.player);
      alice.dispose();
    });
  });
}
