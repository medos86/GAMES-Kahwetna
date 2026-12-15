import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/chkobba/online/online_phase.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Coups sans réseau : l'écran ne fait qu'afficher le contrôleur.
class _NoMoves implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async {}

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}

OnlineChkobbaController _controller() => OnlineChkobbaController(
      match: OnlineMatch(
        store: _NoMoves(),
        myUid: 'alice',
        seats: const {'alice': Player.player, 'bob': Player.opponent},
        state: chkobbaDemoChoiceState(),
      ),
      targetScore: 11,
    );

void main() {
  group('écran en ligne : lancement de la partie (#1570)', () {
    testWidgets('salle pleine : le plateau remplace l\'attente',
        (tester) async {
      final snapshots = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(snapshots.close);
      var started = 0;

      await tester.pumpWidget(MaterialApp(
        home: OnlineChkobbaView(
          roomCode: 'ABCD',
          phase: OnlinePhase.waitingOpponent,
          room: snapshots.stream,
          startGame: (players) async {
            started++;
            return _controller();
          },
        ),
      ));
      expect(find.byKey(const Key('online-room-code')), findsOneWidget);

      snapshots.add(const RoomSnapshot(
        players: ['alice', 'bob'],
        status: 'playing',
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('online-scores')), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsNothing);
      expect(started, 1);
    });

    testWidgets('échec du lancement : message clair, pas d\'écran figé',
        (tester) async {
      final snapshots = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(snapshots.close);

      await tester.pumpWidget(MaterialApp(
        home: OnlineChkobbaView(
          roomCode: 'ABCD',
          phase: OnlinePhase.connecting,
          room: snapshots.stream,
          startGame: (players) async => throw StateError('réseau'),
        ),
      ));
      snapshots.add(const RoomSnapshot(
        players: ['alice', 'bob'],
        status: 'playing',
      ));
      await tester.pumpAndSettle();

      expect(
        find.text('Partie impossible à lancer : vérifie le réseau'),
        findsOneWidget,
      );
    });
  });
}
