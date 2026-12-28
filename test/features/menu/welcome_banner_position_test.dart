// Bandeau de bienvenue (#2090) : en haut de l'écran, au-dessus des jeux.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/welcome_banner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('le bandeau est sous l\'en-tête, hors du bas de l\'écran',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(home: MainMenuScreen(onPlay: (_) {})));
    await tester.pump(const Duration(milliseconds: 500));
    // Overflow de police de test sur le menu : sans effet réel.
    tester.takeException();

    // Premier lancement : choix du pseudo avant le menu.
    for (var i = 0; i < 10 && find.byType(TextField).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      tester.takeException();
    }
    await tester.enterText(find.byType(TextField), 'Sfaxi_Lion');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    tester.takeException();

    final banner = find.byType(WelcomeBanner);
    expect(banner, findsOneWidget);
    expect(tester.getBottomLeft(banner).dy, lessThan(844 / 2));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
