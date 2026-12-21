import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/game_style.dart';
import 'package:kahwetne/features/settings/settings_screen.dart';
import 'package:kahwetne/widgets/comic/halftone_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2139 : l'écran Paramètres reprend le style BD de l'écran Amis,
/// avec un dégradé bleu-cyan distinct du jaune-orange.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('le titre Paramètres utilise la police Bangers', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    final title = tester.widget<Text>(find.byKey(const Key('settings-title')));
    expect(title.style?.fontFamily, 'Bangers');
  });

  testWidgets('le fond est un dégradé aux deux couleurs du thème', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    final decorated = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.gradient is LinearGradient);
    final gradient = decorated.gradient! as LinearGradient;
    expect(gradient.colors, GameStyle.current.levelGradient);
    expect(gradient.colors, isNot(GameStyle.current.chkobbaGradient));
  });

  testWidgets('la trame de points recouvre les réglages', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(HalftoneBackground), findsOneWidget);
  });
}
