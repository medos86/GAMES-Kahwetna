import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/features/friends/invite_feed.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  testWidgets('un défi Domino accepté ouvre la salle Domino (#2237)',
      (tester) async {
    final invite = FriendInvite(
      id: 'alice_domino',
      fromUid: 'alice',
      game: 'domino',
      roomId: 'ROOM1',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    final feed = InviteFeed(
      stream: Stream.value([invite]),
      onDecline: (_) async {},
      onAccept: (_, __) async => 'ROOM1',
    );

    await tester.pumpWidget(MaterialApp(home: MainMenuScreen(invites: feed)));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Rejoindre'));
    await tester.pump();

    final panel = tester.widget<OnlineRoomPanel>(find.byType(OnlineRoomPanel));
    expect(panel.game.id, 'domino');
    expect(panel.openRoomCode, 'ROOM1');
    await tester.pump(const Duration(seconds: 1));
  });
}
