import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_localizations.dart';
import 'package:kahwetne/features/menu/online/online_play_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    "l'app avec ses délégués de localisation affiche le champ de code sans erreur (#1436, #1634)",
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'kahwetne.profile.name': 'Sfaxi_Lion',
        'kahwetne.profile.avatarId': 'lion',
      });
      // Même configuration que MaterialApp dans lib/main.dart : aucun délégué ajouté par le test.
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: kAppLocalizationsDelegates,
          home: const OnlinePlayScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('room-code-field')), findsOneWidget);
      expect(find.byKey(const Key('create-room')), findsOneWidget);
    },
  );
}
