import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/chkobba/online/online_phase.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

Future<void> _pump(WidgetTester tester, OnlineChkobbaView view) {
  return tester.pumpWidget(MaterialApp(home: view));
}

void main() {
  group('Phase de la partie en ligne (#1348)', () {
    test('pas d\'adversaire : attente', () {
      expect(
        onlinePhaseOf(
          opponentJoined: false,
          state: chkobbaDemoChoiceState(),
          me: Player.player,
        ),
        OnlinePhase.waitingOpponent,
      );
    });

    test('adversaire présent, mon tour : à moi de jouer', () {
      expect(
        onlinePhaseOf(
          opponentJoined: true,
          state: chkobbaDemoChoiceState(),
          me: Player.player,
        ),
        OnlinePhase.yourTurn,
      );
    });

    test('adversaire présent, son tour : tour de l\'adversaire', () {
      expect(
        onlinePhaseOf(
          opponentJoined: true,
          state: chkobbaDemoChoiceState(),
          me: Player.opponent,
        ),
        OnlinePhase.opponentTurn,
      );
    });
  });

  group('Écran de jeu en ligne (#1348)', () {
    testWidgets('attente : code de salle affiché', (tester) async {
      await _pump(
        tester,
        const OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.waitingOpponent,
        ),
      );
      expect(find.text('En attente de l\'adversaire…'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    });

    testWidgets('mon tour : pas de code, message de tour', (tester) async {
      await _pump(
        tester,
        const OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.yourTurn,
        ),
      );
      expect(find.text('À vous de jouer'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsNothing);
    });

    testWidgets('tour de l\'adversaire', (tester) async {
      await _pump(
        tester,
        const OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.opponentTurn,
        ),
      );
      expect(find.text('Tour de l\'adversaire'), findsOneWidget);
    });

    testWidgets('fin de partie gagnée', (tester) async {
      await _pump(
        tester,
        const OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.finished,
          iWon: true,
        ),
      );
      expect(find.text('Vous avez gagné !'), findsOneWidget);
    });

    testWidgets('fin de partie perdue', (tester) async {
      await _pump(
        tester,
        const OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.finished,
          iWon: false,
        ),
      );
      expect(find.text('Vous avez perdu'), findsOneWidget);
    });

    testWidgets('fin de partie sans vainqueur connu', (tester) async {
      await _pump(
        tester,
        const OnlineChkobbaView(
          roomCode: 'AB2C',
          phase: OnlinePhase.finished,
        ),
      );
      expect(find.text('Partie terminée'), findsOneWidget);
    });
  });
}
