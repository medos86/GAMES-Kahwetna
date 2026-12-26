import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/settings/settings_screen.dart';
import 'package:kahwetne/features/terms/legal_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('les textes légaux sont accessibles depuis les Paramètres', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Écran très haut : le lien est construit et visible sans défilement.
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('settings-legal-terms')));
    // Durées fixes : un test ne doit jamais attendre sans fin.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LegalScreen), findsOneWidget);
  });
}
