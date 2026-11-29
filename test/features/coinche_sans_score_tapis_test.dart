import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #1144 : le tapis n'affiche plus le score « Nous / Eux » dans ses coins.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Coinche : pas de score d’équipe sur le tapis', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CoincheScreen(
          difficulty: Difficulty.facile,
          targetScore: 1000,
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Nous 0'), findsNothing);
    expect(find.textContaining('Eux 0'), findsNothing);
  });
}
