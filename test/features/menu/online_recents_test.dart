// Récents, « Défier » et « Reprendre la partie » sur l'écran en ligne (#1638).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/features/menu/online/online_play_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Gateway implements RoomGateway {
  final Map<String, List<String>> rooms = {};

  @override
  Future<void> deleteRoom(String code) async {
    rooms.remove(code);
  }

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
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
    return decideJoin(players, uid);
  }
}

Future<void> _pump(WidgetTester tester, _Gateway gateway) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      home: OnlinePlayScreen(
        deps: () => OnlineDeps(
          roomService: RoomService(gateway: gateway),
          signIn: () async => 'alice',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('salle active : bouton Reprendre visible', (tester) async {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'active_room_code': 'ABC23',
    });
    await _pump(tester, _Gateway());

    expect(find.byKey(const Key('resume-room')), findsOneWidget);
  });

  testWidgets('salle active absente : oubliée', (tester) async {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'active_room_code': 'ABC23',
    });
    await _pump(tester, _Gateway());

    await tester.tap(find.byKey(const Key('resume-room')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('resume-room')), findsNothing);
    expect(find.text('Salle introuvable'), findsOneWidget);
  });

  testWidgets('un récent a son bouton Défier', (tester) async {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'recent_opponents_v1': '[{"id":"uid-ana","name":"Ana"}]',
    });
    await _pump(tester, _Gateway());

    expect(find.text('Récents'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.byKey(const Key('challenge-uid-ana')), findsOneWidget);
  });

  testWidgets('sans récents ni salle active, aucune section', (tester) async {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
    });
    await _pump(tester, _Gateway());

    expect(find.text('Récents'), findsNothing);
    expect(find.byKey(const Key('resume-room')), findsNothing);
  });
}
