import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRoomGateway implements RoomGateway {
  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async =>
      true;

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async =>
      JoinOutcome.joined;

  @override
  Future<void> deleteRoom(String code) async {}
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  testWidgets('une invitation acceptée ouvre la salle dès le montage du panneau',
      (tester) async {
    final deps = OnlineDeps(
      roomService: RoomService(gateway: _FakeRoomGateway()),
      signIn: () async => 'uid-bob',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnlineRoomPanel(
            deps: () => deps,
            openRoomCode: 'ABCD23',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(OnlineChkobbaView), findsOneWidget);
  });
}
