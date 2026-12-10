import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/features/chkobba/chkobba_table.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_board.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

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
  Stream<List<MoveRecord>> watchMoves() => _controller.stream;
}

Widget _host(OnlineChkobbaController controller) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: OnlineChkobbaBoard(controller: controller),
        ),
      ),
    );

void main() {
  group('plateau de Chkobba en ligne (#1570)', () {
    late _MemoryStore store;
    late OnlineChkobbaController controller;

    setUp(() {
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

    tearDown(() => controller.dispose());

    testWidgets('affiche chaque carte de la main du joueur', (tester) async {
      await tester.pumpWidget(_host(controller));

      final hand = controller.game.hands[Player.player]!;
      expect(hand, isNotEmpty);
      for (final card in hand) {
        expect(find.byKey(ValueKey('online-hand-${card.id}')), findsOneWidget);
      }
    });

    testWidgets('affiche le tour et les scores depuis le contrôleur',
        (tester) async {
      await tester.pumpWidget(_host(controller));

      expect(
        find.text(
          controller.game.turn == Player.player
              ? 'À toi de jouer'
              : "Tour de l'adversaire",
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('online-scores')), findsOneWidget);
    });

    testWidgets('partie gagnée : affiche le résultat', (tester) async {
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

      expect(find.text('Vous avez gagné !'), findsOneWidget);
      expect(find.byKey(const ValueKey('online-turn')), findsNothing);
    });

    testWidgets('se met à jour quand le contrôleur change', (tester) async {
      await tester.pumpWidget(_host(controller));
      controller.showFeedback('Coup refusé');
      await tester.pump();

      expect(find.byKey(const ValueKey('online-feedback')), findsOneWidget);
      expect(find.text('Coup refusé'), findsOneWidget);
    });

    testWidgets(
        'cartes du plateau en ligne ont une taille raisonnable (pas géantes)',
        (tester) async {
      await tester.pumpWidget(_host(controller));

      final hand = controller.game.hands[Player.player]!;
      final size = tester.getSize(
        find.byKey(ValueKey('online-hand-${hand.first.id}')),
      );
      expect(size.width, lessThan(100));
      expect(size.height, greaterThan(0));
    });

    testWidgets('utilise le tapis partagé avec le solo', (tester) async {
      await tester.pumpWidget(_host(controller));

      expect(find.byType(ChkobbaTable), findsOneWidget);
    });
  });
}
