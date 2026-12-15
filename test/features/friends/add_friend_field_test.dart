import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/features/friends/add_friend_field.dart';
import 'package:kahwetne/features/friends/friends_screen.dart';

void main() {
  test('chaque résultat d\'envoi a un message en français', () {
    for (final outcome in SendOutcome.values) {
      expect(addFriendMessage(outcome), isNotEmpty);
    }
    expect(addFriendMessage(SendOutcome.sent), 'Demande envoyée !');
    expect(addFriendMessage(SendOutcome.unknownCode),
        'Aucun joueur avec ce code');
  });

  testWidgets('envoie le code saisi et vide le champ si l\'envoi réussit',
      (tester) async {
    String? sentCode;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddFriendField(
            onSubmit: (code) async {
              sentCode = code;
              return SendOutcome.sent;
            },
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const Key('add-friend-code')),
      '  ab12cd  ',
    );
    await tester.tap(find.byKey(const Key('add-friend-send')));
    await tester.pumpAndSettle();
    expect(sentCode, 'ab12cd');
    expect(find.text('Demande envoyée !'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('add-friend-code')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('affiche le motif quand le code est inconnu', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddFriendField(
            onSubmit: (_) async => SendOutcome.unknownCode,
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('add-friend-code')), 'zz');
    await tester.tap(find.byKey(const Key('add-friend-send')));
    await tester.pumpAndSettle();
    expect(find.text('Aucun joueur avec ce code'), findsOneWidget);
  });

  testWidgets('l\'écran Amis affiche le champ quand un envoi est fourni',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FriendsScreen(
          friends: Stream.value(const []),
          incoming: Stream.value(const []),
          onRemove: (_) {},
          onAccept: (_) {},
          onDecline: (_) {},
          onAddByCode: (_) async => SendOutcome.sent,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('add-friend-code')), findsOneWidget);
  });
}
