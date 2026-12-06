import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/pseudo.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/menu/online/online_play_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Salles en mémoire, pour ne pas toucher Firestore dans les tests.
class _FakeGateway implements RoomGateway {
  final Map<String, List<String>> rooms = {};

  @override
  Future<bool> createRoom(String code, String uid) async {
    if (rooms.containsKey(code)) return false;
    rooms[code] = [uid];
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(String code, String uid) async {
    final players = rooms[code];
    final outcome = decideJoin(players, uid);
    if (outcome == JoinOutcome.joined) rooms[code] = [...players!, uid];
    return outcome;
  }
}

class _MemoryPseudoStore implements PseudoStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String pseudo) async => value = pseudo.trim();
}

OnlineDeps _deps() {
  return OnlineDeps(
    roomService: RoomService(gateway: _FakeGateway()),
    signIn: () async => 'alice',
  );
}

Future<void> _pumpPlay(WidgetTester tester) {
  return tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      home: OnlinePlayScreen(
        deps: _deps,
        pseudoStore: _MemoryPseudoStore(),
      ),
    ),
  );
}

Future<void> _enterPseudo(WidgetTester tester, String pseudo) async {
  await tester.enterText(find.byKey(const Key('pseudo-field')), pseudo);
  await tester.tap(find.byKey(const Key('pseudo-continue')));
  await tester.pump();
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

  group('Mode en ligne : pseudo puis salle (#1349)', () {
    testWidgets('fond : style comic (#1430)', (tester) async {
      await _pumpPlay(tester);
      final scaffold = tester.widget<Scaffold>(
        find.byKey(const Key('online-play-screen')),
      );
      expect(scaffold.backgroundColor, ComicPalette.paper);
      expect(find.text('Jouer en ligne'), findsOneWidget);
    });

    testWidgets('pseudo trop court : message seulement', (tester) async {
      await _pumpPlay(tester);
      await _enterPseudo(tester, 'a');
      expect(find.byKey(const Key('online-error')), findsOneWidget);
      expect(find.byKey(const Key('create-room')), findsNothing);
    });

    testWidgets('pseudo valide : choix créer ou rejoindre', (tester) async {
      await _pumpPlay(tester);
      await _enterPseudo(tester, 'Karim');
      expect(find.byKey(const Key('create-room')), findsOneWidget);
      expect(find.byKey(const Key('join-room')), findsOneWidget);
    });

    testWidgets('code mal formé : refusé avec un message', (tester) async {
      await _pumpPlay(tester);
      await _enterPseudo(tester, 'Karim');
      await tester.enterText(find.byKey(const Key('room-code-field')), '0I');
      await tester.tap(find.byKey(const Key('join-room')));
      await tester.pumpAndSettle();
      expect(find.text('Code invalide (4 à 6 caractères)'), findsOneWidget);
    });

    testWidgets('code inconnu : salle introuvable', (tester) async {
      await _pumpPlay(tester);
      await _enterPseudo(tester, 'Karim');
      await tester.enterText(find.byKey(const Key('room-code-field')), 'ZZZZ');
      await tester.tap(find.byKey(const Key('join-room')));
      await tester.pumpAndSettle();
      expect(find.text('Salle introuvable'), findsOneWidget);
    });

    testWidgets('créer une salle : attente et code', (tester) async {
      await _pumpPlay(tester);
      await _enterPseudo(tester, 'Karim');
      await tester.tap(find.byKey(const Key('create-room')));
      await tester.pumpAndSettle();
      expect(find.text('En attente de l\'adversaire…'), findsOneWidget);
      expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    });
  });
}
