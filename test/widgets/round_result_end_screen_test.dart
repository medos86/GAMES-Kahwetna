import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/round_result_panel.dart';

/// Écran de fin de partie (#1319) : icône selon l'issue et animation d'entrée.
void main() {
  Widget host({required bool? won, bool disableAnimations = false}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: RoundResultPanel(
            title: 'Fin',
            badge: 'PARTIE',
            won: won,
            rows: const [],
            actions: const [],
          ),
        ),
      ),
    );
  }

  testWidgets('victoire : trophée affiché', (tester) async {
    await tester.pumpWidget(host(won: true));
    await tester.pump();
    expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
    expect(find.byIcon(Icons.sentiment_dissatisfied_rounded), findsNothing);
  });

  testWidgets('défaite : icône sobre affichée', (tester) async {
    await tester.pumpWidget(host(won: false));
    await tester.pump();
    expect(find.byIcon(Icons.sentiment_dissatisfied_rounded), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_rounded), findsNothing);
  });

  testWidgets('fin de manche (won null) : aucune icône de fin de partie',
      (tester) async {
    await tester.pumpWidget(host(won: null));
    await tester.pump();
    expect(find.byIcon(Icons.emoji_events_rounded), findsNothing);
    expect(find.byIcon(Icons.sentiment_dissatisfied_rounded), findsNothing);
  });

  testWidgets('entrée animée : le panneau rebondit puis se stabilise',
      (tester) async {
    await tester.pumpWidget(host(won: true));
    expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);
    expect(find.text('Fin'), findsOneWidget);
  });

  testWidgets('réduire les animations : pas d\'entrée animée', (tester) async {
    await tester.pumpWidget(host(won: true, disableAnimations: true));
    await tester.pump();
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
  });
}
