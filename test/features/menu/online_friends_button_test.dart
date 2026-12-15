import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Salles en mémoire : aucun appel Firestore dans ce test.
class _FakeGateway implements RoomGateway {
  @override
  Future<void> deleteRoom(String code) async {}

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    return JoinOutcome.joined;
  }
}

OnlineDeps _deps() {
  return OnlineDeps(
    roomService: RoomService(gateway: _FakeGateway()),
    signIn: () async => 'alice',
  );
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  testWidgets("l'écran Amis s'affiche directement dans le panneau (#1811)", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnlineRoomPanel(
            deps: _deps,
            friendsScreen: (_) async => const Text('ecran-amis-test'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('online-friends')), findsOneWidget);
    expect(find.text('ecran-amis-test'), findsOneWidget);
    expect(find.text('Amis'), findsNothing);
  });

  testWidgets('une erreur à l\'ouverture d\'Amis affiche un message (#1795)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnlineRoomPanel(
            deps: _deps,
            friendsScreen: (_) async => throw StateError('auth désactivée'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Écran Amis indisponible'), findsOneWidget);
  });

  testWidgets('pas d\'écran Amis sans écran Amis fourni', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnlineRoomPanel(deps: _deps, friendsScreen: null),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('online-friends')), findsNothing);
  });
}
