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

  @override
  Future<void> putCommitment(String playerId, String commitment) async {
    _records[playerId] =
        DealRecord(commitment: commitment, seed: _records[playerId]?.seed);
  }

  @override
  Future<void> putSeed(String playerId, String seedHex) async {
    _records[playerId] = DealRecord(
      commitment: _records[playerId]?.commitment,
      seed: seedHex,
    );
  }

  @override
  Future<Map<String, DealRecord>> readAll() async => Map.of(_records);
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
  Stream<List<MoveRecord>> watchMoves() => _controller.stream;
}

List<String> _ids(List<ChkobbaCard> cards) => [for (final c in cards) c.id];

void main() {
  group('lancement de la Chkobba en ligne (#1570)', () {
    test(
        'deux appareils : même donne, vues de leur place',
        () async {
      final deal = _MemoryDeal();
      final moves = _MemoryMoves();
      const players = ['alice', 'bob'];

      final results = await Future.wait([
        startOnlineChkobba(
          dealStore: deal,
          moveStore: moves,
          myUid: 'alice',
          players: players,
          pollInterval: Duration.zero,
        ),
        startOnlineChkobba(
          dealStore: deal,
          moveStore: moves,
          myUid: 'bob',
          players: players,
          pollInterval: Duration.zero,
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

    test('une donne qui ne se complète jamais lève une erreur', () async {
      await expectLater(
        startOnlineChkobba(
          dealStore: _MemoryDeal(),
          moveStore: _MemoryMoves(),
          myUid: 'alice',
          players: const ['alice', 'bob'],
          pollInterval: Duration.zero,
          maxAttempts: 3,
        ),
        throwsA(isA<TimeoutException>()),
      );
    });
  });
}
