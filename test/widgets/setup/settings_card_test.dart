// Carte de réglages : interrupteur et sélecteur compact.
import 'package:flutter/material.dart' hide Switch;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/setup/settings_card.dart';
import 'package:material_ui/material_ui.dart' show Switch;

Future<void> _pump(WidgetTester tester, List<Widget> children) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsCard(children: children)),
      ),
    );

void main() {
  testWidgets('interrupteur : le libellé et le bouton basculent', (
    tester,
  ) async {
    var value = true;
    await _pump(tester, [
      StatefulBuilder(
        builder: (context, setState) => SettingSwitchRow(
          label: 'Aide',
          value: value,
          activeColor: Colors.blue,
          onChanged: (next) => setState(() => value = next),
        ),
      ),
    ]);
    await tester.tap(find.text('Aide'));
    await tester.pump();
    expect(value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(value, isTrue);
  });

  testWidgets('sélecteur : toucher une option la choisit', (tester) async {
    var selected = 11;
    await _pump(tester, [
      StatefulBuilder(
        builder: (context, setState) => SegmentedToggle<int>(
          options: const [11, 21],
          selected: selected,
          labelOf: (score) => '$score points',
          activeColor: Colors.blue,
          activeTextColor: Colors.white,
          onChanged: (next) => setState(() => selected = next),
        ),
      ),
    ]);
    await tester.tap(find.text('21 points'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected, 21);
  });
}
