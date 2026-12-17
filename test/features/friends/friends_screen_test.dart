import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/friends_screen.dart';

Future<void> pumpScreen(
  WidgetTester tester, {
  Stream<List<String>>? friends,
  Stream<List<String>>? incoming,
  String? code,
  ValueChanged<String>? onAccept,
  ValueChanged<String>? onDecline,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: FriendsScreen(
        friends: friends ?? Stream.value(const []),
        incoming: incoming ?? Stream.value(const []),
        onRemove: (_) {},
        onAccept: onAccept ?? (_) {},
        onDecline: onDecline ?? (_) {},
        code: code,
        onRegenerate: () {},
      ),
    ),
  );
}

void main() {
  testWidgets('affiche les onglets Amis et Demandes', (tester) async {
    await pumpScreen(tester);
    expect(find.byKey(const Key('tab-friends')), findsOneWidget);
    expect(find.byKey(const Key('tab-requests')), findsOneWidget);
  });

  testWidgets('affiche la carte de code quand il est prêt', (tester) async {
    await pumpScreen(tester, code: 'ABC234');
    await tester.pump();
    expect(find.byKey(const Key('friend-code')), findsOneWidget);
    expect(find.text('ABC234'), findsOneWidget);
  });

  testWidgets('n\'affiche pas la carte tant que le code manque',
      (tester) async {
    await pumpScreen(tester);
    await tester.pump();
    expect(find.byKey(const Key('friend-code')), findsNothing);
  });

  testWidgets('passe à l\'onglet Demandes et accepte une demande',
      (tester) async {
    String? accepted;
    await pumpScreen(
      tester,
      incoming: Stream.value(const ['alice']),
      onAccept: (uid) => accepted = uid,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('request-row')), findsOneWidget);
    await tester.tap(find.byKey(const Key('request-accept')));
    expect(accepted, 'alice');
  });

  testWidgets('refuse une demande depuis l\'onglet Demandes', (tester) async {
    String? declined;
    await pumpScreen(
      tester,
      incoming: Stream.value(const ['bob']),
      onDecline: (uid) => declined = uid,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('request-decline')));
    expect(declined, 'bob');
  });

  testWidgets('l\'onglet Demandes affiche le message vide', (tester) async {
    await pumpScreen(tester);
    await tester.pump();
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('requests-empty')), findsOneWidget);
  });

  testWidgets('annule une demande envoyée depuis l\'onglet Demandes', (
    tester,
  ) async {
    String? cancelled;
    await tester.pumpWidget(
      MaterialApp(
        home: FriendsScreen(
          friends: Stream.value(const []),
          incoming: Stream.value(const []),
          onRemove: (_) {},
          onAccept: (_) {},
          onDecline: (_) {},
          sent: Stream.value(const ['dan']),
          onCancelSent: (uid) => cancelled = uid,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sent-requests-title')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sent-request-cancel')));
    expect(cancelled, 'dan');
  });

  testWidgets('pas de section « Demandes envoyées » sans annulation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FriendsScreen(
          friends: Stream.value(const []),
          incoming: Stream.value(const []),
          onRemove: (_) {},
          onAccept: (_) {},
          onDecline: (_) {},
          sent: Stream.value(const ['dan']),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sent-requests-title')), findsNothing);
    expect(find.byKey(const Key('requests-empty')), findsOneWidget);
  });
}
