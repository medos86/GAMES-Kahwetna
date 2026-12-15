import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kahwetne/features/friends/friends_screen.dart';

// Issue #1832 : l'écran Amis complet n'affiche pas Défier (réservé au panneau
// Chkobba En ligne).
void main() {
  testWidgets('écran Amis sans onInvite : pas de bouton Défier (#1832)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FriendsScreen(
          friends: Stream.value(const ['u1']),
          incoming: Stream.value(const []),
          onRemove: (_) {},
          onAccept: (_) {},
          onDecline: (_) {},
          onInvite: null,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Défier'), findsNothing);
  });
}
