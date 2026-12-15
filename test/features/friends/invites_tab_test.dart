import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/core/multiplayer/invite_service.dart';
import '../../../lib/features/friends/invites_tab.dart';

final _invite = FriendInvite(
  id: 'a_Chkobba',
  fromUid: 'a',
  game: 'Chkobba',
  roomId: 'r1',
  expiresAt: DateTime(2030),
);

void main() {
  testWidgets('affiche le jeu, Rejoindre et Refuser', (tester) async {
    final accepted = <FriendInvite>[];
    final declined = <FriendInvite>[];
    final controller = StreamController<List<FriendInvite>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvitesTab(
            invites: controller.stream,
            onAccept: accepted.add,
            onDecline: declined.add,
          ),
        ),
      ),
    );
    controller.add([_invite]);
    await tester.pump();

    expect(find.textContaining('Chkobba'), findsOneWidget);
    await tester.tap(find.byKey(const Key('invite-accept')));
    await tester.tap(find.byKey(const Key('invite-decline')));
    await tester.pump();

    expect(accepted, [_invite]);
    expect(declined, [_invite]);
  });

  testWidgets('sans invitation, affiche le message vide', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvitesTab(
            invites: null,
            onAccept: (_) {},
            onDecline: (_) {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('invites-empty')), findsOneWidget);
  });

  testWidgets('flux en erreur : message vide, pas de spinner', (tester) async {
    final controller = StreamController<List<FriendInvite>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvitesTab(
            invites: controller.stream,
            onAccept: (_) {},
            onDecline: (_) {},
          ),
        ),
      ),
    );
    controller.addError(Exception('permission-denied'));
    await tester.pump();

    expect(find.byKey(const Key('invites-loading')), findsNothing);
    expect(find.byKey(const Key('invites-empty')), findsOneWidget);
  });

  testWidgets(
    'flux terminé sans donnée : message vide, pas de spinner',
    (tester) async {
      final controller = StreamController<List<FriendInvite>>();
      addTearDown(controller.close);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InvitesTab(
              invites: controller.stream,
              onAccept: (_) {},
              onDecline: (_) {},
            ),
          ),
        ),
      );
      await controller.close();
      await tester.pump();

      expect(find.byKey(const Key('invites-loading')), findsNothing);
      expect(find.byKey(const Key('invites-empty')), findsOneWidget);
    },
  );
}
