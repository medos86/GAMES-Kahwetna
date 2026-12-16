import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kahwetne/features/chkobba/online/waiting_countdown.dart';

void main() {
  testWidgets('affiche le spinner et le compte à rebours de 60 s', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: WaitingCountdown())),
    );

    expect(find.byKey(const Key('waiting-spinner')), findsOneWidget);
    expect(find.text('Temps restant : 60 s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Temps restant : 59 s'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('appelle onExpired à zéro et affiche « Pas de réponse »', (
    tester,
  ) async {
    var expired = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WaitingCountdown(
            seconds: 2,
            onExpired: () => expired++,
          ),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 2));
    expect(expired, 1);
    expect(find.text('Pas de réponse'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
