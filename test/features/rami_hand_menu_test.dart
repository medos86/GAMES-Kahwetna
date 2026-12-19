// Menu d'appui long de la main Rami (#2018) : trois disques en arc, actions et fermeture.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_menu.dart';

Widget _host(RamiHandMenu menu) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 400,
        height: 800,
        child: Stack(children: [menu]),
      ),
    ),
  );
}

RamiHandMenu _menu({
  VoidCallback? onSort,
  VoidCallback? onLink,
  VoidCallback? onUnlink,
  VoidCallback? onDismiss,
  bool canLink = true,
  bool canUnlink = true,
}) {
  return RamiHandMenu(
    anchor: const Offset(200, 500),
    onDismiss: onDismiss ?? () {},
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

void main() {
  test('les boutons sont hors de l\'anneau de l\'avatar', () {
    expect(RamiHandMenu.orbitRadius, greaterThan(RamiHandMenu.radius));
  });

  testWidgets(
    'le fond ne couvre pas l\'avatar : pas de fond sur l\'anneau',
    (tester) async {
      await tester.pumpWidget(_host(_menu()));
      // L'anneau est le seul IgnorePointer du menu (les boutons n'en ont pas).
      final ring = tester.widget<Container>(
        find.descendant(
          of: find.descendant(
            of: find.byType(RamiHandMenu),
            matching: find.byType(IgnorePointer),
          ),
          matching: find.byType(Container),
        ),
      );
      final deco = ring.decoration! as BoxDecoration;
      expect(deco.color, isNull);
      expect(deco.boxShadow, isNull);
    },
  );

  test('les trois disques forment un arc au-dessus de l\'ancre', () {
    const anchor = Offset(200, 500);
    final left = RamiHandMenu.discCenter(anchor, 0);
    final top = RamiHandMenu.discCenter(anchor, 1);
    final right = RamiHandMenu.discCenter(anchor, 2);
    expect(top.dx, closeTo(anchor.dx, 1e-9));
    expect(top.dy, closeTo(anchor.dy - RamiHandMenu.orbitRadius, 1e-9));
    expect(top.dy, lessThan(anchor.dy - RamiHandMenu.radius));
    expect(left.dx, lessThan(anchor.dx));
    expect(right.dx, greaterThan(anchor.dx));
    expect(left.dy, lessThan(anchor.dy));
    expect(right.dy, lessThan(anchor.dy));
  });

  testWidgets('Trier lance le tri puis ferme le menu', (tester) async {
    var sorted = 0;
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        _menu(
          onSort: () => sorted++,
          onDismiss: () => dismissed++,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('ramiHandMenuSort')));
    await tester.pump();
    expect(sorted, 1);
    expect(dismissed, 1);
  });

  testWidgets('Lier et Délier désactivés ne déclenchent rien', (tester) async {
    var linked = 0;
    var unlinked = 0;
    await tester.pumpWidget(
      _host(
        _menu(
          onLink: () => linked++,
          onUnlink: () => unlinked++,
          canLink: false,
          canUnlink: false,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('ramiHandMenuLink')));
    await tester.tap(find.byKey(const Key('ramiHandMenuUnlink')));
    await tester.pump();
    expect(linked, 0);
    expect(unlinked, 0);
  });

  testWidgets('toucher le fond ferme le menu sans agir', (tester) async {
    var sorted = 0;
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        _menu(
          onSort: () => sorted++,
          onDismiss: () => dismissed++,
        ),
      ),
    );
    await tester.tapAt(const Offset(20, 100));
    await tester.pump();
    expect(dismissed, 1);
    expect(sorted, 0);
  });
}
