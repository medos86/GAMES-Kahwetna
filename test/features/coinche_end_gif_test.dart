import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/coinche_sim.dart';

/// Issue #1766 : le gif de fin de partie de Belote s'affiche dans toutes les
/// langues (le dossier d'images ne dépend pas de la traduction).

/// Donne terminée qui rapporte des points à l'équipe Nord-Sud.
RoundState _doneRound() {
  var seed = 1;
  double random() {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  }

  for (var i = 0; i < 100; i++) {
    final round = simPlayRound(
      dealRound(Seat.east, random),
      Team.ns,
      AiLevel.moyen,
      random,
    );
    if (round.phase != CoinchePhase.done) continue;
    if (scoreRound(round)!.awarded[Team.ns]! >= 10) return round;
  }
  throw StateError('aucune donne gagnante');
}

void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  for (final language in AppLanguage.values) {
    testWidgets('gif de fin affiché (${language.name})', (tester) async {
      appLanguage.value = language;
      final match = newMatch(1000).toJson()..['scores'] = {'ns': 995, 'ew': 0};
      SharedPreferences.setMockInitialValues({
        'kahwetne-save-coinche': jsonEncode({
          'match': match,
          'round': _doneRound().toJson(),
        }),
      });
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: CoincheScreen(
            difficulty: Difficulty.facile,
            targetScore: 1000,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final resume = find.text(Strings.resumeContinue);
      if (resume.evaluate().isNotEmpty) await tester.tap(resume);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }

      final image = tester.widget<Image>(
        find.byKey(const ValueKey('game-end:gif')),
      );
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/belote_end/belote_win.webp',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
