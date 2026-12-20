import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

/// Salle en mémoire : même rôle que rooms/{code}/domino_moves.
class _FakeMoveStore implements DominoMoveStore {
  final List<DominoMoveRecord> moves = [];
  final StreamController<List<DominoMoveRecord>> _changes =
      StreamController<List<DominoMoveRecord>>.broadcast();

  Future<void> close() => _changes.close();

  @override
  Future<void> append(DominoMoveRecord move) async {
    moves.add(move);
    _changes.add(List.of(moves));
  }

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) {
    Iterable<DominoMoveRecord> later(List<DominoMoveRecord> all) =>
        all.where((m) => m.index >= index);
    return _changes.stream.map((all) => later(all).toList());
  }
}

const List<String> _players = ['alice', 'bob'];

DominoState _start() {
  return dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50);
}

void main() {
  group('coup de Domino', () {
    test('aller-retour JSON', () {
      const move = DominoMoveRecord(
        index: 2,
        playerId: 'bob',
        kind: 'play',
        tileId: '1-6',
        side: 'right',
      );
      final back = DominoMoveRecord.fromJson(move.toJson());

      expect(back.index, 2);
      expect(back.playerId, 'bob');
      expect(back.kind, 'play');
      expect(back.tileId, '1-6');
      expect(back.side, 'right');
    });

    test("une pioche n'a ni pierre ni côté", () {
      const move = DominoMoveRecord(index: 0, playerId: 'alice', kind: 'draw');

      expect(move.toJson().containsKey('tileId'), isFalse);
      expect(move.toJson().containsKey('side'), isFalse);
    });

    test('un coup mal formé lève FormatException', () {
      const bad = {'index': 'zéro', 'playerId': 'a', 'kind': 'draw'};

      expect(() => DominoMoveRecord.fromJson(bad), throwsFormatException);
    });
  });

  group('partie en ligne', () {
    test("jouer écrit le coup et met l'état à jour", () async {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'alice',
        players: _players,
        state: _start(),
      );
      final tile = match.roomState.hands[Player.player]!.first.id;

      final reason = await match.play(tile, DominoSide.left);

      expect(reason, isNull);
      expect(match.applied, 1);
      expect(match.roomState.chain.single.id, tile);
      expect(store.moves.single.kind, 'play');
      expect(store.moves.single.index, 0);
    });

    test('un coup hors de son tour est refusé sans écriture', () async {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'bob',
        players: _players,
        state: _start(),
      );

      final reason = await match.draw();

      expect(reason, "Ce n'est pas ton tour");
      expect(store.moves, isEmpty);
      expect(match.applied, 0);
    });

    test('deux appareils finissent sur le même état', () async {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final alice = DominoOnlineMatch(
        store: store,
        myUid: 'alice',
        players: _players,
        state: _start(),
      );
      final bob = DominoOnlineMatch(
        store: store,
        myUid: 'bob',
        players: _players,
        state: _start(),
      );
      bob.start();
      final tile = alice.roomState.hands[Player.player]!.first.id;

      await alice.play(tile, DominoSide.left);
      await Future<void>.delayed(Duration.zero);

      expect(bob.applied, 1);
      expect(bob.roomState.chain.single.id, alice.roomState.chain.single.id);
      expect(bob.roomState.turn, alice.roomState.turn);
      await bob.stop();
    });

    test('un coup reçu déjà appliqué est ignoré', () async {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'alice',
        players: _players,
        state: _start(),
      );
      final tile = match.roomState.hands[Player.player]!.first.id;
      await match.play(tile, DominoSide.left);

      match.receive(store.moves);

      expect(match.applied, 1);
    });

    test('un trou dans les index attend le coup manquant', () {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'bob',
        players: _players,
        state: _start(),
      );

      const late = DominoMoveRecord(index: 1, playerId: 'alice', kind: 'pass');

      match.receive(const [late]);

      expect(match.applied, 0);
    });

    test('un coup reçu illégal est signalé et non appliqué', () {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final reasons = <String>[];
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'bob',
        players: _players,
        state: _start(),
        onIllegal: reasons.add,
      );

      const early = DominoMoveRecord(index: 0, playerId: 'bob', kind: 'pass');

      match.receive(const [early]);

      expect(match.applied, 0);
      expect(reasons, ["Ce n'est pas ton tour"]);
    });

    test("la vue masque la main et la pioche de l'adversaire", () {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final bob = DominoOnlineMatch(
        store: store,
        myUid: 'bob',
        players: _players,
        state: _start(),
      );

      final view = bob.viewState;

      expect(view.hands[Player.player]!.length, 7);
      expect(view.hands[Player.player]!.every((t) => t.id != 'hidden'), isTrue);
      final opponent = view.hands[Player.opponent]!;

      expect(opponent.every((t) => t.id == 'hidden'), isTrue);
      expect(view.boneyard.every((t) => t.id == 'hidden'), isTrue);
    });
  });
}
