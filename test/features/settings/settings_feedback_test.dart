import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/feedback_settings.dart';
import 'package:kahwetne/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() {
    soundEnabled.value = true;
    vibrationEnabled.value = true;
  });

  testWidgets('les interrupteurs Sons et Vibrations changent le réglage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings-sound')));
    await tester.tap(find.byKey(const Key('settings-vibration')));
    await tester.pumpAndSettle();
    expect(soundEnabled.value, isFalse);
    expect(vibrationEnabled.value, isFalse);
  });
}
