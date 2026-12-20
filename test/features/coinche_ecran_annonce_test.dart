import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/widgets/avatar_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2099 : les quatre avatars restent affichés pendant la phase d'annonce.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Coinche : les quatre avatars sont présents pendant l’annonce',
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
      expect(find.byType(AvatarView), findsAtLeastNWidgets(4));
    },
  );
}
