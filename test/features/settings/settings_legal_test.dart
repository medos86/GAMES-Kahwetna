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
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    final link = find.byKey(const Key('settings-legal-terms'));
    await tester.scrollUntilVisible(
      link,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(LegalScreen), findsOneWidget);
  });
}
