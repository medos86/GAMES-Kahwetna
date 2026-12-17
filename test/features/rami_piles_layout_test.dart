import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #313 : pioche et défausse côte à côte. Issue #1220 : désormais l'une au-dessus de l'autre.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Rami : pioche au-dessus de la défausse, même colonne (#1220)',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
        ),
      );
      await tester.pump();

      final pioche = tester.getRect(find.byType(RamiBackView).first);
      // La défausse est vide en début de manche : on la repère par sa case, pas par une carte.
      final defausse =
          tester.getRect(find.byKey(const ValueKey('discard_tap')));

      expect(pioche.center.dy, lessThan(defausse.center.dy));
      expect((pioche.center.dx - defausse.center.dx).abs(), lessThan(4));
    },
  );

  testWidgets(
    'Rami : pioche et défausse fixes à droite, en bas de la zone (#1200)',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
        ),
      );
      await tester.pump();

      final pioche = tester.getRect(find.byType(RamiBackView).first);
      final width = tester.getSize(find.byType(MaterialApp)).width;
      expect(pioche.center.dx, greaterThan(width / 2));
    },
  );
}
