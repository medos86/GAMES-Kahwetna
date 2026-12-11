import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/online/turn_countdown.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('Règles du minuteur en ligne', () {
    test('couleur : principale, ambre à 5 s, rouge à 3 s', () {
      const scheme = ColorScheme.light();
      expect(turnCountdownColor(scheme, 12), scheme.primary);
      expect(turnCountdownColor(scheme, 5), scheme.tertiary);
      expect(turnCountdownColor(scheme, 3), scheme.error);
      expect(turnCountdownColor(scheme, 0), scheme.error);
    });

    test('chiffre : toujours pour soi, pour l\'adversaire sous 5 s', () {
      expect(turnCountdownShowsNumber(myTurn: true, secondsLeft: 15), isTrue);
      expect(turnCountdownShowsNumber(myTurn: false, secondsLeft: 9), isFalse);
      expect(turnCountdownShowsNumber(myTurn: false, secondsLeft: 5), isTrue);
    });
  });

  group('Anneau autour de l\'avatar', () {
    testWidgets('garde l\'avatar et affiche le chiffre pour soi',
        (tester) async {
      await tester.pumpWidget(_host(const TurnCountdownRing(
        secondsLeft: 12,
        myTurn: true,
        child: Text('AVATAR'),
      )));
      expect(find.text('AVATAR'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('adversaire : pas de chiffre avant 5 secondes',
        (tester) async {
      await tester.pumpWidget(_host(const TurnCountdownRing(
        secondsLeft: 9,
        myTurn: false,
        child: Text('AVATAR'),
      )));
      expect(find.text('9'), findsNothing);
      expect(find.text('AVATAR'), findsOneWidget);

      await tester.pumpWidget(_host(const TurnCountdownRing(
        secondsLeft: 4,
        myTurn: false,
        child: Text('AVATAR'),
      )));
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('annonce le temps restant aux lecteurs d\'écran',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const TurnCountdownRing(
        secondsLeft: 3,
        myTurn: true,
        child: Text('AVATAR'),
      )));
      expect(
        find.bySemanticsLabel('À toi, 3 secondes'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
