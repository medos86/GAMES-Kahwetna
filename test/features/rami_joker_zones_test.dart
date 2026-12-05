// Joker sélectionné : deux zones gauche et droite couvrent le paquet (issue #1377).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/features/rami/rami_joker_zones.dart';
import 'package:kahwetne/game/rami.dart';

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);
const _five = RamiCard(id: 'coupes-5', suit: RamiSuit.coupes, rank: 5);

bool _shown({required bool e, required bool j}) =>
    ramiJokerZonesShown(eligible: e, jokerSelected: j);

void main() {
  group('ramiJokerZonesShown', () {
    test('affiché si pose permise et joker sélectionné', () {
      expect(_shown(e: true, j: true), isTrue);
    });

    test("masqué si la pose n'est pas permise", () {
      expect(_shown(e: false, j: true), isFalse);
    });

    test("masqué si la carte sélectionnée n'est pas un joker", () {
      expect(_shown(e: true, j: false), isFalse);
    });
  });

  group('ramiSelectedIsJoker', () {
    test('vrai pour un joker unique sélectionné', () {
      expect(ramiSelectedIsJoker(['joker-0'], [_five, _joker]), isTrue);
    });

    test('faux pour une carte normale sélectionnée', () {
      expect(ramiSelectedIsJoker(['coupes-5'], [_five, _joker]), isFalse);
    });

    test('faux sans sélection', () {
      expect(ramiSelectedIsJoker([], [_joker]), isFalse);
    });

    test('faux avec plusieurs cartes sélectionnées', () {
      final both = ['joker-0', 'coupes-5'];
      expect(ramiSelectedIsJoker(both, [_five, _joker]), isFalse);
    });
  });

  testWidgets('zones gauche et droite', (tester) async {
    var left = 0;
    var right = 0;
    final zones = RamiJokerZones(
      onLeft: () => left++,
      onRight: () => right++,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 200, height: 100, child: zones),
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

  testWidgets('chaque zone couvre une moitié', (tester) async {
    final zones = RamiJokerZones(onLeft: () {}, onRight: () {});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 200, height: 100, child: zones),
        ),
      ),
    );
    final leftKey = find.byKey(const ValueKey('joker-zone-left'));
    final rightKey = find.byKey(const ValueKey('joker-zone-right'));
    final leftRect = tester.getRect(leftKey);
    final rightRect = tester.getRect(rightKey);
    expect(leftRect.width, closeTo(100, 0.01));
    expect(rightRect.width, closeTo(100, 0.01));
    expect(rightRect.left, closeTo(leftRect.right, 0.01));
  });

  group('ramiMeldAllowsJokerZones (#1394)', () {
    RamiCard c(RamiSuit s, int r) =>
        RamiCard(id: '${s.name}-$r', suit: s, rank: r);

    test('suite sans as : deux boutons', () {
      final run = [
        c(RamiSuit.coupes, 3),
        c(RamiSuit.coupes, 4),
        c(RamiSuit.coupes, 5),
      ];
      expect(ramiMeldAllowsJokerZones(run), isTrue);
    });

    test('suite avec un as sur un côté : pas de deux boutons', () {
      final low = [
        c(RamiSuit.epees, 1),
        c(RamiSuit.epees, 2),
        c(RamiSuit.epees, 3),
      ];
      final high = [
        c(RamiSuit.epees, 12),
        c(RamiSuit.epees, 13),
        c(RamiSuit.epees, 1),
      ];
      expect(ramiMeldAllowsJokerZones(low), isFalse);
      expect(ramiMeldAllowsJokerZones(high), isFalse);
    });

    test('brelan, y compris as-as-as : pas de deux boutons', () {
      final fives = [
        c(RamiSuit.deniers, 5),
        c(RamiSuit.coupes, 5),
        c(RamiSuit.epees, 5),
      ];
      final aces = [
        c(RamiSuit.deniers, 1),
        c(RamiSuit.coupes, 1),
        c(RamiSuit.epees, 1),
      ];
      expect(ramiMeldAllowsJokerZones(fives), isFalse);
      expect(ramiMeldAllowsJokerZones(aces), isFalse);
    });
  });

  testWidgets('deux boutons : libellés et couleurs (#1394)', (tester) async {
    final zones = RamiJokerZones(onLeft: () {}, onRight: () {});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 200, height: 100, child: zones),
        ),
      ),
    );
    Finder labelled(String label) => find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == label,
        );
    expect(labelled('Joker à gauche'), findsOneWidget);
    expect(labelled('Joker à droite'), findsOneWidget);

    Color borderColorOf(Key key) {
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration! as BoxDecoration;
      return (decoration.border! as Border).top.color;
    }

    final leftColor = borderColorOf(const ValueKey('joker-zone-left'));
    final rightColor = borderColorOf(const ValueKey('joker-zone-right'));
    expect(leftColor, RamiJokerZones.leftColor);
    expect(rightColor, RamiJokerZones.rightColor);
    expect(leftColor, isNot(equals(rightColor)));
  });
}
