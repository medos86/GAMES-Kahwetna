// Domino : une pierre posée tourne de 90° sans se déformer ; le dos adverse en vol n'est pas compté deux fois.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';

const _faceKey = ValueKey('face');

Widget _host(Widget frame) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        Positioned.fromRect(
          rect: const Rect.fromLTWH(100, 100, 40, 40),
          child: frame,
        ),
      ],
    ),
  );
}

Widget _face(Size size) => Container(
      key: _faceKey,
      color: const Color(0xFF000000),
    );

Transform _transformOfFace(WidgetTester tester) {
  return tester.widget<Transform>(
    find.ancestor(
      of: find.byKey(_faceKey),
      matching: find.byType(Transform),
    ),
  );
}

void main() {
  group('dominoPlaceTurn', () {
    test('case debout : aucune rotation', () {
      expect(dominoPlaceTurn(flatTarget: false, onLeft: true), 0);
      expect(dominoPlaceTurn(flatTarget: false, onLeft: false), 0);
    });

    test('case à plat à droite : -90°', () {
      expect(
        dominoPlaceTurn(flatTarget: true, onLeft: false),
        closeTo(-math.pi / 2, 1e-9),
      );
    });

    test('case à plat à gauche : +90°', () {
      expect(
        dominoPlaceTurn(flatTarget: true, onLeft: true),
        closeTo(math.pi / 2, 1e-9),
      );
    });
  });

  group('dominoFlightEndScale', () {
    test('pierre tournée : tient dans la case', () {
      const from = Size(20, 40);
      const to = Rect.fromLTWH(0, 0, 60, 30);
      final scale = dominoFlightEndScale(from: from, to: to, turned: true);

      // Tournée : largeur visuelle = hauteur native, hauteur visuelle = largeur native.
      expect(scale, closeTo(math.min(60 / 40, 30 / 20), 1e-9));
      expect(40 * scale, lessThanOrEqualTo(60 + 1e-9));
      expect(20 * scale, lessThanOrEqualTo(30 + 1e-9));
    });

    test('sans rotation : échelle uniforme', () {
      const from = Size(20, 40);
      const to = Rect.fromLTWH(0, 0, 50, 60);
      final scale = dominoFlightEndScale(from: from, to: to, turned: false);

      expect(scale, closeTo(math.min(50 / 20, 60 / 40), 1e-9));
    });
  });

  group('dominoFlightFrame', () {
    testWidgets('garde ses proportions à chaque image', (tester) async {
      const from = Size(20, 40);
      for (final t in [0.0, 0.3, 0.7, 1.0]) {
        final frame = dominoFlightFrame(
          fromSize: from,
          t: t,
          endScale: 1.5,
          turn: math.pi / 2,
          face: _face,
        );
        await tester.pumpWidget(_host(frame));
        final size = tester.getSize(find.byKey(_faceKey));
        final ratio = size.width / size.height;
        expect(
          ratio,
          closeTo(from.width / from.height, 1e-9),
          reason: 'déformation à t=$t',
        );
      }
    });

    testWidgets('tourne de -90° à la fin', (tester) async {
      const from = Size(20, 40);
      final frame = dominoFlightFrame(
        fromSize: from,
        t: 1,
        endScale: 1,
        turn: -math.pi / 2,
        face: _face,
      );
      await tester.pumpWidget(_host(frame));

      // Matrice de rotation : sin(-90°) = -1 sur la case [1].
      final matrix = _transformOfFace(tester).transform.storage;
      expect(matrix[0], closeTo(0, 1e-9));
      expect(matrix[1], closeTo(-1, 1e-9));
      expect(tester.getSize(find.byKey(_faceKey)), from);
    });

    testWidgets('pas tournée au départ', (tester) async {
      final frame = dominoFlightFrame(
        fromSize: const Size(20, 40),
        t: 0,
        endScale: 1.5,
        turn: math.pi / 2,
        face: _face,
      );
      await tester.pumpWidget(_host(frame));

      final matrix = _transformOfFace(tester).transform.storage;
      expect(matrix[1], closeTo(0, 1e-9));
    });
  });

  group('dominoOpponentShownCount', () {
    test('sans vol en cours : le nombre réel', () {
      expect(dominoOpponentShownCount(5, <String>{}), 5);
    });

    test('dos adverse en vol : exclu de la main', () {
      const landing = {'${dominoOpponentLandingPrefix}t1'};
      expect(dominoOpponentShownCount(5, landing), 4);
    });

    test('pierre du joueur en vol : compte adverse inchangé', () {
      expect(dominoOpponentShownCount(5, {'t1'}), 5);
    });

    test('jamais négatif', () {
      const landing = {'${dominoOpponentLandingPrefix}t1'};
      expect(dominoOpponentShownCount(0, landing), 0);
    });
  });
}
