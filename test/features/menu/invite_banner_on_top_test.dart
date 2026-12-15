import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/features/friends/invite_banner.dart';
import 'package:kahwetne/features/friends/invite_feed.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  testWidgets('le bandeau d\'invitation reçoit les taps au-dessus du menu',
      (tester) async {
    var accepted = false;
    final invite = FriendInvite(
      id: 'alice_chkobba',
      fromUid: 'alice',
      game: 'chkobba',
      roomId: 'ROOM1',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    final feed = InviteFeed(
      stream: Stream.value([invite]),
      onDecline: (_) async {},
      onAccept: (_, __) async {
        accepted = true;
        return null;
      },
    );

    await tester.pumpWidget(
      MaterialApp(home: MainMenuScreen(invites: feed)),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(InviteBanner), findsOneWidget);
    // Un tap au centre du bouton doit atteindre le bandeau, pas un widget du menu.
    await tester.tap(find.text('Rejoindre'));
    await tester.pump();
    expect(accepted, isTrue);
  });
}
