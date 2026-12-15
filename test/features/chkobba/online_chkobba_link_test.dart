import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/reconnect_machine.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Coups sans réseau : ce test ne porte que sur la coupure.
class _NoMoves implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async {}

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}

/// Fenêtre de reprise courte pour que le test reste rapide.
const _quick = ReconnectPolicy(
  deadline: Duration(milliseconds: 40),
  delays: [Duration(milliseconds: 10)],
);

void main() {
  group('coupure et reprise de la partie en ligne (#1561)', () {
    late StreamController<bool> online;
    late OnlineChkobbaController controller;

    setUp(() {
      online = StreamController<bool>();
      controller = OnlineChkobbaController(
        match: OnlineMatch(
          store: _NoMoves(),
          myUid: 'alice',
          seats: const {'alice': Player.player, 'bob': Player.opponent},
          state: chkobbaDemoChoiceState(),
        ),
        targetScore: 11,
        onlineStatus: online.stream,
        policy: _quick,
      );
    });

    tearDown(() async {
      controller.dispose();
      await online.close();
    });

    test('coupure : reprise puis abandon', () async {
      online.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.reconnecting, isTrue);
      expect(controller.linkMessage, isNull);

      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(controller.reconnecting, isFalse);
      expect(controller.linkMessage, kReconnectFailedMessage);
    });

    test('retour du réseau : la coupure disparaît', () async {
      online.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      online.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(controller.reconnecting, isFalse);
      expect(controller.linkMessage, isNull);
    });
  });
}
