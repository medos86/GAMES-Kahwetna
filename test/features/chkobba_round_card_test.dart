import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/widgets/comic_button.dart';

// Issue #295 : le récapitulatif de manche Chkobba est affiché via RoundResultPanel (#526).
ChkobbaState _state({Player? winner}) {
  return ChkobbaState(
    targetScore: 11,
    deck: const [],
    hands: {Player.player: [], Player.opponent: []},
    table: const [],
    won: {Player.player: [], Player.opponent: []},
    chkobbas: {Player.player: 0, Player.opponent: 0},
    scores: {Player.player: 4, Player.opponent: 3},
    lastCapturer: null,
    turn: Player.player,
    starter: Player.player,
    round: 1,
    winner: winner,
  );
}

ChkobbaRoundScore _summary({Player? winner}) {
  return ChkobbaRoundScore(
    state: _state(winner: winner),
    points: {
      Player.player: [const RoundPoint('Cartes', 2)],
      Player.opponent: [const RoundPoint('Deniers', 1)],
    },
  );
}

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets('affiche totaux et objectif', (tester) async {
    await tester.pumpWidget(
      _host(ChkobbaRoundCard(summary: _summary(), onContinue: () {})),
    );

    expect(find.text('Manche 1'), findsOneWidget);
    // +2 (Cartes, joueur) apparaît dans la ligne catégorie et dans le total de manche.
    expect(find.text('+2'), findsNWidgets(2));
    expect(find.text('+1'), findsNWidgets(2));
    expect(find.text('4'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('OBJECTIF 11 POINTS'), findsOneWidget);
  });

  testWidgets(
    'tableau : une ligne par catégorie avec son icône (issue #1304)',
    (tester) async {
      await tester.pumpWidget(
        _host(ChkobbaRoundCard(summary: _summary(), onContinue: () {})),
      );

      for (final label in [
        'Chkobba',
        'Haya · 7♦',
        'Cartes',
        'Deniers',
        'Bermila',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('🎯'), findsOneWidget);
      expect(find.text('7♦'), findsOneWidget);
      expect(find.text('🃏'), findsOneWidget);
      expect(find.text('♦'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Score'), findsOneWidget);
      expect(find.text('Manche'), findsOneWidget);
      // Catégories sans point pour l'un ou l'autre : tiret.
      expect(find.text('–'), findsWidgets);
    },
  );

  testWidgets('Manche suivante déclenche onContinue', (tester) async {
    var continued = 0;
    await tester.pumpWidget(
      _host(
        ChkobbaRoundCard(summary: _summary(), onContinue: () => continued++),
      ),
    );

    await tester.tap(find.text('Manche suivante →'));
    expect(continued, 1);
  });

  testWidgets(
    'partie finie (#1729) : gros score et Rejouer / Quitter',
    (tester) async {
      var replayed = 0;
      await tester.pumpWidget(
        _host(
          ChkobbaRoundCard(
            summary: _summary(winner: Player.player),
            onContinue: () {},
            onReplay: () => replayed++,
          ),
        ),
      );

      expect(find.text('Manche suivante →'), findsNothing);
      expect(find.text('Voir le résultat final'), findsNothing);
      expect(find.text('4 – 3'), findsOneWidget);
      expect(find.byType(ComicButton), findsNWidgets(2));
      await tester.tap(find.byType(ComicButton).first);
      expect(replayed, 1);
    },
  );

  testWidgets('en ligne (#1887) : pseudos réels dans le tableau de manche', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        ChkobbaRoundCard(
          summary: _summary(),
          onContinue: () {},
          youName: 'Ahmed',
          oppName: 'Salma',
        ),
      ),
    );

    expect(find.text('Ahmed'), findsWidgets);
    expect(find.text('Salma'), findsWidgets);
    expect(find.text('Vous'), findsNothing);
    expect(find.text('Adversaire'), findsNothing);
  });

  testWidgets('solo (#1887) : libellés Vous / Adversaire inchangés', (
    tester,
  ) async {
    await tester.pumpWidget(_host(ChkobbaRoundCard(
      summary: _summary(),
      onContinue: () {},
    )));

    expect(find.text('Vous'), findsWidgets);
    expect(find.text('Adversaire'), findsWidgets);
  });
}
