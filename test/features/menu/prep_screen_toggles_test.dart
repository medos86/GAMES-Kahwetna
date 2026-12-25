// Écran de préparation : les réglages choisis partent bien dans la partie.
import 'package:flutter/material.dart' hide Switch;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/setup/settings_card.dart';
import 'package:material_ui/material_ui.dart' show Switch;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _open(WidgetTester tester, String game) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: MainMenuScreen(onPlay: (_) {})));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.ensureVisible(find.text(game).first);
  await tester.tap(find.text(game).first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  testWidgets('Chkobba : une carte, un interrupteur de prise automatique', (
    tester,
  ) async {
    await _open(tester, 'Chkobba');
    expect(find.byType(SettingsCard), findsOneWidget);
    expect(find.text(Strings.setupAutoCapture), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await _close(tester);
  });
}
