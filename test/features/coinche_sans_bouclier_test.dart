import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/widgets/trophy_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2097 : le bouclier d'atout n'est plus affiché à côté de la coupe en haut.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Coinche : pas de bouclier d’atout en haut, la coupe reste',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CoincheScreen(
            difficulty: Difficulty.facile,
            targetScore: 1000,
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('coincheContractShield')), findsNothing);
      expect(find.byType(TrophyBadge), findsOneWidget);
    },
  );
}
