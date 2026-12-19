import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/game_end_card.dart';

// Écran de fin : classement de tous les joueurs avec leur total.
Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 380, child: child))),
    );

void main() {
  testWidgets('affiche le total de chaque joueur, nom et score', (tester) async {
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
