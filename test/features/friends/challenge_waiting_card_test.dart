import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/chkobba/online/waiting_countdown.dart';
import 'package:kahwetne/features/friends/challenge_waiting_card.dart';

Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback onCancel,
  VoidCallback? onExpired,
  String? friendName,
  int seconds = 60,
  bool offline = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChallengeWaitingCard(
          onCancel: onCancel,
          onExpired: onExpired ?? () {},
          friendName: friendName,
          seconds: seconds,
          offline: offline,
        ),
      ),
    ),
  );
}

void main() {
  group('écran d\'attente d\'un défi (#1977)', () {
    testWidgets('compte à rebours et titre affichés, sans spinner',
        (tester) async {
      await _pump(tester, onCancel: () {});
      expect(find.text(Strings.challengeTitle), findsOneWidget);
      expect(find.byKey(const Key('waiting-spinner')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(WaitingCountdown), findsOneWidget);
      expect(find.byKey(const Key('waiting-countdown')), findsOneWidget);
    });

    testWidgets('connexion coupée : message de connexion perdue (#1982)',
        (tester) async {
      await _pump(tester, onCancel: () {}, offline: true);
      expect(find.byKey(const Key('challenge-offline')), findsOneWidget);
      expect(find.text(Strings.connectionLost), findsOneWidget);
    });

    testWidgets('connexion active : pas de message de coupure', (tester) async {
      await _pump(tester, onCancel: () {});
      expect(find.byKey(const Key('challenge-offline')), findsNothing);
    });

    testWidgets('le texte nomme l\'ami défié', (tester) async {
      await _pump(tester, onCancel: () {}, friendName: 'Sami');
      expect(find.text('En attente de Sami…'), findsOneWidget);
    });

    testWidgets('sans pseudo : texte générique', (tester) async {
      await _pump(tester, onCancel: () {});
      expect(find.text(Strings.challengeWaitingAny), findsOneWidget);
    });

    testWidgets('bouton Annuler : appelle onCancel une fois', (tester) async {
      var cancelled = 0;
      await _pump(tester, onCancel: () => cancelled++);
      await tester.tap(find.byKey(const Key('challenge-cancel')));
      await tester.pump();
      expect(cancelled, 1);
    });

    testWidgets('fin du compte à rebours : onExpired est appelé',
        (tester) async {
      var expired = 0;
      await _pump(
        tester,
        onCancel: () {},
        onExpired: () => expired++,
        seconds: 1,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(expired, 1);
    });
  });
}
