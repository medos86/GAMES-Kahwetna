import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/seat_info_line.dart';

void main() {
  testWidgets('affiche le libellé et la valeur ciblable par clé', (
    tester,
  ) async {
    const valueKey = ValueKey('seat-info:won');
    const line = SeatInfoLine(
      label: 'Cartes',
      value: '12',
      valueKey: valueKey,
    );
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: line)));

    expect(find.text('Cartes'), findsOneWidget);
    expect(find.byKey(valueKey), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('fonctionne sans clé de valeur', (tester) async {
    const line = SeatInfoLine(label: 'Score', value: '7');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: line)));

    expect(find.text('Score'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
  });
}
