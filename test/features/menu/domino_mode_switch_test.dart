// Bascule Solo / En ligne sur le menu Domino (#2242) : panneau monté à la
// première ouverture, puis gardé.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('le panneau Domino n\'est pas rechargé à chaque bascule',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    });
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> step() async {
      await tester.pump(const Duration(milliseconds: 500));
      // Overflow de police de test sur le menu : sans effet réel.
      tester.takeException();
    }

    await tester.pumpWidget(
      MaterialApp(
        home: MainMenuScreen(
          onPlay: (_) {},
          initialGame: gameEntries.firstWhere((game) => game.name == 'Domino'),
        ),
      ),
    );
    await step();
    await tester.tap(find.text('Domino').first);
    await step();

    final panel = find.byType(OnlineRoomPanel, skipOffstage: false);
    expect(panel, findsNothing);

    await tester.tap(find.byKey(const ValueKey('table-card-online')));
    await step();
    final state = tester.state(panel);

    for (final mode in ['solo', 'online']) {
      await tester.tap(find.byKey(ValueKey('table-card-$mode')));
      await step();
      expect(tester.state(panel), same(state));
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
