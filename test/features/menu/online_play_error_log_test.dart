import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kahwetne/core/i18n/app_localizations.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/features/menu/online/online_play_screen.dart';

class _FakeGateway implements RoomGateway {
  @override
  Future<void> deleteRoom(String code) async {}

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) {
    return Future.value(true);
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) {
    return Future.value(JoinOutcome.notFound);
  }
}

void main() {
  testWidgets(
    'une erreur à « Créer une salle » est journalisée avec sa cause (#1442)',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'kahwetne.profile.name': 'Alice',
        'kahwetne.profile.avatarId': 'lion',
      });
      final logs = <String>[];
      final previous = debugPrint;
      debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
      addTearDown(() => debugPrint = previous);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: kAppLocalizationsDelegates,
          home: OnlinePlayScreen(
            deps: () => OnlineDeps(
              roomService: RoomService(gateway: _FakeGateway()),
              signIn: () async => throw StateError('auth-desactivee'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('create-room')));
      await tester.pumpAndSettle();

      expect(find.text('Erreur réseau, réessaie'), findsOneWidget);
      expect(logs.any((line) => line.contains('auth-desactivee')), isTrue);
    },
  );
}
