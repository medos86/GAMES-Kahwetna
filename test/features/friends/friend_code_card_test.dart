import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/friends/friend_code_card.dart';

void main() {
  testWidgets('affiche le code et régénère', (tester) async {
    var regenerated = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendCodeCard(
            code: 'ABC234',
            onRegenerate: () => regenerated++,
          ),
        ),
      ),
    );
    expect(find.text('ABC234'), findsOneWidget);
    expect(find.text("Mon code d'ami"), findsOneWidget);
    await tester.tap(find.text('Régénérer'));
    expect(regenerated, 1);
  });
}
