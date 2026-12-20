// Menu d'actions de la main Rami (#2070) : bouton bas-droit qui déroule Trier, Lier, Délier.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_speed_dial.dart';

Widget _host(RamiHandSpeedDial dial) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        key: const Key('tapis'),
        width: 400,
        height: 800,
        child: Stack(children: [Positioned.fill(child: dial)]),
      ),
    ),
  );
}

RamiHandSpeedDial _dial({
  VoidCallback? onSort,
  VoidCallback? onLink,
  VoidCallback? onUnlink,
  bool canLink = true,
  bool canUnlink = true,
}) {
  return RamiHandSpeedDial(
    tooltip: 'Actions de la main',
    onSort: onSort ?? () {},
    onLink: onLink ?? () {},
    onUnlink: onUnlink ?? () {},
    sortLabel: 'Trier',
    linkLabel: 'Lier',
    unlinkLabel: 'Délier',
    canLink: canLink,
    canUnlink: canUnlink,
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ramiSpeedDialFab')));
  await tester.pump();
}

void main() {
  testWidgets('fermé par défaut : aucune action visible', (tester) async {
    await tester.pumpWidget(_host(_dial()));
    expect(find.byKey(const Key('ramiSpeedDialSort')), findsNothing);
    expect(find.byKey(const Key('ramiSpeedDialLink')), findsNothing);
    expect(find.byKey(const Key('ramiSpeedDialUnlink')), findsNothing);
    expect(find.byKey(const Key('ramiSpeedDialFab')), findsOneWidget);
  });

  testWidgets('le bouton est en bas à droite du tapis', (tester) async {
    await tester.pumpWidget(_host(_dial()));
    final tapis = tester.getRect(find.byKey(const Key('tapis')));
    final fab = tester.getRect(find.byKey(const Key('ramiSpeedDialFab')));
    expect(tapis.right - fab.right, lessThan(16));
    expect(tapis.bottom - fab.bottom, lessThan(16));
  });

  testWidgets('le bouton reste discret : petit et sans bloc plein', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_dial()));
    final size = tester.getSize(find.byKey(const Key('ramiSpeedDialFab')));
    expect(size.width, lessThanOrEqualTo(40));
    expect(size.height, lessThanOrEqualTo(40));
  });

  testWidgets('toucher le bouton déroule les trois actions', (tester) async {
    await tester.pumpWidget(_host(_dial()));
    await _open(tester);
    expect(find.byKey(const Key('ramiSpeedDialSort')), findsOneWidget);
    expect(find.byKey(const Key('ramiSpeedDialLink')), findsOneWidget);
    expect(find.byKey(const Key('ramiSpeedDialUnlink')), findsOneWidget);
  });

  testWidgets('Trier lance le tri puis referme le menu', (tester) async {
    var sorted = 0;
    await tester.pumpWidget(_host(_dial(onSort: () => sorted++)));
    await _open(tester);
    await tester.tap(find.byKey(const Key('ramiSpeedDialSort')));
    await tester.pump();
    expect(sorted, 1);
    expect(find.byKey(const Key('ramiSpeedDialSort')), findsNothing);
  });

  testWidgets('Lier lance la liaison', (tester) async {
    var linked = 0;
    await tester.pumpWidget(_host(_dial(onLink: () => linked++)));
    await _open(tester);
    await tester.tap(find.byKey(const Key('ramiSpeedDialLink')));
    await tester.pump();
    expect(linked, 1);
  });

  testWidgets('Délier lance la déliaison', (tester) async {
    var unlinked = 0;
    await tester.pumpWidget(_host(_dial(onUnlink: () => unlinked++)));
    await _open(tester);
    await tester.tap(find.byKey(const Key('ramiSpeedDialUnlink')));
    await tester.pump();
    expect(unlinked, 1);
  });

  testWidgets('Lier et Délier désactivés ne déclenchent rien', (tester) async {
    var linked = 0;
    var unlinked = 0;
    await tester.pumpWidget(
      _host(
        _dial(
          onLink: () => linked++,
          onUnlink: () => unlinked++,
          canLink: false,
          canUnlink: false,
        ),
      ),
    );
    await _open(tester);
    await tester.tap(find.byKey(const Key('ramiSpeedDialLink')));
    await tester.tap(find.byKey(const Key('ramiSpeedDialUnlink')));
    await tester.pump();
    expect(linked, 0);
    expect(unlinked, 0);
  });

  testWidgets('le tapis referme le menu sans agir', (tester) async {
    var sorted = 0;
    await tester.pumpWidget(_host(_dial(onSort: () => sorted++)));
    await _open(tester);
    await tester.tapAt(const Offset(20, 100));
    await tester.pump();
    expect(find.byKey(const Key('ramiSpeedDialSort')), findsNothing);
    expect(sorted, 0);
  });
}
