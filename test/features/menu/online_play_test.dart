import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/online/online_play_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Salles en mémoire, pour ne pas toucher Firestore dans les tests.
class _FakeGateway implements RoomGateway {
  @override
  Future<void> deleteRoom(String code) async {}

  final Map<String, List<String>> rooms = {};

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    if (rooms.containsKey(code)) return false;
    rooms[code] = [uid];
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    final players = rooms[code];
    final outcome = decideJoin(players, uid);
    if (outcome == JoinOutcome.joined) rooms[code] = [...players!, uid];
    return outcome;
  }
}

OnlineDeps _deps() {
  return OnlineDeps(
    roomService: RoomService(gateway: _FakeGateway()),
    signIn: () async => 'alice',
  );
}

Future<void> _pumpPlay(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      home: OnlinePlayScreen(deps: _deps),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  group('Menu : bouton « Jouer en ligne » (#1349, masqué #1397)', () {
    testWidgets('le bouton n\'est pas affiché pour le moment', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: MainMenuScreen()));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(const Key('online-play-button')), findsNothing);
      expect(find.text('Jouer en ligne'), findsNothing);
    });
  });

  group('Mode en ligne : pseudo du profil puis salle (#1349, #1634)', () {
    testWidgets('fond : style comic (#1430)', (tester) async {
      await _pumpPlay(tester);
      final scaffold = tester.widget<Scaffold>(
        find.byKey(const Key('online-play-screen')),
      );
      expect(scaffold.backgroundColor, ComicPalette.paper);
      expect(find.text('Jouer en ligne'), findsOneWidget);
    });

    testWidgets('pseudo du profil affiché sans saisie', (tester) async {
      await _pumpPlay(tester);
      expect(find.byKey(const Key('pseudo-field')), findsNothing);
      expect(find.byKey(const Key('online-pseudo')), findsOneWidget);
      expect(find.text('Tu joues en tant que Sfaxi_Lion'), findsOneWidget);
      expect(find.byKey(const Key('create-room')), findsOneWidget);
      expect(find.byKey(const Key('join-room')), findsOneWidget);
    });

    testWidgets('profil sans pseudo : actions désactivées', (tester) async {
      SharedPreferences.setMockInitialValues({
        'kahwetne.profile.name': '',
        'kahwetne.profile.avatarId': 'lion',
      });
      await _pumpPlay(tester);
      expect(find.byKey(const Key('online-no-pseudo')), findsOneWidget);
      final create = tester.widget<FilledButton>(
        find.byKey(const Key('create-room')),
      );
      expect(create.onPressed, isNull);
    });

    testWidgets('code mal formé : refusé avec un message', (tester) async {
      await _pumpPlay(tester);
      await tester.enterText(find.byKey(const Key('room-code-field')), '0I');
      await tester.tap(find.byKey(const Key('join-room')));
      await tester.pumpAndSettle();
      expect(find.text('Code invalide (4 à 6 caractères)'), findsOneWidget);
    });

    testWidgets('code inconnu : salle introuvable', (tester) async {
      await _pumpPlay(tester);
      await tester.enterText(find.byKey(const Key('room-code-field')), 'ZZZZ');
      await tester.tap(find.byKey(const Key('join-room')));
      await tester.pumpAndSettle();
      expect(find.text('Salle introuvable'), findsOneWidget);
    });

    testWidgets('créer une salle : attente et code', (tester) async {
      await _pumpPlay(tester);
      await tester.tap(find.byKey(const Key('create-room')));
      await tester.pumpAndSettle();
      expect(find.text('En attente de l\'adversaire…'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    });
  });
}
