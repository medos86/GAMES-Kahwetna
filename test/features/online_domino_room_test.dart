import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/features/domino/online/online_domino_room.dart';
import 'package:kahwetne/game/domino.dart';

class _FakeGateway implements RoomGateway {
  String? createdGameId;
  JoinOutcome joinOutcome = JoinOutcome.joined;

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
  }) async {
    createdGameId = gameId;
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    return joinOutcome;
  }

  @override
  Future<void> deleteRoom(String code) async {}
}

class _FakeMoveStore implements DominoMoveStore {
  @override
  Future<void> append(DominoMoveRecord move) async {}

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) {
    return const Stream<List<DominoMoveRecord>>.empty();
  }
}

DominoOnlineMatch _match() {
  return DominoOnlineMatch(
    store: _FakeMoveStore(),
    myUid: 'alice',
    players: const ['alice', 'bob'],
    state: dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50),
  );
}

OnlineDominoDeps _deps(
  _FakeGateway gateway,
  StreamController<RoomSnapshot?> room,
  DominoOnlineMatch Function() start,
) {
  return OnlineDominoDeps(
    roomService: RoomService(gateway: gateway),
    signIn: () async => 'alice',
    onlineId: () async => 'pid-alice',
    playerName: () async => 'Alice',
    watchRoom: (code) => room.stream,
    start: (code, uid, players) async => start(),
  );
}

/// Laisse passer les microtâches sans attendre une animation qui ne finit jamais.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

Future<void> _pump(
  WidgetTester tester,
  OnlineDominoDeps deps,
  void Function(DominoOnlineMatch) onStarted,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: OnlineDominoRoom(deps: deps, onStarted: onStarted),
      ),
    ),
  );
}

void main() {
  group('salle Domino : chemins d\'erreur (#2079)', () {
    testWidgets(
      'le champ code fonctionne sans Scaffold ni Material parent (#2094)',
      (tester) async {
        final gateway = _FakeGateway();
        final room = StreamController<RoomSnapshot?>.broadcast();
        addTearDown(room.close);
        await tester.pumpWidget(
          MaterialApp(
            home: Column(
              children: [
                OnlineDominoRoom(
                  deps: _deps(gateway, room, _match),
                  onStarted: (_) {},
                ),
              ],
            ),
          ),
        );
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('domino-room-code')), findsOneWidget);
      },
    );

    testWidgets('rejoindre une salle pleine le signale', (tester) async {
      final gateway = _FakeGateway()..joinOutcome = JoinOutcome.full;
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      await _pump(tester, _deps(gateway, room, _match), (_) {});

      final field = find.byKey(const Key('domino-room-code'));
      await tester.enterText(field, 'ABC23');
      await tester.tap(find.byKey(const Key('domino-room-join')));
      await _settle(tester);

      expect(find.text('Salle pleine'), findsOneWidget);
    });

    testWidgets('rejoindre une salle affiche son code', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      await _pump(tester, _deps(gateway, room, _match), (_) {});

      final field = find.byKey(const Key('domino-room-code'));
      await tester.enterText(field, 'ABC23');
      await tester.tap(find.byKey(const Key('domino-room-join')));
      await _settle(tester);

      expect(find.byKey(const Key('domino-room-code-shown')), findsOneWidget);
    });

    testWidgets('une salle d\'un autre jeu est refusée', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      await _pump(tester, _deps(gateway, room, _match), (_) {});

      await tester.tap(find.byKey(const Key('domino-room-create')));
      await _settle(tester);
      room.add(
        const RoomSnapshot(
          players: ['alice'],
          status: 'waiting',
          gameId: 'domino',
        ),
      );
      await _settle(tester);

      expect(find.byKey(const Key('domino-room-error')), findsNothing);
      room.add(const RoomSnapshot(
        players: ['alice', 'bob'],
        status: 'playing',
        gameId: 'chkobba',
      ));
      await _settle(tester);

      expect(find.byKey(const Key('domino-room-error')), findsOneWidget);
    });

    testWidgets('un échec au lancement le signale', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      final deps = OnlineDominoDeps(
        roomService: RoomService(gateway: gateway),
        signIn: () async => 'alice',
        onlineId: () async => 'pid-alice',
        playerName: () async => 'Alice',
        watchRoom: (code) => room.stream,
        start: (code, uid, players) async => throw StateError('réseau'),
      );
      await _pump(tester, deps, (_) {});

      await tester.tap(find.byKey(const Key('domino-room-create')));
      await _settle(tester);
      room.add(const RoomSnapshot(
        players: ['alice', 'bob'],
        status: 'playing',
        gameId: 'domino',
      ));
      await _settle(tester);

      expect(find.byKey(const Key('domino-room-error')), findsOneWidget);
    });

    testWidgets('sans connexion, rien ne part', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      final deps = OnlineDominoDeps(
        roomService: RoomService(gateway: gateway),
        signIn: () async => null,
        onlineId: () async => 'pid-alice',
        playerName: () async => 'Alice',
        watchRoom: (code) => room.stream,
        start: (code, uid, players) async => _match(),
      );
      await _pump(tester, deps, (_) {});

      await tester.tap(find.byKey(const Key('domino-room-create')));
      await _settle(tester);

      expect(gateway.createdGameId, isNull);
      expect(find.byKey(const Key('domino-room-error')), findsOneWidget);
    });
  });

  group('salle Domino en ligne (#2079)', () {
    testWidgets('créer une salle Domino affiche son code', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      await _pump(tester, _deps(gateway, room, _match), (_) {});

      await tester.tap(find.byKey(const Key('domino-room-create')));
      await _settle(tester);

      expect(gateway.createdGameId, 'domino');
      expect(find.byKey(const Key('domino-room-code-shown')), findsOneWidget);
    });

    testWidgets('code invalide refusé sans réseau', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      await _pump(tester, _deps(gateway, room, _match), (_) {});

      await tester.enterText(find.byKey(const Key('domino-room-code')), 'AB');
      await tester.tap(find.byKey(const Key('domino-room-join')));
      await _settle(tester);

      expect(find.text('Code invalide'), findsOneWidget);
    });

    testWidgets('la partie démarre quand la salle est pleine', (tester) async {
      final gateway = _FakeGateway();
      final room = StreamController<RoomSnapshot?>.broadcast();
      addTearDown(room.close);
      DominoOnlineMatch? started;
      await _pump(
        tester,
        _deps(gateway, room, _match),
        (match) => started = match,
      );

      await tester.tap(find.byKey(const Key('domino-room-create')));
      await _settle(tester);
      room.add(
        const RoomSnapshot(
          players: ['alice', 'bob'],
          status: 'playing',
          gameId: 'domino',
        ),
      );
      await _settle(tester);

      expect(started, isNotNull);
    });
  });
}

