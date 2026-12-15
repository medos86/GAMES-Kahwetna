import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Salle en mémoire : les coups écrits sont renvoyés à tous les écouteurs.
class _MemoryMoveStore implements MoveStore {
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

  void push(List<MoveRecord> moves) => _controller.add(moves);
}

/// Écriture bloquée jusqu'à [gate] : permet de voir l'état avant confirmation.
class _GatedStore implements MoveStore {
  _GatedStore(this.gate);

  final Completer<void> gate;
  final List<MoveRecord> sent = [];

  @override
  Future<void> append(MoveRecord move) async {
    await gate.future;
    sent.add(move);
  }

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}

/// Salle qui note à partir de quel index chaque écoute démarre (#1691).
class _FromStore extends _MemoryMoveStore {
  final List<int> froms = [];

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) {
    froms.add(index);
    return super.watchMovesFrom(index);
  }
}

const _seats = {'alice': Player.player, 'bob': Player.opponent};

/// Donne fixe : Alice a 7 d'épées, 10 de bâtons, 9 de coupes ; c'est son tour.
/// Table : 3 d'épées, 4 de bâtons, 2 de coupes, 5 de deniers, 1 d'épées, 6 de coupes.
OnlineMatch _match(_MemoryMoveStore store) => OnlineMatch(
      store: store,
      myUid: 'alice',
      seats: _seats,
      state: chkobbaDemoChoiceState(),
    );

void main() {
  group('Écoute incrémentale (#1691)', () {
    test('démarre à 0 au premier écoute', () {
      final store = _FromStore();
      final sub = _match(store).listen();
      addTearDown(sub.cancel);
      expect(store.froms, [0]);
    });

    test('après un coup, demande seulement les coups suivants', () async {
      final store = _FromStore();
      final match = _match(store);
      expect(await match.play('epees-7', ['epees-3', 'batons-4']), isNull);
      final sub = match.listen();
      addTearDown(sub.cancel);
      expect(store.froms, [1]);
    });
  });

  group('Coup local : vérifié avant envoi (#1346)', () {
    test('coup légal : accepté, envoyé, tour passé', () async {
      final store = _MemoryMoveStore();
      final match = _match(store);
      final rejection = await match.play('epees-7', ['epees-3', 'batons-4']);
      expect(rejection, isNull);
      expect(store.sent.single.cardId, 'epees-7');
      expect(match.state.turn, Player.opponent);
      expect(match.applied, 1);
    });

    test('mauvaise somme : refusé, rien n\'est envoyé', () async {
      final store = _MemoryMoveStore();
      final match = _match(store);
      final rejection = await match.play('epees-7', ['epees-3', 'coupes-2']);
      expect(rejection, MoveRejection.illegalCapture);
      expect(store.sent, isEmpty);
      expect(match.state.turn, Player.player);
    });

    test('pose sans prendre alors qu\'une prise existe : permise', () async {
      final store = _MemoryMoveStore();
      final match = _match(store);
      final rejection = await match.play('epees-7', []);
      expect(rejection, isNull);
      expect(store.sent.single.tableIds, isEmpty);
      expect(match.state.turn, Player.opponent);
    });

    test('carte à une seule prise : jouée en envoyant sa prise', () async {
      final store = _MemoryMoveStore();
      final match = _match(store);
      final rejection = await match.play('epees-7', ['epees-3', 'batons-4']);
      expect(rejection, isNull);
      expect(store.sent, hasLength(1));
    });

    test('carte absente de la main : refusé', () async {
      final store = _MemoryMoveStore();
      final match = _match(store);
      final rejection = await match.play('deniers-3', ['epees-3']);
      expect(rejection, MoveRejection.cardNotInHand);
    });

    test('hors de son tour : refusé', () async {
      final store = _MemoryMoveStore();
      final match = OnlineMatch(
        store: store,
        myUid: 'bob',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      );
      final rejection = await match.play('deniers-1', ['epees-1']);
      expect(rejection, MoveRejection.notYourTurn);
      expect(store.sent, isEmpty);
    });

    test('échec d\'envoi : retour à l\'état précédent', () async {
      final failing = _FailingStore();
      final match = OnlineMatch(
        store: failing,
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      );
      await expectLater(
        match.play('epees-7', ['epees-3', 'batons-4']),
        throwsA(isA<StateError>()),
      );
      expect(match.state.turn, Player.player);
      expect(match.applied, 0);
    });
  });

  group('Coup local : affiché avant l\'envoi (#1676)', () {
    test('onMove part avant la confirmation de l\'écriture', () async {
      final gate = Completer<void>();
      final store = _GatedStore(gate);
      final match = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      );
      var displayed = false;
      match.onMove = (who, cardId, result) => displayed = true;

      final sent = match.play('epees-7', ['epees-3', 'batons-4']);
      expect(displayed, isTrue, reason: 'affiché sans attendre le serveur');
      expect(match.state.turn, Player.opponent);
      expect(store.sent, isEmpty, reason: 'écriture encore en attente');

      gate.complete();
      expect(await sent, isNull);
      expect(store.sent.single.cardId, 'epees-7');
    });

    test('échec d\'envoi : état rétabli après l\'affichage', () async {
      final match = OnlineMatch(
        store: _FailingStore(),
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      );
      var shown = 0;
      match.onMove = (who, cardId, result) => shown++;
      await expectLater(
        match.play('epees-7', ['epees-3', 'batons-4']),
        throwsA(isA<StateError>()),
      );
      expect(shown, 1);
      expect(match.state.turn, Player.player);
      expect(match.applied, 0);
    });
  });

  group('Coups reçus : ordre et légalité (#1346)', () {
    test('coup adverse légal : appliqué', () {
      final store = _MemoryMoveStore();
      final match = _match(store)
        ..state = applyMove(
          chkobbaDemoChoiceState(),
          Player.player,
          'epees-7',
          ['epees-3', 'batons-4'],
        )
        ..applied = 1;
      match.receive([
        const MoveRecord(
          index: 1,
          playerId: 'bob',
          cardId: 'deniers-1',
          tableIds: ['epees-1'],
        ),
      ]);
      expect(match.applied, 2);
      expect(match.state.turn, Player.player);
    });

    test('coup adverse illégal : signalé, non appliqué', () {
      Object? reported;
      final store = _MemoryMoveStore();
      final match = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
        onIllegal: (error) => reported = error,
      )
        ..state = applyMove(
          chkobbaDemoChoiceState(),
          Player.player,
          'epees-7',
          ['epees-3', 'batons-4'],
        )
        ..applied = 1;
      match.receive([
        const MoveRecord(
          index: 1,
          playerId: 'bob',
          cardId: 'deniers-8',
          tableIds: ['deniers-5'],
        ),
      ]);
      expect(reported, isA<StateError>());
      expect(match.applied, 1);
    });

    test('coups hors ordre : attente, puis application dans l\'ordre', () {
      final store = _MemoryMoveStore();
      final match = _match(store)
        ..state = applyMove(
          chkobbaDemoChoiceState(),
          Player.player,
          'epees-7',
          ['epees-3', 'batons-4'],
        )
        ..applied = 1;
      // Le coup 2 (Alice, 9 de coupes, aucune prise possible) arrive avant le coup 1 de Bob.
      match.receive([
        const MoveRecord(
          index: 2,
          playerId: 'alice',
          cardId: 'coupes-9',
          tableIds: [],
        ),
      ]);
      expect(match.applied, 1);

      match.receive([
        const MoveRecord(
          index: 1,
          playerId: 'bob',
          cardId: 'deniers-1',
          tableIds: ['epees-1'],
        ),
        const MoveRecord(
          index: 2,
          playerId: 'alice',
          cardId: 'coupes-9',
          tableIds: [],
        ),
      ]);
      expect(match.applied, 3);
    });

    test('coup d\'un identifiant inconnu : signalé', () {
      Object? reported;
      final store = _MemoryMoveStore();
      final match = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
        onIllegal: (error) => reported = error,
      );
      match.receive([
        const MoveRecord(
          index: 0,
          playerId: 'mallory',
          cardId: 'epees-7',
          tableIds: [],
        ),
      ]);
      expect(reported, isA<StateError>());
      expect(match.applied, 0);
    });
  });

  group('Format d\'un coup (#1346)', () {
    test('deux joueurs : même état après un coup (#1560)', () async {
      final store = _MemoryMoveStore();
      final alice = _match(store);
      final bob = OnlineMatch(
        store: store,
        myUid: 'bob',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      );
      final bobListen = bob.listen();
      addTearDown(bobListen.cancel);

      final rejection = await alice.play('epees-7', ['epees-3', 'batons-4']);
      expect(rejection, isNull);
      await Future<void>.delayed(Duration.zero);
      expect(bob.applied, alice.applied);
      expect(bob.state.toJson(), alice.state.toJson());
    });

    test('aller-retour JSON', () {
      const move = MoveRecord(
        index: 3,
        playerId: 'alice',
        cardId: 'epees-7',
        tableIds: ['epees-3', 'batons-4'],
      );
      final back = MoveRecord.fromJson(move.toJson());
      expect(back.index, 3);
      expect(back.tableIds, ['epees-3', 'batons-4']);
    });

    test('donnée mal formée : refusée', () {
      expect(
        () => MoveRecord.fromJson({'index': 'un', 'playerId': 'alice'}),
        throwsFormatException,
      );
    });
  });
}

/// Magasin qui échoue à l'envoi.
class _FailingStore implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async => throw StateError('réseau');

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}
