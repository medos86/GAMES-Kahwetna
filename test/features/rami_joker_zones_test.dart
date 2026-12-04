// Joker sélectionné : deux zones gauche et droite couvrent le paquet (issue #1377).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/features/rami/rami_joker_zones.dart';
import 'package:kahwetne/game/rami.dart';

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);
const _five = RamiCard(id: 'coupes-5', suit: RamiSuit.coupes, rank: 5);

void main() {
  group('ramiJokerZonesShown', () {
    test('affiché seulement si pose permise et joker sélectionné', () {
      expect(
      ramiJokerZonesShown(eligible: true, jokerSelected: true),
      isTrue,
    );
    });

    test('masqué si la pose n\'est pas permise', () {
      expect(
        ramiJokerZonesShown(eligible: false, jokerSelected: true),
        isFalse,
      );
    });

    test('masqué si la carte sélectionnée n\'est pas un joker', () {
      expect(
        ramiJokerZonesShown(eligible: true, jokerSelected: false),
        isFalse,
      );
    });
  });

  group('ramiSelectedIsJoker', () {
    test('vrai pour un joker unique sélectionné', () {
      expect(ramiSelectedIsJoker(['joker-0'], [_five, _joker]), isTrue);
    });

    test('faux pour une carte normale sélectionnée', () {
      expect(ramiSelectedIsJoker(['coupes-5'], [_five, _joker]), isFalse);
    });

    test('faux sans sélection ou avec plusieurs cartes', () {
      expect(ramiSelectedIsJoker([], [_joker]), isFalse);
      expect(
        ramiSelectedIsJoker(['joker-0', 'coupes-5'], [_five, _joker]),
        isFalse,
      );
    });
  });

  testWidgets('moitié gauche = onLeft, moitié droite = onRight', (
    tester,
  ) async {
    var left = 0;
    var right = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            height: 100,
            child: RamiJokerZones(
              onLeft: () => left++,
              onRight: () => right++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('joker-zone-left')));
    expect(left, 1);
    expect(right, 0);

    await tester.tap(find.byKey(const ValueKey('joker-zone-right')));
    expect(left, 1);
    expect(right, 1);
  });

  testWidgets('chaque zone couvre une moitié de la largeur', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            height: 100,
            child: RamiJokerZones(onLeft: () {}, onRight: () {}),
          ),
        ),
      ),
    );
    final leftRect = tester.getRect(
      find.byKey(const ValueKey('joker-zone-left')),
    );
    final rightRect = tester.getRect(
      find.byKey(const ValueKey('joker-zone-right')),
    );
    expect(leftRect.width, closeTo(100, 0.01));
    expect(rightRect.width, closeTo(100, 0.01));
    expect(rightRect.left, closeTo(leftRect.right, 0.01));
  });
}
