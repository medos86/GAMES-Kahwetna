import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/chkobba/online/online_phase.dart';

void main() {
  group('Écran en ligne suit la salle (#1557)', () {
    testWidgets('créateur : reste en attente tant qu\'un seul joueur est là',
        (tester) async {
      final room = StreamController<RoomSnapshot?>();
      addTearDown(room.close);
      await tester.pumpWidget(MaterialApp(
        home: OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.waitingOpponent,
          room: room.stream,
        ),
      ));
      room.add(const RoomSnapshot(players: ['a'], status: 'waiting'));
      await tester.pump();
      expect(find.text('En attente de l\'adversaire…'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    });

    testWidgets('créateur : passe à « Partie lancée » quand l\'adversaire rejoint',
        (tester) async {
      final room = StreamController<RoomSnapshot?>();
      addTearDown(room.close);
      await tester.pumpWidget(MaterialApp(
        home: OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.waitingOpponent,
          room: room.stream,
        ),
      ));
      room.add(const RoomSnapshot(players: ['a', 'b'], status: 'playing'));
      await tester.pump();
      expect(find.text('Partie lancée'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsNothing);
    });

    testWidgets('joueur qui rejoint : passe de « Connexion » à « Partie lancée »',
        (tester) async {
      final room = StreamController<RoomSnapshot?>();
      addTearDown(room.close);
      await tester.pumpWidget(MaterialApp(
        home: OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.connecting,
          room: room.stream,
        ),
      ));
      expect(find.text('Connexion à la partie…'), findsOneWidget);
      room.add(const RoomSnapshot(players: ['a', 'b'], status: 'playing'));
      await tester.pump();
      expect(find.text('Partie lancée'), findsOneWidget);
    });

    testWidgets('sans suivi : l\'écran garde sa phase (pas de régression)',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.waitingOpponent,
        ),
      ));
      expect(find.text('En attente de l\'adversaire…'), findsOneWidget);
    });
  });
}
