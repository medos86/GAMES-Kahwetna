import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';
import 'package:kahwetne/features/rami/rami_hand_rows.dart';
import 'package:kahwetne/features/rami/rami_hand_rows_toggle.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2211 : toggle 1 / 2 rangées et main à deux rangées descendue.
void main() {
  test('une rangée choisie : pas de coupure', () {
    final free = List.filled(13, false);
    expect(ramiHandTopCount(free, twoRows: false), 0);
    expect(ramiHandTopCount(free), 7);
  });

  test('deux rangées : moins de hauteur réservée qu\'avant', () {
    const w = 60.0;
    final before = w * (1.4 + ramiSelectLift + ramiHandRowOffset) +
        8 +
        ramiHandArcMaxDrop(14, w);
    expect(ramiHandTwoRowsHeight(w, 7, 7), lessThan(before - 8));
  });

  test('le choix est mémorisé, deux rangées par défaut', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await loadRamiTwoRows(), isTrue);
    await saveRamiTwoRows(false);
    expect(await loadRamiTwoRows(), isFalse);
  });

  testWidgets('le bouton réagit au toucher', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RamiHandRowsToggle(twoRows: true, onTap: () => taps++),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('ramiRowsToggle')));
    expect(taps, 1);
    expect(find.byIcon(Icons.horizontal_rule), findsOneWidget);
  });
}
