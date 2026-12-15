import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/friends_screen.dart';

Widget _screen(Stream<List<String>> incoming) {
  return MaterialApp(
    home: FriendsScreen(
      friends: Stream.value(const []),
      incoming: incoming,
      onRemove: (_) {},
      onAccept: (_) {},
      onDecline: (_) {},
    ),
  );
}

void main() {
  testWidgets('affiche le nombre de demandes en attente sur l\'onglet',
      (tester) async {
    await tester.pumpWidget(_screen(Stream.value(const ['alice', 'bob'])));
    await tester.pump();
    expect(find.byKey(const Key('requests-badge')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('n\'affiche aucune pastille sans demande', (tester) async {
    await tester.pumpWidget(_screen(Stream.value(const [])));
    await tester.pump();
    expect(find.byKey(const Key('requests-badge')), findsNothing);
  });

  testWidgets('met à jour la pastille en direct quand une demande arrive',
      (tester) async {
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);
    await tester.pumpWidget(_screen(controller.stream));

    controller.add(const ['alice']);
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    controller.add(const []);
    await tester.pump();
    expect(find.byKey(const Key('requests-badge')), findsNothing);
  });

  testWidgets('la liste des demandes suit la même source que la pastille',
      (tester) async {
    await tester.pumpWidget(_screen(Stream.value(const ['alice'])));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('request-row')), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });
}
