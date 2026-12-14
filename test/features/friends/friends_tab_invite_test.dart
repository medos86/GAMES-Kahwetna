import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/features/friends/friends_tab.dart';

void main() {
  testWidgets('le bouton Inviter envoie l identifiant de l ami', (tester) async {
    final invited = <String>[];
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsTab(
            friends: controller.stream,
            onRemove: (_) {},
            onInvite: invited.add,
          ),
        ),
      ),
    );
    controller.add(['uid_a']);
    await tester.pump();

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();

    expect(invited, ['uid_a']);
  });

  testWidgets('sans onInvite, aucun bouton Inviter n apparaît', (tester) async {
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsTab(
            friends: controller.stream,
            onRemove: (_) {},
          ),
        ),
      ),
    );
    controller.add(['uid_a']);
    await tester.pump();

    expect(find.byKey(const Key('friend-invite')), findsNothing);
    expect(find.byKey(const Key('friend-remove')), findsOneWidget);
  });
}
