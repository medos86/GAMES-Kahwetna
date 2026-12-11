import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/online/turn_countdown.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('Minuteur du tour en ligne', () {
    testWidgets('affiche les secondes et qui doit jouer', (tester) async {
      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 12, myTurn: true)),
      );
      expect(find.text('12'), findsOneWidget);
      expect(find.text('À toi'), findsOneWidget);
    });

    testWidgets('désigne l\'adversaire quand ce n\'est pas son tour',
        (tester) async {
      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 9, myTurn: false)),
      );
      expect(find.text('Adversaire'), findsOneWidget);
    });

    testWidgets('adversaire : pas de chiffre avant 5 secondes', (tester) async {
      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 9, myTurn: false)),
      );
      expect(find.text('9'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 4, myTurn: false)),
      );
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('couleur ambre à 5 secondes, rouge à 3', (tester) async {
      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 5, myTurn: true)),
      );
      final scheme = Theme.of(tester.element(find.byType(TurnCountdown)))
          .colorScheme;
      final amber = tester.widget<Text>(
        find.byKey(const Key('turn-countdown-value')),
      );
      expect(amber.style!.color, scheme.tertiary);
    });

    testWidgets('anneau proportionnel au temps restant', (tester) async {
      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 3, myTurn: true)),
      );
      final ring = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(ring.value, closeTo(3 / 15, 1e-9));
    });

    testWidgets('passe en couleur d\'alerte dans les 3 dernières secondes',
        (tester) async {
      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 10, myTurn: true)),
      );
      final scheme = Theme.of(tester.element(find.byType(TurnCountdown)))
          .colorScheme;
      final calm = tester.widget<Text>(
        find.byKey(const Key('turn-countdown-value')),
      );
      expect(calm.style!.color, scheme.primary);

      await tester.pumpWidget(
        _host(const TurnCountdown(secondsLeft: 3, myTurn: true)),
      );
      final urgent = tester.widget<Text>(
        find.byKey(const Key('turn-countdown-value')),
      );
      expect(urgent.style!.color, scheme.error);
    });
  });
}
