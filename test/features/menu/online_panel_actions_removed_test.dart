import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_localizations.dart';
import 'package:kahwetne/features/menu/online/online_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Issue #1809 : le panneau En ligne ne propose plus Créer, Rejoindre, Reprendre ni Défier.
void main() {
  testWidgets(
    'le panneau En ligne ne montre plus les actions de salle (#1809)',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'kahwetne.profile.name': 'Sfaxi_Lion',
        'kahwetne.profile.avatarId': 'lion',
      });
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: kAppLocalizationsDelegates,
          home: const OnlineRoomPanel(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('create-room')), findsNothing);
      expect(find.byKey(const Key('join-room')), findsNothing);
      expect(find.byKey(const Key('room-code-field')), findsNothing);
      expect(find.byKey(const Key('resume-room')), findsNothing);
      expect(find.text('Créer une salle'), findsNothing);
      expect(find.text('Rejoindre'), findsNothing);
      expect(find.text('Reprendre la partie'), findsNothing);
      expect(find.text('Défier'), findsNothing);
      expect(find.byKey(const Key('online-friends')), findsOneWidget);
    },
  );
}
