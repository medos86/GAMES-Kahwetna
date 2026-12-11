import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_turn_clock.dart';
import 'package:kahwetne/game/common.dart';

void main() {
  group('Minuteur de tour (15 s)', () {
    test('secondes restantes arrondies au-dessus et bornées', () {
      expect(secondsUntil(const Duration(seconds: 15)), 15);
      expect(secondsUntil(const Duration(milliseconds: 14200)), 15);
      expect(secondsUntil(const Duration(seconds: 14)), 14);
      expect(secondsUntil(const Duration(milliseconds: 500)), 1);
      expect(secondsUntil(Duration.zero), 0);
      expect(secondsUntil(const Duration(seconds: -2)), 0);
      expect(secondsUntil(const Duration(seconds: 20)), 15);
    });

    test('alerte sonore à 3 secondes, durée de 15 secondes', () {
      expect(chkobbaTurnLimit, const Duration(seconds: 15));
      expect(chkobbaWarningSeconds, 3);
    });
  });

  group('Coup automatique', () {
    test('carte tirée dans la main du joueur et coup légal', () {
      final state = chkobbaDemoChoiceState();
      for (var seed = 0; seed < 20; seed++) {
        final move = autoMoveFor(state, Player.player, Random(seed))!;
        expect(
          state.hands[Player.player]!.any((c) => c.id == move.cardId),
          isTrue,
        );
        expect(
          checkMove(state, Player.player, move.cardId, move.tableIds),
          isNull,
        );
      }
    });

    test('main vide : pas de coup', () {
      final state = chkobbaDemoChoiceState().copyWith(
        hands: {Player.player: const [], Player.opponent: const []},
      );
      expect(autoMoveFor(state, Player.player, Random(1)), isNull);
    });

    test('sans prise, le coup auto est une simple pose', () {
      // Tapis vide : aucune carte ne peut prendre (la démo a une prise pour chaque carte).
      final state = chkobbaDemoChoiceState().copyWith(table: const []);
      final card = state.hands[Player.player]!.firstWhere(
        (c) => getCaptureOptions(state, Player.player, c.id).isEmpty,
      );
      final result = resolveMove(
        state,
        Player.player,
        card.id,
        const [],
        auto: true,
      );
      final plain = resolveMove(state, Player.player, card.id, const []);
      expect(result.state.toJson(), plain.state.toJson());
    });

    test('prise automatique : la prise revient à l\'autre joueur', () {
      final state = chkobbaDemoChoiceState();
      final plain = resolveMove(
        state,
        Player.player,
        'epees-7',
        const ['epees-3', 'batons-4'],
      );
      final penalized = resolveMove(
        state,
        Player.player,
        'epees-7',
        const ['epees-3', 'batons-4'],
        auto: true,
      );

      List<String> ids(List<ChkobbaCard> cards) {
        return [for (final c in cards) c.id];
      }

      // Sans pénalité, la prise reste au joueur.
      final plainMine = ids(plain.state.won[Player.player]!);
      expect(plainMine, containsAll(['epees-7', 'epees-3', 'batons-4']));
      // Avec pénalité, elle passe à l'adversaire et n'appartient plus au joueur.
      final mine = ids(penalized.state.won[Player.player]!);
      final theirs = ids(penalized.state.won[Player.opponent]!);
      expect(mine, isNot(contains('epees-7')));
      expect(mine, isNot(contains('epees-3')));
      expect(theirs, containsAll(['epees-7', 'epees-3', 'batons-4']));
      expect(penalized.state.lastCapturer, Player.opponent);
      expect(penalized.state.table.any((c) => c.id == 'epees-3'), isFalse);
    });

    test('un coup reçu auto reste déterministe pour les deux appareils', () {
      final state = chkobbaDemoChoiceState();
      final first = resolveMove(
        state,
        Player.player,
        'epees-7',
        const ['epees-3', 'batons-4'],
        auto: true,
      );
      final second = resolveMove(
        state,
        Player.player,
        'epees-7',
        const ['epees-3', 'batons-4'],
        auto: true,
      );
      expect(first.state.toJson(), second.state.toJson());
    });
  });

  group('Coup enregistré', () {
    test('le drapeau auto fait l\'aller-retour en JSON', () {
      const move = MoveRecord(
        index: 3,
        playerId: 'alice',
        cardId: 'epees-7',
        tableIds: ['epees-3'],
        auto: true,
      );
      final back = MoveRecord.fromJson(move.toJson());
      expect(back.auto, isTrue);
    });

    test('un coup ancien sans drapeau reste un coup normal', () {
      final back = MoveRecord.fromJson({
        'index': 0,
        'playerId': 'alice',
        'cardId': 'epees-7',
        'tableIds': <String>[],
      });
      expect(back.auto, isFalse);
    });
  });
}
