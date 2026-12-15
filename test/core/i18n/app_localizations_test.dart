import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_localizations.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    "l'app avec ses délégués de localisation affiche le panneau en ligne sans erreur (#1436, #1634, #1809)",
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'kahwetne.profile.name': 'Sfaxi_Lion',
        'kahwetne.profile.avatarId': 'lion',
      });
      // Même configuration que MaterialApp dans lib/main.dart : aucun délégué ajouté par le test.
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: kAppLocalizationsDelegates,
          home: const OnlineRoomPanel(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('online-friends')), findsOneWidget);
    },
  );
}
