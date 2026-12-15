import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/deal_sync.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_session.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Donne partagée entre deux appareils, sans réseau.
class _MemoryDeal implements DealStore {
  final Map<String, DealRecord> _records = {};
  final List<StreamController<void>> _listeners = [];

  /// Nombre de lectures de la salle (pour vérifier qu'on n'interroge pas en boucle).
  int reads = 0;

  @override
  Stream<void> get changes {
    late final StreamController<void> controller;
    controller = StreamController<void>(
      onListen: () {
        _listeners.add(controller);
        controller.add(null); // état courant, comme un listener Firestore
      },
      onCancel: () => _listeners.remove(controller),
    );
    return controller.stream;
  }

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener.add(null);
    }
  }

  @override
  Future<void> putCommitment(String playerId, String commitment) async {
    _records[playerId] =
        DealRecord(commitment: commitment, seed: _records[playerId]?.seed);
    _notify();
  }

  @override
  Future<void> putSeed(String playerId, String seedHex) async {
    _records[playerId] = DealRecord(
      commitment: _records[playerId]?.commitment,
      seed: seedHex,
    );
    _notify();
  }

  @override
  Future<Map<String, DealRecord>> readAll() async {
    reads++;
    return Map.of(_records);
  }
}

/// Coups partagés entre deux appareils.
class _MemoryMoves implements MoveStore {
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

List<String> _ids(List<ChkobbaCard> cards) => [for (final c in cards) c.id];

void main() {
  group('lancement de la Chkobba en ligne (#1570)', () {
    test('donne partagée : même main, vue de sa place', () async {
      final deal = _MemoryDeal();
      final moves = _MemoryMoves();
      const players = ['alice', 'bob'];

      final results = await Future.wait([
        startOnlineChkobba(
          dealStore: deal,
          moveStore: moves,
          myUid: 'alice',
          players: players,
        ),
        startOnlineChkobba(
          dealStore: deal,
          moveStore: moves,
          myUid: 'bob',
          players: players,
        ),
      ]);
      final alice = results[0];
      final bob = results[1];
      addTearDown(alice.dispose);
      addTearDown(bob.dispose);

      // Ma main chez moi = la main de l'adversaire chez lui, et réciproquement.
      expect(
        _ids(alice.game.hands[Player.player]!),
        _ids(bob.game.hands[Player.opponent]!),
      );
      expect(
        _ids(bob.game.hands[Player.player]!),
        _ids(alice.game.hands[Player.opponent]!),
      );
      expect(_ids(alice.game.table), _ids(bob.game.table));
    });

    test('donne complétée dès que l\'autre écrit, sans interroger', () async {
      final deal = _MemoryDeal();
      final moves = _MemoryMoves();
      const players = ['alice', 'bob'];

      final alice = startOnlineChkobba(
        dealStore: deal,
        moveStore: moves,
        myUid: 'alice',
        players: players,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      // Une lecture pour engager, une pour l'état courant de l'écoute : pas de boucle.
      expect(deal.reads, 2);

      final bob = await startOnlineChkobba(
        dealStore: deal,
        moveStore: moves,
        myUid: 'bob',
        players: players,
      );
      final aliceGame = await alice;
      addTearDown(aliceGame.dispose);
      addTearDown(bob.dispose);
      expect(_ids(aliceGame.game.table), _ids(bob.game.table));
    });

    test('une donne qui ne se complète jamais lève une erreur', () async {
      await expectLater(
        startOnlineChkobba(
          dealStore: _MemoryDeal(),
          moveStore: _MemoryMoves(),
          myUid: 'alice',
          players: const ['alice', 'bob'],
          timeout: const Duration(milliseconds: 50),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });
  });
}
