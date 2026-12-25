// Composants de l'écran de préparation (#2206).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/save_summary.dart';
import 'package:kahwetne/widgets/setup/game_hero.dart';
import 'package:kahwetne/widgets/setup/resume_card.dart';
import 'package:kahwetne/widgets/setup/section_divider.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  test('SaveSummary lit scores et objectif', () {
    final s = SaveSummary.fromJson({
      'targetScore': 21,
      'scores': {'player': 7, 'opponent': 4},
    });
    expect(s.hasScore, isTrue);
    expect([s.myScore, s.opponentScore, s.target], [7, 4, 21]);
  });

  test('SaveSummary tolère une sauvegarde abîmée', () {
    final s = SaveSummary.fromJson({'scores': 'x', 'targetScore': null});
    expect(s.hasScore, isFalse);
    expect(s.target, isNull);
  });

  testWidgets('GameHero affiche le nom, avec ou sans mascotte', (tester) async {
    await tester.pumpWidget(_host(const GameHero(title: 'Chkobba')));
    expect(find.text('CHKOBBA'), findsNWidgets(2));
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(
      _host(
        const GameHero(
          title: 'Chkobba',
          mascotAsset: 'assets/images/mascots/chkobba.png',
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('ResumeCard affiche le score et reprend', (tester) async {
    var resumed = 0;
    await tester.pumpWidget(
      _host(
        ResumeCard(
          summary: const SaveSummary(myScore: 7, opponentScore: 4, target: 11),
          levelLabel: 'Moyen',
          onResume: () => resumed++,
        ),
      ),
    );
    expect(find.text('7'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Partie en 11 points · Moyen'), findsOneWidget);
    await tester.tap(find.text('Reprendre'));
    await tester.pump();
    expect(resumed, 1);
  });

  testWidgets('ResumeCard sans score lisible : niveau seul', (tester) async {
    await tester.pumpWidget(
      _host(
        ResumeCard(
          summary: const SaveSummary(),
          levelLabel: 'Facile',
          onResume: () {},
        ),
      ),
    );
    expect(find.text('Facile'), findsOneWidget);
    expect(find.text('Vous'), findsNothing);
  });

  testWidgets('SectionDivider affiche le titre en majuscules', (tester) async {
    await tester.pumpWidget(
      _host(const SectionDivider(label: 'Nouvelle partie')),
    );
    expect(find.text('NOUVELLE PARTIE'), findsOneWidget);
  });
}
