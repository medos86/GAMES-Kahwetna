import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/legal/legal_texts.dart';
import 'package:kahwetne/core/services/terms_service.dart';
import 'package:kahwetne/features/terms/legal_screen.dart';
import 'package:kahwetne/features/terms/terms_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TermsService.instance.load();
  });

  Future<void> pump(WidgetTester tester, VoidCallback onAccepted) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TermsGate(onAccepted: onAccepted, next: const Text('menu')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sans case cochée, on ne continue pas', (tester) async {
    var calls = 0;
    await pump(tester, () => calls++);
    await tester.ensureVisible(find.byKey(const Key('terms-continue')));
    await tester.tap(find.byKey(const Key('terms-continue')));
    await tester.pumpAndSettle();
    expect(find.text('menu'), findsNothing);
    expect(calls, 0);
    expect(TermsService.instance.accepted, isFalse);
  });

  testWidgets('case cochée puis Continuer : accepté et conservé', (
    tester,
  ) async {
    var calls = 0;
    await pump(tester, () => calls++);
    await tester.ensureVisible(find.byKey(const Key('terms-check')));
    await tester.tap(find.byKey(const Key('terms-check')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('terms-continue')));
    await tester.tap(find.byKey(const Key('terms-continue')));
    await tester.pumpAndSettle();
    expect(find.text('menu'), findsOneWidget);
    expect(calls, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(TermsService.versionKey), kTermsVersion);
    expect(prefs.getString(TermsService.dateKey), isNotNull);
  });

  test('une version plus ancienne est redemandée', () async {
    SharedPreferences.setMockInitialValues({
      TermsService.versionKey: kTermsVersion - 1,
    });
    await TermsService.instance.load();
    expect(TermsService.instance.accepted, isFalse);
  });

  testWidgets('les conditions s’ouvrent en entier', (tester) async {
    await pump(tester, () {});
    await tester.ensureVisible(find.byKey(const Key('terms-open-privacy')));
    await tester.tap(find.byKey(const Key('terms-open-privacy')));
    await tester.pumpAndSettle();
    expect(find.byType(LegalScreen), findsOneWidget);
  });

  testWidgets('tient sur un petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, () {});
    expect(tester.takeException(), isNull);
  });

  test('chaque document existe dans chaque langue avec le contact', () {
    for (final doc in LegalDocument.values) {
      for (final language in AppLanguage.values) {
        expect(legalText(doc, language), contains(kContactUrl));
      }
    }
  });
}
