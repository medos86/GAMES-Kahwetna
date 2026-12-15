import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/online_link.dart';
import 'package:kahwetne/core/multiplayer/reconnect_machine.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

const _seats = {'alice': Player.player, 'bob': Player.opponent};

class _NullStore implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async {}

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}

void main() {
  group('Coupure et reprise (#1347)', () {
    test('coupure puis rétablissement avant 10 s : reprise, sans message', () {
      final link = OnlineLink();
      link.onSnapshot(fromCache: true, now: Duration.zero);
      expect(link.machine.state, LinkState.reconnecting);

      link.onSnapshot(fromCache: false, now: const Duration(seconds: 3));
      expect(link.machine.state, LinkState.connected);
      expect(link.userMessage, isNull);
      expect(link.abandoned, isFalse);
    });

    test('les tentatives sont espacées et s\'arrêtent après le délai', () {
      final link = OnlineLink();
      link.onSnapshot(fromCache: true, now: Duration.zero);

      expect(link.nextRetry(Duration.zero), Duration.zero);
      link.onRetryFailed();
      expect(link.nextRetry(Duration.zero), const Duration(seconds: 1));
    });

    test('délai dépassé : partie abandonnée, message affiché', () {
      final link = OnlineLink();
      link.onSnapshot(fromCache: true, now: Duration.zero);

      expect(link.nextRetry(const Duration(seconds: 10)), isNull);
      expect(link.abandoned, isTrue);
      expect(link.userMessage, kReconnectFailedMessage);
    });

    test('reprise : les coups manqués sont rattrapés', () {
      final link = OnlineLink();
      final match = OnlineMatch(
        store: _NullStore(),
        myUid: 'alice',
        seats: _seats,
        state: chkobbaDemoChoiceState(),
      )
        ..state = applyMove(
          chkobbaDemoChoiceState(),
          Player.player,
          'epees-7',
          ['epees-3', 'batons-4'],
        )
        ..applied = 1;

      // Pendant la coupure, le coup 1 de Bob n'arrive pas. Au retour, il arrive.
      link.onSnapshot(fromCache: true, now: Duration.zero);
      link.onSnapshot(fromCache: false, now: const Duration(seconds: 2));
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
  });
}
