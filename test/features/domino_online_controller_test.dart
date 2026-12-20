import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

/// Salle en mémoire partagée par les deux appareils.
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
  group('Domino en ligne : contrôleur (#2079)', () {
    test("poser une pierre l'envoie à la salle", () async {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'alice',
        players: _players,
        state: _start(),
      );
      final controller = DominoController(
        targetScore: 50,
        difficulty: Difficulty.moyen,
        online: match,
      );
      addTearDown(controller.dispose);
      final tile = controller.playable.first;

      controller.tapTile(tile);
      await Future<void>.delayed(Duration.zero);

      expect(store.moves.single.tileId, tile.id);
      expect(controller.game.chain.single.id, tile.id);
    });

    test("un coup adverse reçu s'affiche du point de vue du joueur", () {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final bob = DominoOnlineMatch(
        store: store,
        myUid: 'bob',
        players: _players,
        state: _start(),
      );
      final controller = DominoController(
        targetScore: 50,
        difficulty: Difficulty.moyen,
        online: bob,
      );
      addTearDown(controller.dispose);
      final aliceTile = _start().hands[Player.player]!.first.id;

      bob.receive([
        DominoMoveRecord(
          index: 0,
          playerId: 'alice',
          kind: 'play',
          tileId: aliceTile,
          side: 'left',
        ),
      ]);

      expect(controller.game.chain.single.id, aliceTile);
      expect(controller.game.turn, Player.player);
      expect(controller.isAiTurn, isFalse);
    });

    test("piocher en ligne envoie la pioche à la salle", () async {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'alice',
        players: _players,
        state: _start(),
      );
      final controller = DominoController(
        targetScore: 50,
        difficulty: Difficulty.moyen,
        mode: DominoMode.defi,
        online: match,
      );
      addTearDown(controller.dispose);

      controller.drawOrPass();
      await Future<void>.delayed(Duration.zero);

      expect(store.moves.single.kind, 'draw');
      expect(controller.game.hands[Player.player]!.length, 8);
    });

    test("la manche suivante en ligne est donnée par la salle", () {
      final store = _FakeMoveStore();
      addTearDown(store.close);
      final match = DominoOnlineMatch(
        store: store,
        myUid: 'alice',
        players: _players,
        state: _start(),
      );
      final controller = DominoController(
        targetScore: 50,
        difficulty: Difficulty.moyen,
        online: match,
      );
      addTearDown(controller.dispose);

      controller.startNextRound();
      controller.restart();

      expect(store.moves, isEmpty);
      expect(controller.game.round, 1);
    });

    test("sans salle, le contrôleur reste une partie contre l'IA", () {
      final controller = DominoController(
        targetScore: 50,
        difficulty: Difficulty.moyen,
      );
      addTearDown(controller.dispose);

      expect(controller.online, isNull);
      expect(controller.game.hands[Player.player]!.length, 7);
    });
  });
}
