import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/requests_tab.dart';

Future<void> pumpTab(
  WidgetTester tester, {
  required Stream<List<String>> incoming,
  ValueChanged<String>? onAccept,
  ValueChanged<String>? onDecline,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RequestsTab(
          incoming: incoming,
          onAccept: onAccept ?? (_) {},
          onDecline: onDecline ?? (_) {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('affiche un indicateur pendant le chargement', (tester) async {
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);
    await pumpTab(tester, incoming: controller.stream);
    expect(find.byKey(const Key('requests-loading')), findsOneWidget);
  });

  testWidgets('affiche le message vide sans demande', (tester) async {
    await pumpTab(tester, incoming: Stream.value(const []));
    await tester.pump();
    expect(find.byKey(const Key('requests-empty')), findsOneWidget);
  });

  testWidgets('affiche une ligne par demande', (tester) async {
    await pumpTab(tester, incoming: Stream.value(const ['alice', 'bob']));
    await tester.pump();
    expect(find.byKey(const Key('request-row')), findsNWidgets(2));
  });

  testWidgets('Accepter et Refuser passent le bon expéditeur', (tester) async {
    String? accepted;
    String? declined;
    await pumpTab(
      tester,
      incoming: Stream.value(const ['alice', 'bob']),
      onAccept: (uid) => accepted = uid,
      onDecline: (uid) => declined = uid,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('request-accept')).last);
    expect(accepted, 'bob');
    await tester.tap(find.byKey(const Key('request-decline')).first);
    expect(declined, 'alice');
  });
}
