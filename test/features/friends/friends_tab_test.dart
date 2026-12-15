import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/friends_tab.dart';

Future<void> pumpTab(
  WidgetTester tester, {
  required Stream<List<String>> friends,
  ValueChanged<String>? onRemove,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: FriendsTab(
          friends: friends,
          onRemove: onRemove ?? (_) {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('affiche un indicateur pendant le chargement', (tester) async {
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);
    await pumpTab(tester, friends: controller.stream);
    expect(find.byKey(const Key('friends-loading')), findsOneWidget);
  });

  testWidgets('affiche le message vide sans amis', (tester) async {
    await pumpTab(tester, friends: Stream.value(const []));
    await tester.pump();
    expect(find.byKey(const Key('friends-empty')), findsOneWidget);
    expect(find.byKey(const Key('friend-row')), findsNothing);
  });

  testWidgets('affiche une ligne par ami', (tester) async {
    await pumpTab(tester, friends: Stream.value(const ['alice', 'bob']));
    await tester.pump();
    expect(find.byKey(const Key('friend-row')), findsNWidgets(2));
    expect(find.text('Ami 1'), findsOneWidget);
    expect(find.text('Ami 2'), findsOneWidget);
  });

  testWidgets('Retirer appelle onRemove avec le bon ami', (tester) async {
    String? removed;
    await pumpTab(
      tester,
      friends: Stream.value(const ['alice', 'bob']),
      onRemove: (uid) => removed = uid,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('friend-remove')).last);
    expect(removed, 'bob');
  });

  testWidgets('la liste se met à jour en direct', (tester) async {
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);
    await pumpTab(tester, friends: controller.stream);
    controller.add(const ['alice']);
    await tester.pump();
    expect(find.byKey(const Key('friend-row')), findsOneWidget);
    controller.add(const []);
    await tester.pump();
    expect(find.byKey(const Key('friends-empty')), findsOneWidget);
  });
}
