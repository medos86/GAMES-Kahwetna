// Bascule Solo / En ligne sur le menu Chkobba : le panneau en ligne reste monté
// (pas de rechargement du pseudo ni de la salle à chaque clic).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Solo ↔ En ligne ne démonte pas le panneau en ligne',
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
      // Overflow de police de test sur le menu : sans effet réel (cf. menu_order).
      tester.takeException();
      expect(find.byKey(const ValueKey('table-card-solo')), findsOneWidget);

      // Panneau monté dès l'ouverture du menu Chkobba, masqué en « Solo ».
      final panel = find.byType(OnlineRoomPanel, skipOffstage: false);
      expect(panel, findsOneWidget);
      final stateBefore = tester.state(panel);

      await tester.tap(find.byKey(const ValueKey('table-card-online')));
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();
      expect(find.byKey(const Key('online-play-screen')), findsOneWidget);
      expect(
        tester.state(find.byType(OnlineRoomPanel, skipOffstage: false)),
        same(stateBefore),
      );

      await tester.tap(find.byKey(const ValueKey('table-card-solo')));
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();
      expect(
        tester.state(find.byType(OnlineRoomPanel, skipOffstage: false)),
        same(stateBefore),
      );

      // Démontage : termine les animations d'entrée du menu.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'Solo et En ligne gardent la même position à l\'écran (pas de recentrage)',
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
      tester.takeException();

      final soloBefore = tester.getTopLeft(find.byKey(const ValueKey('table-card-solo')));
      final onlineBefore = tester.getTopLeft(find.byKey(const ValueKey('table-card-online')));

      await tester.tap(find.byKey(const ValueKey('table-card-online')));
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();
      expect(tester.getTopLeft(find.byKey(const ValueKey('table-card-solo'))), soloBefore);
      expect(tester.getTopLeft(find.byKey(const ValueKey('table-card-online'))), onlineBefore);

      await tester.tap(find.byKey(const ValueKey('table-card-solo')));
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();
      expect(tester.getTopLeft(find.byKey(const ValueKey('table-card-solo'))), soloBefore);
      expect(tester.getTopLeft(find.byKey(const ValueKey('table-card-online'))), onlineBefore);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
