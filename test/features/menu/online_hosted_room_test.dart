import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Salles en mémoire, pour ne pas toucher Firestore dans les tests.
class _FakeGateway implements RoomGateway {
  final Map<String, List<String>> rooms = {};

  @override
  Future<void> deleteRoom(String code) async => rooms.remove(code);

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    if (rooms.containsKey(code)) return false;
    rooms[code] = [uid];
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    final players = rooms[code];
    final outcome = decideJoin(players, uid);
    if (outcome == JoinOutcome.joined) rooms[code] = [...players!, uid];
    return outcome;
  }
}

void main() {
  late StreamController<RoomSnapshot?> room;
  late OnlineDeps Function() deps;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    });
    room = StreamController<RoomSnapshot?>.broadcast();
    deps = () => OnlineDeps(
          roomService: RoomService(gateway: _FakeGateway()),
          signIn: () async => 'alice',
          watchRoom: (_) => room.stream,
        );
  });

  tearDown(() => room.close());

  Future<void> pumpPanel(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        home: Scaffold(body: OnlineRoomPanel(deps: deps)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('créer une salle : code et partage restent sur le même écran', (
    tester,
  ) async {
    await pumpPanel(tester);
    await tester.tap(find.byKey(const Key('create-room')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    expect(find.byKey(const Key('invite-share')), findsOneWidget);
    expect(find.byKey(const Key('invite-copy')), findsOneWidget);
    expect(find.byKey(const Key('invite-cancel')), findsOneWidget);
    // Aucun écran de salle n'est ouvert par-dessus le menu.
    expect(find.byType(OnlineChkobbaView), findsNothing);
    expect(find.byKey(const Key('create-room')), findsNothing);
  });

  testWidgets('adversaire arrivé : la partie s\'ouvre', (tester) async {
    await pumpPanel(tester);
    await tester.tap(find.byKey(const Key('create-room')));
    await tester.pumpAndSettle();

    room.add(
      const RoomSnapshot(
        players: ['alice', 'bob'],
        status: 'playing',
        names: ['Sfaxi_Lion', 'Bob'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnlineChkobbaView), findsOneWidget);
  });

  testWidgets('annuler la table : retour au formulaire de salle', (
    tester,
  ) async {
    await pumpPanel(tester);
    await tester.tap(find.byKey(const Key('create-room')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('invite-cancel')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('online-room-code')), findsNothing);
    expect(find.byKey(const Key('create-room')), findsOneWidget);
  });
}
