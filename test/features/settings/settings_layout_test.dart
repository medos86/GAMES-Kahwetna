import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/core/update/update_links.dart';
import 'package:kahwetne/features/settings/settings_about.dart';
import 'package:kahwetne/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2245 : sections claires, lignes tactiles, partage et version.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Kahwetne',
      packageName: 'com.kahwetne.kahwetne',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    appLanguage.value = AppLanguage.fr;
  });

  tearDown(() => cardAnimations.value = true);

  Future<void> pumpTall(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: home));
    await tester.pumpAndSettle();
  }

  testWidgets('les sections sont dans l\'ordre, le compte en dernier', (
    tester,
  ) async {
    await pumpTall(tester, const SettingsScreen());
    final tops = [
      'PROFIL',
      'SON ET VIBRATIONS',
      'AFFICHAGE',
      'AIDE ET INFOS',
      'COMPTE',
    ].map((title) => tester.getTopLeft(find.text(title)).dy).toList();
    expect(tops, [...tops]..sort());
    expect(find.text('1.2.3 (45)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('toucher le libellé bascule l\'interrupteur', (tester) async {
    await pumpTall(tester, const SettingsScreen());
    await tester.tap(find.text('Animations des cartes'));
    await tester.pumpAndSettle();
    expect(cardAnimations.value, isFalse);
  });

  testWidgets('Partager envoie le lien du Play Store', (tester) async {
    String? shared;
    await pumpTall(
      tester,
      Scaffold(body: AboutSection(sharer: (text) async => shared = text)),
    );
    await tester.tap(find.byKey(const Key('settings-share')));
    expect(shared, contains(kPlayStoreUrl));
  });
}
