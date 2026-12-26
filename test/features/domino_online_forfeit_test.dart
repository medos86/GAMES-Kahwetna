import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

class _Store implements DominoMoveStore {
  @override
  Future<void> append(DominoMoveRecord move) async {}

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) =>
      const Stream<List<DominoMoveRecord>>.empty();
}

DominoOnlineMatch _match() => DominoOnlineMatch(
      store: _Store(),
      myUid: 'alice',
      players: const ['alice', 'bob'],
      state: dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50),
    );

void main() {
  group('Domino en ligne : forfait (#2241)', () {
    test('le départ annoncé par la salle termine la partie', () async {
      final room = StreamController<String?>();
      addTearDown(room.close);
      final match = _match()..forfeits = room.stream;
      var changes = 0;
      match.onChanged = () => changes++;
      match.start();

      room.add(null);
      room.add('alice');
      room.add('alice');
      await Future<void>.delayed(Duration.zero);

      expect(match.forfeited, isTrue);
      expect(match.roomState.matchWinner, Player.player);
      expect(changes, 1);
    });

    test('un gagnant inconnu est ignoré', () {
      final match = _match()..forfeit('eve');
      expect(match.forfeited, isFalse);
      expect(match.roomState.matchWinner, isNull);
    });

    test(
      'quitter en cours de partie publie le départ une seule fois',
      () async {
        var left = 0;
        final match = _match()..onLeave = () async => left++;
        await match.stop();
        await match.stop();
        expect(left, 1);
      },
    );

    test('quitter une partie finie ne publie rien', () async {
      var left = 0;
      final match = _match()
        ..onLeave = (() async => left++)
        ..forfeit('alice');
      await match.stop();
      expect(left, 0);
    });

    testWidgets("l'écran de fin annonce le forfait", (tester) async {
      final match = _match()..forfeit('alice');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DominoRoundOverlay(
              game: match.viewState,
              forfeited: match.forfeited,
              onNext: () {},
              onRestart: () {},
              onMenu: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining(t('domForfeit')), findsOneWidget);
    });
  });
}
