import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/core/theme/game_style.dart';
import 'package:kahwetne/features/friends/invite_banner.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';
import 'package:kahwetne/widgets/comic_button.dart';

FriendInvite invite(String id, DateTime expiresAt) {
  return FriendInvite(
    id: id,
    fromUid: 'alice',
    game: 'rami',
    roomId: 'ROOM1',
    expiresAt: expiresAt,
  );
}

Future<void> pumpBanner(
  WidgetTester tester, {
  required List<FriendInvite> invites,
  required DateTime now,
  ValueChanged<FriendInvite>? onAccept,
  ValueChanged<FriendInvite>? onDecline,
  bool hideAccept = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: InviteBanner(
          invites: invites,
          now: now,
          onAccept: hideAccept ? null : (onAccept ?? (_) {}),
          onDecline: onDecline ?? (_) {},
        ),
      ),
    ),
  );
}

void main() {
  final now = DateTime(2026, 12, 14, 12);
  final valid = invite('alice_rami', now.add(const Duration(minutes: 3)));

  testWidgets('sans invitation, rien n\'est affiché', (tester) async {
    await pumpBanner(tester, invites: const [], now: now);
    expect(find.text('Rejoindre'), findsNothing);
    expect(find.text('Refuser'), findsNothing);
  });

  testWidgets('une invitation expirée n\'est pas affichée', (tester) async {
    final late = now.subtract(const Duration(seconds: 1));
    final stale = invite('alice_rami', late);
    await pumpBanner(tester, invites: [stale], now: now);
    expect(find.text('Rejoindre'), findsNothing);
  });

  testWidgets('affiche le jeu, sans pseudo', (tester) async {
    await pumpBanner(tester, invites: [valid], now: now);
    expect(find.text('Un ami t\'invite à jouer au rami'), findsOneWidget);
    expect(find.text('Rejoindre'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
  });

  testWidgets('Rejoindre appelle onAccept avec l\'invitation', (tester) async {
    FriendInvite? accepted;
    await pumpBanner(
      tester,
      invites: [valid],
      now: now,
      onAccept: (i) => accepted = i,
    );
    await tester.tap(find.text('Rejoindre'));
    expect(accepted?.id, 'alice_rami');
  });

  testWidgets('Refuser appelle onDecline avec l\'invitation', (tester) async {
    FriendInvite? declined;
    await pumpBanner(
      tester,
      invites: [valid],
      now: now,
      onDecline: (i) => declined = i,
    );
    await tester.tap(find.text('Refuser'));
    expect(declined?.id, 'alice_rami');
  });

  testWidgets('une valide passe devant une expirée', (tester) async {
    final late = now.subtract(const Duration(seconds: 1));
    final expired = invite('bob_rami', late);
    FriendInvite? accepted;
    await pumpBanner(
      tester,
      invites: [expired, valid],
      now: now,
      onAccept: (i) => accepted = i,
    );
    await tester.tap(find.text('Rejoindre'));
    expect(accepted?.id, 'alice_rami');
  });

  testWidgets('sans onAccept, le bouton Rejoindre est masqué', (tester) async {
    await pumpBanner(tester, invites: [valid], now: now, hideAccept: true);
    expect(find.text('Rejoindre'), findsNothing);
    expect(find.text('Refuser'), findsOneWidget);
  });

  testWidgets('le bandeau est une case BD avec boutons BD', (tester) async {
    await pumpBanner(tester, invites: [valid], now: now);
    expect(find.byType(ComicPanel), findsOneWidget);
    expect(find.byType(ComicButton), findsNWidgets(2));
  });

  testWidgets('le titre DÉFI utilise la police Bangers', (tester) async {
    await pumpBanner(tester, invites: [valid], now: now);
    final title = tester.widget<Text>(find.text('DÉFI !'));
    expect(title.style?.fontFamily, 'Bangers');
  });

  testWidgets('sans onAccept, seul Refuser reste affiché en case BD',
      (tester) async {
    await pumpBanner(tester, invites: [valid], now: now, hideAccept: true);
    expect(find.byType(ComicButton), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
  });

  testWidgets('bandeau : dégradé vert iguane du thème', (tester) async {
    await pumpBanner(tester, invites: [valid], now: now);
    final panel = tester.widget<ComicPanel>(find.byType(ComicPanel));
    expect(panel.gradient, GameStyle.current.inviteGradient);
  });

  testWidgets('le texte papier reste lisible sur toute la plage du dégradé',
      (tester) async {
    for (final c in GameStyle.current.inviteGradient) {
      expect(contrastRatio(ComicPalette.paper, c), greaterThanOrEqualTo(4.5));
    }
    expect(
      contrastRatio(ComicPalette.gold, GameStyle.current.inviteGradient.last),
      greaterThanOrEqualTo(3),
    );
  });
}
