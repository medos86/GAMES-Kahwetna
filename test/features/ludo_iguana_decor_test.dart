// Décor iguane du plateau Ludo : écailles, nids et œil, fixes et non bloquants.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/ludo_iguana_colors.dart';
import 'package:kahwetne/features/ludo/fx/ludo_iguana_decor.dart';
import 'package:kahwetne/features/ludo/ludo_screen.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:material_ui/material_ui.dart';

Widget _paint(CustomPainter painter) => Center(
      child: RepaintBoundary(
        child: SizedBox(
          width: 90,
          height: 90,
          child: CustomPaint(painter: painter),
        ),
      ),
    );

void main() {
  testWidgets('écailles : un arc par case', (tester) async {
    await tester.pumpWidget(_paint(const LudoScalePainter()));
    expect(find.byType(CustomPaint), paints..arc(color: ludoScaleColor));
    expect(
      const LudoScalePainter().shouldRepaint(const LudoScalePainter()),
      isFalse,
    );
  });

  testWidgets('nid : des feuilles et leurs nervures', (tester) async {
    await tester.pumpWidget(_paint(const LudoNestPainter()));
    expect(
      find.byType(CustomPaint),
      paints
        ..something((method, args) => method == #drawOval)
        ..line(color: ludoNestVeinColor),
    );
    expect(
      const LudoNestPainter().shouldRepaint(const LudoNestPainter()),
      isFalse,
    );
  });

  testWidgets('œil : iris et pupille', (tester) async {
    await tester.pumpWidget(_paint(const LudoEyePainter()));
    expect(
      find.byType(CustomPaint),
      paints
        ..circle(color: ludoEyeRingColor)
        ..circle(color: ludoEyePupilColor)
        ..circle(color: ludoEyeIrisColor)
        ..something((method, args) => method == #drawOval),
    );
    expect(
      const LudoEyePainter().shouldRepaint(const LudoEyePainter()),
      isFalse,
    );
  });

  test("l'œil laisse les triangles d'arrivée visibles", () {
    expect(LudoEyePainter.radiusRatio, lessThan(0.25));
  });

  testWidgets('le décor est posé sur le plateau de jeu', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LudoScreen(difficulty: Difficulty.facile, players: 2),
      ),
    );
    await tester.pump();
    bool uses<T>(Widget w) =>
        w is CustomPaint && (w.painter is T || w.foregroundPainter is T);
    expect(find.byWidgetPredicate(uses<LudoScalePainter>), findsWidgets);
    expect(find.byWidgetPredicate(uses<LudoNestPainter>), findsWidgets);
    expect(find.byWidgetPredicate(uses<LudoEyePainter>), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
