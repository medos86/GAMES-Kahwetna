import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_rows.dart';
import 'package:kahwetne/features/rami/rami_hand_spread.dart';
import 'package:material_ui/material_ui.dart';

List<bool> _free(int n) => List.filled(n - 1, false);

void main() {
  test('petite main : une seule rangée', () {
    expect(ramiHandTopCount(const []), 0);
    expect(ramiHandTopCount(_free(ramiHandSingleRowMax)), 0);
  });

  test('grande main : deux rangées équilibrées', () {
    expect(ramiHandTopCount(_free(14)), 7);
    expect(ramiHandTopCount(_free(15)), 8);
  });

  test('un paquet lié n\'est pas coupé', () {
    final joined = _free(14)..[6] = true;
    expect(ramiHandTopCount(joined), 6);
    expect(ramiHandTopCount(List.filled(13, true)), 7);
  });

  test('rangée courbée plus doucement, symétrique', () {
    expect(ramiHandRowAngle(3, 7), closeTo(0, 1e-12));
    expect(ramiHandRowAngle(0, 7), closeTo(-ramiHandRowAngle(6, 7), 1e-12));
  });

  test('rangée centrée, dans la largeur, avec bien plus de carte visible', () {
    final lefts = ramiHandRowLefts(
      joinedToNext: _free(7),
      count: 7,
      width: 95,
      maxW: 362,
    );
    expect(lefts.first, closeTo(362 - lefts.last - 95, 1e-6));
    expect(lefts[1] - lefts[0], greaterThan(35));
  });

  test('l\'emplacement de dépôt s\'ouvre dans la rangée', () {
    final lefts = ramiHandRowLefts(
      joinedToNext: _free(7),
      count: 7,
      width: 95,
      maxW: 362,
      gapAt: 3,
    );
    expect(lefts[3] - lefts[2], greaterThan((lefts[1] - lefts[0]) * 2));
    expect(lefts.last + 95, lessThanOrEqualTo(362));
  });

  test('paquet lié serré, rangée vide sans carte', () {
    final lefts = ramiHandRowLefts(
      joinedToNext: const [true, false],
      count: 3,
      width: 95,
      maxW: 362,
    );
    expect(lefts[1] - lefts[0], lessThan(lefts[2] - lefts[1]));
    expect(
      ramiHandRowLefts(joinedToNext: const [], count: 0, width: 95, maxW: 362),
      isEmpty,
    );
  });

  testWidgets('une carte qui va loin saute au-dessus de la main',
      (tester) async {
    Widget spread(double left) => Directionality(
          textDirection: TextDirection.ltr,
          child: RamiHandSpread(
            duration: const Duration(milliseconds: 200),
            hop: 30,
            slots: [
              RamiHandSlot(
                id: 'a',
                left: left,
                top: 100,
                angle: 0,
                child: const SizedBox(key: Key('a'), width: 10, height: 10),
              ),
            ],
          ),
        );
    await tester.pumpWidget(spread(0));
    await tester.pumpWidget(spread(300));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(find.byKey(const Key('a'))).dy, lessThan(100));
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.byKey(const Key('a'))), const Offset(300, 100));
  });
}
