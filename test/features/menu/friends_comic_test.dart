import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/friends_screen.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';
import 'package:kahwetne/widgets/comic/halftone_overlay.dart';

void main() {
  // #1816 : l'écran Amis reprend le style BD (trame de points, titre Bangers).
  testWidgets('écran Amis : trame de points et titre Bangers (#1816)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FriendsScreen(
          friends: Stream.value(const ['alice']),
          incoming: Stream.value(const []),
          onRemove: (_) {},
          onAccept: (_) {},
          onDecline: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(HalftoneBackground), findsOneWidget);
    final title = tester.widget<Text>(find.byKey(const Key('friends-title')));
    expect(title.style?.fontFamily, 'Bangers');
  });

  testWidgets('ligne d\'ami en case BD (#1816)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsScreen(
            friends: Stream.value(const ['alice']),
            incoming: Stream.value(const []),
            onRemove: (_) {},
            onAccept: (_) {},
            onDecline: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('friend-row')), findsOneWidget);
    // La clé est posée sur la case elle-même : c'est un ComicPanel.
    expect(
      tester.widget(find.byKey(const Key('friend-row'))),
      isA<ComicPanel>(),
    );
  });
}
