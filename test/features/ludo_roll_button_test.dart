import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/ludo/ludo_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2170 : le lancer se fait par un bouton du pied de l'écran, plus sur le dé des cartes.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('le dé n\'est plus affiché sur les cartes joueurs', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LudoScreen(difficulty: Difficulty.facile, players: 2, seats: 2),
      ),
    );
    await tester.pump();
    expect(find.byType(LudoDie), findsNothing);
  });
}
