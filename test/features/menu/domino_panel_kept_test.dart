import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/features/friends/invite_feed.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/online/chkobba_table_cards.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  testWidgets('le panneau Domino reste monté entre Solo et En ligne (#2242)',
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
    await tester.pump(const Duration(seconds: 1));

    final panel = find.byType(OnlineRoomPanel, skipOffstage: false);
    final state = tester.state(panel);
    Future<void> choose(bool online) async {
      tester
          .widget<ChkobbaTableCards>(
            find.byType(ChkobbaTableCards, skipOffstage: false),
          )
          .onChanged(online);
      await tester.pump(const Duration(seconds: 1));
    }

    await choose(false);
    expect(find.byType(OnlineRoomPanel), findsNothing);
    expect(tester.state(panel), same(state));

    await choose(true);
    expect(tester.state(panel), same(state));
  });
}
