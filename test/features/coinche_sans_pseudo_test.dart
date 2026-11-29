import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/widgets/avatar_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #1143 : plus de pseudo sous les avatars, seuls les avatars restent.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Coinche : avatars des quatre sièges sans pseudo', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CoincheScreen(
          difficulty: Difficulty.facile,
          targetScore: 1000,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(AvatarView), findsNWidgets(4));
    expect(find.text('Moi'), findsNothing);
  });
}
