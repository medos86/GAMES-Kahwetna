// La main du Rami animée sans relayout (#1623) : une carte déplacée repart de sa place
// précédente et rejoint sa cible ; une carte nouvelle apparaît directement à sa place.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_spread.dart';

Widget _host(List<RamiHandSlot> slots) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: SizedBox(
      width: 300,
      height: 200,
      child: RamiHandSpread(
        duration: const Duration(milliseconds: 180),
        slots: slots,
      ),
    ),
  );
}

RamiHandSlot _slot(String id, double left) {
  return RamiHandSlot(
    id: id,
    left: left,
    top: 0,
    angle: 0,
    child: SizedBox(key: ValueKey('card:$id'), width: 40, height: 40),
  );
}

Offset _topLeft(WidgetTester tester, String id) {
  return tester.getTopLeft(find.byKey(ValueKey('card:$id')));
}

void main() {
  testWidgets('la carte repart de son ancienne place', (tester) async {
    await tester.pumpWidget(_host([_slot('a', 0), _slot('b', 50)]));
    final before = _topLeft(tester, 'a');

    await tester.pumpWidget(_host([_slot('a', 100), _slot('b', 50)]));
    // Au premier instant, la carte est encore à son ancienne place.
    expect(_topLeft(tester, 'a'), before);

    await tester.pumpAndSettle();
    expect(_topLeft(tester, 'a').dx, before.dx + 100);
  });

  testWidgets('une carte nouvelle apparaît à sa place', (tester) async {
    await tester.pumpWidget(_host([_slot('a', 0)]));
    await tester.pumpWidget(_host([_slot('a', 0), _slot('c', 200)]));

    expect(_topLeft(tester, 'c').dx, _topLeft(tester, 'a').dx + 200);
  });
}
