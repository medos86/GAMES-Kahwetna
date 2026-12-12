// Ordre de l'écran de choix de la Chkobba : « Type de partie » avant le niveau (#1667).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'le type de partie (Solo / En ligne) s\'affiche avant le niveau',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'kahwetne.profile.name': 'Sfaxi_Lion',
        'kahwetne.profile.avatarId': 'lion',
      });
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: MainMenuScreen(onPlay: (_) {})),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Chkobba').first);
      await tester.pump(const Duration(milliseconds: 500));
      // Police de test plus large : débordement sans effet réel (cf. menu_return_test).
      tester.takeException();

      final type = tester.getTopLeft(find.text('TYPE DE PARTIE'));
      final level = tester.getTopLeft(
        find.text(Strings.menuDifficultyTitle.toUpperCase()),
      );
      expect(type.dy, lessThan(level.dy));
      expect(find.byKey(const ValueKey('table-card-solo')), findsOneWidget);

      // Démontage : termine les animations d'entrée du menu.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
