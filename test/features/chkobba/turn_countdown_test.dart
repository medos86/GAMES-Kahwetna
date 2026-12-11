import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/online/turn_countdown.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

Widget _ring({required int seconds, required bool mine}) {
  return TurnCountdownRing(
    secondsLeft: seconds,
    myTurn: mine,
    child: const Text('AVATAR'),
  );
}

void main() {
  group('Règles du minuteur en ligne', () {
    test('couleur : principale, ambre à 5 s, rouge à 3 s', () {
      const scheme = ColorScheme.light();
      expect(turnCountdownColor(scheme, 12), scheme.primary);
      expect(turnCountdownColor(scheme, 5), scheme.tertiary);
      expect(turnCountdownColor(scheme, 3), scheme.error);
      expect(turnCountdownColor(scheme, 0), scheme.error);
    });

    test('chiffre : pour soi, et pour l\'adversaire sous 5 s', () {
      expect(turnCountdownShowsNumber(myTurn: true, secondsLeft: 15), isTrue);
      expect(turnCountdownShowsNumber(myTurn: false, secondsLeft: 9), isFalse);
      expect(turnCountdownShowsNumber(myTurn: false, secondsLeft: 5), isTrue);
    });
  });

  group('Anneau autour de l\'avatar', () {
    testWidgets('garde l\'avatar et montre le chiffre', (tester) async {
      await tester.pumpWidget(_host(_ring(seconds: 12, mine: true)));
      expect(find.text('AVATAR'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('adversaire : pas de chiffre avant 5 s', (tester) async {
      await tester.pumpWidget(_host(_ring(seconds: 9, mine: false)));
      expect(find.text('9'), findsNothing);
      expect(find.text('AVATAR'), findsOneWidget);

      await tester.pumpWidget(_host(_ring(seconds: 4, mine: false)));
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('annonce le temps aux lecteurs d\'écran', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(_ring(seconds: 3, mine: true)));
      expect(find.bySemanticsLabel('À toi, 3 secondes'), findsOneWidget);
      handle.dispose();
    });
  });
}
