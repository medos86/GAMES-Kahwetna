import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('pioche et défausse : descendues, sans décalage horizontal', () {
    final offset = ramiPileOffset();
    expect(offset.dx, 0);
    expect(offset.dy, ramiPileDownShift);
    expect(offset.dy, greaterThan(0));
  });

  testWidgets(
    'Rami : la pioche ne chevauche pas le badge du joueur de droite',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
        ),
      );
      await tester.pump();

      final pioche = tester.getRect(find.byType(RamiBackView).first);
      // Badges des adversaires : gauche, haut, droite (ordre d'arbre des sièges 1, 2, 3).
      final droite = tester.getRect(find.byType(RamiSeatBadge).at(2));
      expect(pioche.overlaps(droite), isFalse);
    },
  );
}
