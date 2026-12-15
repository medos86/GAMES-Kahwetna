import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/features/friends/add_friend_field.dart';

void main() {
  testWidgets('affiche « Envoi… » pendant l\'envoi', (tester) async {
    final completer = Completer<SendOutcome>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddFriendField(onSubmit: (_) => completer.future),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('add-friend-code')), 'ab12cd');
    await tester.tap(find.byKey(const Key('add-friend-send')));
    await tester.pump();
    expect(find.text('Envoi…'), findsOneWidget);
    expect(find.text('Envoyer la demande'), findsNothing);

    completer.complete(SendOutcome.sent);
    await tester.pumpAndSettle();
    expect(find.text('Envoyer la demande'), findsOneWidget);
  });

  testWidgets('vide le code aussi quand l\'envoi échoue', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddFriendField(
            onSubmit: (_) async => SendOutcome.unknownCode,
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('add-friend-code')), 'zz99');
    await tester.tap(find.byKey(const Key('add-friend-send')));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('add-friend-code'));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('Aucun joueur avec ce code'), findsOneWidget);
  });
}
