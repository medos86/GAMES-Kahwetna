import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/game_end_card.dart';

// Écran de fin : classement de tous les joueurs avec leur total.
Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 380, child: child))),
    );

void main() {
  testWidgets('affiche le total de chaque joueur', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_host(GameEndCard(
      won: true,
      score: '45',
      prefix: 'rami',
      onReplay: () {},
      standings: const [
        GameEndStanding(name: 'Toi', score: '45 pts', winner: true),
        GameEndStanding(name: 'Ali', score: '62 pts'),
        GameEndStanding(name: 'Sami', score: '80 pts'),
      ],
    )));
    expect(find.byKey(const ValueKey('game-end:standings')), findsOneWidget);
    expect(find.text('Toi'), findsOneWidget);
    expect(find.text('45 pts'), findsOneWidget);
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('62 pts'), findsOneWidget);
    expect(find.text('Sami'), findsOneWidget);
    expect(find.text('80 pts'), findsOneWidget);
  });

  testWidgets('avatar affiché si fourni', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_host(GameEndCard(
      won: true,
      score: '1129 – 1033',
      prefix: 'belote',
      onReplay: () {},
      standings: const [
        GameEndStanding(
          name: 'Nous (Nord-Sud)',
          score: '1129',
          winner: true,
          avatarId: 'lion',
        ),
        GameEndStanding(name: 'Eux (Est-Ouest)', score: '1033'),
      ],
    )));
    expect(find.byKey(const ValueKey('game-end:avatar:Nous (Nord-Sud)')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('game-end:avatar:Eux (Est-Ouest)')),
        findsNothing);
    expect(find.text('Nous (Nord-Sud)'), findsOneWidget);
  });

  testWidgets('sans classement, rien de plus à l\'écran', (tester) async {
    await tester.pumpWidget(_host(GameEndCard(
      won: false,
      score: '4 – 11',
      prefix: 'belote',
      onReplay: () {},
    )));
    expect(find.byKey(const ValueKey('game-end:standings')), findsNothing);
  });
}
