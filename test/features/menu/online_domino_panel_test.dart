import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/online_game.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGateway implements RoomGateway {
  @override
  Future<void> deleteRoom(String code) async {}

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async {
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

  testWidgets('Domino en ligne : même écran Amis que Chkobba (#2079)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnlineRoomPanel(
            deps: _deps,
            game: dominoGame,
            friendsScreen: (_) async => const Text('ecran-amis-domino'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('online-friends')), findsOneWidget);
    expect(find.text('ecran-amis-domino'), findsOneWidget);
    // Plus de bouton « Créer une salle » ni de champ de code : tout passe par les amis.
    expect(find.byKey(const Key('domino-room-create')), findsNothing);
    expect(find.byKey(const Key('domino-room-code')), findsNothing);
  });
}
