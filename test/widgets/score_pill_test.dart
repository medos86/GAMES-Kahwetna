import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/score_pill.dart';

/// Pastille de score partagée (#1492) : affiche le score dans un cadre de la couleur donnée.
void main() {
  testWidgets('affiche le score', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: ScorePill(score: 42, color: Colors.red)),
      ),
    );
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('la bordure prend la couleur du joueur', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: ScorePill(score: 7, color: Colors.blue)),
      ),
    );
    final box = tester.widget<Container>(
      find.ancestor(of: find.text('7'), matching: find.byType(Container)).first,
    );
    final decoration = box.decoration! as BoxDecoration;
    final border = decoration.border! as Border;
    expect(border.top.color, Colors.blue);
  });
}
