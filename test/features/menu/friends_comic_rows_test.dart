import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/add_friend_field.dart';
import 'package:kahwetne/features/friends/friend_code_card.dart';
import 'package:kahwetne/features/friends/requests_tab.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';
import 'package:kahwetne/widgets/comic_button.dart';

void main() {
  // #1816 : les composants restants de l'écran Amis sont aussi en style BD.
  testWidgets('carte du code d\'ami en case BD (#1816)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendCodeCard(code: 'ABC234', onRegenerate: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ComicPanel), findsOneWidget);
    expect(find.text('Copier'), findsOneWidget);
    expect(find.text('Régénérer'), findsOneWidget);
  });

  testWidgets('champ d\'ajout : bouton BD (#1816)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body:
              AddFriendField(onSubmit: (_) async => throw UnimplementedError()),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.widget(find.byKey(const Key('add-friend-send'))),
      isA<ComicButton>(),
    );
  });

  testWidgets('demande d\'ami en case BD (#1816)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RequestsTab(
            incoming: Stream.value(const ['alice']),
            onAccept: (_) {},
            onDecline: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('request-row')), findsOneWidget);
    expect(
      tester.widget(find.byKey(const Key('request-row'))),
      isA<ComicPanel>(),
    );
  });
}
