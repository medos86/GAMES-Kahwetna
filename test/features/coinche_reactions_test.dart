// #763 : mapping des réactions de la Belote.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/reactions/reaction_mood.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/features/coinche/coinche_reactions.dart';
import 'package:kahwetne/game/coinche.dart';

void main() {
  test('fin de manche : deux bisous, deux pleurs ; une seule fois', () {
    fakeAsync((async) {
      final c = CoincheController(
        target: 1000,
        difficulty: Difficulty.moyen,
        random: () => 0.5,
      );
      var previous = c.round;
      final seen = <Map<int, ReactionMood>>[];
      for (var i = 0; i < 6000 && c.summary == null; i++) {
        if (c.isBiddingTurn) {
          c.callBid(
            c.canChooseValue(90)
                ? const ValueBid(90, Suit.coupes)
                : const PassBid(),
          );
        } else if (c.isHumanPlayTurn && c.legalIds.isNotEmpty) {
          c.playHuman(c.legalIds.first);
        }
        async.elapse(const Duration(milliseconds: 100));
        final found = coincheReactions(previous, c.round);
        if (found.length == 4) seen.add(found);
        previous = c.round;
      }
      expect(seen, hasLength(1));
      expect(
        seen.single.values.where((m) => m == ReactionMood.kiss),
        hasLength(2),
      );
      expect(
        seen.single.values.where((m) => m == ReactionMood.cry),
        hasLength(2),
      );
      expect(coincheReactions(c.round, c.round), isEmpty);
      c.dispose();
    });
  });
}
