import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Salle de test : les coups écrits arrivent aux abonnés, sans réseau.
class _MemoryStore implements MoveStore {
  final List<MoveRecord> sent = [];
  final StreamController<List<MoveRecord>> _controller =
      StreamController<List<MoveRecord>>.broadcast();

  @override
  Future<void> append(MoveRecord move) async {
    sent.add(move);
    _controller.add(List.of(sent));
  }

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => _controller.stream;
}

/// Carte du plateau ou de la main, trouvée par son identifiant (même finder que le solo).
Finder _face(String id) => find.byWidgetPredicate(
      (w) => w is ChkobbaCardFace && w.card.id == id,
    );

Widget _host(OnlineChkobbaController controller) => MaterialApp(
      home: ChkobbaScreen(
        targetScore: controller.targetScore,
        mode: controller.mode,
        online: controller,
      ),
    );

void main() {
  group('écran de Chkobba en ligne (#1570)', () {
    late _MemoryStore store;
    late OnlineChkobbaController controller;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      cardAnimations.value = false;
      store = _MemoryStore();
      controller = OnlineChkobbaController(
        match: OnlineMatch(
          store: store,
          myUid: 'alice',
          seats: const {'alice': Player.player, 'bob': Player.opponent},
          state: chkobbaDemoChoiceState(),
        ),
        targetScore: 11,
      );
    });

    tearDown(() {
      cardAnimations.value = false;
      controller.dispose();
    });

    testWidgets('affiche chaque carte de la main du joueur', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(controller));

      final hand = controller.game.hands[Player.player]!;
      expect(hand, isNotEmpty);
      for (final card in hand) {
        expect(_face(card.id), findsOneWidget);
      }
    });

    testWidgets('la donne initiale est animée dès l\'ouverture (#1724)',
        (tester) async {
      cardAnimations.value = true;
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(controller));

      // La distribution part après le premier rendu : une animation est en cours,
      // sans attendre le premier coup joué.
      expect(controller.motionBusy, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('se met à jour quand le contrôleur change', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(controller));

      controller.showFeedback('Coup refusé');
      await tester.pump();

      expect(find.byType(ChkobbaScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('partie gagnée : l\'écran se construit sans erreur',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final won = OnlineChkobbaController(
        match: OnlineMatch(
          store: store,
          myUid: 'alice',
          seats: const {'alice': Player.player, 'bob': Player.opponent},
          state: chkobbaDemoChoiceState().copyWith(winner: Player.player),
        ),
        targetScore: 11,
      );
      addTearDown(won.dispose);
      await tester.pumpWidget(_host(won));

      expect(find.byType(ChkobbaScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
