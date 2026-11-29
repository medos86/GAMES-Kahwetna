import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/widgets/turn_avatar.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Domino : avatar puis score pour chaque joueur, sans pseudo (#1131).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Domino : avatar et pastilles de score pour les deux joueurs', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DominoScreen(difficulty: Difficulty.facile, targetScore: 50),
      ),
    );
    await tester.pump();

    // Un médaillon d'avatar par joueur, comme au Chkobba.
    expect(find.byType(TurnAvatar), findsNWidgets(2));
    // Aucun pseudo (« Vous » / « Adv. ») affiché sous les avatars.
    expect(find.text(t('you')), findsNothing);
    expect(find.text(t('opponentShort')), findsNothing);
    // Score de départ 0 pour chacun, dans une pastille.
    expect(find.text('0'), findsNWidgets(2));
  });
}
