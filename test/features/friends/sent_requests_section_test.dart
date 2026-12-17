// Demandes envoyées (issue annulation) : une ligne par demande, « Annuler » la retire.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/sent_requests_section.dart';

void main() {
  testWidgets('une ligne par demande', (tester) async {
    final sent = StreamController<List<String>>();
    addTearDown(sent.close);
    final cancelled = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SentRequestsSection(sent: sent.stream, onCancel: cancelled.add),
        ),
      ),
    );
    sent.add(['bob', 'dan']);
    await tester.pump();
    expect(find.byKey(const Key('sent-request-row')), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('sent-request-cancel')).first);
    await tester.pump();
    expect(cancelled, ['bob']);
  });

  testWidgets('rien à afficher sans demande envoyée', (tester) async {
    final sent = StreamController<List<String>>();
    addTearDown(sent.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SentRequestsSection(sent: sent.stream, onCancel: (_) {}),
        ),
      ),
    );
    sent.add(const []);
    await tester.pump();
    expect(find.byKey(const Key('sent-requests-title')), findsNothing);
  });
}
