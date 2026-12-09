import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/chkobba/online/online_phase.dart';

void main() {
  group('Écran en ligne suit la salle (#1557)', () {
    testWidgets('créateur attend un adversaire', (tester) async {
      final room = StreamController<RoomSnapshot?>();
      addTearDown(room.close);
      final view = OnlineChkobbaView(
        roomCode: 'AB2C',
        phase: OnlinePhase.waitingOpponent,
        room: room.stream,
      );
      await tester.pumpWidget(MaterialApp(home: view));
      room.add(const RoomSnapshot(players: ['a'], status: 'waiting'));
      await tester.pump();
      expect(find.text('En attente de l\'adversaire…'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    });

    testWidgets('créateur : passe à « Partie lancée »', (tester) async {
      final room = StreamController<RoomSnapshot?>();
      addTearDown(room.close);
      final view = OnlineChkobbaView(
        roomCode: 'AB2C',
        phase: OnlinePhase.waitingOpponent,
        room: room.stream,
      );
      await tester.pumpWidget(MaterialApp(home: view));
      room.add(const RoomSnapshot(players: ['a', 'b'], status: 'playing'));
      await tester.pump();
      expect(find.text('Partie lancée'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsNothing);
    });

    testWidgets('joueur qui rejoint : Connexion → lancée', (tester) async {
      final room = StreamController<RoomSnapshot?>();
      addTearDown(room.close);
      final view = OnlineChkobbaView(
        roomCode: 'AB2C',
        phase: OnlinePhase.connecting,
        room: room.stream,
      );
      await tester.pumpWidget(MaterialApp(home: view));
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

  group('Suivi de salle : état (#1557)', () {
    test('document absent : pas de salle', () {
      expect(roomSnapshotFromData(null), isNull);
    });

    test('un seul joueur : pas lancée', () {
      const room = RoomSnapshot(players: ['a'], status: 'waiting');
      expect(room.started, isFalse);
    });

    test('deux joueurs mais waiting : pas lancée', () {
      const room = RoomSnapshot(players: ['a', 'b'], status: 'waiting');
      expect(room.started, isFalse);
    });

    test('deux joueurs et playing : lancée', () {
      const room = RoomSnapshot(players: ['a', 'b'], status: 'playing');
      expect(room.started, isTrue);
    });
  });
}
